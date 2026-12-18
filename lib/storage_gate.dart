import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'data/sqlite_workout_repository.dart';
import 'data/workout_database.dart';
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
  const StorageGate({super.key, required this.open, required this.child});

  final Future<WorkoutDatabase> Function() open;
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
    if (!_failed) {
      return WorkoutScope(notifier: _controller, child: widget.child);
    }
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xFF101210) : const Color(0xFFFAFAF8),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '暂时无法打开训练记录。为保护数据，已暂停写入。',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    inherit: false,
                    fontSize: 16,
                    color: dark
                        ? const Color(0xFFF6F7F3)
                        : const Color(0xFF1D1D1F),
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: _connect,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFA8C3A0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '重试',
                        style: TextStyle(
                          inherit: false,
                          fontSize: 16,
                          color: Color(0xFF1D1D1F),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
