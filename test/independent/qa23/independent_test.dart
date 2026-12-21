import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purerep/data/sqlite_workout_repository.dart';
import 'package:purerep/data/workout_database.dart';
import 'package:purerep/main.dart';
import 'package:purerep/storage_gate.dart';
import 'package:purerep/training/workout.dart';
import 'package:purerep/training/workout_repository.dart';
import 'package:purerep/ui/app_shell.dart';
import 'package:purerep/ui/preferences.dart';
import 'package:purerep/ui/sample_training.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

Future<WorkoutDatabase> setupDb() async {
  final db = await WorkoutDatabase.open(
    databaseFactoryFfiNoIsolate,
    inMemoryDatabasePath,
  );
  final repo = SqliteWorkoutRepository(db);
  await repo.apply(
    StartWorkout(
      operationId: 'seed',
      workoutId: 'only',
      startedUtc: DateTime.utc(2027, 1, 1, 1, 45),
      offsetMinutes: -210,
      planId: 'qa',
      planName: 'FAKE-SECRET',
    ),
  );
  for (final i in [1, 2]) {
    await repo.apply(
      SaveSet(
        operationId: 'op-$i',
        workoutId: 'only',
        expectedRevision: i,
        entry: WorkoutSet(
          id: 'row-$i',
          exercise: (id: 'QA', movementId: 'unique', name: 'FAKE-SECRET'),
          completed: i == 1,
          weight: i == 1
              ? Weight(43219, WeightUnit.lb)
              : Weight(10233, WeightUnit.kg),
          reps: 11 + i,
        ),
      ),
    );
  }
  return db;
}

