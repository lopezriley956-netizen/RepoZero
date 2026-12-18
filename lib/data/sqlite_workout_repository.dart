import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../training/workout.dart';
import '../training/workout_repository.dart';
import 'workout_database.dart';

final class SqliteWorkoutRepository implements WorkoutRepository {
  SqliteWorkoutRepository(this._database);

  final WorkoutDatabase _database;

  @override
  Future<Workout?> active() => _read('w.finished_us IS NULL', const []);

  @override
  Future<Workout?> find(String id) => _read('w.id = ?', [id]);

  Future<Workout?> _read(String where, List<Object?> args) async {
    // A single SELECT keeps the header and all sets on the same snapshot.
    final rows = await _database.connection.rawQuery('''
      SELECT w.*, e.id AS exercise_id, e.name, e.movement_id,
             s.id AS set_id, s.weight_milli, s.unit, s.reps, s.completed
      FROM workouts w
      LEFT JOIN workout_exercises e ON e.workout_id = w.id
      LEFT JOIN workout_sets s ON s.workout_id = w.id AND s.exercise_id = e.id
      WHERE $where
      ORDER BY e.position, s.position
    ''', args);
    if (rows.isEmpty) return null;
    final row = rows.first;
    if (rows.any((other) => other['id'] != row['id'])) {
      throw StorageProblem.inconsistent;
    }
    final end = row['finished_us'] as int?;
    return Workout(
      id: row['id'] as String,
      startedUtc: DateTime.fromMicrosecondsSinceEpoch(
        row['started_us'] as int,
        isUtc: true,
      ),
      offsetMinutes: row['offset_min'] as int,
      day: row['day'] as String,
      revision: row['revision'] as int,
      planId: row['plan_id'] as String?,
      planName: row['plan_name'] as String?,
      finishedUtc: end == null
          ? null
          : DateTime.fromMicrosecondsSinceEpoch(end, isUtc: true),
      sets: [
        for (final r in rows)
          if (r['set_id'] != null)
            WorkoutSet(
              id: r['set_id'] as String,
              exercise: (
                id: r['exercise_id'] as String,
                movementId: r['movement_id'] as String,
                name: r['name'] as String,
              ),
              weight: r['weight_milli'] == null
                  ? null
                  : Weight(
                      r['weight_milli'] as int,
                      WeightUnit.values.byName(r['unit'] as String),
                    ),
              reps: r['reps'] as int?,
              completed: r['completed'] == 1,
            ),
      ],
    );
  }

  @override
  Future<Receipt> apply(WorkoutCommand command) async {
    if (_database.readOnly) throw WriteConflict.readOnly;
    _validate(command);
    final payload = _payload(command);
    return _database.connection.transaction((txn) async {
      final existing = await txn.query(
        'write_receipts',
        where: 'operation_id = ?',
        whereArgs: [command.operationId],
      );
      // A late retry must find the receipt before checking the current version.
      if (existing.isNotEmpty) {
        final row = existing.single;
        if (row['workout_id'] != command.workoutId ||
            row['payload'] != payload) {
          throw WriteConflict.operationReused;
        }
        return (revision: row['revision'] as int, replayed: true);
      }
      final revision = command.expectedRevision + 1;
      final current = await txn.query(
        'workouts',
        where: 'id = ?',
        whereArgs: [command.workoutId],
      );
      if (command is StartWorkout) {
        if (current.isNotEmpty) throw WriteConflict.workoutExists;
        if ((await txn.rawQuery(
          'SELECT 1 FROM workouts WHERE finished_us IS NULL LIMIT 1',
        )).isNotEmpty) {
          throw WriteConflict.alreadyActive;
        }
        await txn.insert('workouts', {
          'id': command.workoutId,
          'started_us': command.startedUtc.microsecondsSinceEpoch,
          'offset_min': command.offsetMinutes,
          'day': trainingDay(command.startedUtc, command.offsetMinutes),
          'plan_id': command.planId,
          'plan_name': command.planName,
          'revision': revision,
        });
      } else {
        if (current.isEmpty) throw WriteConflict.missingWorkout;
        final row = current.single;
        if (row['finished_us'] != null) throw WriteConflict.finished;
        if (row['revision'] != command.expectedRevision) {
          throw WriteConflict.staleRevision;
        }
        final updates = {'revision': revision};
        if (command is SaveSet) {
          await _save(txn, command);
        } else if (command is FinishWorkout) {
          final end = command.finishedUtc.microsecondsSinceEpoch;
          if (end < (row['started_us'] as int)) {
            throw ArgumentError('Finish before start');
          }
          final complete = await txn.query(
            'workout_sets',
            columns: ['id'],
            where: 'workout_id = ? AND completed = 1',
            whereArgs: [command.workoutId],
            limit: 1,
          );
          if (complete.isEmpty) throw WriteConflict.emptyWorkout;
          updates['finished_us'] = end;
        }
        await txn.update(
          'workouts',
          updates,
          where: 'id = ?',
          whereArgs: [command.workoutId],
        );
      }
      await txn.insert('write_receipts', {
        'operation_id': command.operationId,
        'workout_id': command.workoutId,
        'payload': payload,
        'revision': revision,
      });
      return (revision: revision, replayed: false);
    });
  }

