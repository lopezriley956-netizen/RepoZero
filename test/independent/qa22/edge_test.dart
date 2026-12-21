import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:purerep/data/sqlite_workout_repository.dart';
import 'package:purerep/data/workout_database.dart';
import 'package:purerep/training/workout.dart';
import 'package:purerep/training/workout_controller.dart';
import 'package:purerep/training/workout_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final f = databaseFactoryFfi;
  late String path;
  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('purerep-qa22-');
    addTearDown(() => folder.delete(recursive: true));
    path = '${folder.path}/trial.sqlite';
  });
  Future<Database> raw({bool ro = false}) => f.openDatabase(
    path,
    options: OpenDatabaseOptions(readOnly: ro, singleInstance: false),
  );
  Future<WorkoutDatabase> open({bool ro = false}) =>
      WorkoutDatabase.open(f, path, readOnly: ro);
  StartWorkout start(String wid, {String? key}) => StartWorkout(
    operationId: key ?? 'start: $wid',
    workoutId: wid,
    startedUtc: DateTime.utc(2024, 2, 29, 18, 14, 59, 321, 123),
    offsetMinutes: 345,
  );
  SaveSet save(String op, int rev, int reps) => SaveSet(
    operationId: op,
    workoutId: 'a',
    expectedRevision: rev,
    entry: WorkoutSet(
      id: 'line',
      exercise: (id: 'X', movementId: 'press', name: '示例卧推'),
      weight: Weight.parse('12.345', WeightUnit.lb),
      reps: reps,
      completed: true,
    ),
  );
  for (final mode in ['wrong_unique', 'missing_constraints']) {
    test('recognized version with malformed $mode', () async {
      final db = await open();
      final repo = SqliteWorkoutRepository(db);
      await repo.apply(start('a'));
      await repo.apply(save('A', 1, 5));
      await db.close();
      final edit = await raw();
      if (mode == 'wrong_unique') {
        await edit.execute('DROP INDEX one_active_workout');
        await edit.execute(
          'CREATE UNIQUE INDEX one_active_workout ON workouts (id) WHERE finished_us IS NULL',
        );
      } else {
        await edit.execute(
          'CREATE TABLE qa_sets AS SELECT * FROM workout_sets',
        );
        await edit.execute('DROP TABLE workout_sets');
        await edit.execute('ALTER TABLE qa_sets RENAME TO workout_sets');
      }
      await edit.close();
      final before = File(path).readAsBytesSync();
      await expectLater(open(), throwsA(StorageProblem.unrecognized));
      expect(File(path).readAsBytesSync(), before);
    });
  }
  test('commit confirmed but active reread fails: same message repairs local state without double write', () async {
    final db = await open();
    final repo = SqliteWorkoutRepository(db);
    final failOnce = TransientReadFailure(repo);
    final controller = WorkoutController(failOnce);
    await controller.submit(start('a'));
    var notifications = 0;
    controller.addListener(() => notifications++);
    failOnce.breakOnce = true;
    await expectLater(controller.submit(save('A', 1, 5)), throwsStateError);
    expect(controller.value!.revision, 1);
    expect((await repo.active())!.revision, 2);
    expect(notifications, 0);
    final receipt = await controller.submit(save('A', 1, 5));
    expect(receipt.replayed, true);
    expect(notifications, 1);
    await controller.submit(save('A', 1, 5));
    expect(notifications, 1);
    expect(controller.value!.revision, 2);
    expect(controller.value!.sets.single.reps, 5);
    expect((await db.connection.query('write_receipts')).length, 2);
    controller.dispose();
    await db.close();
  });
}

class TransientReadFailure implements WorkoutRepository {
  TransientReadFailure(this.delegate);
  final WorkoutRepository delegate;
  bool breakOnce = false;
  @override
  Future<Workout?> active() async {
    if (breakOnce) {
      breakOnce = false;
      throw StateError('synthetic read failure');
    }
    return delegate.active();
  }

  @override
  Future<Workout?> find(String id) => delegate.find(id);
  @override
  Future<Receipt> apply(WorkoutCommand command) => delegate.apply(command);
}
