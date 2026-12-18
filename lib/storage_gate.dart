import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'data/sqlite_workout_repository.dart';
import 'data/workout_database.dart';
import 'l10n/generated/strings.dart';
import 'training/workout_controller.dart';

class WorkoutScope extends InheritedNotifier<WorkoutController> {
  const WorkoutScope({
    super.key,
    required super.notifier,
    required super.child,
  });

  static WorkoutController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkoutScope>()?.notifier;
}

/// Owns one connection for the lifetime of the app. Rendering the brand
/// screen does not depend on I/O, but no writes are enabled on failure.
class StorageGate extends StatefulWidget {
  const StorageGate({
    super.key,
    required this.open,
    required this.loading,
    required this.child,
  });

  final Future<WorkoutDatabase> Function() open;
  final Widget loading;
  final Widget child;

  @override
  State<StorageGate> createState() => _StorageGateState();
}

class _StorageGateState extends State<StorageGate> {
  WorkoutDatabase? _database;
  WorkoutController? _controller;
  bool _failed = false;
  bool _connecting = false;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  Future<void> _connect() async {
    if (_connecting || _controller != null) return;
    _connecting = true;
    if (_failed) setState(() => _failed = false);
    WorkoutDatabase? database;
    WorkoutController? controller;
    try {
      database = await widget.open();
      controller = WorkoutController(SqliteWorkoutRepository(database));
      await controller.restore();
      if (mounted) {
        setState(() {
          _database = database;
          _controller = controller;
        });
        if (kDebugMode) debugPrint('PureRep storage ready');
        return;
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint('PureRep storage unavailable: ${error.runtimeType}');
      }
      if (mounted) setState(() => _failed = true);
      controller?.dispose();
      await database?.close();
      return;
    } finally {
      _connecting = false;
    }
    controller.dispose();
    await database.close();
  }

  @override
  void dispose() {
    _controller?.dispose();
    unawaited(_database?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      final s = Strings.of(context);
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 36,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(s.storageError, textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  FilledButton(onPressed: _connect, child: Text(s.retry)),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final controller = _controller;
    if (controller == null) return widget.loading;
    return WorkoutScope(notifier: controller, child: widget.child);
  }
}
