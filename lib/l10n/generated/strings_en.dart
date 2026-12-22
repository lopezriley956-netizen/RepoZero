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
  String get upper => 'Upper';

  @override
  String get lower => 'Lower';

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

  @override
  String get push => 'Push';

  @override
  String get pull => 'Pull';

  @override
  String get legs => 'Legs';

  @override
  String get chest => 'Chest';

  @override
  String get back => 'Back';

  @override
  String get arms => 'Shoulders & arms';

  @override
  String get pushFocus => 'Chest, shoulders & triceps';

  @override
  String get pullFocus => 'Back & biceps';

  @override
  String get chestFocus => 'Pectorals';

  @override
  String get backFocus => 'Lats & traps';

  @override
  String get armsFocus => 'Deltoids, biceps & triceps';

  @override
  String get armsNote =>
      'Start with shoulders, then alternate curls and extensions';

  @override
  String get freeTraining => 'Free workout';

  @override
  String get noPlan => 'No plan';

  @override
  String get latPulldown => 'Lat pulldown';

  @override
  String get tricepsExtension => 'Cable triceps extension';

  @override
  String get bicepsCurl => 'Dumbbell curl';

  @override
  String get lateralRaise => 'Dumbbell lateral raise';

  @override
  String get inclineBench => 'Incline bench press';

  @override
  String get chestFly => 'Cable fly';

  @override
  String get choosePlan => 'Switch plan';

  @override
  String get chooseVersion => 'Choose a version';

  @override
  String get repeatLast => 'Repeat last workout';

  @override
  String get noPrevious => 'No completed workout yet';

  @override
  String get noPlanHint =>
      'Tap + to start a free workout or choose a plan here.';

  @override
  String get addTraining => 'Start workout';

  @override
  String get planned => 'As planned';

  @override
  String get manual => 'Manual selection';

  @override
  String get cancelTraining => 'Cancel workout';

  @override
  String get cancelQuestion => 'Cancel this workout?';

  @override
  String get discardHint =>
      'Your checks will be lost. Plan progress will stay the same.';

  @override
  String get confirmCancel => 'Discard workout';

  @override
  String get continueEditing => 'Back to workout';

  @override
  String get progressQuestion => 'What comes next?';

  @override
  String get keepProgress => 'Keep original order';

  @override
  String get adjustProgress => 'Continue from today';

  @override
  String get zeroHint =>
      'Check off at least one exercise to finish, or cancel the workout.';
}
