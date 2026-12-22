import 'package:flutter/foundation.dart';

import '../l10n/generated/strings.dart';
import '../training/workout.dart';

// 所有样例仅在本次运行内有效，不读写训练仓储。
enum SamplePlan {
  ppl([SampleDay.push, SampleDay.pull, SampleDay.legs]),
  upperLower([SampleDay.upper, SampleDay.lower]),
  bodyPart([SampleDay.chest, SampleDay.back, SampleDay.legs, SampleDay.arms]),
  none([]);

  const SamplePlan(this.days);
  final List<SampleDay> days;

  String label(Strings s) => switch (this) {
    ppl => s.ppl,
    upperLower => s.upperLower,
    bodyPart => s.bodyPart,
    none => s.noPlan,
  };
}

enum SampleVersion {
  a,
  b;

  String get label => name.toUpperCase();
  SampleVersion get other => this == a ? b : a;
}

enum SampleDay {
  push,
  pull,
  legs,
  upper,
  lower,
  chest,
  back,
  arms,
  free;

  String label(Strings s, [SampleVersion version = SampleVersion.a]) {
    final title = switch (this) {
      push => s.push,
      pull => s.pull,
      legs => s.legs,
      upper => s.upper,
      lower => s.lower,
      chest => s.chest,
      back => s.back,
      arms => s.arms,
      free => s.freeTraining,
    };
    return this == free ? title : '$title ${version.label}';
  }

  String focus(Strings s) => switch (this) {
    push => s.pushFocus,
    pull => s.pullFocus,
    legs || lower => s.lowerFocus,
    upper => s.upperFocus,
    chest => s.chestFocus,
    back => s.backFocus,
    arms => s.armsFocus,
    free => '',
  };

  String? note(Strings s) => this == arms ? s.armsNote : null;

  String get art => switch (this) {
    pull || back => 'pull',
    legs || lower => 'legs',
    arms => 'arms',
    _ => 'push',
  };

  List<_Move> _moves(SampleVersion version) {
    final a = version == SampleVersion.a;
    return switch (this) {
      upper =>
        a
            ? const [_Move.bench, _Move.row, _Move.press]
            : const [_Move.pulldown, _Move.incline, _Move.raise],
      legs || lower =>
        a
            ? const [_Move.squat, _Move.hinge, _Move.curl]
            : const [_Move.hinge, _Move.curl, _Move.squat],
      push =>
        a
            ? const [_Move.bench, _Move.press, _Move.extension]
            : const [_Move.incline, _Move.raise, _Move.extension],
      pull =>
        a
            ? const [_Move.pulldown, _Move.row, _Move.biceps]
            : const [_Move.row, _Move.pulldown, _Move.biceps],
      chest =>
        a
            ? const [_Move.bench, _Move.incline, _Move.fly]
            : const [_Move.incline, _Move.fly, _Move.bench],
      back =>
        a
            ? const [_Move.pulldown, _Move.row, _Move.hinge]
            : const [_Move.hinge, _Move.row, _Move.pulldown],
      arms =>
        a
            ? const [_Move.press, _Move.biceps, _Move.extension]
            : const [_Move.raise, _Move.extension, _Move.biceps],
      free => const [_Move.squat, _Move.bench, _Move.row],
    };
  }

  List<String> movements(
    Strings s, [
    SampleVersion version = SampleVersion.a,
  ]) => [for (final move in _moves(version)) move.label(s)];
}

// 动作和原始重量一起重排，切换 A/B、语言和显示单位都不会串行。
enum _Move {
  bench(60000),
  row(35000),
  press(25000, WeightUnit.lb),
  squat(62500),
  hinge(45000),
  curl(30000, WeightUnit.lb),
  pulldown(40000),
  biceps(10000),
  extension(10000),
  incline(35000),
  fly(10000),
  raise(5000);

  const _Move(this.thousandths, [this.unit = WeightUnit.kg]);
  final int thousandths;
  final WeightUnit unit;

