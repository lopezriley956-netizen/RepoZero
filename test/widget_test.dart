import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purerep/data/workout_database.dart';
import 'package:purerep/main.dart';

void main() {
  testWidgets('blocked storage offers retry without a destructive reset', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      PureRepApp(
        openStorage: () async {
          calls++;
          throw StorageProblem.newerVersion;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('已暂停写入'), findsOneWidget);
    expect(calls, 1);
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('重试'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('The launch screen shows the mark and one accessible name', (
    tester,
  ) async {
    await tester.pumpWidget(const PureRepApp());
    await tester.pumpAndSettle();

    expect(find.text('PureRep'), findsOneWidget);
    expect(find.bySemanticsLabel('PureRep'), findsOneWidget);
    final mark = tester.widget<Image>(find.byType(Image));
    expect(mark.image, const AssetImage('assets/brand/purerep-brand.png'));
    expect(mark.excludeFromSemantics, isTrue);
  });

  testWidgets(
    'System brightness updates the background and wordmark together',
    (tester) async {
      final platform = tester.platformDispatcher;
      addTearDown(platform.clearPlatformBrightnessTestValue);
      platform.platformBrightnessTestValue = Brightness.light;
      await tester.pumpWidget(const PureRepApp());

      Color pageColor() => tester
          .widget<ColoredBox>(find.byKey(const Key('launch-screen')))
          .color;
      Color? titleColor() =>
          tester.widget<Text>(find.text('PureRep')).style?.color;

      expect(pageColor(), const Color(0xFFFAFAF8));
      expect(titleColor(), const Color(0xFF1D1D1F));
      platform.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(pageColor(), const Color(0xFF101210));
      expect(titleColor(), const Color(0xFFF6F7F3));
    },
  );

  testWidgets('The name fits at double text size on a narrow screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const PureRepApp());
    await tester.pumpAndSettle();
    final title = tester.getRect(find.byType(FittedBox));
    expect(title.left, greaterThanOrEqualTo(24));
    expect(title.right, lessThanOrEqualTo(296));
    expect(title.bottom, lessThanOrEqualTo(568));
    expect(tester.takeException(), isNull);
  });
}
