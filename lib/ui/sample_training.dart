import 'package:material_ui/material_ui.dart';

import '../l10n/generated/strings.dart';
import 'appearance.dart';
import 'preferences.dart';

import 'sample_plan.dart';

export 'sample_plan.dart';

enum SampleOutcome { finish, keep, adjust, cancel }

class SampleTrainingPage extends StatelessWidget {
  const SampleTrainingPage({
    super.key,
    required this.active,
    required this.plans,
    required this.prefs,
  });
  final ValueNotifier<SampleSession?> active;
  final Preferences prefs;
  final SamplePlans plans;

  Future<void> _confirm(BuildContext context, {required bool cancel}) async {
    final s = Strings.of(context);
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final session = active.value;
    if (session == null || (!cancel && session.checked.isEmpty)) return;
    if (!cancel && !session.needsDecision) {
      Navigator.pop(context, SampleOutcome.finish);
      return;
    }
    final outcome = await showDialog<SampleOutcome>(
      context: context,
      builder: (dialog) {
        void close([SampleOutcome? result]) {
          if (ModalRoute.of(dialog)?.isCurrent == true) {
            Navigator.pop(dialog, result);
          }
        }

        Widget option(
          String id,
          String label,
          SampleOutcome result, [
          SampleDay? next,
        ]) => TextButton(
          key: Key(id),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => close(result),
          child: Text(
            next == null
                ? label
                : '$label\n${next.label(s, plans.versionFor(next))}',
            textAlign: TextAlign.center,
          ),
        );
        return AlertDialog(
          scrollable: true,
          title: Text(cancel ? s.cancelQuestion : s.progressQuestion),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (cancel) ...[
                Text(s.discardHint),
                option('confirm-cancel', s.confirmCancel, SampleOutcome.cancel),
              ] else ...[
                Text(
                  s.progress(
                    session.checked.length,
                    session.movements(s).length,
                  ),
                ),
                option(
                  'keep-progress',
                  s.keepProgress,
                  SampleOutcome.keep,
                  plans.nextDay,
                ),
                option(
                  'adjust-progress',
                  s.adjustProgress,
                  SampleOutcome.adjust,
                  plans.nextAfter(session.day),
                ),
              ],
              TextButton(
                onPressed: () => close(),
                child: Text(s.continueEditing),
              ),
            ],
          ),
        );
      },
    );
    if (context.mounted &&
        outcome != null &&
        ModalRoute.of(context)!.isCurrent) {
      Navigator.pop(context, outcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: active,
          builder: (context, session, _) {
            if (session == null) return const SizedBox.shrink();
            final names = session.movements(s);
            final weights = session.weights;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Row(
                    children: [
                      IconButton(
                        key: const Key('minimize-training'),
                        tooltip: s.minimize,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 32,
                        ),
                        onPressed: () {
                          if (ModalRoute.of(context)?.isCurrent == true) {
                            Navigator.pop(context);
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.example,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    children: [
                      Text(
                        session.label(s),
                        style: theme.textTheme.headlineLarge,
                      ),
                      if (session.source != SampleSource.free)
                        Text(switch (session.source) {
                          SampleSource.planned => s.planned,
                          SampleSource.manual => s.manual,
                          SampleSource.repeat => s.repeatLast,
                          SampleSource.free => s.freeTraining,
                        }, style: theme.textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        s.progress(session.checked.length, names.length),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(8),
                        value: session.checked.length / names.length,
                        backgroundColor: theme.colorScheme.outlineVariant,
                      ),
                      const SizedBox(height: 18),
                      Text(s.selectHint, style: theme.textTheme.bodySmall),
                      const SizedBox(height: 16),
                      for (final (i, name) in names.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ExampleRow(
                            key: ValueKey('exercise-$i'),
                            name: name,
                            detail:
                                '${prefs.weight(weights[i])} × ${s.reps(i == 0 ? 8 : 10)}',
                            checked: session.checked.contains(i),
                            toggle: () {
                              final current = active.value;
                              if (current != null) {
                                active.value = current.toggle(i);
                              }
                            },
                          ),
                        ),
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const Key('finish-sample-training'),
                        onPressed: session.checked.isEmpty
                            ? null
                            : () => _confirm(context, cancel: false),
                        child: Text(s.finish),
                      ),
                      if (session.checked.isEmpty)
                        Text(s.zeroHint, style: theme.textTheme.bodySmall),
                      TextButton(
                        key: const Key('cancel-training'),
                        onPressed: () => _confirm(context, cancel: true),
                        child: Text(s.cancelTraining),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.demoInfo,
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ExampleRow extends StatelessWidget {
  const _ExampleRow({
    super.key,
    required this.name,
    required this.detail,
    required this.checked,
    required this.toggle,
  });
  final String name;
  final String detail;
  final bool checked;
  final VoidCallback toggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      checked: checked,
      label: '$name, $detail',
      excludeSemantics: true,
      onTap: toggle,
      child: Panel(
        selected: checked,
        onTap: toggle,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      detail,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: checked
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                checked
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked,
                size: 30,
                color: checked
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
