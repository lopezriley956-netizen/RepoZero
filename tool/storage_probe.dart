// Manual device test. The normal entry point never imports this file.
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:purerep/data/sqlite_workout_repository.dart';
import 'package:purerep/data/workout_database.dart';
import 'package:purerep/main.dart' show PureRepApp;
import 'package:purerep/training/workout.dart';
import 'package:purerep/training/workout_controller.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/sample_workout.dart';

void _check(bool condition, String step) {
  if (!condition) throw StateError(step);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PureRepApp());
  if (!kDebugMode) return;
  const tag = String.fromEnvironment('PUREREP_PROBE');
  _check(RegExp(r'^[a-z0-9]{8,32}$').hasMatch(tag), 'invalid probe label');
  try {
    await _probe(tag);
  } catch (error, stack) {
    debugPrint('PUREREP_PROBE_FAILED ${error.runtimeType}');
    debugPrintStack(stackTrace: stack, maxFrames: 5);
    rethrow;
  }
}

Future<void> _probe(String tag) async {
  final path = '${await getDatabasesPath()}/probe-$tag.db';
  final exists = await databaseFactory.databaseExists(path);
  final db = await WorkoutDatabase.open(databaseFactory, path);
  final repo = SqliteWorkoutRepository(db);
  // A previous run may have stopped between any two commits. Retry with the
  // original operation IDs before exercising the full process restart.
  if (!exists || ((await repo.find('w1'))?.revision ?? 0) < 4) {
    await writeSample(repo);
    _check((await repo.active())?.completedCount == 2, 'initial save');
    // Leave the connection open for a real process kill.
    debugPrint('PUREREP_PROBE_COMMITTED');
    return;
  }

  final controller = WorkoutController(repo);
  try {
    await controller.restore();
    final restored = controller.value!;
    _check(restored.revision == 4 && restored.day == '2026-12-17', 'header');
    _check(restored.sets.length == 3 && restored.completedCount == 2, 'counts');
    for (var i = 0; i < 3; i++) {
      final actual = restored.sets[i];
      final expected = sampleSet(i + 1).entry;
      _check(
        actual.id == expected.id &&
            actual.exercise == bench &&
            actual.weight?.unit == WeightUnit.kg &&
            actual.weight?.thousandths == expected.weight?.thousandths &&
            actual.reps == expected.reps &&
            actual.completed == expected.completed,
        'order and values',
      );
    }
    _check((await controller.submit(sampleSet(1))).replayed, 'set retry');
    await controller.submit(sampleFinish);
    _check((await controller.submit(sampleFinish)).replayed, 'finish retry');
    _check(controller.value == null, 'active after finish');
    _check((await repo.find('w1'))?.revision == 5, 'history');
    _check((await db.connection.query('workouts')).length == 1, 'duplicate');
  } finally {
    controller.dispose();
    await db.close();
  }
  await databaseFactory.deleteDatabase(path);
  _check(!await databaseFactory.databaseExists(path), 'cleanup');
  debugPrint('PUREREP_PROBE_RESTORED_AND_CLEANED');
}
