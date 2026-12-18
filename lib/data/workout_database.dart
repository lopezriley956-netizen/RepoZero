import 'package:sqflite/sqflite.dart';

import '../training/workout.dart';

enum StorageProblem implements Exception {
  unrecognized,
  newerVersion,
  upgradeRequired,
  inconsistent,
  missing,
}

const _applicationId = 0x50524550; // PREP
const _version = 2;

const _workouts = '''
CREATE TABLE workouts (
  id TEXT NOT NULL PRIMARY KEY,
  started_us INTEGER NOT NULL,
  offset_min INTEGER NOT NULL CHECK (offset_min BETWEEN -840 AND 840),
  finished_us INTEGER CHECK (finished_us >= started_us),
  plan_id TEXT,
  plan_name TEXT,
  CHECK ((plan_id IS NULL) = (plan_name IS NULL))
)''';

const _exercises = '''
CREATE TABLE workout_exercises (
  workout_id TEXT NOT NULL REFERENCES workouts(id),
  id TEXT NOT NULL,
  movement_id TEXT NOT NULL,
  name TEXT NOT NULL,
  position INTEGER NOT NULL CHECK (position >= 0),
  PRIMARY KEY (workout_id, id),
  UNIQUE (workout_id, position)
)''';

const _sets = '''
CREATE TABLE workout_sets (
  workout_id TEXT NOT NULL,
  id TEXT NOT NULL,
  exercise_id TEXT NOT NULL,
  position INTEGER NOT NULL CHECK (position >= 0),
  weight_milli INTEGER CHECK (weight_milli >= 0 AND
    (weight_milli IS NULL OR typeof(weight_milli) = 'integer')),
  unit TEXT CHECK (unit IN ('kg','lb')),
  reps INTEGER CHECK (reps > 0),
  completed INTEGER NOT NULL CHECK (completed IN (0,1)),
  CHECK ((weight_milli IS NULL) = (unit IS NULL)),
  CHECK (completed = 0 OR reps IS NOT NULL),
  PRIMARY KEY (workout_id, id),
  UNIQUE (workout_id, exercise_id, position),
  FOREIGN KEY (workout_id, exercise_id) REFERENCES workout_exercises(workout_id, id)
)''';

const _receipts = '''
CREATE TABLE write_receipts (
  operation_id TEXT NOT NULL PRIMARY KEY,
  workout_id TEXT NOT NULL REFERENCES workouts(id),
  payload TEXT NOT NULL,
  revision INTEGER NOT NULL CHECK (revision > 0),
  UNIQUE (workout_id, revision)
)''';

const _oneActive = '''
CREATE UNIQUE INDEX one_active_workout ON workouts ((finished_us IS NULL))
WHERE finished_us IS NULL''';

const _dayColumn = "day TEXT NOT NULL DEFAULT ''";
const _revisionColumn =
    'revision INTEGER NOT NULL DEFAULT 1 CHECK (revision > 0)';

// Match the DDL our versions actually emit. Names alone cannot distinguish
// a partial uniqueness constraint from an ordinary index on another column.
// Preserve quoted literals and token boundaries while tolerating layout.
String _signature(String sql) =>
    RegExp(r"'[^']*'|\w+|[^\s]")
        .allMatches(sql)
        .map((match) => match[0]!)
        .map((token) => token.startsWith("'") ? token : token.toLowerCase())
        .join(' ');

final class WorkoutDatabase {
  WorkoutDatabase._(this.connection, this.readOnly);

  final Database connection;
  final bool readOnly;

  Future<void> close() => connection.close();

