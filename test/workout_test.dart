import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:purerep/data/sqlite_workout_repository.dart';
import 'package:purerep/data/workout_database.dart';
import 'package:purerep/training/workout.dart';
import 'package:purerep/training/workout_controller.dart';
import 'package:purerep/training/workout_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/sample_workout.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;
  late Directory dir;
  late String path;
  late WorkoutDatabase db;
  late SqliteWorkoutRepository repo;
  Future<void> open({bool readOnly = false}) async {
    db = await WorkoutDatabase.open(factory, path, readOnly: readOnly);
    repo = SqliteWorkoutRepository(db);
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('purerep-workout-');
    path = '${dir.path}/test.db';
    await open();
  });

  tearDown(() async {
    if (db.connection.isOpen) await db.close();
    await dir.delete(recursive: true);
  });

  test('original unit and thousandths survive conversion and rounding', () {
    final exact = Weight.parse('62.501', WeightUnit.kg);
    expect(exact.thousandths, 62501);
    expect(exact.display(WeightUnit.lb), '137.791');
    expect(exact.display(WeightUnit.kg), '62.501');
    expect(Weight.parse('100', WeightUnit.lb).display(WeightUnit.kg), '45.359');
    expect(Weight.parse('0.010', WeightUnit.kg).display(WeightUnit.kg), '0.01');
    for (final invalid in ['1.0001', '-2', '1e2', '', '1.', 'NaN']) {
      expect(() => Weight.parse(invalid, WeightUnit.kg), throwsFormatException);
    }
  });

  test(
    'close and reopen restores order, completed and prefilled sets',
    () async {
      await writeSample(repo);
      await db.close();
      await open();
      final controller = WorkoutController(repo);
      addTearDown(controller.dispose);
      await controller.restore();
      final current = controller.value!;
      expect(current.day, '2026-12-17');
      expect(current.startedUtc, sampleStart.startedUtc);
      expect(current.offsetMinutes, 480);
      expect(current.revision, 4);
      expect(current.planName, 'Sample A');
      expect(current.sets.map((s) => s.id), ['set-1', 'set-2', 'set-3']);
      expect(current.sets.map((s) => s.reps), [8, 6, 6]);
      expect(current.sets.map((s) => s.weight?.thousandths), [
        60000,
        62500,
        62500,
      ]);
      expect(current.sets.map((s) => s.completed), [true, true, false]);
      expect(current.completedCount, 2);
      expect(current.sets.first.exercise, bench);
      expect(() => current.sets.clear(), throwsUnsupportedError);
    },
  );

  test(
    'failure before receipt rolls back group, exercise and revision',
    () async {
      final controller = WorkoutController(repo);
      addTearDown(controller.dispose);
      await controller.submit(sampleStart);
      await db.connection.execute('''
      CREATE TEMP TRIGGER fail_receipt BEFORE INSERT ON write_receipts
      BEGIN SELECT RAISE(ABORT, 'injected failure'); END
    ''');
      await expectLater(
        controller.submit(sampleSet(1)),
        throwsA(isA<DatabaseException>()),
      );
      expect(controller.value!.revision, 1);
      expect((await repo.active())!.sets, isEmpty);
      expect(await db.connection.query('workout_exercises'), isEmpty);
      await db.connection.execute('DROP TRIGGER fail_receipt');
      expect((await controller.submit(sampleSet(1))).replayed, isFalse);
      expect(controller.value!.completedCount, 1);
    },
  );

  test(
    'lost acknowledgement and old replay never overwrite a newer edit',
    () async {
      await repo.apply(sampleStart);
      await repo.apply(sampleSet(1));
      await db.close();
      await open();
      expect(await repo.apply(sampleSet(1)), (revision: 2, replayed: true));
      await repo.apply(sampleSet(1, op: 'edit', expected: 2, reps: 9));
      expect(await repo.apply(sampleSet(1)), (revision: 2, replayed: true));
      expect((await repo.active())!.sets.single.reps, 9);
      expect((await repo.active())!.revision, 3);
      await expectLater(
        repo.apply(sampleSet(1, reps: 10)),
        throwsA(WriteConflict.operationReused),
      );
      await expectLater(
        repo.apply(sampleSet(2)),
        throwsA(WriteConflict.staleRevision),
      );
      await expectLater(
        repo.apply(
          StartWorkout(
            operationId: 'op-1',
            workoutId: 'other',
            startedUtc: sampleStart.startedUtc,
            offsetMinutes: 0,
          ),
        ),
        throwsA(WriteConflict.operationReused),
      );
    },
  );

  test(
    'concurrent finish yields one history row, preserving local start day',
    () async {
      await writeSample(repo);
      final results = await Future.wait([
        repo.apply(sampleFinish),
        repo.apply(sampleFinish),
      ]);
      expect(results.where((r) => r.replayed), hasLength(1));
      expect(await repo.active(), isNull);
      await db.close();
      await open();
      final history = (await repo.find('w1'))!;
      expect(history.finishedUtc, sampleFinish.finishedUtc);
      expect(history.day, '2026-12-17');
      expect(history.completedCount, 2);
      expect(await db.connection.query('workouts'), hasLength(1));
      expect((await repo.apply(sampleFinish)).replayed, isTrue);
      await expectLater(
        repo.apply(sampleSet(1, op: 'late')),
        throwsA(WriteConflict.finished),
      );
      await repo.apply(
        StartWorkout(
          operationId: 'second',
          workoutId: 'w2',
          startedUtc: DateTime.utc(2026, 1, 1),
          offsetMinutes: -300,
        ),
      );
      expect((await repo.active())!.day, '2025-12-31');
      expect((await repo.apply(sampleStart)).replayed, isTrue);
      expect((await repo.active())!.id, 'w2');
    },
  );

  test(
    'cannot start twice, finish without completed sets or move a set',
    () async {
      await repo.apply(sampleStart);
      await expectLater(
        repo.apply(
          StartWorkout(
            operationId: 'other',
            workoutId: 'w2',
            startedUtc: sampleStart.startedUtc,
            offsetMinutes: 0,
          ),
        ),
        throwsA(WriteConflict.alreadyActive),
      );
      await expectLater(
        repo.apply(
          FinishWorkout(
            operationId: 'early',
            workoutId: 'w1',
            expectedRevision: 1,
            finishedUtc: sampleFinish.finishedUtc,
          ),
        ),
        throwsA(WriteConflict.emptyWorkout),
      );
      await repo.apply(sampleSet(1));
      await expectLater(
        repo.apply(
          sampleSet(
            2,
            id: 'set-1',
            exercise: (id: 'ex2', movementId: 'squat', name: 'Squat'),
          ),
        ),
        throwsA(WriteConflict.changedExercise),
      );
      expect(await db.connection.query('workout_exercises'), hasLength(1));
      expect((await repo.active())!.revision, 2);
    },
  );

  test(
    'competing edits are serialized, and read-only open rejects writes',
    () async {
      await repo.apply(sampleStart);
      final outcomes = await Future.wait([
        for (final cmd in [sampleSet(1), sampleSet(1, op: 'racing', reps: 10)])
          repo
              .apply(cmd)
              .then<Object>((r) => r, onError: (Object error) => error),
      ]);
      expect(outcomes.whereType<Receipt>(), hasLength(1));
      expect(
        outcomes.whereType<WriteConflict>().single,
        WriteConflict.staleRevision,
      );
      await db.close();
      await open(readOnly: true);
      expect((await repo.active())!.sets, hasLength(1));
      await expectLater(
        repo.apply(sampleSet(2)),
        throwsA(WriteConflict.readOnly),
      );
    },
  );
}
