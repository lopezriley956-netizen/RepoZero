import 'package:material_ui/material_ui.dart';

import '../l10n/generated/strings.dart';
import '../storage_gate.dart';
import 'appearance.dart';
import 'sample_plan.dart';

Future<T?> _choices<T>(BuildContext context, List<Widget> tiles) async {
  if (ModalRoute.of(context)?.isCurrent == false) return null;
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: tiles),
      ),
    ),
  );
}

// 用弹层自己的路由关闭菜单，防止连点时误关下一个页面。
class _Choice<T> extends StatelessWidget {
  const _Choice({
    super.key,
    required this.title,
    required this.value,
    this.icon,
    this.hint,
    this.selected = false,
  });

  final String title;
  final T? value;
  final IconData? icon;
  final String? hint;
  final bool selected;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: icon == null ? null : Icon(icon),
    title: Text(title),
    subtitle: hint == null ? null : Text(hint!),
    selected: selected,
    trailing: selected ? const Icon(Icons.check_rounded) : null,
    enabled: value != null,
    onTap: value == null
        ? null
        : () {
            if (ModalRoute.of(context)?.isCurrent == true) {
              Navigator.pop(context, value);
            }
          },
  );
}

Future<void> showTrainingMenu(
  BuildContext context,
  SamplePlans plans,
  VoidCallback open,
) async {
  final s = Strings.of(context);
  final choice = await _choices<SampleSource>(context, [
    _Choice(
      key: const Key('start-free'),
      title: s.freeTraining,
      icon: Icons.fitness_center_rounded,
      value: SampleSource.free,
    ),
    _Choice(
      key: const Key('repeat-last'),
      title: s.repeatLast,
      icon: Icons.replay_rounded,
      hint: plans.canRepeat ? null : s.noPrevious,
      value: plans.canRepeat ? SampleSource.repeat : null,
    ),
  ]);
  if (!context.mounted || choice == null) return;
  if (choice == SampleSource.free ? plans.startFree() : plans.repeat()) open();
}

class TrainingHome extends StatefulWidget {
  const TrainingHome({
    super.key,
    required this.plans,
    required this.session,
    required this.open,
  });

  final SamplePlans plans;
  final SampleSession? session;
  final VoidCallback open;

  @override
  State<TrainingHome> createState() => _TrainingHomeState();
}

class _TrainingHomeState extends State<TrainingHome> {
  Future<void> _pickPlan() async {
    final s = Strings.of(context);
    final selected = await _choices<SamplePlan>(context, [
      for (final plan in SamplePlan.values)
        _Choice(
          key: ValueKey('plan-${plan.name}'),
          title: plan.label(s),
          value: plan,
          selected: widget.plans.plan == plan,
        ),
    ]);
    if (mounted && selected != null) {
      setState(() => widget.plans.select(selected));
    }
  }

  Future<void> _pickVersion(SampleDay day) async {
    final s = Strings.of(context);
    final version = await _choices<SampleVersion>(context, [
      for (final option in SampleVersion.values)
        _Choice(
          key: ValueKey('version-${option.name}'),
          title: day.label(s, option),
          value: option,
          selected: widget.plans.versionFor(day) == option,
        ),
    ]);
    if (mounted &&
        version != null &&
        widget.plans.start(day, version: version)) {
      widget.open();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final theme = Theme.of(context);
    final restored = WorkoutScope.maybeOf(context)?.value;
    final plans = widget.plans;
    final session = widget.session;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (session != null)
          _DayPanel(
            key: ValueKey('day-${session.day.name}'),
            title: session.label(s),
            day: session.day,
            status: s.inProgress,
            onTap: widget.open,
          )
        else ...[
          TextButton(
            key: const Key('plan-picker'),
            onPressed: _pickPlan,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(48, 48),
              alignment: Alignment.centerLeft,
            ),
            child: Semantics(
              hint: s.choosePlan,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      plans.plan.label(s),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.expand_more_rounded),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (plans.plan == SamplePlan.none)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(s.noPlanHint),
            ),
          for (final day in plans.plan.days)
            _DayPanel(
              key: ValueKey('day-${day.name}'),
              day: day,
              title: day.label(s, plans.versionFor(day)),
              status: day == plans.nextDay ? s.next : null,
              onTap: () {
                if (plans.start(day)) widget.open();
              },
              onVersion: () => _pickVersion(day),
            ),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                restored == null ? s.demoInfo : s.protected,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DayPanel extends StatelessWidget {
  const _DayPanel({
    super.key,
    required this.day,
    required this.title,
    required this.status,
    required this.onTap,
    this.onVersion,
  });

  final SampleDay day;
  final String title;
  final String? status;
  final VoidCallback onTap;
  final VoidCallback? onVersion;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final theme = Theme.of(context);
    final large = MediaQuery.textScalerOf(context).scale(16) > 22;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        selected: status != null,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleLarge),
                    if (day != SampleDay.free) ...[
                      const SizedBox(height: 6),
                      Text(day.focus(s), style: theme.textTheme.bodySmall),
                    ],
                    if (day.note(s) case final note?) ...[
                      const SizedBox(height: 6),
                      Text(note, style: theme.textTheme.bodySmall),
                    ],
                    if (status != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            onVersion == null
                                ? Icons.play_circle_fill_rounded
                                : Icons.check_circle_rounded,
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              status!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                children: [
                  if (!large && day != SampleDay.free)
                    Equipment(day.art, width: 80),
                  if (onVersion != null)
                    Tooltip(
                      message: s.chooseVersion,
                      child: TextButton(
                        key: ValueKey('version-${day.name}'),
                        onPressed: onVersion,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('A/B'),
                            Icon(Icons.expand_more_rounded, size: 18),
                          ],
                        ),
                      ),
                    )
                  else
                    const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
