import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder k(String id) => find.byKey(Key(id));
Future<void> touch(WidgetTester t, String id, [int n = 1]) async {
  final target = k(id);
  if (target.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      target,
      100,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await Scrollable.ensureVisible(t.element(target), alignment: 0.5);
  await t.pumpAndSettle();
  final point = t.getCenter(target);
  expect(target.hitTestable(), findsOneWidget, reason: id);
  for (int i = 0; i < n; i++) {
    await t.tapAt(point);
  }
  await t.pumpAndSettle();
  expect(t.takeException(), isNull, reason: id);
}

Future<void> back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}
