// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class StringsEn extends Strings {
  StringsEn([String locale = 'en']) : super(locale);

  @override
  String get train => 'Train';

  @override
  String get plans => 'Plans';

  @override
  String get me => 'Me';

  @override
  String get example => 'Sample workout';

  @override
  String get demoInfo => 'This sample won’t appear in your history.';

  @override
  String get protected =>
      'Your unfinished workout is safe. This sample leaves it unchanged.';

  @override
  String get upperLower => 'Upper / Lower';

  @override
  String get ppl => 'Push / Pull / Legs';

  @override
  String get bodyPart => 'Four-day split';

  @override
  String get split4 => 'Chest, back, legs, shoulders & arms';

  @override
  String get split3 => 'Push, pull, legs';

  @override
  String get split2 => 'Upper body, lower body';

  @override
  String get recommend4 => '4 days a week';

  @override
  String get recommend3 => '3 days a week';

  @override
  String get planSamples => 'Sample plans';

  @override
  String get planHint => 'Keep the same rotation even when a new week begins.';

  @override
  String get upper => 'Upper A';

  @override
  String get lower => 'Lower A';

  @override
  String get upperFocus => 'Chest, back, shoulders & arms';

  @override
  String get lowerFocus => 'Quads, glutes & hamstrings';

  @override
  String get next => 'Up next';

  @override
  String get resume => 'Resume workout';

  @override
  String get inProgress => 'In progress';

  @override
  String get finish => 'End sample';

  @override
  String get minimize => 'Minimize workout';

  @override
  String get selectHint =>
      'Tap an exercise to check it off, then try resuming the workout.';

  @override
  String get bench => 'Barbell bench press';

  @override
  String get row => 'Seated cable row';

  @override
  String get press => 'Seated dumbbell shoulder press with a neutral grip';

  @override
  String get squat => 'Barbell back squat';

  @override
  String get hinge => 'Romanian deadlift';

  @override
  String get curl => 'Lying leg curl';

  @override
  String get display => 'Display';

  @override
  String get language => 'Language';

  @override
  String get appearance => 'Appearance';

  @override
  String get system => 'System';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get unit => 'Weight unit';

  @override
  String get dateFormat => 'Date format';

  @override
  String get preview => 'Preview';

  @override
  String get sessionOnly => 'Changes reset when you restart the app.';

  @override
  String get storageError =>
      'Couldn’t open your training log. Saving is paused to protect your data.';

  @override
  String get retry => 'Retry';

  @override
  String progress(int done, int total) {
    return '$done of $total exercises done';
  }

  @override
  String reps(int count) {
    return '$count reps';
  }
}
