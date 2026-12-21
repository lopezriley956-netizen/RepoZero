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
  test(
    'same index name but incorrect unique constraint must block opening',
    () async {
      final d = await open();
      final r = SqliteWorkoutRepository(d);
      await r.apply(start('a'));
      await r.apply(save('A', 1, 5));
      await d.close();
      final edit = await raw();
      await edit.execute('DROP INDEX one_active_workout');
      await edit.execute('CREATE INDEX one_active_workout ON workouts(id)');
      await edit.execute(
        "INSERT INTO workouts SELECT 'b',started_us,offset_min,NULL,NULL,NULL,day,1 FROM workouts WHERE id='a'",
      );
      await edit.execute(
        "INSERT INTO workout_exercises SELECT 'b',id,movement_id,name,position FROM workout_exercises WHERE workout_id='a'",
      );
      await edit.execute(
        "INSERT INTO workout_sets SELECT 'b','other',exercise_id,position,weight_milli,unit,99,completed FROM workout_sets WHERE workout_id='a'",
      );
      await edit.close();
      final before = await File(path).readAsBytes();
      await expectLater(open(), throwsA(StorageProblem.unrecognized));
      expect(File(path).readAsBytesSync(), before);
    },
  );
  test('receipt write failure no partial set, stale retries, concurrent controller, readonly', () async {
    var d = await open();
    var r = SqliteWorkoutRepository(d);
    final controller = WorkoutController(r);
    final pending = controller.submit(start('a'));
    await expectLater(
      controller.submit(start('b')),
      throwsA(WriteConflict.busy),
    );
    await pending;
    await d.connection.execute(
      "CREATE TEMP TRIGGER qa_abort BEFORE INSERT ON write_receipts WHEN NEW.operation_id='A' BEGIN SELECT RAISE(ABORT,'simulated'); END",
    );
    await expectLater(
      controller.submit(save('A', 1, 5)),
      throwsA(isA<DatabaseException>()),
    );
    expect(controller.value!.revision, 1);
    expect(await d.connection.query('workout_exercises'), isEmpty);
    controller.dispose();
    await d.close();
    d = await open();
    r = SqliteWorkoutRepository(d);
    expect((await r.apply(save('A', 1, 5))).replayed, false);
    await d.close();
    d = await open();
    r = SqliteWorkoutRepository(d);
    await r.apply(save('B', 2, 7));
    expect(await r.apply(save('A', 1, 5)), (revision: 2, replayed: true));
    await expectLater(
      r.apply(save('A', 1, 6)),
      throwsA(WriteConflict.operationReused),
    );
    await expectLater(
      r.apply(start('b', key: 'A')),
      throwsA(WriteConflict.operationReused),
    );
    final finish = FinishWorkout(
      operationId: 'end',
      workoutId: 'a',
      expectedRevision: 3,
      finishedUtc: DateTime.utc(2024, 2, 29, 18, 16),
    );
    await r.apply(finish);
    await r.apply(start('b'));
    expect((await r.apply(finish)).replayed, true);
    expect((await r.active())!.id, 'b');
    await d.close();
    final before = File(path).readAsBytesSync();
    d = await open(ro: true);
    r = SqliteWorkoutRepository(d);
    final old = (await r.find('a'))!;
    expect(old.day, '2024-02-29');
    expect(old.startedUtc, start('a').startedUtc);
    expect(old.sets.single.reps, 7);
    expect(old.sets.single.weight!.thousandths, 12345);
    expect(old.sets.single.weight!.unit, WeightUnit.lb);
    await expectLater(
      r.apply(save('A', 1, 5)),
      throwsA(WriteConflict.readOnly),
    );
    await expectLater(
      d.connection.execute('DELETE FROM workouts'),
      throwsA(isA<DatabaseException>()),
    );
    expect((await d.connection.query('write_receipts')).length, 5);
    await d.close();
    expect(File(path).readAsBytesSync(), before);
  });
}
