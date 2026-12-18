import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'data/workout_database.dart';
import 'l10n/generated/strings.dart';
import 'storage_gate.dart';
import 'ui/app_shell.dart';
import 'ui/appearance.dart';
import 'ui/preferences.dart';
import 'ui/sample_training.dart';

void main() => runApp(PureRepApp(openStorage: _openStorage));

Future<WorkoutDatabase> _openStorage() async => WorkoutDatabase.open(
  databaseFactory,
  '${await getDatabasesPath()}/purerep.db',
);

class PureRepApp extends StatefulWidget {
  const PureRepApp({super.key, this.openStorage, this.previewApp = false})
    : assert(openStorage == null || !previewApp);

  // 独立存储探针只展示品牌。界面测试可显式预览，不会打开用户数据库。
  final Future<WorkoutDatabase> Function()? openStorage;
  final bool previewApp;

  @override
  State<PureRepApp> createState() => _PureRepAppState();
}

class _PureRepAppState extends State<PureRepApp> {
  final activeSample = ValueNotifier<SampleSession?>(null);
  var preferences = const Preferences();

  @override
  void dispose() {
    activeSample.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final open = widget.openStorage;
    return MaterialApp(
      title: 'PureRep',
      debugShowCheckedModeBanner: false,
      themeMode: preferences.theme,
      theme: lightTheme,
      darkTheme: darkTheme,
      locale: preferences.locale,
      supportedLocales: Strings.supportedLocales,
      localizationsDelegates: Strings.localizationsDelegates,
      // 让首页和 push 出来的训练页共享同一存储控制器，同时保护开库失败路径。
      builder: (context, navigator) {
        if (open == null) return navigator!;
        return StorageGate(
          open: open,
          loading: const BrandScreen(),
          child: navigator!,
        );
      },
      home: open == null && !widget.previewApp
          ? const BrandScreen()
          : AppShell(
              active: activeSample,
              preferences: preferences,
              onChanged: (value) => setState(() => preferences = value),
            ),
    );
  }
}
