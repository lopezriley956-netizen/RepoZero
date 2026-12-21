import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purerep/main.dart';
import 'package:purerep/ui/app_shell.dart';
import 'package:purerep/ui/sample_training.dart';

void main() {
  testWidgets('320 x 568 at 135% - repro', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 568);
    t.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(const PureRepApp(previewApp: true));
    await t.pumpAndSettle();
    expect(
      t.takeException(),
      isNull,
      reason: 'before setting standalone active sample',
    );
    final shell = t.widget<AppShell>(find.byType(AppShell));
    shell.active.value = const SampleSession(SampleDay.upper);
    await t.pumpAndSettle();
    final resume = find.byKey(const Key('resume-sample'));
    final label = find.descendant(of: resume, matching: find.text('继续训练'));
    expect(resume.hitTestable(), findsOneWidget);
    expect(t.getSize(label).width, greaterThan(0));
    expect(t.takeException(), isNull);
  });
}
