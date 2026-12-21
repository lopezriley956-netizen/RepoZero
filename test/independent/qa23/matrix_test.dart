import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purerep/main.dart';
import 'package:purerep/ui/app_shell.dart';
import 'package:purerep/ui/sample_training.dart';

void main() {
  testWidgets('160 cases for resume bar label and layout bounds', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(768, 568);
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(const PureRepApp(previewApp: true));
    await t.pumpAndSettle();
    var shell = t.widget<AppShell>(find.byType(AppShell));
    shell.active.value = const SampleSession(SampleDay.lower, {0, 2});
    await t.pumpAndSettle();
    final errors = <String>[];
    int trials = 0;
    for (final locale in ['zh', 'en']) {
      shell = t.widget<AppShell>(find.byType(AppShell));
      shell.onChanged(
        shell.preferences.copyWith(
          locale: Locale(locale),
          theme: locale == 'en' ? ThemeMode.dark : ThemeMode.light,
        ),
      );
      await t.pumpAndSettle();
      for (final width in <double>[320, 340, 360, 390, 412, 480, 568, 768]) {
        t.view.physicalSize = Size(width, 568);
        for (final scale in [
          1.0,
          1.15,
          1.2,
          1.25,
          1.3,
          1.35,
          1.375,
          1.38,
          1.5,
          2.0,
        ]) {
          t.platformDispatcher.textScaleFactorTestValue = scale;
          await t.pumpAndSettle();
          final error = t.takeException();
          final label = find.text(locale == 'zh' ? '继续训练' : 'Resume workout');
          final resume = find.byKey(const Key('resume-sample'));
          final size = t.getSize(label);
          final full = t.getRect(resume);
          final text = t.getRect(label);
          if (error != null ||
              size.width < scale * 16 ||
              text.left < full.left ||
              text.right > full.right ||
              full.height < 48 ||
              resume.hitTestable().evaluate().isEmpty) {
            errors.add('$locale $width/$scale => text=$size error=$error');
          }
          trials++;
        }
      }
    }
    expect(trials, 160);
    expect(errors, isEmpty);
  });
}
