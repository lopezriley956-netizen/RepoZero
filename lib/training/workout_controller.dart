import 'package:flutter/foundation.dart';

import 'workout.dart';
import 'workout_repository.dart';

/// Publish confirmed data only. A failed or ambiguous write can be retried
/// with the original command without overwriting a newer snapshot.
final class WorkoutController extends ValueNotifier<Workout?> {
  WorkoutController(this._repository) : super(null);

  final WorkoutRepository _repository;
  bool _busy = false;
  bool _disposed = false;

  Future<void> restore() => _run(() async {
    await _refresh();
  });

  Future<Receipt> submit(WorkoutCommand command) => _run(() async {
    final receipt = await _repository.apply(command);
    await _refresh();
    return receipt;
  });

  Future<void> _refresh() async {
    final latest = await _repository.active();
    if (!_disposed &&
        (value?.id != latest?.id || value?.revision != latest?.revision)) {
      value = latest;
    }
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    if (_disposed) throw StateError('Controller disposed');
    if (_busy) throw WriteConflict.busy;
    _busy = true;
    try {
      return await action();
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
