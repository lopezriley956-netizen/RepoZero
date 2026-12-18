import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:purerep/data/sqlite_workout_repository.dart';
import 'package:purerep/data/workout_database.dart';
import 'package:purerep/training/workout.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/sample_workout.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;
  late Directory dir;
  late String path;

  Future<Database> raw({bool readOnly = false}) => factory.openDatabase(
    path,
    options: OpenDatabaseOptions(singleInstance: false, readOnly: readOnly),
  );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('purerep-upgrade-');
    path = '${dir.path}/legacy.db';
  });
  tearDown(() => dir.delete(recursive: true));

  Future<void> legacy({bool conflict = false}) async {
    final old = await raw();
    try {
      // Independent v1 fixture, never generated via the current migrator.
      await old.execute('PRAGMA application_id = 0x50524550');
      await old.execute('PRAGMA user_version = 1');
      await old.execute('''
        CREATE TABLE workouts (
          id TEXT NOT NULL PRIMARY KEY, started_us INTEGER NOT NULL,
          offset_min INTEGER NOT NULL CHECK (offset_min BETWEEN -840 AND 840),
          finished_us INTEGER CHECK (finished_us >= started_us),
          plan_id TEXT, plan_name TEXT,
          CHECK ((plan_id IS NULL) = (plan_name IS NULL))
        )
      ''');
      await old.execute('''
        CREATE TABLE workout_exercises (
          workout_id TEXT NOT NULL REFERENCES workouts(id), id TEXT NOT NULL,
          movement_id TEXT NOT NULL, name TEXT NOT NULL,
          position INTEGER NOT NULL CHECK (position >= 0),
          PRIMARY KEY(workout_id,id), UNIQUE(workout_id,position)
        )
      ''');
      await old.execute('''
        CREATE TABLE workout_sets (
          workout_id TEXT NOT NULL, id TEXT NOT NULL, exercise_id TEXT NOT NULL,
          position INTEGER NOT NULL CHECK (position >= 0),
          weight_milli INTEGER CHECK (weight_milli >= 0 AND
            (weight_milli IS NULL OR typeof(weight_milli) = 'integer')),
          unit TEXT CHECK (unit IN ('kg','lb')), reps INTEGER CHECK (reps > 0),
          completed INTEGER NOT NULL CHECK (completed IN (0,1)),
          CHECK ((weight_milli IS NULL) = (unit IS NULL)),
          CHECK (completed = 0 OR reps IS NOT NULL), PRIMARY KEY (workout_id,id),
          UNIQUE (workout_id, exercise_id, position),
          FOREIGN KEY (workout_id, exercise_id) REFERENCES workout_exercises(workout_id, id)
        )
      ''');
      final start = DateTime.utc(2026, 12, 17, 23, 40).microsecondsSinceEpoch;
      for (final id in ['history', 'w1']) {
        final past = id == 'history';
        await old.rawInsert('INSERT INTO workouts VALUES (?,?,?,?,?,?)', [
          id,
          start,
          past ? -300 : 480,
          past ? start + 3600000000 : null,
          'plan',
          past ? 'Before edit' : 'After edit',
        ]);
        await old.rawInsert(
          'INSERT INTO workout_exercises VALUES (?,?,?,?,0)',
          [id, 'ex1', 'bench', past ? 'Original press' : 'Bench press'],
        );
        await old.rawInsert(
          'INSERT INTO workout_sets VALUES (?,?,?,0,?,?,8,1)',
          [id, 'set-1', 'ex1', past ? 132277 : 60000, past ? 'lb' : 'kg'],
        );
      }
      if (conflict) {
        await old.rawInsert(
          "INSERT INTO workouts VALUES ('w2',?,480,NULL,NULL,NULL)",
          [start],
        );
      }
    } finally {
      await old.close();
    }
  }

  test(
    'upgrade preserves links, local days, original units and snapshots',
    () async {
      await legacy();
      for (var pass = 0; pass < 2; pass++) {
        final db = await WorkoutDatabase.open(factory, path);
        try {
          final repo = SqliteWorkoutRepository(db);
          expect(await db.connection.getVersion(), 2);
          expect(
            await db.connection.rawQuery('PRAGMA foreign_key_check'),
            isEmpty,
          );
          expect(await db.connection.query('workouts'), hasLength(2));
          final history = (await repo.find('history'))!;
          expect(history.day, '2026-12-17');
          expect(history.planName, 'Before edit');
          expect(history.sets.single.weight!.unit, WeightUnit.lb);
          expect(history.sets.single.weight!.thousandths, 132277);
          expect(history.sets.single.exercise.name, 'Original press');
          expect(history.finishedUtc, DateTime.utc(2026, 12, 18, 0, 40));
          final active = (await repo.active())!;
          expect(active.day, '2026-12-18');
          expect(active.planName, 'After edit');
          expect(active.sets.first.weight!.thousandths, 60000);
          expect(active.sets.first.exercise, bench);
          if (pass == 0) {
            await repo.apply(sampleSet(2, expected: 1));
          } else {
            expect(active.sets, hasLength(2));
            expect(
              (await repo.apply(sampleSet(2, expected: 1))).replayed,
              isTrue,
            );
          }
        } finally {
          await db.close();
        }
      }
    },
  );

  test(
    'failed unique index rolls back DDL and data, then upgrade can retry',
    () async {
      await legacy(conflict: true);
      final before = await File(path).readAsBytes();
      await expectLater(
        WorkoutDatabase.open(factory, path),
        throwsA(isA<DatabaseException>()),
      );
      expect(await File(path).readAsBytes(), before);
      final check = await raw(readOnly: true);
      try {
        expect(await check.getVersion(), 1);
        final names = (await check.rawQuery('PRAGMA table_info(workouts)'))
            .map((r) => r['name']);
        expect(names, isNot(contains('day')));
        expect(names, isNot(contains('revision')));
        expect(
          await check.rawQuery(
            "SELECT name FROM sqlite_master WHERE name='write_receipts'",
          ),
          isEmpty,
        );
        expect(await check.query('workouts'), hasLength(3));
        expect(await check.query('workout_sets'), hasLength(2));
        expect(await check.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      } finally {
        await check.close();
      }
      // Resolve only the deliberately constructed conflict, keeping every row.
      final fixed = await raw();
      await fixed.execute(
        "UPDATE workouts SET finished_us = started_us WHERE id='w2'",
      );
      await fixed.close();
      final migrated = await WorkoutDatabase.open(factory, path);
      expect(await migrated.connection.getVersion(), 2);
      expect(await migrated.connection.query('workouts'), hasLength(3));
      expect((await SqliteWorkoutRepository(migrated).active())!.id, 'w1');
      await migrated.close();
    },
  );

  test('read-only mode never creates or upgrades a file', () async {
    await expectLater(
      WorkoutDatabase.open(factory, path, readOnly: true),
      throwsA(StorageProblem.missing),
    );
    expect(await File(path).exists(), isFalse);
    await legacy();
    final before = await File(path).readAsBytes();
    await expectLater(
      WorkoutDatabase.open(factory, path, readOnly: true),
      throwsA(StorageProblem.upgradeRequired),
    );
    expect(await File(path).readAsBytes(), before);
  });

  for (final change in [
    'ordinary index',
    'wrong unique key',
    'lost constraints',
  ]) {
    test('reject altered v2 schema with the same names: $change', () async {
      final db = await WorkoutDatabase.open(factory, path);
      final sql = db.connection;
      await SqliteWorkoutRepository(db).apply(sampleStart);
      if (change == 'lost constraints') {
        await sql.execute('DROP TABLE workout_sets');
        await sql.execute('''
          CREATE TABLE workout_sets (
            workout_id TEXT, id TEXT, exercise_id TEXT, position INTEGER,
            weight_milli INTEGER, unit TEXT, reps INTEGER, completed INTEGER)
        ''');
      } else {
        await sql.execute('DROP INDEX one_active_workout');
        await sql.execute(
          change == 'ordinary index'
              ? 'CREATE INDEX one_active_workout ON workouts(id)'
              : 'CREATE UNIQUE INDEX one_active_workout ON workouts(id) WHERE finished_us IS NULL',
        );
        await sql.execute('''
          INSERT INTO workouts SELECT 'w2', started_us, offset_min, NULL,
            NULL, NULL, day, 1 FROM workouts WHERE id='w1'
        ''');
        await expectLater(
          SqliteWorkoutRepository(db).active(),
          throwsA(StorageProblem.inconsistent),
        );
      }
      await db.close();
      final before = await File(path).readAsBytes();
      for (final readOnly in [false, true]) {
        await expectLater(
          WorkoutDatabase.open(factory, path, readOnly: readOnly),
          throwsA(StorageProblem.unrecognized),
        );
        expect(await File(path).readAsBytes(), before);
      }
    });
  }

  for (final version in [0, 1, 2, 99]) {
    test('unknown schema v$version is preserved byte-for-byte', () async {
      final foreign = await raw();
      await foreign.execute('CREATE TABLE unrelated(id TEXT PRIMARY KEY)');
      await foreign.execute("INSERT INTO unrelated VALUES ('keep')");
      await foreign.execute('PRAGMA user_version = $version');
      if (version > 0) {
        await foreign.execute('PRAGMA application_id = 0x50524550');
      }
      await foreign.close();
      final before = await File(path).readAsBytes();
      await expectLater(
        WorkoutDatabase.open(factory, path),
        throwsA(
          version == 99
              ? StorageProblem.newerVersion
              : StorageProblem.unrecognized,
        ),
      );
      expect(await File(path).readAsBytes(), before);
    });
  }

  test(
    'corrupt input is never silently replaced by an empty database',
    () async {
      final file = await File(path).writeAsString('synthetic non-sqlite file');
      final before = await file.readAsBytes();
      await expectLater(
        WorkoutDatabase.open(factory, path),
        throwsA(isA<DatabaseException>()),
      );
      expect(await file.readAsBytes(), before);
    },
  );
}
