import 'workout.dart';

/// The caller keeps the same command (including timestamps and IDs) for retries.
sealed class WorkoutCommand {
  const WorkoutCommand({
    required this.operationId,
    required this.workoutId,
    required this.expectedRevision,
  });

  final String operationId;
  final String workoutId;
  final int expectedRevision;
}

final class StartWorkout extends WorkoutCommand {
  const StartWorkout({
    required super.operationId,
    required super.workoutId,
    required this.startedUtc,
    required this.offsetMinutes,
    this.planId,
    this.planName,
  }) : super(expectedRevision: 0);

  final DateTime startedUtc;
  final int offsetMinutes;
  final String? planId;
  final String? planName;
}

final class SaveSet extends WorkoutCommand {
  const SaveSet({
    required super.operationId,
    required super.workoutId,
    required super.expectedRevision,
    required this.entry,
  });

  final WorkoutSet entry;
}

final class FinishWorkout extends WorkoutCommand {
  const FinishWorkout({
    required super.operationId,
    required super.workoutId,
    required super.expectedRevision,
    required this.finishedUtc,
  });

  final DateTime finishedUtc;
}

enum WriteConflict implements Exception {
  operationReused,
  alreadyActive,
  workoutExists,
  missingWorkout,
  finished,
  staleRevision,
  changedExercise,
  emptyWorkout,
  readOnly,
  busy,
}

/// The revision belongs to the original commit, even on a late retry.
typedef Receipt = ({int revision, bool replayed});

abstract interface class WorkoutRepository {
  Future<Workout?> active();
  Future<Workout?> find(String id);
  Future<Receipt> apply(WorkoutCommand command);
}