  static Future<WorkoutDatabase> open(
    DatabaseFactory factory,
    String path, {
    bool readOnly = false,
  }) async {
    Future<Database> connect(bool readonly) => factory.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: readonly, singleInstance: false),
    );

    // Android's normal writable open may remove a corrupt database. Inspect
    // an existing file through the plugin's non-destructive read-only path.
    if (await factory.databaseExists(path)) {
      final probe = await connect(true);
      var keep = false;
      try {
        final version = await _inspect(probe);
        if (readOnly) {
          if (version != _version) throw StorageProblem.upgradeRequired;
          keep = true;
          return WorkoutDatabase._(probe, true);
        }
      } finally {
        if (!keep) await probe.close();
      }
    } else if (readOnly) {
      throw StorageProblem.missing;
    }

    final db = await connect(false);
    try {
      await db.execute('PRAGMA foreign_keys = ON');
      if (await _number(db, 'foreign_keys') != 1) {
        throw StorageProblem.inconsistent;
      }
      // DDL, data conversion, checks and the version marker commit together.
      await db.transaction((txn) async {
        final version = await _inspect(txn);
        if (version == _version) return;
        if (version == 0) {
          await txn.execute('PRAGMA application_id = $_applicationId');
          for (final sql in [_workouts, _exercises, _sets]) {
            await txn.execute(sql);
          }
        }
        await _upgradeToV2(txn);
        await txn.execute('PRAGMA user_version = $_version');
        await _inspect(txn);
      });
      return WorkoutDatabase._(db, false);
    } catch (_) {
      await db.close();
      rethrow;
    }
  }
}

Future<int> _number(DatabaseExecutor db, String key) async =>
    (await db.rawQuery('PRAGMA $key')).single.values.single as int;

Future<int> _inspect(DatabaseExecutor db) async {
  final version = await _number(db, 'user_version');
  if (version > _version) throw StorageProblem.newerVersion;
  final applicationId = await _number(db, 'application_id');
  final objects = await db.rawQuery(
    "SELECT type, name, sql FROM sqlite_master WHERE name NOT GLOB 'sqlite_*' "
    "AND NOT (type = 'table' AND name = 'android_metadata')",
  );
  if (version == 0 && objects.isEmpty && applicationId == 0) return 0;
  if (applicationId != _applicationId || version < 1) {
    throw StorageProblem.unrecognized;
  }
  final expected = {
    'workouts': version == 1
        ? _workouts
        : _workouts.replaceFirst(
            'plan_name TEXT,',
            'plan_name TEXT, $_dayColumn, $_revisionColumn,',
          ),
    'workout_exercises': _exercises,
    'workout_sets': _sets,
    if (version == 2) 'write_receipts': _receipts,
    if (version == 2) 'one_active_workout': _oneActive,
  };
  if (objects.length != expected.length) throw StorageProblem.unrecognized;
  for (final object in objects) {
    final name = object['name'];
    final ddl = expected.remove(name);
    final sql = object['sql'];
    if (ddl == null ||
        sql is! String ||
        object['type'] != (name == 'one_active_workout' ? 'index' : 'table') ||
        _signature(sql) != _signature(ddl)) {
      throw StorageProblem.unrecognized;
    }
  }
  final integrity = await db.rawQuery('PRAGMA quick_check(1)');
  if (integrity.single.values.single != 'ok' ||
      (await db.rawQuery('PRAGMA foreign_key_check')).isNotEmpty) {
    throw StorageProblem.inconsistent;
  }
  return version;
}

Future<void> _upgradeToV2(Transaction txn) async {
  await txn.execute('ALTER TABLE workouts ADD COLUMN $_dayColumn');
  await txn.execute('ALTER TABLE workouts ADD COLUMN $_revisionColumn');
  final originals = await txn.query(
    'workouts',
    columns: ['id', 'started_us', 'offset_min'],
  );
  for (final row in originals) {
    final start = DateTime.fromMicrosecondsSinceEpoch(
      row['started_us'] as int,
      isUtc: true,
    );
    await txn.update(
      'workouts',
      {'day': trainingDay(start, row['offset_min'] as int)},
      where: 'id = ?',
      whereArgs: [row['id']],
    );
  }
  await txn.execute(_receipts);
  // Reject conflicting legacy sessions instead of choosing one to discard.
  await txn.execute(_oneActive);
}
