import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purerep/data/sqlite_workout_repository.dart';
import 'package:purerep/data/workout_database.dart';
import 'package:purerep/main.dart';
import 'package:purerep/storage_gate.dart';
import 'package:purerep/training/workout.dart';
import 'package:purerep/ui/preferences.dart';
import 'package:purerep/ui/sample_training.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/sample_workout.dart';

Finder key(String id) => find.byKey(Key(id));

Future<void> tap(WidgetTester tester, String id) async {
  final target = key(id);
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      110,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> preview(WidgetTester tester) async {
  await tester.pumpWidget(const PureRepApp(previewApp: true));
  await tester.pumpAndSettle();
}

Future<void> upperLower(WidgetTester tester) async {
  await tap(tester, 'plan-picker');
  await tap(tester, 'plan-upperLower');
}

void main() {
  testWidgets(
    'opening blocks routes and a late failure only offers safe retry',
    (tester) async {
      final opening = Completer<WorkoutDatabase>();
      final retry = Completer<WorkoutDatabase>();
      var calls = 0;
      await tester.pumpWidget(
        PureRepApp(
          openStorage: () => ++calls == 1 ? opening.future : retry.future,
        ),
      );
      expect(key('launch-screen'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(key('day-upper'), findsNothing);
      opening.completeError(StateError('PRIVATE_SQL/path'));
      await tester.pumpAndSettle();
      expect(find.textContaining('已暂停写入'), findsOneWidget);
      expect(find.textContaining('PRIVATE_SQL'), findsNothing);
      await tester.tap(find.text('重试'));
      await tester.tap(find.text('重试'));
      await tester.pump();
      expect(calls, 2);
      expect(key('launch-screen'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      retry.completeError(StorageProblem.newerVersion);
      await tester.pumpAndSettle();
      expect(find.text('重试'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'three destinations, first system back, resume from each tab and finish',
    (tester) async {
      await preview(tester);
      await upperLower(tester);
      final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(
        nav.destinations.cast<NavigationDestination>().map((d) => d.label),
        ['训练', '计划', '我的'],
      );
      expect(key('resume-sample'), findsNothing);
      final startPoint = tester.getCenter(key('day-upper'));
      await tester.tapAt(startPoint);
      await tester.tapAt(startPoint);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('已完成 0 / 3 个动作'), findsOneWidget);
      await tap(tester, 'exercise-0');
      await back(tester);
      expect(key('day-lower'), findsNothing);
      for (final id in ['train', 'plans', 'me']) {
        await tap(tester, 'nav-$id');
        expect(key('resume-sample'), findsOneWidget);
        await tap(tester, 'resume-sample');
        expect(find.text('上肢 A'), findsOneWidget);
        expect(find.text('已完成 1 / 3 个动作'), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        await tap(
          tester,
          id == 'me' ? 'finish-sample-training' : 'minimize-training',
        );
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          ['train', 'plans', 'me'].indexOf(id),
        );
      }
      expect(key('resume-sample'), findsNothing);
      await back(tester);
      await tap(tester, 'day-lower');
      expect(find.text('下肢 A'), findsOneWidget);
      expect(find.text('已完成 0 / 3 个动作'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(key('finish-sample-training')).onPressed,
        isNull,
      );
    },
  );

  testWidgets(
    'theme override, live language, date and weight preserve active sample',
    (tester) async {
      final platform = tester.platformDispatcher;
      platform.platformBrightnessTestValue = Brightness.light;
      addTearDown(platform.clearPlatformBrightnessTestValue);
      await preview(tester);
      await upperLower(tester);
      Color page() =>
          Theme.of(tester.element(find.byType(NavigationBar)))
              .scaffoldBackgroundColor;
      String label(String id) => tester.widget<Text>(key(id)).data!;
      final original = sampleWeights[SampleDay.upper]!.first;
      expect(page(), const Color(0xFFFAFAF8));
      await tap(tester, 'day-upper');
      await tap(tester, 'exercise-1');
      await tap(tester, 'minimize-training');
      await tap(tester, 'nav-me');
      await tap(tester, 'choice-en');
      expect(find.text('Appearance'), findsOneWidget);
      await tap(tester, 'choice-ThemeMode.dark');
      expect(page(), const Color(0xFF101210));
      await tap(tester, 'choice-ThemeMode.light');
      platform.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(page(), const Color(0xFFFAFAF8));
      await tap(tester, 'choice-ThemeMode.system');
      expect(page(), const Color(0xFF101210));
      platform.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(page(), const Color(0xFFFAFAF8));
      await tap(tester, 'choice-WeightUnit.lb');
      await tap(tester, 'choice-DateStyle.slash');
      expect(label('weight-preview'), '132.277 lb');
      expect(label('day-preview'), '2026/12/18');
      await tap(tester, 'resume-sample');
      expect(find.text('1 of 3 exercises done'), findsOneWidget);
      expect(find.text('132.277 lb × 8 reps'), findsOneWidget);
      await back(tester);
      await tap(tester, 'choice-WeightUnit.kg');
      await tap(tester, 'choice-DateStyle.iso');
      expect(label('weight-preview'), '60 kg');
      expect(label('day-preview'), '2026-12-18');
      expect(original.thousandths, 60000);
      expect(original.unit, WeightUnit.kg);
      expect(sampleDate, '2026-12-18');
      await tester.pumpWidget(const SizedBox());
      await preview(tester);
      await upperLower(tester);
      expect(find.text('我的'), findsOneWidget);
      expect(key('resume-sample'), findsNothing);
      await tap(tester, 'nav-me');
      expect(label('weight-preview'), '60 kg');
      expect(label('day-preview'), '2026-12-18');
    },
  );

  test(
    'a fractional pound and fixed beginning day survive repeated conversions',
    () {
      final original = Weight.parse('12.345', WeightUnit.lb);
      final day = trainingDay(DateTime.utc(2026, 12, 31, 16, 30), 480);
      const metric = Preferences(dateStyle: DateStyle.slash);
      final imperial = metric.copyWith(
        unit: WeightUnit.lb,
        dateStyle: DateStyle.iso,
      );
      for (var i = 0; i < 100; i++) {
        expect(metric.weight(original), '5.6 kg');
        expect(imperial.weight(original), '12.345 lb');
        expect(metric.date(day), '2027/01/01');
        expect(imperial.date(day), '2027-01-01');
      }
      expect(original.thousandths, 12345);
      expect(original.unit, WeightUnit.lb);
      expect(day, '2027-01-01');
    },
  );

  testWidgets(
    'a restored SQLite workout survives display changes and sample completion',
    (tester) async {
      sqfliteFfiInit();
      final db = (await tester.runAsync(() async {
        final db = await WorkoutDatabase.open(
          databaseFactoryFfiNoIsolate,
          inMemoryDatabasePath,
        );
        await writeSample(SqliteWorkoutRepository(db));
        return db;
      }))!;
      addTearDown(() async {
        if (db.connection.isOpen) await db.close();
      });

      // 同时检查内容和写入计数，避免漏掉先覆盖再还原的操作。
      Future<List<Object>> snapshot() async => [
        for (final table in [
          'workouts',
          'workout_exercises',
          'workout_sets',
          'write_receipts',
        ])
          await db.connection.query(table, orderBy: 'rowid'),
        await db.connection.rawQuery('SELECT total_changes()'),
      ];

      final before = await tester.runAsync(snapshot);
      expect(before, isNotNull);
      var opens = 0;
      await tester.pumpWidget(
        PureRepApp(
          openStorage: () async {
            opens++;
            return db;
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('已恢复本机未完成的训练'), findsOneWidget);
      expect(key('resume-sample'), findsNothing);
      final scope = tester.widget<WorkoutScope>(find.byType(WorkoutScope));
      final original = scope.notifier!.value!;
      expect(original.completedCount, 2);
      expect(original.day, '2026-12-17');
      await upperLower(tester);
      await tap(tester, 'day-lower');
      expect(
        WorkoutScope.maybeOf(tester.element(key('minimize-training'))),
        same(scope.notifier),
      );
      await tap(tester, 'exercise-0');
      await back(tester);
      await tap(tester, 'nav-me');
      await tap(tester, 'choice-WeightUnit.lb');
      await tap(tester, 'choice-DateStyle.slash');
      await tap(tester, 'choice-en');
      await tap(tester, 'resume-sample');
      expect(find.text('137.789 lb × 8 reps'), findsOneWidget);
      await tap(tester, 'finish-sample-training');
      await tap(tester, 'keep-progress');
      await tap(tester, 'nav-train');
      expect(
        find.textContaining('Your unfinished workout is safe'),
        findsOneWidget,
      );
      expect(key('resume-sample'), findsNothing);
      expect(opens, 1);
      expect(scope.notifier!.value, same(original));
      expect(await tester.runAsync(snapshot), before);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(db.connection.isOpen, isFalse);
    },
  );

  testWidgets(
    'resume stays reachable at intermediate text sizes on a narrow screen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final platform = tester.platformDispatcher;
      platform.platformBrightnessTestValue = Brightness.dark;
      addTearDown(platform.clearPlatformBrightnessTestValue);
      platform.textScaleFactorTestValue = 1.35;
      addTearDown(platform.clearTextScaleFactorTestValue);
      await preview(tester);
      await upperLower(tester);
      await tap(tester, 'day-upper');
      await tap(tester, 'exercise-0');
      await back(tester);
      await tap(tester, 'nav-me');
      await tap(tester, 'choice-en');
      for (final scale in [1.0, 1.2, 1.35, 1.375, 1.5]) {
        platform.textScaleFactorTestValue = scale;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(key('resume-sample').hitTestable(), findsOneWidget);
      }
      await tap(tester, 'resume-sample');
      expect(find.text('1 of 3 exercises done'), findsOneWidget);
      await tap(tester, 'finish-sample-training');
    },
  );

  for (final size in [const Size(320, 568), const Size(568, 320)]) {
    testWidgets(
      'double text and long exercise names at $size in both languages',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await preview(tester);
        await upperLower(tester);
        await tap(tester, 'day-upper');
        await tester.scrollUntilVisible(
          find.text('坐姿哑铃肩上推举（中立握）'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tap(tester, 'exercise-2');
        expect(key('minimize-training').hitTestable(), findsOneWidget);
        await tap(tester, 'minimize-training');
        await tap(tester, 'nav-plans');
        await tap(tester, 'nav-me');
        await tap(tester, 'choice-en');
        await tap(tester, 'choice-ThemeMode.dark');
        await tap(tester, 'choice-DateStyle.slash');
        await tap(tester, 'nav-plans');
        expect(find.text('Four-day split'), findsOneWidget);
        await tap(tester, 'resume-sample');
        expect(find.text('1 of 3 exercises done'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Seated dumbbell shoulder press with a neutral grip'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.scrollUntilVisible(
          key('finish-sample-training'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tap(tester, 'finish-sample-training');
        expect(key('resume-sample'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
