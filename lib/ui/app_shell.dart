import 'package:material_ui/material_ui.dart';

import '../l10n/generated/strings.dart';
import '../storage_gate.dart';
import 'appearance.dart';
import 'display_page.dart';
import 'preferences.dart';
import 'sample_training.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.active,
    required this.preferences,
    required this.onChanged,
  });
  final ValueNotifier<SampleSession?> active;
  final Preferences preferences;
  final ValueChanged<Preferences> onChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int tab = 0;
  bool opening = false;

  Future<void> openSample(SampleDay day) async {
    // 首次进入就保留上下文。系统返回和下拉按钮都只关闭路由。
    if (opening) return;
    opening = true;
    try {
      final active = widget.active;
      active.value ??= SampleSession(day);
      final finished = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          settings: const RouteSettings(name: '/sample'),
          builder: (_) =>
              SampleTrainingPage(active: active, prefs: widget.preferences),
        ),
      );
      if (mounted && finished == true) active.value = null;
    } finally {
      opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final labels = [s.train, s.plans, s.me];
    final theme = Theme.of(context);
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && tab != 0) setState(() => tab = 0);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: ValueListenableBuilder(
            valueListenable: widget.active,
            builder: (context, session, _) => Column(
              children: [
                Expanded(
                  child: IndexedStack(
                    index: tab,
                    children: [
                      for (final (i, page) in <Widget>[
                        _TrainingHome(session: session, open: openSample),
                        const _PlanSamples(),
                        DisplayPage(
                          prefs: widget.preferences,
                          change: widget.onChanged,
                        ),
                      ].indexed)
                        SingleChildScrollView(
                          key: PageStorageKey('pane-$i'),
                          primary: false,
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 600),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Semantics(
                                          header: true,
                                          child: Text(
                                            labels[i],
                                            style:
                                                theme.textTheme.headlineLarge,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Image.asset(
                                        'assets/brand/purerep-brand.png',
                                        width: 36,
                                        height: 36,
                                        excludeFromSemantics: true,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 24),
                                  page,
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (session != null)
                  _ResumeBar(
                    session: session,
                    onTap: () => openSample(session.day),
                  ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: theme.dividerColor)),
          ),
          child: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (index) => setState(() => tab = index),
            destinations: [
              NavigationDestination(
                key: const Key('nav-train'),
                icon: const Icon(Icons.fitness_center_rounded),
                label: s.train,
              ),
              NavigationDestination(
                key: const Key('nav-plans'),
                icon: const Icon(Icons.layers_outlined),
                selectedIcon: const Icon(Icons.layers_rounded),
                label: s.plans,
              ),
              NavigationDestination(
                key: const Key('nav-me'),
                icon: const Icon(Icons.person_outline_rounded),
                selectedIcon: const Icon(Icons.person_rounded),
                label: s.me,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrainingHome extends StatelessWidget {
  const _TrainingHome({required this.session, required this.open});
  final SampleSession? session;
  final ValueChanged<SampleDay> open;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final theme = Theme.of(context);
    final restored = WorkoutScope.maybeOf(context)?.value;
    final current = session?.day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.upperLower, style: theme.textTheme.titleMedium),
        const SizedBox(height: 14),
        for (final day in SampleDay.values)
          if (current == null || current == day)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _DayPanel(
                key: ValueKey('day-${day.name}'),
                day: day,
                status: current == day
                    ? s.inProgress
                    : day == SampleDay.upper
                    ? s.next
                    : null,
                tap: () => open(day),
              ),
            ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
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
    required this.status,
    required this.tap,
  });
  final SampleDay day;
  final String? status;
  final VoidCallback tap;
  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final theme = Theme.of(context);
    final large = MediaQuery.textScalerOf(context).scale(16) > 22;
    return Semantics(
      button: true,
      child: Panel(
        selected: status != null,
        onTap: tap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 148),
          padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(day.label(s), style: theme.textTheme.titleLarge),
                    const SizedBox(height: 6),
                    Text(day.focus(s), style: theme.textTheme.bodySmall),
                    if (status != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            Icons.play_arrow_rounded,
                            color: theme.colorScheme.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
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
              if (!large) ...[
                const SizedBox(width: 6),
                Equipment(
                  day.art,
                  width: MediaQuery.sizeOf(context).width < 360 ? 76 : 110,
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanSamples extends StatelessWidget {
  const _PlanSamples();
  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final theme = Theme.of(context);
    final large = MediaQuery.textScalerOf(context).scale(16) > 22;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.planSamples, style: theme.textTheme.titleMedium),
        const SizedBox(height: 14),
        for (final (title, days, frequency, art) in [
          (s.upperLower, s.split2, s.recommend4, 'push'),
          (s.ppl, s.split3, s.recommend3, 'pull'),
          (s.bodyPart, s.split4, s.recommend4, 'arms'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    if (!large) ...[
                      Equipment(art, width: 72),
                      const SizedBox(width: 16),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: theme.textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(days, style: theme.textTheme.bodySmall),
                          const SizedBox(height: 8),
                          Text(
                            frequency,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 6),
        Text(s.planHint, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _ResumeBar extends StatelessWidget {
  const _ResumeBar({required this.session, required this.onTap});
  final SampleSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final theme = Theme.of(context);
    final compact =
        MediaQuery.sizeOf(context).height < 435 ||
        MediaQuery.textScalerOf(context).scale(16) > 22;
    final count = session.checked.length;
    final length = session.day.movements(s).length;
    return Semantics(
      label:
          '${s.resume}, ${session.day.label(s)}, ${s.progress(count, length)}',
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: theme.colorScheme.primaryContainer,
        child: InkWell(
          key: const Key('resume-sample'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.play_circle_fill_rounded,
                  size: 36,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                // 进度不能抢占标题的可用宽度。普通字号按实际字宽换行，大字保持紧凑。
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(
                        s.resume,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!compact)
                        Text(
                          '${session.day.label(s)}  ·  $count/$length',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
