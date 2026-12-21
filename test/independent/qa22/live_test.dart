import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:purerep/data/sqlite_workout_repository.dart';
import 'package:purerep/data/workout_database.dart';
import 'package:purerep/training/workout.dart';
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
  test('active reader rejects multiple session headers', () async {
    var d = await open();
    final r = SqliteWorkoutRepository(d);
    await r.apply(start('a'));
    await r.apply(save('A', 1, 5));
    final edit = d.connection;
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
    await expectLater(r.active(), throwsA(StorageProblem.inconsistent));
    expect((await r.find('a'))!.sets.single.reps, 5);
    expect((await r.find('b'))!.sets.single.reps, 99);
    await d.close();
  });
}
