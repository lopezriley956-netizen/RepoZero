import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:purerep/data/sqlite_workout_repository.dart';
import 'package:purerep/data/workout_database.dart';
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
  Future<void> createOld({bool conflicting = false}) async {
    final old = await raw();
    await old.execute('PRAGMA application_id=0x50524550');
    await old.execute('PRAGMA user_version=1');
    await old.execute(
      '''CREATE TABLE workouts(
      id TEXT NOT NULL PRIMARY KEY,started_us INTEGER NOT NULL,offset_min INTEGER NOT NULL CHECK(offset_min BETWEEN -840 AND 840),
      finished_us INTEGER CHECK(finished_us >= started_us),plan_id TEXT,plan_name TEXT,CHECK((plan_id IS NULL) = (plan_name IS NULL)))''',
    );
    await old.execute(
      '''CREATE TABLE workout_exercises(workout_id TEXT NOT NULL REFERENCES workouts(id),
      id TEXT NOT NULL,movement_id TEXT NOT NULL,name TEXT NOT NULL,position INTEGER NOT NULL CHECK(position >= 0),PRIMARY KEY(workout_id,id),UNIQUE(workout_id,position))''',
    );
    await old.execute(
      '''CREATE TABLE workout_sets(workout_id TEXT NOT NULL,id TEXT NOT NULL,exercise_id TEXT NOT NULL,position INTEGER NOT NULL CHECK(position >= 0),
      weight_milli INTEGER CHECK(weight_milli >= 0 AND (weight_milli IS NULL OR typeof(weight_milli) = 'integer')), unit TEXT CHECK(unit IN ('kg','lb')),reps INTEGER CHECK(reps > 0),completed INTEGER NOT NULL CHECK(completed IN (0,1)),
      CHECK((weight_milli IS NULL) = (unit IS NULL)),CHECK(completed = 0 OR reps IS NOT NULL),PRIMARY KEY(workout_id,id),UNIQUE(workout_id,exercise_id,position),FOREIGN KEY(workout_id,exercise_id) REFERENCES workout_exercises(workout_id,id))''',
    );
    final midnight = DateTime.utc(2025, 1, 1, 0, 10).microsecondsSinceEpoch;
    for (var g = 0; g < 4; g++) {
      final w = 'w$g';
      await old.rawInsert('INSERT INTO workouts VALUES (?,?,?,?,?,?)', [
        w,
        midnight,
        g == 0 ? -60 : 840,
        g == 3 || (g == 2 && conflicting) ? null : midnight + 1000,
        'P',
        '分化 $g',
      ]);
      for (var j = 2; j >= 0; j--) {
        await old.rawInsert('INSERT INTO workout_exercises VALUES(?,?,?,?,?)', [
          w,
          'x$j',
          'same',
          '不同动作 $j',
          j,
        ]);
        for (var i = 4; i >= 0; i--) {
          await old.rawInsert(
            'INSERT INTO workout_sets VALUES(?,?,?,?,?,?,?,?)',
            [
              w,
              'set-$j-$i',
              'x$j',
              i,
              100001 + i,
              i.isEven ? 'kg' : 'lb',
              i + 1,
              i == 4 ? 0 : 1,
            ],
          );
        }
      }
    }
    await old.close();
  }

  test('v1: readonly, injected duplicate, byte rollback, repaired, retry twice preserving 4 workouts 12 exercises 60 sets', () async {
    await createOld(conflicting: true);
    final bytes = File(path).readAsBytesSync();
    await expectLater(open(ro: true), throwsA(StorageProblem.upgradeRequired));
    expect(File(path).readAsBytesSync(), bytes);
    await expectLater(open(), throwsA(isA<DatabaseException>()));
    expect(File(path).readAsBytesSync(), bytes);
    final orig = await raw(ro: true);
    expect(await orig.getVersion(), 1);
    expect((await orig.query('workout_sets')).length, 60);
    expect(await orig.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    expect((await orig.rawQuery('PRAGMA table_info(workouts)')).length, 6);
    await orig.close();
    final fix = await raw();
    await fix.execute(
      "UPDATE workouts SET finished_us=started_us WHERE id='w2'",
    );
    final workouts = await fix.query('workouts', orderBy: 'id');
    final sets = await fix.query(
      'workout_sets',
      orderBy: 'workout_id,exercise_id,position',
    );
    final exercises = await fix.query(
      'workout_exercises',
      orderBy: 'workout_id,position',
    );
    await fix.close();
    for (final ro in [false, false, true]) {
      final upgraded = await open(ro: ro);
      final conn = upgraded.connection;
      expect(await conn.getVersion(), 2);
      expect(await conn.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect(
        await conn.query(
          'workouts',
          columns: workouts.first.keys.toList(),
          orderBy: 'id',
        ),
        workouts,
      );
      expect(
        await conn.query(
          'workout_sets',
          orderBy: 'workout_id,exercise_id,position',
        ),
        sets,
      );
      expect(
        await conn.query('workout_exercises', orderBy: 'workout_id,position'),
        exercises,
      );
      final repo = SqliteWorkoutRepository(upgraded);
      expect((await repo.find('w0'))!.day, '2024-12-31');
      final session = (await repo.active())!;
      expect(session.day, '2025-01-01');
      expect(session.id, 'w3');
      expect(session.sets.length, 15);
      expect(session.completedCount, 12);
      expect(session.sets.map((s) => s.id), [
        for (int j = 0; j < 3; j++)
          for (int i = 0; i < 5; i++) 'set-$j-$i',
      ]);
      await upgraded.close();
    }
  });
  test(
    'bad v0 and too new preserve bytes on normal and read-only access',
    () async {
      for (final v in [0, 98]) {
        path = '${path}_$v';
        final other = await raw();
        if (v == 98) await other.execute('PRAGMA application_id=0x50524550');
        await other.execute('PRAGMA user_version=$v');
        await other.execute(
          'CREATE TABLE other_history(id INTEGER PRIMARY KEY)',
        );
        await other.execute('INSERT INTO other_history VALUES(900)');
        await other.close();
        final bytes = File(path).readAsBytesSync();
        for (final ro in [false, true]) {
          await expectLater(
            open(ro: ro),
            throwsA(
              v == 98
                  ? StorageProblem.newerVersion
                  : StorageProblem.unrecognized,
            ),
          );
          expect(File(path).readAsBytesSync(), bytes);
        }
      }
    },
  );
}