Future<String> snap(WorkoutDatabase db) async => jsonEncode([
  for (final table in [
    'workouts',
    'workout_exercises',
    'workout_sets',
    'write_receipts',
  ])
    await db.connection.query(table, orderBy: 'rowid'),
  await db.connection.rawQuery('SELECT total_changes()'),
]);
void main() {
  sqfliteFfiInit();
  testWidgets(
    'actual FFI restore after retry, protect active workout across preferences and sample finish',
    (t) async {
      final db = (await t.runAsync(setupDb))!;
      final before = await t.runAsync(() => snap(db));
      final first = Completer<WorkoutDatabase>();
      final next = Completer<WorkoutDatabase>();
      int count = 0;
      await t.pumpWidget(
        PureRepApp(
          openStorage: () => ++count == 1 ? first.future : next.future,
        ),
      );
      await t.pump(const Duration(seconds: 3));
      expect(k('launch-screen'), findsOneWidget);
      expect(find.byType(Navigator, skipOffstage: false), findsNothing);
      await t.tapAt(const Offset(150, 230));
      first.completeError(StateError('FAKE-SECRET'));
      await t.pumpAndSettle();
      expect(find.textContaining('已暂停写入'), findsOneWidget);
      expect(find.textContaining('FAKE-SECRET'), findsNothing);
      expect(find.byType(Navigator, skipOffstage: false), findsNothing);
      final retry = t.getCenter(find.text('重试'));
      for (int i = 0; i < 4; i++) {
        await t.tapAt(retry);
      }
      await t.pump();
      expect(count, 2);
      expect(k('launch-screen'), findsOneWidget);
      next.complete(db);
      await t.pumpAndSettle();
      expect(find.textContaining('已恢复本机未完成'), findsOneWidget);
      expect(find.textContaining('FAKE-SECRET'), findsNothing);
      expect(k('resume-sample'), findsNothing);
      final controller = t
          .widget<WorkoutScope>(find.byType(WorkoutScope))
          .notifier!;
      final workout = controller.value!;
      expect(workout.id, 'only');
      expect(workout.day, '2026-12-31');
      expect(workout.revision, 3);
      expect(workout.sets.map((s) => s.weight!.thousandths), [43219, 10233]);
      expect(workout.sets.map((s) => s.weight!.unit), [
        WeightUnit.lb,
        WeightUnit.kg,
      ]);
      expect(workout.sets.map((s) => s.completed), [true, false]);
      await touch(t, 'day-lower', 3);
      expect(
        WorkoutScope.maybeOf(t.element(k('minimize-training'))),
        same(controller),
      );
      await touch(t, 'exercise-2');
      await back(t);
      await touch(t, 'nav-me');
      for (final id in [
        'en',
        'ThemeMode.dark',
        'WeightUnit.lb',
        'DateStyle.slash',
      ]) {
        await touch(t, 'choice-$id');
      }
      expect(t.widget<Text>(k('day-preview')).data, '2026/12/18');
      await touch(t, 'resume-sample', 3);
      expect(find.text('1 of 3 exercises done'), findsOneWidget);
      expect(find.text('137.789 lb × 8 reps'), findsOneWidget);
      expect(find.text('30 lb × 10 reps'), findsOneWidget);
      expect(find.text('Lower A'), findsOneWidget);
      await touch(t, 'finish-sample-training');
      expect(k('resume-sample'), findsNothing);
      await touch(t, 'nav-train');
      expect(
        find.textContaining('Your unfinished workout is safe'),
        findsOneWidget,
      );
      expect(count, 2);
      expect(controller.value, same(workout));
      expect(await t.runAsync(() => snap(db)), before);
      expect(before, isNotNull);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      expect(db.connection.isOpen, isFalse);
    },
  );
  testWidgets('unmount before FFI open completes closes late connection', (
    t,
  ) async {
    final db = (await t.runAsync(setupDb))!;
    final opening = Completer<WorkoutDatabase>();
    await t.pumpWidget(PureRepApp(openStorage: () => opening.future));
    await t.pumpWidget(const SizedBox());
    opening.complete(db);
    await t.pumpAndSettle();
    expect(db.connection.isOpen, isFalse);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'lower split across three tabs preserves exact checks and clears on finish',
    (t) async {
      await t.pumpWidget(const PureRepApp(previewApp: true));
      await t.pumpAndSettle();
      expect(find.byType(NavigationDestination), findsNWidgets(3));
      await touch(t, 'day-lower', 4);
      await touch(t, 'exercise-0');
      await touch(t, 'exercise-2');
      await back(t);
      final shell = t.widget<AppShell>(find.byType(AppShell));
      final saved = shell.active.value!;
      expect(saved.day, SampleDay.lower);
      expect(saved.checked, {0, 2});
      for (final (index, tab) in ['train', 'plans', 'me'].indexed) {
        await touch(t, 'nav-$tab');
        expect(k('resume-sample'), findsOneWidget);
        await touch(t, 'resume-sample', 4);
        expect(find.byType(NavigationBar), findsNothing);
        expect(
          find.byType(SampleTrainingPage, skipOffstage: false),
          findsOneWidget,
        );
        expect(
          t
              .widget<SampleTrainingPage>(find.byType(SampleTrainingPage))
              .active
              .value,
          same(saved),
        );
        expect(find.text('已完成 2 / 3 个动作'), findsOneWidget);
        expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));
        if (index == 1) {
          await back(t);
        } else {
          await touch(t, 'minimize-training');
        }
        expect(
          t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
          index,
        );
      }
      await back(t);
      expect(k('day-upper'), findsNothing);
      await touch(t, 'day-lower');
      await touch(t, 'exercise-2');
      expect(shell.active.value!.checked, {0});
      await touch(t, 'finish-sample-training');
      expect(shell.active.value, isNull);
      await touch(t, 'day-upper');
      expect(find.text('已完成 0 / 3 个动作'), findsOneWidget);
      await touch(t, 'finish-sample-training');
    },
  );
  for (final id in ['minimize-training', 'finish-sample-training']) {
    testWidgets('two taps before next frame on $id do not pop the root', (
      t,
    ) async {
      await t.pumpWidget(const PureRepApp(previewApp: true));
      await t.pumpAndSettle();
      await touch(t, 'day-upper');
      await touch(t, 'exercise-0');
      await touch(t, id, 2);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(
        k('resume-sample'),
        id == 'minimize-training' ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets(
    'inconsistent FFI restore closes affected database and blocks navigation until retry',
    (t) async {
      final broken = (await t.runAsync(setupDb))!;
      final clean = (await t.runAsync(
        () => WorkoutDatabase.open(
          databaseFactoryFfiNoIsolate,
          inMemoryDatabasePath,
        ),
      ))!;
      await t.runAsync(() async {
        await broken.connection.execute(
          'CREATE TEMP TABLE workouts AS SELECT * FROM main.workouts',
        );
        await broken.connection.execute(
          "INSERT INTO temp.workouts (id) VALUES ('fake-additional-active')",
        );
      });
      var n = 0;
      final pd = t.platformDispatcher;
      pd.platformBrightnessTestValue = Brightness.dark;
      addTearDown(pd.clearPlatformBrightnessTestValue);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 480);
      pd.textScaleFactorTestValue = 2;
      addTearDown(t.view.reset);
      addTearDown(pd.clearTextScaleFactorTestValue);
      await t.pumpWidget(
        PureRepApp(openStorage: () async => ++n == 1 ? broken : clean),
      );
      await t.pumpAndSettle();
      expect(broken.connection.isOpen, isFalse);
      expect(find.byType(NavigationBar, skipOffstage: false), findsNothing);
      expect(find.textContaining('已暂停写入'), findsOneWidget);
      expect(find.textContaining('fake-additional-active'), findsNothing);
      expect(Theme.of(t.element(find.text('重试'))).brightness, Brightness.dark);
      await t.ensureVisible(find.text('重试'));
      await t.pumpAndSettle();
      await t.tap(find.text('重试'));
      await t.pumpAndSettle();
      expect(n, 2);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(k('resume-sample'), findsNothing);
      expect(find.textContaining('仅供体验'), findsOneWidget);
      await touch(t, 'day-upper');
      await touch(t, 'exercise-0');
      await touch(t, 'finish-sample-training');
      final rows = await t.runAsync(
        () => clean.connection.rawQuery('SELECT total_changes()'),
      );
      expect(rows!.single.values.single, 0);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      expect(clean.connection.isOpen, isFalse);
      expect(t.takeException(), isNull);
    },
  );
  for (final (size, scale) in [
    (const Size(320, 480), 2.0),
    (const Size(640, 320), 2.0),
    (const Size(320, 568), 1.35),
    (const Size(390, 844), 1.5),
  ]) {
    testWidgets('long localized names and controls reachable $size x $scale', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      await t.pumpWidget(const PureRepApp(previewApp: true));
      await t.pumpAndSettle();
      await touch(t, 'day-upper');
      await touch(t, 'exercise-2');
      expect(find.text('坐姿哑铃肩上推举（中立握）'), findsOneWidget);
      await back(t);
      final session = t.widget<AppShell>(find.byType(AppShell)).active.value;
      expect(session!.checked, {2});
      await touch(t, 'nav-plans');
      await touch(t, 'nav-me');
      for (final id in [
        'en',
        'ThemeMode.light',
        'WeightUnit.lb',
        'DateStyle.slash',
      ]) {
        await touch(t, 'choice-$id');
        expect(t.getSize(k('choice-$id')).height, greaterThanOrEqualTo(48));
        expect(t.getSize(k('choice-$id')).width, greaterThanOrEqualTo(48));
      }
      expect(
        Theme.of(t.element(k('resume-sample'))).brightness,
        Brightness.light,
      );
      expect(t.getSize(k('resume-sample')).height, greaterThanOrEqualTo(48));
      expect(t.widget<Text>(k('weight-preview')).data, '132.277 lb');
      expect(t.widget<Text>(k('day-preview')).data, '2026/12/18');
      expect(
        find.bySemanticsLabel(
          RegExp('Resume workout, Upper A, 1 of 3 exercises done'),
        ),
        findsOneWidget,
      );
      await touch(t, 'resume-sample');
      await touch(t, 'exercise-2');
      expect(
        find.text('Seated dumbbell shoulder press with a neutral grip'),
        findsOneWidget,
      );
      expect(find.text('25 lb × 10 reps'), findsOneWidget);
      await touch(t, 'minimize-training');
      expect(
        t.widget<AppShell>(find.byType(AppShell)).active.value!.checked,
        isEmpty,
      );
      for (final id in [
        'DateStyle.iso',
        'WeightUnit.kg',
        'ThemeMode.system',
        'zh',
      ]) {
        await touch(t, 'choice-$id');
      }
      expect(
        Theme.of(t.element(k('resume-sample'))).brightness,
        Brightness.dark,
      );
      await touch(t, 'resume-sample');
      await touch(t, 'finish-sample-training');
      expect(k('resume-sample'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
  test('exact display at calendar and unit boundaries', () {
    final cases = [
      (DateTime.utc(2028, 3, 1, 0, 11), -720, '2028-02-29'),
      (DateTime.utc(2026, 12, 31, 11, 0), 840, '2027-01-01'),
      (DateTime.utc(2027, 1, 1, 2, 1), -210, '2026-12-31'),
    ];
    final weights = [
      (Weight(43219, WeightUnit.lb), '43.219 lb', '19.604 kg'),
      (Weight(10233, WeightUnit.kg), '22.56 lb', '10.233 kg'),
      (Weight(1, WeightUnit.lb), '0.001 lb', '0 kg'),
    ];
    const metric = Preferences();
    final imperial = metric.copyWith(
      unit: WeightUnit.lb,
      dateStyle: DateStyle.slash,
    );
    for (final (utc, minutes, expected) in cases) {
      final day = trainingDay(utc, minutes);
      expect(metric.date(day), expected);
      expect(imperial.date(day), expected.replaceAll('-', '/'));
    }
    for (final (w, lb, kg) in weights) {
      final original = (w.thousandths, w.unit);
      for (int i = 0; i < 25; i++) {
        expect(imperial.weight(w), lb);
        expect(metric.weight(w), kg);
      }
      expect((w.thousandths, w.unit), original);
    }
  });
}
