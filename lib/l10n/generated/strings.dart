import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'strings_en.dart';
import 'strings_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Strings
/// returned by `Strings.of(context)`.
///
/// Applications need to include `Strings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Strings.localizationsDelegates,
///   supportedLocales: Strings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Strings.supportedLocales
/// property.
abstract class Strings {
  Strings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Strings of(BuildContext context) {
    return Localizations.of<Strings>(context, Strings)!;
  }

  static const LocalizationsDelegate<Strings> delegate = _StringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @train.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get train;

  /// No description provided for @plans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get plans;

  /// No description provided for @me.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get me;

  /// No description provided for @example.
  ///
  /// In en, this message translates to:
  /// **'Sample workout'**
  String get example;

  /// No description provided for @demoInfo.
  ///
  /// In en, this message translates to:
  /// **'This sample won’t appear in your history.'**
  String get demoInfo;

  /// No description provided for @protected.
  ///
  /// In en, this message translates to:
  /// **'Your unfinished workout is safe. This sample leaves it unchanged.'**
  String get protected;

  /// No description provided for @upperLower.
  ///
  /// In en, this message translates to:
  /// **'Upper / Lower'**
  String get upperLower;

  /// No description provided for @ppl.
  ///
  /// In en, this message translates to:
  /// **'Push / Pull / Legs'**
  String get ppl;

  /// No description provided for @bodyPart.
  ///
  /// In en, this message translates to:
  /// **'Four-day split'**
  String get bodyPart;

  /// No description provided for @split4.
  ///
  /// In en, this message translates to:
  /// **'Chest, back, legs, shoulders & arms'**
  String get split4;

  /// No description provided for @split3.
  ///
  /// In en, this message translates to:
  /// **'Push, pull, legs'**
  String get split3;

  /// No description provided for @split2.
  ///
  /// In en, this message translates to:
  /// **'Upper body, lower body'**
  String get split2;

  /// No description provided for @recommend4.
  ///
  /// In en, this message translates to:
  /// **'4 days a week'**
  String get recommend4;

  /// No description provided for @recommend3.
  ///
  /// In en, this message translates to:
  /// **'3 days a week'**
  String get recommend3;

  /// No description provided for @planSamples.
  ///
  /// In en, this message translates to:
  /// **'Sample plans'**
  String get planSamples;

  /// No description provided for @planHint.
  ///
  /// In en, this message translates to:
  /// **'Keep the same rotation even when a new week begins.'**
  String get planHint;

  /// No description provided for @upper.
  ///
  /// In en, this message translates to:
  /// **'Upper'**
  String get upper;

  /// No description provided for @lower.
  ///
  /// In en, this message translates to:
  /// **'Lower'**
  String get lower;

  /// No description provided for @upperFocus.
  ///
  /// In en, this message translates to:
  /// **'Chest, back, shoulders & arms'**
  String get upperFocus;

  /// No description provided for @lowerFocus.
  ///
  /// In en, this message translates to:
  /// **'Quads, glutes & hamstrings'**
  String get lowerFocus;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get next;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume workout'**
  String get resume;

  /// No description provided for @inProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get inProgress;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'End sample'**
  String get finish;

  /// No description provided for @minimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize workout'**
  String get minimize;

  /// No description provided for @selectHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an exercise to check it off, then try resuming the workout.'**
  String get selectHint;

  /// No description provided for @bench.
  ///
  /// In en, this message translates to:
  /// **'Barbell bench press'**
  String get bench;

  /// No description provided for @row.
  ///
  /// In en, this message translates to:
  /// **'Seated cable row'**
  String get row;

  /// No description provided for @press.
  ///
  /// In en, this message translates to:
  /// **'Seated dumbbell shoulder press with a neutral grip'**
  String get press;

  /// No description provided for @squat.
  ///
  /// In en, this message translates to:
  /// **'Barbell back squat'**
  String get squat;

  /// No description provided for @hinge.
  ///
  /// In en, this message translates to:
  /// **'Romanian deadlift'**
  String get hinge;

  /// No description provided for @curl.
  ///
  /// In en, this message translates to:
  /// **'Lying leg curl'**
  String get curl;

  /// No description provided for @display.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get display;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Weight unit'**
  String get unit;

  /// No description provided for @dateFormat.
  ///
  /// In en, this message translates to:
  /// **'Date format'**
  String get dateFormat;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @sessionOnly.
  ///
  /// In en, this message translates to:
  /// **'Changes reset when you restart the app.'**
  String get sessionOnly;