  Future<void> _save(Transaction txn, SaveSet command) async {
    final workout = command.workoutId;
    final entry = command.entry;
    final exercise = entry.exercise;
    final existing = await txn.query(
      'workout_exercises',
      where: 'workout_id = ? AND id = ?',
      whereArgs: [workout, exercise.id],
    );
    if (existing.isEmpty) {
      await txn.rawInsert(
        '''
        INSERT INTO workout_exercises (workout_id, id, movement_id, name, position)
        SELECT ?, ?, ?, ?, COALESCE(MAX(position) + 1, 0)
        FROM workout_exercises WHERE workout_id = ?
      ''',
        [workout, exercise.id, exercise.movementId, exercise.name, workout],
      );
    } else if (existing.single['movement_id'] != exercise.movementId ||
        existing.single['name'] != exercise.name) {
      throw WriteConflict.changedExercise;
    }
    final args = [workout, entry.id];
    final previous = await txn.query(
      'workout_sets',
      columns: ['exercise_id'],
      where: 'workout_id = ? AND id = ?',
      whereArgs: args,
    );
    final fields = <String, Object?>{
      'weight_milli': entry.weight?.thousandths,
      'unit': entry.weight?.unit.name,
      'reps': entry.reps,
      'completed': entry.completed ? 1 : 0,
    };
    if (previous.isNotEmpty) {
      if (previous.single['exercise_id'] != exercise.id) {
        throw WriteConflict.changedExercise;
      }
      await txn.update(
        'workout_sets',
        fields,
        where: 'workout_id = ? AND id = ?',
        whereArgs: args,
      );
    } else {
      final next = await txn.rawQuery(
        '''
        SELECT COALESCE(MAX(position) + 1, 0) AS position FROM workout_sets
        WHERE workout_id = ? AND exercise_id = ?
      ''',
        [workout, exercise.id],
      );
      await txn.insert('workout_sets', {
        'workout_id': workout,
        'id': entry.id,
        'exercise_id': exercise.id,
        'position': next.single['position'],
        ...fields,
      });
    }
  }
}

void _validate(WorkoutCommand input) {
  void requiredText(String value) {
    if (value.trim().isEmpty) throw ArgumentError('Empty identifier or label');
  }

  requiredText(input.operationId);
  requiredText(input.workoutId);
  if (input.expectedRevision < 0) throw ArgumentError('Negative revision');
  switch (input) {
    case StartWorkout():
      if ((input.planId == null) != (input.planName == null)) {
        throw ArgumentError('Missing plan snapshot');
      }
      if (input.planId != null) {
        requiredText(input.planId!);
        requiredText(input.planName!);
      }
      trainingDay(input.startedUtc, input.offsetMinutes);
    case SaveSet(:final entry):
      requiredText(entry.id);
      requiredText(entry.exercise.id);
      requiredText(entry.exercise.movementId);
      requiredText(entry.exercise.name);
      if ((entry.reps != null && entry.reps! <= 0) ||
          (entry.completed && entry.reps == null)) {
        throw ArgumentError('Invalid repetitions');
      }
    case FinishWorkout():
      if (!input.finishedUtc.isUtc) throw ArgumentError('Expected UTC');
  }
}

// This ordered wire format is part of the persisted idempotency contract.
String _payload(WorkoutCommand command) => jsonEncode([
  1,
  command.expectedRevision,
  ...switch (command) {
    StartWorkout() => [
      'start',
      command.startedUtc.microsecondsSinceEpoch,
      command.offsetMinutes,
      command.planId,
      command.planName,
    ],
    SaveSet(:final entry) => [
      'set',
      entry.id,
      entry.exercise.id,
      entry.exercise.movementId,
      entry.exercise.name,
      entry.weight?.thousandths,
      entry.weight?.unit.name,
      entry.reps,
      entry.completed,
    ],
    FinishWorkout() => ['finish', command.finishedUtc.microsecondsSinceEpoch],
  },
]);
