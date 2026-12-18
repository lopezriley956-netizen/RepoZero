import 'package:material_ui/material_ui.dart';

import '../l10n/generated/strings.dart';
import '../training/workout.dart';
import 'appearance.dart';
import 'preferences.dart';

// 仅供演示，永远不把这些组传给训练仓储。
enum SampleDay {
  upper,
  lower;

  String label(Strings s) => this == upper ? s.upper : s.lower;
  String focus(Strings s) => this == upper ? s.upperFocus : s.lowerFocus;
  String get art => this == upper ? 'push' : 'legs';
  List<String> movements(Strings s) =>
      this == upper ? [s.bench, s.row, s.press] : [s.squat, s.hinge, s.curl];
}

final sampleDate = trainingDay(DateTime.utc(2026, 12, 17, 16, 15), 480);
final sampleWeights = {
  SampleDay.upper: [
    Weight(60000, WeightUnit.kg),
    Weight(35000, WeightUnit.kg),
    Weight(25000, WeightUnit.lb),
  ],
  SampleDay.lower: [
    Weight(62500, WeightUnit.kg),
    Weight(45000, WeightUnit.kg),
    Weight(30000, WeightUnit.lb),
  ],
};

@immutable
class SampleSession {
  const SampleSession(this.day, [this.checked = const {}]);
  final SampleDay day;
  final Set<int> checked;

  SampleSession toggle(int index) {
    final copy = {...checked};
    if (!copy.add(index)) copy.remove(index);
    return SampleSession(day, Set.unmodifiable(copy));
  }
}

class SampleTrainingPage extends StatelessWidget {
  const SampleTrainingPage({
    super.key,
    required this.active,
    required this.prefs,
  });
  final ValueNotifier<SampleSession?> active;
  final Preferences prefs;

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
            final names = session.day.movements(s);
            final weights = sampleWeights[session.day]!;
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
                        onPressed: () => Navigator.pop(context),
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
                        session.day.label(s),
                        style: theme.textTheme.headlineLarge,
                      ),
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
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(s.finish),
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
