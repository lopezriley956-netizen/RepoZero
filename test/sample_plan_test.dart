import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purerep/l10n/generated/strings_zh.dart';
import 'package:purerep/ui/sample_plan.dart';

void main() {
  late ValueNotifier<SampleSession?> active;
  late SamplePlans plans;

  setUp(() {
    active = ValueNotifier(null);
    plans = SamplePlans(active);
    addTearDown(active.dispose);
  });

  void check() => active.value = active.value!.toggle(0);

  test('each plan rotates independently, including the shared leg day', () {
    for (final plan in [
      SamplePlan.ppl,
      SamplePlan.bodyPart,
      SamplePlan.upperLower,
    ]) {
      expect(plans.select(plan), isTrue);
      for (final day in plan.days) {
        expect(plans.nextDay, day);
        expect(plans.start(day), isTrue);
        expect(active.value!.source, SampleSource.planned);
        expect(active.value!.plan, plan);
        expect(active.value!.version, SampleVersion.a);
        check();
        expect(plans.nextDay, day);
        expect(plans.finish(), isTrue);
        expect(plans.versionFor(day), SampleVersion.b);
      }
      expect(plans.nextDay, plan.days.first);
    }
    plans.select(SamplePlan.ppl);
    plans.start(SampleDay.push);
    expect(active.value!.version, SampleVersion.b);
    check();
    plans.finish();
    expect(plans.versionFor(SampleDay.push), SampleVersion.a);
    expect(plans.nextDay, SampleDay.pull);
    plans.select(SamplePlan.bodyPart);
    expect(plans.nextDay, SampleDay.chest);
    expect(plans.versionFor(SampleDay.legs), SampleVersion.b);
  });

  test('manual day requires an explicit decision, keep preserves rotation', () {
    expect(plans.start(SampleDay.pull), isTrue);
    check();
    final original = active.value!;
    expect(original.source, SampleSource.manual);
    expect(original.needsDecision, isTrue);
    expect(plans.finish(), isFalse);
    expect(active.value, same(original));
    expect(plans.nextDay, SampleDay.push);
    expect(plans.finish(adjust: false), isTrue);
    expect(plans.nextDay, SampleDay.push);
    expect(plans.versionFor(SampleDay.pull), SampleVersion.a);
  });

  test('manual version is tracked even if it matches the planned version', () {
    plans.start(SampleDay.push, version: SampleVersion.a);
    expect(active.value!.source, SampleSource.manual);
    expect(active.value!.needsDecision, isFalse);
    plans.cancel();
    plans.start(SampleDay.push, version: SampleVersion.b);
    expect(active.value!.needsDecision, isTrue);
    expect(active.value!.label(StringsZh()), '推 B');
    check();
    expect(plans.finish(adjust: true), isTrue);
    expect(plans.nextDay, SampleDay.pull);
    expect(plans.versionFor(SampleDay.push), SampleVersion.a);
  });

  test('adjusting a preceding day preserves the next day version', () {
    plans.start(SampleDay.push);
    check();
    plans.finish();
    plans.start(SampleDay.legs);
    check();
    expect(plans.nextAfter(SampleDay.legs), SampleDay.push);
    expect(plans.finish(adjust: true), isTrue);
    expect(plans.nextDay, SampleDay.push);
    expect(plans.versionFor(SampleDay.push), SampleVersion.b);
    expect(plans.versionFor(SampleDay.legs), SampleVersion.b);
  });

  test('empty or active sessions cannot overwrite prior state', () {
    expect(plans.repeat(), isFalse);
    expect(plans.start(SampleDay.upper), isFalse);
    plans.start(SampleDay.push);
    expect(plans.finish(), isFalse);
    check();
    final pending = active.value!;
    expect(plans.start(SampleDay.pull), isFalse);
    expect(plans.startFree(), isFalse);
    expect(plans.select(SamplePlan.none), isFalse);
    expect(active.value, same(pending));
    expect(plans.cancel(), isTrue);
    expect(plans.nextDay, SampleDay.push);
    expect(plans.versionFor(SampleDay.push), SampleVersion.a);
    expect(plans.canRepeat, isFalse);
  });

  test(
    'repeat carries the last finished version without checks or progress',
    () {
      plans.start(SampleDay.pull, version: SampleVersion.b);
      check();
      final original = active.value!;
      plans.finish(adjust: false);
      plans.startFree();
      expect(plans.repeat(), isFalse);
      plans.cancel();
      expect(plans.repeat(), isTrue);
      final copy = active.value!;
      expect(copy.day, original.day);
      expect(copy.version, original.version);
      expect(copy.movements(StringsZh()), original.movements(StringsZh()));
      expect(copy.checked, isEmpty);
      expect(copy.source, SampleSource.repeat);
      expect(copy.plan, isNull);
      check();
      expect(plans.finish(), isTrue);
      expect(plans.nextDay, SampleDay.push);
      expect(plans.versionFor(SampleDay.pull), SampleVersion.a);
    },
  );

  test('free training and repeat work with no selected plan', () {
    plans.select(SamplePlan.none);
    expect(plans.nextDay, isNull);
    expect(plans.start(SampleDay.push), isFalse);
    expect(plans.startFree(), isTrue);
    expect(active.value!.source, SampleSource.free);
    check();
    expect(plans.finish(), isTrue);
    expect(plans.repeat(), isTrue);
    expect(active.value!.label(StringsZh()), '自由训练');
    check();
    expect(plans.finish(), isTrue);
    expect(plans.nextDay, isNull);
  });
}