  /// No description provided for @storageError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open your training log. Saving is paused to protect your data.'**
  String get storageError;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} exercises done'**
  String progress(int done, int total);

  /// No description provided for @reps.
  ///
  /// In en, this message translates to:
  /// **'{count} reps'**
  String reps(int count);

  /// No description provided for @push.
  ///
  /// In en, this message translates to:
  /// **'Push'**
  String get push;

  /// No description provided for @pull.
  ///
  /// In en, this message translates to:
  /// **'Pull'**
  String get pull;

  /// No description provided for @legs.
  ///
  /// In en, this message translates to:
  /// **'Legs'**
  String get legs;

  /// No description provided for @chest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get chest;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @arms.
  ///
  /// In en, this message translates to:
  /// **'Shoulders & arms'**
  String get arms;

  /// No description provided for @pushFocus.
  ///
  /// In en, this message translates to:
  /// **'Chest, shoulders & triceps'**
  String get pushFocus;

  /// No description provided for @pullFocus.
  ///
  /// In en, this message translates to:
  /// **'Back & biceps'**
  String get pullFocus;

  /// No description provided for @chestFocus.
  ///
  /// In en, this message translates to:
  /// **'Pectorals'**
  String get chestFocus;

  /// No description provided for @backFocus.
  ///
  /// In en, this message translates to:
  /// **'Lats & traps'**
  String get backFocus;

  /// No description provided for @armsFocus.
  ///
  /// In en, this message translates to:
  /// **'Deltoids, biceps & triceps'**
  String get armsFocus;

  /// No description provided for @armsNote.
  ///
  /// In en, this message translates to:
  /// **'Start with shoulders, then alternate curls and extensions'**
  String get armsNote;

  /// No description provided for @freeTraining.
  ///
  /// In en, this message translates to:
  /// **'Free workout'**
  String get freeTraining;

  /// No description provided for @noPlan.
  ///
  /// In en, this message translates to:
  /// **'No plan'**
  String get noPlan;

  /// No description provided for @latPulldown.
  ///
  /// In en, this message translates to:
  /// **'Lat pulldown'**
  String get latPulldown;

  /// No description provided for @tricepsExtension.
  ///
  /// In en, this message translates to:
  /// **'Cable triceps extension'**
  String get tricepsExtension;

  /// No description provided for @bicepsCurl.
  ///
  /// In en, this message translates to:
  /// **'Dumbbell curl'**
  String get bicepsCurl;

  /// No description provided for @lateralRaise.
  ///
  /// In en, this message translates to:
  /// **'Dumbbell lateral raise'**
  String get lateralRaise;

  /// No description provided for @inclineBench.
  ///
  /// In en, this message translates to:
  /// **'Incline bench press'**
  String get inclineBench;

  /// No description provided for @chestFly.
  ///
  /// In en, this message translates to:
  /// **'Cable fly'**
  String get chestFly;

  /// No description provided for @choosePlan.
  ///
  /// In en, this message translates to:
  /// **'Switch plan'**
  String get choosePlan;

  /// No description provided for @chooseVersion.
  ///
  /// In en, this message translates to:
  /// **'Choose a version'**
  String get chooseVersion;

  /// No description provided for @repeatLast.
  ///
  /// In en, this message translates to:
  /// **'Repeat last workout'**
  String get repeatLast;

  /// No description provided for @noPrevious.
  ///
  /// In en, this message translates to:
  /// **'No completed workout yet'**
  String get noPrevious;

  /// No description provided for @noPlanHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to start a free workout or choose a plan here.'**
  String get noPlanHint;

  /// No description provided for @addTraining.
  ///
  /// In en, this message translates to:
  /// **'Start workout'**
  String get addTraining;

  /// No description provided for @planned.
  ///
  /// In en, this message translates to:
  /// **'As planned'**
  String get planned;

  /// No description provided for @manual.
  ///
  /// In en, this message translates to:
  /// **'Manual selection'**
  String get manual;

  /// No description provided for @cancelTraining.
  ///
  /// In en, this message translates to:
  /// **'Cancel workout'**
  String get cancelTraining;

  /// No description provided for @cancelQuestion.
  ///
  /// In en, this message translates to:
  /// **'Cancel this workout?'**
  String get cancelQuestion;

  /// No description provided for @discardHint.
  ///
  /// In en, this message translates to:
  /// **'Your checks will be lost. Plan progress will stay the same.'**
  String get discardHint;

  /// No description provided for @confirmCancel.
  ///
  /// In en, this message translates to:
  /// **'Discard workout'**
  String get confirmCancel;

  /// No description provided for @continueEditing.
  ///
  /// In en, this message translates to:
  /// **'Back to workout'**
  String get continueEditing;

  /// No description provided for @progressQuestion.
  ///
  /// In en, this message translates to:
  /// **'What comes next?'**
  String get progressQuestion;

  /// No description provided for @keepProgress.
  ///
  /// In en, this message translates to:
  /// **'Keep original order'**
  String get keepProgress;

  /// No description provided for @adjustProgress.
  ///
  /// In en, this message translates to:
  /// **'Continue from today'**
  String get adjustProgress;

  /// No description provided for @zeroHint.
  ///
  /// In en, this message translates to:
  /// **'Check off at least one exercise to finish, or cancel the workout.'**
  String get zeroHint;
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();

  @override
  Future<Strings> load(Locale locale) {
    return SynchronousFuture<Strings>(lookupStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_StringsDelegate old) => false;
}

Strings lookupStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return StringsEn();
    case 'zh':
      return StringsZh();
  }

  throw FlutterError(
    'Strings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
