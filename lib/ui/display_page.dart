import 'package:material_ui/material_ui.dart';

import '../l10n/generated/strings.dart';
import '../training/workout.dart';
import 'appearance.dart';
import 'preferences.dart';
import 'sample_training.dart';

class DisplayPage extends StatelessWidget {
  const DisplayPage({super.key, required this.prefs, required this.change});
  final Preferences prefs;
  final ValueChanged<Preferences> change;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final theme = Theme.of(context);
    final source = sampleWeights[SampleDay.upper]!.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.display, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        Panel(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                _Choices(
                  title: s.language,
                  options: {
                    const Locale('zh'): '中文',
                    const Locale('en'): 'English',
                  },
                  value: prefs.locale,
                  choose: (v) => change(prefs.copyWith(locale: v)),
                ),
                const Divider(height: 1),
                _Choices(
                  title: s.appearance,
                  options: {
                    ThemeMode.system: s.system,
                    ThemeMode.light: s.light,
                    ThemeMode.dark: s.dark,
                  },
                  value: prefs.theme,
                  choose: (v) => change(prefs.copyWith(theme: v)),
                ),
                const Divider(height: 1),
                _Choices(
                  title: s.unit,
                  options: const {WeightUnit.kg: 'kg', WeightUnit.lb: 'lb'},
                  value: prefs.unit,
                  choose: (v) => change(prefs.copyWith(unit: v)),
                ),
                const Divider(height: 1),
                _Choices(
                  title: s.dateFormat,
                  options: {
                    for (final format in DateStyle.values)
                      format: prefs
                          .copyWith(dateStyle: format)
                          .date(sampleDate),
                  },
                  value: prefs.dateStyle,
                  choose: (v) => change(prefs.copyWith(dateStyle: v)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(s.preview, style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        Panel(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Icon(
                  Icons.fitness_center_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prefs.weight(source),
                        key: const Key('weight-preview'),
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        prefs.date(sampleDate),
                        key: const Key('day-preview'),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(s.sessionOnly, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.title,
    required this.options,
    required this.value,
    required this.choose,
  });

  final String title;
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> choose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              // 大字号时改成单列，每个选项保留完整读法和至少 48 像素的点击高度。
              final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
              final stacked =
                  box.maxWidth < scale * (options.length == 3 ? 256 : 232);
              final parts = [
                for (final MapEntry(key: k, value: label) in options.entries)
                  Semantics(
                    key: ValueKey('choice-$k'),
                    selected: value == k,
                    button: true,
                    inMutuallyExclusiveGroup: true,
                    child: Material(
                      color: value == k
                          ? colors.primaryContainer
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        side: BorderSide(
                          color: value == k
                              ? colors.primary
                              : Colors.transparent,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => choose(k),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: value == k
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                              fontWeight: value == k
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ];
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: stacked
                    ? Column(children: parts)
                    : Row(
                        children: [for (final c in parts) Expanded(child: c)],
                      ),
              );
            },
          ),
        ],
      ),
    );
  }
}
