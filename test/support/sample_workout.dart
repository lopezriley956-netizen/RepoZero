import 'package:purerep/training/workout.dart';
import 'package:purerep/training/workout_repository.dart';

final sampleStart = StartWorkout(
  operationId: 'op-start',
  workoutId: 'w1',
  startedUtc: DateTime.utc(2026, 12, 17, 15, 59),
  offsetMinutes: 480,
  planId: 'p1',
  planName: 'Sample A',
);

const bench = (id: 'ex1', movementId: 'bench', name: 'Bench press');

SaveSet sampleSet(
  int n, {
  int? expected,
  int? reps,
  String? op,
  String? id,
  Exercise exercise = bench,
}) => SaveSet(
  operationId: op ?? 'op-$n',
  workoutId: 'w1',
  expectedRevision: expected ?? n,
  entry: WorkoutSet(
    id: id ?? 'set-$n',
    exercise: exercise,
    weight: Weight.parse(n == 1 ? '60' : '62.500', WeightUnit.kg),
    reps: reps ?? (n == 1 ? 8 : 6),
    completed: n != 3,
  ),
);

final sampleFinish = FinishWorkout(
  operationId: 'op-end',
  workoutId: 'w1',
  expectedRevision: 4,
  finishedUtc: DateTime.utc(2026, 12, 17, 16, 15),
);

Future<void> writeSample(WorkoutRepository repo) async {
  await repo.apply(sampleStart);
  for (var i = 1; i <= 3; i++) {
    await repo.apply(sampleSet(i));
  }
}
