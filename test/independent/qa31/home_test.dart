import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purerep/main.dart';
import 'package:purerep/ui/app_shell.dart';

import '../qa23/controls.dart';

Future<void> launch(WidgetTester t) async {
  await t.pumpWidget(const PureRepApp(previewApp: true));
  await t.pumpAndSettle();
  expect(find.byType(NavigationDestination), findsNWidgets(3));
}

Future<void> choose(WidgetTester t, String plan) async {
  await touch(t, 'plan-picker');
  await touch(t, 'plan-$plan');
}

void verifyNext(String day) {
  expect(find.text('下一次'), findsOneWidget);
  expect(
    find.descendant(of: k('day-$day'), matching: find.text('下一次')),
    findsOneWidget,
  );
}

Future<void> finishOne(WidgetTester t) async {
  await touch(t, 'exercise-0');
  await touch(t, 'finish-sample-training');
}

void main() {
  testWidgets('three stacked split days, one green marker, no dashboard', (
    t,
  ) async {
    await launch(t);
    expect(find.text('推拉腿三分化'), findsOneWidget);
    verifyNext('push');
    double bottom = 0;
    for (final (id, name, focus) in [
      ('push', '推 A', '胸、肩、肱三头肌'),
      ('pull', '拉 A', '背、肱二头肌'),
      ('legs', '腿 A', '股四头肌、臀、大腿后侧'),
    ]) {
      final card = k('day-$id');
      final bounds = t.getRect(card);
      expect(bounds.top, greaterThanOrEqualTo(bottom));
      expect(bounds.height, greaterThanOrEqualTo(48));
      bottom = bounds.bottom;
      for (final value in [name, focus]) {
        expect(
          find.descendant(of: card, matching: find.text(value)),
          findsOneWidget,
        );
      }
      final surfaces = find.ancestor(
        of: find.text(focus),
        matching: find.byType(Material),
      );
      expect(
        t
            .widgetList<Material>(surfaces)
            .map((w) => w.color)
            .contains(const Color(0xFFE4EDDF)),
        id == 'push',
      );
    }
    for (final item in ['统计', '日历', '推荐']) {
      expect(find.textContaining(item), findsNothing);
    }
  });

  testWidgets(
    'planned cycle rotates A to B, switching splits keeps independent progress',
    (t) async {
      await launch(t);
      for (final id in ['push', 'pull', 'legs']) {
        verifyNext(id);
        await touch(t, 'day-$id');
        expect(find.textContaining('按计划'), findsWidgets);
        await finishOne(t);
      }
      verifyNext('push');
      expect(find.text('推 B'), findsOneWidget);
      await choose(t, 'bodyPart');
      verifyNext('chest');
      await touch(t, 'day-chest');
      await finishOne(t);
      verifyNext('back');
      await choose(t, 'ppl');
      verifyNext('push');
      expect(find.text('推 B'), findsOneWidget);
      await choose(t, 'bodyPart');
      verifyNext('back');
    },
  );

  testWidgets(
    'manual version, cancel dialog, back, then keep and adjust progression',
    (t) async {
      await launch(t);
      await touch(t, 'version-push');
      await touch(t, 'version-b');
      expect(find.text('推 B'), findsOneWidget);
      expect(find.textContaining('手动选择'), findsWidgets);
      await touch(t, 'exercise-0');
      await touch(t, 'cancel-training', 2);
      expect(find.text('取消本次训练？'), findsOneWidget);
      await back(t);
      await touch(t, 'finish-sample-training', 2);
      expect(find.text('如何安排下一次训练？'), findsOneWidget);
      expect(find.text('保留原进度\n推 A'), findsOneWidget);
      expect(find.text('按本次调整\n拉 A'), findsOneWidget);
      await back(t);
      await t.scrollUntilVisible(find.text('已完成 1 / 3 个动作'), -100);
      expect(find.text('已完成 1 / 3 个动作'), findsOneWidget);
      await touch(t, 'finish-sample-training');
      await touch(t, 'keep-progress');
      verifyNext('push');
      expect(find.text('推 A'), findsOneWidget);
      await touch(t, 'add-training');
      await touch(t, 'repeat-last');
      expect(find.text('推 B'), findsOneWidget);
      expect(find.text('上斜杠铃卧推'), findsOneWidget);
      await finishOne(t);
      verifyNext('push');
      expect(find.text('推 A'), findsOneWidget);
      await touch(t, 'day-pull');
      await finishOne(t);
      await touch(t, 'adjust-progress');
      verifyNext('legs');
      expect(find.text('拉 B'), findsOneWidget);
      await touch(t, 'version-pull');
      await touch(t, 'version-a');
      expect(find.text('拉 A'), findsOneWidget);
      await touch(t, 'cancel-training', 2);
      await touch(t, 'confirm-cancel', 2);
      verifyNext('legs');
      expect(find.text('拉 B'), findsOneWidget);
      expect(k('resume-sample'), findsNothing);
    },
  );

  testWidgets(
    'no plan, no history, free session and repeat without copied checks',
    (t) async {
      await launch(t);
      await choose(t, 'none');
      expect(find.text('下一次'), findsNothing);
      expect(find.textContaining('从右上角加号'), findsOneWidget);
      await touch(t, 'add-training');
      expect(find.text('还没有完成过训练'), findsOneWidget);
      expect(
        t
            .widget<ListTile>(
              find.descendant(
                of: k('repeat-last'),
                matching: find.byType(ListTile),
              ),
            )
            .enabled,
        isFalse,
      );
      await touch(t, 'start-free');
      expect(find.text('自由训练'), findsWidgets);
      expect(
        t.widget<FilledButton>(k('finish-sample-training')).onPressed,
        isNull,
      );
      await t.scrollUntilVisible(find.textContaining('勾选至少一个动作'), 100);
      expect(find.textContaining('勾选至少一个动作'), findsOneWidget);
      await t.scrollUntilVisible(k('exercise-0'), -100);
      await finishOne(t);
      await touch(t, 'add-training');
      await touch(t, 'repeat-last');
      expect(find.textContaining('重复上次训练'), findsWidgets);
      expect(find.text('已完成 0 / 3 个动作'), findsOneWidget);
      await touch(t, 'exercise-1');
      await back(t);
      final shell = t.widget<AppShell>(find.byType(AppShell));
      final saved = shell.active.value!;
      expect(saved.checked, {1});
      expect(t.widget<IconButton>(k('add-training')).onPressed, isNull);
      expect(k('plan-picker'), findsNothing);
      await touch(t, 'nav-plans');
      await touch(t, 'resume-sample');
      expect(shell.active.value, same(saved));
      await back(t);
      expect(
        t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
    },
  );

  testWidgets('320 x 480 200% custom content and all sheets reachable', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 480);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(t);
    await touch(t, 'add-training');
    await back(t);
    await choose(t, 'bodyPart');
    expect(find.text('三角肌、肱二头肌、肱三头肌'), findsOneWidget);
    expect(find.text('今天先练肩，再交替完成弯举和臂屈伸'), findsOneWidget);
    await touch(t, 'version-arms');
    await touch(t, 'version-b');
    expect(find.text('肩臂 B'), findsOneWidget);
    await finishOne(t);
    await touch(t, 'keep-progress');
    verifyNext('chest');
  });
}
