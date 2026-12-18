import 'package:material_ui/material_ui.dart';

import '../training/workout.dart';

enum DateStyle { iso, slash }

@immutable
class Preferences {
  const Preferences({
    this.locale = const Locale('zh'),
    this.theme = ThemeMode.system,
    this.unit = WeightUnit.kg,
    this.dateStyle = DateStyle.iso,
  });

  final Locale locale;
  final ThemeMode theme;
  final WeightUnit unit;
  final DateStyle dateStyle;

  Preferences copyWith({
    Locale? locale,
    ThemeMode? theme,
    WeightUnit? unit,
    DateStyle? dateStyle,
  }) => Preferences(
    locale: locale ?? this.locale,
    theme: theme ?? this.theme,
    unit: unit ?? this.unit,
    dateStyle: dateStyle ?? this.dateStyle,
  );

  String weight(Weight original) => '${original.display(unit)} ${unit.name}';

  // 归档日已按开始时的时区固定。按日历文本排版，避免设备换区改变日期。
  String date(String day) =>
      dateStyle == DateStyle.iso ? day : day.replaceAll('-', '/');
}