  String label(Strings s) => switch (this) {
    bench => s.bench,
    row => s.row,
    press => s.press,
    squat => s.squat,
    hinge => s.hinge,
    curl => s.curl,
    pulldown => s.latPulldown,
    biceps => s.bicepsCurl,
    extension => s.tricepsExtension,
    incline => s.inclineBench,
    fly => s.chestFly,
    raise => s.lateralRaise,
  };
}

final sampleDate = trainingDay(DateTime.utc(2026, 12, 17, 16, 15), 480);
final sampleWeights = {
  for (final day in SampleDay.values) day: SampleSession(day).weights,
};

enum SampleSource { planned, manual, free, repeat }

@immutable
class SampleSession {
  const SampleSession(this.day, [this.checked = const {}])
    : version = SampleVersion.a,
      plan = null,
      source = SampleSource.planned,
      needsDecision = false;

  const SampleSession._({
    required this.day,
    required this.source,
    this.version = SampleVersion.a,
    this.plan,
    this.needsDecision = false,
    this.checked = const {},
  });

  final SampleDay day;
  final SampleVersion version;
  final SamplePlan? plan;
  final SampleSource source;
  final bool needsDecision;
  final Set<int> checked;

  String label(Strings s) => day.label(s, version);
  List<String> movements(Strings s) => day.movements(s, version);
  List<Weight> get weights => [
    for (final move in day._moves(version)) Weight(move.thousandths, move.unit),
  ];

  SampleSession toggle(int index) {
    RangeError.checkValidIndex(index, day._moves(version));
    final copy = {...checked};
    if (!copy.add(index)) copy.remove(index);
    return SampleSession._(
      day: day,
      version: version,
      plan: plan,
      source: source,
      needsDecision: needsDecision,
      checked: Set.unmodifiable(copy),
    );
  }
}

class SamplePlans {
  SamplePlans(this.active);

  final ValueNotifier<SampleSession?> active;
  SamplePlan _plan = SamplePlan.ppl;
  SampleSession? _last;

  // 三分化和四分化共享「腿」的展示内容，但不共享它的轮换进度。
  final _next = <SamplePlan, SampleDay>{};
  final _versions = <(SamplePlan, SampleDay), SampleVersion>{};

  SamplePlan get plan => _plan;
  SampleDay? get nextDay => _next[plan] ?? plan.days.firstOrNull;
  SampleVersion versionFor(SampleDay day) =>
      _versions[(plan, day)] ?? SampleVersion.a;
  bool get canRepeat => _last != null && active.value == null;

  SampleDay nextAfter(SampleDay day) {
    final days = plan.days;
    final index = days.indexOf(day);
    if (index < 0) throw ArgumentError.value(day, 'day');
    return days[(index + 1) % days.length];
  }

  bool select(SamplePlan selection) {
    if (active.value != null) return false;
    _plan = selection;
    return true;
  }

  bool start(SampleDay day, {SampleVersion? version}) {
    if (active.value != null || !plan.days.contains(day)) return false;
    final expected = versionFor(day);
    final chosen = version ?? expected;
    active.value = SampleSession._(
      day: day,
      plan: plan,
      version: chosen,
      source: day == nextDay && version == null
          ? SampleSource.planned
          : SampleSource.manual,
      needsDecision: day != nextDay || chosen != expected,
    );
    return true;
  }

  bool startFree() {
    if (active.value != null) return false;
    active.value = const SampleSession._(
      day: SampleDay.free,
      source: SampleSource.free,
    );
    return true;
  }

  bool repeat() {
    if (!canRepeat) return false;
    final last = _last!;
    active.value = SampleSession._(
      day: last.day,
      version: last.version,
      source: SampleSource.repeat,
    );
    return true;
  }

  bool cancel() {
    if (active.value == null) return false;
    active.value = null;
    return true;
  }

  bool finish({bool? adjust}) {
    final session = active.value;
    if (session == null || session.checked.isEmpty) return false;
    if (session.needsDecision && adjust == null) return false;
    // D11：只有确认结束才更新。自由和重复训练不参与计划轮换。
    if (session.plan != null && (!session.needsDecision || adjust == true)) {
      if (session.plan != plan) return false;
      _next[plan] = nextAfter(session.day);
      _versions[(plan, session.day)] = session.version.other;
    }
    _last = session;
    active.value = null;
    return true;
  }
}
