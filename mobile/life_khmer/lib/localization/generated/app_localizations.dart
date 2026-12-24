import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_km.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('km'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'LifeKhmer'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Personal Health & Smart Nutrition'**
  String get appTagline;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get navHealth;

  /// No description provided for @navNutrition.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get navNutrition;

  /// No description provided for @navScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get navScan;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @onboardingFeature1.
  ///
  /// In en, this message translates to:
  /// **'Search Cambodian foods and nutrition facts'**
  String get onboardingFeature1;

  /// No description provided for @onboardingFeature2.
  ///
  /// In en, this message translates to:
  /// **'Track meals, vitals, medications and symptoms'**
  String get onboardingFeature2;

  /// No description provided for @onboardingFeature3.
  ///
  /// In en, this message translates to:
  /// **'Scan dishes with AI for quick nutrition estimates'**
  String get onboardingFeature3;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @guestWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to LifeKhmer'**
  String get guestWelcomeTitle;

  /// No description provided for @guestWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore Cambodian nutrition, food catalog, and health tools.'**
  String get guestWelcomeSubtitle;

  /// No description provided for @guestExploreButton.
  ///
  /// In en, this message translates to:
  /// **'Explore as Guest'**
  String get guestExploreButton;

  /// No description provided for @guestLoginPrompt.
  ///
  /// In en, this message translates to:
  /// **'Have an account? Sign in'**
  String get guestLoginPrompt;

  /// No description provided for @guestModeBanner.
  ///
  /// In en, this message translates to:
  /// **'You are exploring in Guest Mode.'**
  String get guestModeBanner;

  /// No description provided for @guestSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign In to Save'**
  String get guestSignInAction;

  /// No description provided for @guestAuthRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Required'**
  String get guestAuthRequiredTitle;

  /// No description provided for @guestAuthRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'Create an account or sign in to save your personal health records, log meals, and track medications.'**
  String get guestAuthRequiredBody;

  /// No description provided for @guestContinueExploring.
  ///
  /// In en, this message translates to:
  /// **'Continue Exploring'**
  String get guestContinueExploring;

  /// No description provided for @guestHealthTips.
  ///
  /// In en, this message translates to:
  /// **'Health Tips'**
  String get guestHealthTips;

  /// No description provided for @guestFeatureCatalogTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore the Food Catalog'**
  String get guestFeatureCatalogTitle;

  /// No description provided for @guestFeatureCatalogBody.
  ///
  /// In en, this message translates to:
  /// **'Browse Cambodian dishes and nutrition facts without an account.'**
  String get guestFeatureCatalogBody;

  /// No description provided for @guestFeatureHealthTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal Health Tools'**
  String get guestFeatureHealthTitle;

  /// No description provided for @guestFeatureHealthBody.
  ///
  /// In en, this message translates to:
  /// **'Create an account to log meals, vitals, medications, appointments, and symptoms.'**
  String get guestFeatureHealthBody;

  /// No description provided for @guestExploreCatalog.
  ///
  /// In en, this message translates to:
  /// **'Browse Foods'**
  String get guestExploreCatalog;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authSignUp.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authSignUp;

  /// No description provided for @authFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get authFullName;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authDateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get authDateOfBirth;

  /// No description provided for @authAlreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign In'**
  String get authAlreadyHaveAccount;

  /// No description provided for @authDontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Create one'**
  String get authDontHaveAccount;

  /// No description provided for @authSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get authSignOut;

  /// No description provided for @authSignOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out?'**
  String get authSignOutConfirm;

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get authWelcomeBack;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your health records.'**
  String get authSignInSubtitle;

  /// No description provided for @authCreateAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Join LifeKhmer to start tracking your health.'**
  String get authCreateAccountSubtitle;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authResetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get authResetPassword;

  /// No description provided for @authResetPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we will send reset instructions if an account exists.'**
  String get authResetPasswordSubtitle;

  /// No description provided for @authSendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Instructions'**
  String get authSendResetLink;

  /// No description provided for @authResetSent.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for that email, reset instructions have been sent.'**
  String get authResetSent;

  /// No description provided for @authResetToken.
  ///
  /// In en, this message translates to:
  /// **'Reset Token'**
  String get authResetToken;

  /// No description provided for @authNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get authNewPassword;

  /// No description provided for @authResetSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password reset successfully. Please sign in with your new password.'**
  String get authResetSuccess;

  /// No description provided for @authBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get authBackToSignIn;

  /// No description provided for @authEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get authEmailRequired;

  /// No description provided for @authEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get authEmailInvalid;

  /// No description provided for @authPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get authPasswordRequired;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get authPasswordTooShort;

  /// No description provided for @authFullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Full name is required'**
  String get authFullNameRequired;

  /// No description provided for @authTokenRequired.
  ///
  /// In en, this message translates to:
  /// **'Reset token is required'**
  String get authTokenRequired;

  /// No description provided for @authPasswordMinHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get authPasswordMinHint;

  /// No description provided for @authContinueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get authContinueAsGuest;

  /// No description provided for @dashGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get dashGreeting;

  /// No description provided for @dashDailyCalories.
  ///
  /// In en, this message translates to:
  /// **'Daily Calories'**
  String get dashDailyCalories;

  /// No description provided for @dashTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get dashTarget;

  /// No description provided for @dashConsumed.
  ///
  /// In en, this message translates to:
  /// **'Consumed'**
  String get dashConsumed;

  /// No description provided for @dashRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get dashRemaining;

  /// No description provided for @dashMacros.
  ///
  /// In en, this message translates to:
  /// **'Macronutrients'**
  String get dashMacros;

  /// No description provided for @dashProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get dashProtein;

  /// No description provided for @dashCarbs.
  ///
  /// In en, this message translates to:
  /// **'Carbohydrates'**
  String get dashCarbs;

  /// No description provided for @dashFat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get dashFat;

  /// No description provided for @dashLatestVitals.
  ///
  /// In en, this message translates to:
  /// **'Latest Health Measurements'**
  String get dashLatestVitals;

  /// No description provided for @dashUpcomingAppointments.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Appointments'**
  String get dashUpcomingAppointments;

  /// No description provided for @dashActiveMeds.
  ///
  /// In en, this message translates to:
  /// **'Active Medications'**
  String get dashActiveMeds;

  /// No description provided for @dashQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get dashQuickActions;

  /// No description provided for @dashNoRecordsYet.
  ///
  /// In en, this message translates to:
  /// **'No measurements recorded yet.'**
  String get dashNoRecordsYet;

  /// No description provided for @dashToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dashToday;

  /// No description provided for @dashViewDiary.
  ///
  /// In en, this message translates to:
  /// **'View Diary'**
  String get dashViewDiary;

  /// No description provided for @dashViewHealth.
  ///
  /// In en, this message translates to:
  /// **'Health History'**
  String get dashViewHealth;

  /// No description provided for @dashViewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get dashViewAll;

  /// No description provided for @dashSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get dashSettings;

  /// No description provided for @dashLogMeal.
  ///
  /// In en, this message translates to:
  /// **'Log Meal'**
  String get dashLogMeal;

  /// No description provided for @dashScanFood.
  ///
  /// In en, this message translates to:
  /// **'Scan Food'**
  String get dashScanFood;

  /// No description provided for @dashAddMeasurement.
  ///
  /// In en, this message translates to:
  /// **'Add Measurement'**
  String get dashAddMeasurement;

  /// No description provided for @dashLogSymptom.
  ///
  /// In en, this message translates to:
  /// **'Log Symptom'**
  String get dashLogSymptom;

  /// No description provided for @dashNoMealsYet.
  ///
  /// In en, this message translates to:
  /// **'No meals recorded yet.'**
  String get dashNoMealsYet;

  /// No description provided for @dashNoUpcomingAppointments.
  ///
  /// In en, this message translates to:
  /// **'No upcoming appointments.'**
  String get dashNoUpcomingAppointments;

  /// No description provided for @dashMoreTools.
  ///
  /// In en, this message translates to:
  /// **'More Tools'**
  String get dashMoreTools;

  /// No description provided for @dashMedications.
  ///
  /// In en, this message translates to:
  /// **'Medications'**
  String get dashMedications;

  /// No description provided for @dashAppointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get dashAppointments;

  /// No description provided for @dashSymptoms.
  ///
  /// In en, this message translates to:
  /// **'Symptoms'**
  String get dashSymptoms;

  /// No description provided for @dashExploreNutrition.
  ///
  /// In en, this message translates to:
  /// **'Explore Nutrition'**
  String get dashExploreNutrition;

  /// No description provided for @dashGuestToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'What you can do with an account'**
  String get dashGuestToolsTitle;

  /// No description provided for @dashSignInBanner.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save your progress and unlock all health tools.'**
  String get dashSignInBanner;

  /// No description provided for @healthTitle.
  ///
  /// In en, this message translates to:
  /// **'Health Tracking'**
  String get healthTitle;

  /// No description provided for @healthAddMeasurement.
  ///
  /// In en, this message translates to:
  /// **'Add Measurement'**
  String get healthAddMeasurement;

  /// No description provided for @healthTypeWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get healthTypeWeight;

  /// No description provided for @healthTypeHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get healthTypeHeight;

  /// No description provided for @healthTypeBloodPressure.
  ///
  /// In en, this message translates to:
  /// **'Blood Pressure'**
  String get healthTypeBloodPressure;

  /// No description provided for @healthTypeHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart Rate'**
  String get healthTypeHeartRate;

  /// No description provided for @healthTypeTemperature.
  ///
  /// In en, this message translates to:
  /// **'Body Temperature'**
  String get healthTypeTemperature;

  /// No description provided for @healthTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get healthTypeOther;

  /// No description provided for @healthValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get healthValue;

  /// No description provided for @healthDiastolic.
  ///
  /// In en, this message translates to:
  /// **'Diastolic (mmHg)'**
  String get healthDiastolic;

  /// No description provided for @healthSystolic.
  ///
  /// In en, this message translates to:
  /// **'Systolic (mmHg)'**
  String get healthSystolic;

  /// No description provided for @healthUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get healthUnit;

  /// No description provided for @healthNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get healthNotes;

  /// No description provided for @healthSave.
  ///
  /// In en, this message translates to:
  /// **'Save Measurement'**
  String get healthSave;

  /// No description provided for @healthHistory.
  ///
  /// In en, this message translates to:
  /// **'Measurement History'**
  String get healthHistory;

  /// No description provided for @healthHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No measurements recorded yet.'**
  String get healthHistoryEmpty;

  /// No description provided for @healthRecordedAt.
  ///
  /// In en, this message translates to:
  /// **'Recorded at'**
  String get healthRecordedAt;

  /// No description provided for @healthDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete measurement?'**
  String get healthDeleteTitle;

  /// No description provided for @healthDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'This measurement will be permanently deleted.'**
  String get healthDeleteConfirm;

  /// No description provided for @healthSaveSuccess.
  ///
  /// In en, this message translates to:
  /// **'Measurement saved.'**
  String get healthSaveSuccess;

  /// No description provided for @healthTrendSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Latest readings and trends'**
  String get healthTrendSubtitle;

  /// No description provided for @healthLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get healthLatest;

  /// No description provided for @healthTrend.
  ///
  /// In en, this message translates to:
  /// **'Trend'**
  String get healthTrend;

  /// No description provided for @healthNoChartData.
  ///
  /// In en, this message translates to:
  /// **'Add measurements to see trends.'**
  String get healthNoChartData;

  /// No description provided for @healthValueRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid value'**
  String get healthValueRequired;

  /// No description provided for @healthSecondaryValueRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid diastolic value'**
  String get healthSecondaryValueRequired;

  /// No description provided for @healthSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Recorded time'**
  String get healthSelectDate;

  /// No description provided for @nutritionTitle.
  ///
  /// In en, this message translates to:
  /// **'Nutrition Diary'**
  String get nutritionTitle;

  /// No description provided for @nutritionCatalog.
  ///
  /// In en, this message translates to:
  /// **'Food Catalog'**
  String get nutritionCatalog;

  /// No description provided for @nutritionCatalogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse Cambodian dishes and nutrition per 100 g.'**
  String get nutritionCatalogSubtitle;

  /// No description provided for @nutritionSearchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search Cambodian foods...'**
  String get nutritionSearchPlaceholder;

  /// No description provided for @nutritionSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search foods'**
  String get nutritionSearchLabel;

  /// No description provided for @nutritionAddToDiary.
  ///
  /// In en, this message translates to:
  /// **'Add to Diary'**
  String get nutritionAddToDiary;

  /// No description provided for @nutritionMealType.
  ///
  /// In en, this message translates to:
  /// **'Meal Type'**
  String get nutritionMealType;

  /// No description provided for @nutritionBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get nutritionBreakfast;

  /// No description provided for @nutritionLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get nutritionLunch;

  /// No description provided for @nutritionDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get nutritionDinner;

  /// No description provided for @nutritionSnack.
  ///
  /// In en, this message translates to:
  /// **'Snack'**
  String get nutritionSnack;

  /// No description provided for @nutritionPortionGrams.
  ///
  /// In en, this message translates to:
  /// **'Portion (grams)'**
  String get nutritionPortionGrams;

  /// No description provided for @nutritionCalories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get nutritionCalories;

  /// No description provided for @nutritionSugar.
  ///
  /// In en, this message translates to:
  /// **'Sugar'**
  String get nutritionSugar;

  /// No description provided for @nutritionSaveMeal.
  ///
  /// In en, this message translates to:
  /// **'Record Meal'**
  String get nutritionSaveMeal;

  /// No description provided for @nutritionPer100g.
  ///
  /// In en, this message translates to:
  /// **'per 100 g'**
  String get nutritionPer100g;

  /// No description provided for @nutritionNoFoods.
  ///
  /// In en, this message translates to:
  /// **'No foods found.'**
  String get nutritionNoFoods;

  /// No description provided for @nutritionFoodDetails.
  ///
  /// In en, this message translates to:
  /// **'Food Details'**
  String get nutritionFoodDetails;

  /// No description provided for @nutritionDiary.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Diary'**
  String get nutritionDiary;

  /// No description provided for @nutritionDiarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track meals and daily nutrient totals.'**
  String get nutritionDiarySubtitle;

  /// No description provided for @nutritionNoMealsToday.
  ///
  /// In en, this message translates to:
  /// **'No meals recorded for this day.'**
  String get nutritionNoMealsToday;

  /// No description provided for @nutritionPortionInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a portion greater than 0.'**
  String get nutritionPortionInvalid;

  /// No description provided for @nutritionSelectMealType.
  ///
  /// In en, this message translates to:
  /// **'Select meal type'**
  String get nutritionSelectMealType;

  /// No description provided for @nutritionMealLogged.
  ///
  /// In en, this message translates to:
  /// **'Meal recorded.'**
  String get nutritionMealLogged;

  /// No description provided for @nutritionFoodRequired.
  ///
  /// In en, this message translates to:
  /// **'Please select a food.'**
  String get nutritionFoodRequired;

  /// No description provided for @nutritionNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get nutritionNoteOptional;

  /// No description provided for @nutritionDailySummary.
  ///
  /// In en, this message translates to:
  /// **'Daily Summary'**
  String get nutritionDailySummary;

  /// No description provided for @nutritionDeleteMealTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete meal?'**
  String get nutritionDeleteMealTitle;

  /// No description provided for @nutritionDeleteMealConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this meal from your diary?'**
  String get nutritionDeleteMealConfirm;

  /// No description provided for @nutritionMealDetails.
  ///
  /// In en, this message translates to:
  /// **'Meal Details'**
  String get nutritionMealDetails;

  /// No description provided for @nutritionViewFood.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get nutritionViewFood;

  /// No description provided for @nutritionPerServing.
  ///
  /// In en, this message translates to:
  /// **'Per serving'**
  String get nutritionPerServing;

  /// No description provided for @nutritionEstimatedPortion.
  ///
  /// In en, this message translates to:
  /// **'Estimated portion (g)'**
  String get nutritionEstimatedPortion;

  /// No description provided for @nutritionCustomName.
  ///
  /// In en, this message translates to:
  /// **'Custom food name (optional)'**
  String get nutritionCustomName;

  /// No description provided for @nutritionOfflineCache.
  ///
  /// In en, this message translates to:
  /// **'Showing saved foods.'**
  String get nutritionOfflineCache;

  /// No description provided for @nutritionLoggedAt.
  ///
  /// In en, this message translates to:
  /// **'Logged at'**
  String get nutritionLoggedAt;

  /// No description provided for @nutritionSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get nutritionSelectDate;

  /// No description provided for @scanTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Food Scanner'**
  String get scanTitle;

  /// No description provided for @scanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Photograph any Cambodian dish for instant nutritional estimates.'**
  String get scanSubtitle;

  /// No description provided for @scanCamera.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get scanCamera;

  /// No description provided for @scanGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get scanGallery;

  /// No description provided for @scanAnalyzing.
  ///
  /// In en, this message translates to:
  /// **'Analyzing food with AI...'**
  String get scanAnalyzing;

  /// No description provided for @scanConfidence.
  ///
  /// In en, this message translates to:
  /// **'Confidence'**
  String get scanConfidence;

  /// No description provided for @scanEstimatedNutrition.
  ///
  /// In en, this message translates to:
  /// **'Estimated Nutrition'**
  String get scanEstimatedNutrition;

  /// No description provided for @scanDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI estimates are for nutritional guidance and not medical diagnosis.'**
  String get scanDisclaimer;

  /// No description provided for @scanConfirmAndSave.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Add to Diary'**
  String get scanConfirmAndSave;

  /// No description provided for @scanImageRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose or take a photo first.'**
  String get scanImageRequired;

  /// No description provided for @scanChangeImage.
  ///
  /// In en, this message translates to:
  /// **'Change Image'**
  String get scanChangeImage;

  /// No description provided for @scanResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Analysis Result'**
  String get scanResultTitle;

  /// No description provided for @scanRetry.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get scanRetry;

  /// No description provided for @scanConfirmPortion.
  ///
  /// In en, this message translates to:
  /// **'Confirm Portion (g)'**
  String get scanConfirmPortion;

  /// No description provided for @scanSaveMeal.
  ///
  /// In en, this message translates to:
  /// **'Save Meal'**
  String get scanSaveMeal;

  /// No description provided for @scanSaveSuccess.
  ///
  /// In en, this message translates to:
  /// **'Meal saved from scan.'**
  String get scanSaveSuccess;

  /// No description provided for @scanErrorConfig.
  ///
  /// In en, this message translates to:
  /// **'AI scanning is not configured. Please try again later.'**
  String get scanErrorConfig;

  /// No description provided for @scanStartOver.
  ///
  /// In en, this message translates to:
  /// **'Scan Another'**
  String get scanStartOver;

  /// No description provided for @scanSelectMealType.
  ///
  /// In en, this message translates to:
  /// **'Select meal type'**
  String get scanSelectMealType;

  /// No description provided for @scanChooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose Image'**
  String get scanChooseImage;

  /// No description provided for @scanCustomFoodName.
  ///
  /// In en, this message translates to:
  /// **'Custom food name (optional)'**
  String get scanCustomFoodName;

  /// No description provided for @scanMealNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get scanMealNotes;

  /// No description provided for @medTitle.
  ///
  /// In en, this message translates to:
  /// **'Medications'**
  String get medTitle;

  /// No description provided for @medAdd.
  ///
  /// In en, this message translates to:
  /// **'Add Medication'**
  String get medAdd;

  /// No description provided for @medName.
  ///
  /// In en, this message translates to:
  /// **'Medication Name'**
  String get medName;

  /// No description provided for @medDosage.
  ///
  /// In en, this message translates to:
  /// **'Dosage (e.g. 500mg)'**
  String get medDosage;

  /// No description provided for @medFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency (e.g. Once daily)'**
  String get medFrequency;

  /// No description provided for @medInstructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions (e.g. After meals)'**
  String get medInstructions;

  /// No description provided for @medStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get medStartDate;

  /// No description provided for @medEndDate.
  ///
  /// In en, this message translates to:
  /// **'End Date (optional)'**
  String get medEndDate;

  /// No description provided for @medLogTaken.
  ///
  /// In en, this message translates to:
  /// **'Mark as Taken'**
  String get medLogTaken;

  /// No description provided for @medNoActive.
  ///
  /// In en, this message translates to:
  /// **'No active medications.'**
  String get medNoActive;

  /// No description provided for @medActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get medActiveBadge;

  /// No description provided for @medInactiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get medInactiveBadge;

  /// No description provided for @medLogSuccess.
  ///
  /// In en, this message translates to:
  /// **'Medication marked as taken.'**
  String get medLogSuccess;

  /// No description provided for @medDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this medication and its schedule?'**
  String get medDeleteConfirm;

  /// No description provided for @medDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete medication?'**
  String get medDeleteTitle;

  /// No description provided for @medNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Medication name is required'**
  String get medNameRequired;

  /// No description provided for @medDosageRequired.
  ///
  /// In en, this message translates to:
  /// **'Dosage is required'**
  String get medDosageRequired;

  /// No description provided for @medFrequencyRequired.
  ///
  /// In en, this message translates to:
  /// **'Frequency is required'**
  String get medFrequencyRequired;

  /// No description provided for @medStartRequired.
  ///
  /// In en, this message translates to:
  /// **'Start date is required'**
  String get medStartRequired;

  /// No description provided for @medLogsTitle.
  ///
  /// In en, this message translates to:
  /// **'Medication History'**
  String get medLogsTitle;

  /// No description provided for @medNoLogs.
  ///
  /// In en, this message translates to:
  /// **'No medication logs yet.'**
  String get medNoLogs;

  /// No description provided for @medTakenAt.
  ///
  /// In en, this message translates to:
  /// **'Taken at'**
  String get medTakenAt;

  /// No description provided for @medStatusTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get medStatusTaken;

  /// No description provided for @medStatusMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get medStatusMissed;

  /// No description provided for @medStatusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get medStatusSkipped;

  /// No description provided for @medCreateSuccess.
  ///
  /// In en, this message translates to:
  /// **'Medication added.'**
  String get medCreateSuccess;

  /// No description provided for @medToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Medications'**
  String get medToday;

  /// No description provided for @apptTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get apptTitle;

  /// No description provided for @apptSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule Appointment'**
  String get apptSchedule;

  /// No description provided for @apptDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor / Specialist'**
  String get apptDoctor;

  /// No description provided for @apptFacility.
  ///
  /// In en, this message translates to:
  /// **'Hospital / Clinic'**
  String get apptFacility;

  /// No description provided for @apptTime.
  ///
  /// In en, this message translates to:
  /// **'Date & Time'**
  String get apptTime;

  /// No description provided for @apptPurpose.
  ///
  /// In en, this message translates to:
  /// **'Purpose'**
  String get apptPurpose;

  /// No description provided for @apptCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel Appointment'**
  String get apptCancel;

  /// No description provided for @apptNoUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming appointments.'**
  String get apptNoUpcoming;

  /// No description provided for @apptUpcomingTab.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get apptUpcomingTab;

  /// No description provided for @apptPastTab.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get apptPastTab;

  /// No description provided for @apptNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get apptNotes;

  /// No description provided for @apptReminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder (minutes before)'**
  String get apptReminderLabel;

  /// No description provided for @apptStatusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get apptStatusScheduled;

  /// No description provided for @apptStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get apptStatusCancelled;

  /// No description provided for @apptStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get apptStatusCompleted;

  /// No description provided for @apptDoctorRequired.
  ///
  /// In en, this message translates to:
  /// **'Doctor or specialist is required'**
  String get apptDoctorRequired;

  /// No description provided for @apptFacilityRequired.
  ///
  /// In en, this message translates to:
  /// **'Healthcare facility is required'**
  String get apptFacilityRequired;

  /// No description provided for @apptPurposeRequired.
  ///
  /// In en, this message translates to:
  /// **'Purpose is required'**
  String get apptPurposeRequired;

  /// No description provided for @apptTimeFuture.
  ///
  /// In en, this message translates to:
  /// **'Choose a future date and time'**
  String get apptTimeFuture;

  /// No description provided for @apptCreateSuccess.
  ///
  /// In en, this message translates to:
  /// **'Appointment scheduled.'**
  String get apptCreateSuccess;

  /// No description provided for @apptCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel appointment?'**
  String get apptCancelTitle;

  /// No description provided for @apptCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'This appointment will be marked as cancelled.'**
  String get apptCancelConfirm;

  /// No description provided for @apptCancelSuccess.
  ///
  /// In en, this message translates to:
  /// **'Appointment cancelled.'**
  String get apptCancelSuccess;

  /// No description provided for @apptNoPast.
  ///
  /// In en, this message translates to:
  /// **'No past appointments.'**
  String get apptNoPast;

  /// No description provided for @apptSelectDateTime.
  ///
  /// In en, this message translates to:
  /// **'Select date & time'**
  String get apptSelectDateTime;

  /// No description provided for @apptChangeDateTime.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get apptChangeDateTime;

  /// No description provided for @symptomTitle.
  ///
  /// In en, this message translates to:
  /// **'Symptom Tracking'**
  String get symptomTitle;

  /// No description provided for @symptomLog.
  ///
  /// In en, this message translates to:
  /// **'Log Symptom'**
  String get symptomLog;

  /// No description provided for @symptomName.
  ///
  /// In en, this message translates to:
  /// **'Symptom Name'**
  String get symptomName;

  /// No description provided for @symptomSeverity.
  ///
  /// In en, this message translates to:
  /// **'Severity (1 - 10)'**
  String get symptomSeverity;

  /// No description provided for @symptomSeverityMild.
  ///
  /// In en, this message translates to:
  /// **'Mild'**
  String get symptomSeverityMild;

  /// No description provided for @symptomSeverityModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get symptomSeverityModerate;

  /// No description provided for @symptomSeveritySevere.
  ///
  /// In en, this message translates to:
  /// **'Severe'**
  String get symptomSeveritySevere;

  /// No description provided for @symptomNoRecords.
  ///
  /// In en, this message translates to:
  /// **'No symptoms recorded.'**
  String get symptomNoRecords;

  /// No description provided for @symptomNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get symptomNotes;

  /// No description provided for @symptomRecordedAt.
  ///
  /// In en, this message translates to:
  /// **'When did it occur?'**
  String get symptomRecordedAt;

  /// No description provided for @symptomNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Symptom name is required'**
  String get symptomNameRequired;

  /// No description provided for @symptomSeverityRequired.
  ///
  /// In en, this message translates to:
  /// **'Severity is required'**
  String get symptomSeverityRequired;

  /// No description provided for @symptomRecordedAtRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a date and time'**
  String get symptomRecordedAtRequired;

  /// No description provided for @symptomSaveSuccess.
  ///
  /// In en, this message translates to:
  /// **'Symptom recorded.'**
  String get symptomSaveSuccess;

  /// No description provided for @symptomDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete symptom record?'**
  String get symptomDeleteTitle;

  /// No description provided for @symptomDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'This symptom record will be permanently deleted.'**
  String get symptomDeleteConfirm;

  /// No description provided for @symptomHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Recent symptom records'**
  String get symptomHistorySubtitle;

  /// No description provided for @symptomSelectDateTime.
  ///
  /// In en, this message translates to:
  /// **'Select date & time'**
  String get symptomSelectDateTime;

  /// No description provided for @symptomLoggedAt.
  ///
  /// In en, this message translates to:
  /// **'Recorded at'**
  String get symptomLoggedAt;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage your personal health details'**
  String get profileSubtitle;

  /// No description provided for @profileEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get profileEditTitle;

  /// No description provided for @profileGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get profileGender;

  /// No description provided for @profileGenderOptional.
  ///
  /// In en, this message translates to:
  /// **'Gender (optional)'**
  String get profileGenderOptional;

  /// No description provided for @profileHeight.
  ///
  /// In en, this message translates to:
  /// **'Height (cm)'**
  String get profileHeight;

  /// No description provided for @profileWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get profileWeight;

  /// No description provided for @profilePreferredLanguage.
  ///
  /// In en, this message translates to:
  /// **'Preferred Language'**
  String get profilePreferredLanguage;

  /// No description provided for @profileSaveSuccess.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get profileSaveSuccess;

  /// No description provided for @profileInvalidHeight.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid height'**
  String get profileInvalidHeight;

  /// No description provided for @profileInvalidWeight.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid weight'**
  String get profileInvalidWeight;

  /// No description provided for @profileAccountSection.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get profileAccountSection;

  /// No description provided for @profileHealthSection.
  ///
  /// In en, this message translates to:
  /// **'Health Details'**
  String get profileHealthSection;

  /// No description provided for @profileNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get profileNotSet;

  /// No description provided for @profileSelectDob.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get profileSelectDob;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Language, appearance, and app information'**
  String get settingsSubtitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @settingsLanguageKm.
  ///
  /// In en, this message translates to:
  /// **'Khmer (ភាសាខ្មែរ)'**
  String get settingsLanguageKm;

  /// No description provided for @settingsLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the app display language'**
  String get settingsLanguageSubtitle;

  /// No description provided for @settingsLanguageChanged.
  ///
  /// In en, this message translates to:
  /// **'Language updated.'**
  String get settingsLanguageChanged;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light Mode'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose light, dark, or system theme'**
  String get settingsThemeSubtitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About LifeKhmer'**
  String get settingsAbout;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'LifeKhmer helps Cambodians manage nutrition and health.'**
  String get settingsAboutSubtitle;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Data Security'**
  String get settingsPrivacy;

  /// No description provided for @settingsPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Your health records are protected with authenticated requests. Sensitive tokens are stored in secure device storage and cleared on sign out.'**
  String get settingsPrivacyBody;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version 1.0.0'**
  String get settingsVersion;

  /// No description provided for @settingsGuestNote.
  ///
  /// In en, this message translates to:
  /// **'Settings are available in guest mode too.'**
  String get settingsGuestNote;

  /// No description provided for @settingsServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsServer;

  /// No description provided for @settingsServerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Backend address used by the app'**
  String get settingsServerSubtitle;

  /// No description provided for @settingsServerUrl.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get settingsServerUrl;

  /// No description provided for @settingsServerUrlHint.
  ///
  /// In en, this message translates to:
  /// **'http://192.168.1.10:8090/api/v1/'**
  String get settingsServerUrlHint;

  /// No description provided for @settingsServerUrlHelp.
  ///
  /// In en, this message translates to:
  /// **'Use your computer\'s LAN IP on the same Wi-Fi, or your deployed HTTPS URL. On an Android emulator, 10.0.2.2 reaches your computer.'**
  String get settingsServerUrlHelp;

  /// No description provided for @settingsServerUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid http:// or https:// URL'**
  String get settingsServerUrlInvalid;

  /// No description provided for @settingsServerUrlSaved.
  ///
  /// In en, this message translates to:
  /// **'Server address updated.'**
  String get settingsServerUrlSaved;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get commonLoading;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get commonError;

  /// No description provided for @commonSuccess.
  ///
  /// In en, this message translates to:
  /// **'Operation completed successfully.'**
  String get commonSuccess;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonNext;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @commonRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get commonRequired;

  /// No description provided for @commonOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get commonOptional;

  /// No description provided for @commonOffline.
  ///
  /// In en, this message translates to:
  /// **'You appear to be offline.'**
  String get commonOffline;

  /// No description provided for @commonNoData.
  ///
  /// In en, this message translates to:
  /// **'No data available.'**
  String get commonNoData;

  /// No description provided for @commonKcal.
  ///
  /// In en, this message translates to:
  /// **'kcal'**
  String get commonKcal;

  /// No description provided for @commonGrams.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get commonGrams;

  /// No description provided for @commonSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get commonSelectDate;

  /// No description provided for @commonSelectTime.
  ///
  /// In en, this message translates to:
  /// **'Select time'**
  String get commonSelectTime;

  /// No description provided for @commonToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get commonToday;

  /// No description provided for @commonDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDeleteTitle;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect. Check your internet connection.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Please try again.'**
  String get errorTimeout;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to continue.'**
  String get errorUnauthorized;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to do that.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'The requested item was not found.'**
  String get errorNotFound;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'Please check your input and try again.'**
  String get errorValidation;

  /// No description provided for @errorConflict.
  ///
  /// In en, this message translates to:
  /// **'This already exists.'**
  String get errorConflict;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'The server could not complete the request. Please try again.'**
  String get errorServer;

  /// No description provided for @errorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This service is temporarily unavailable. Please try again later.'**
  String get errorUnavailable;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnknown;

  /// No description provided for @healthMeasurementType.
  ///
  /// In en, this message translates to:
  /// **'Measurement Type'**
  String get healthMeasurementType;

  /// No description provided for @authSignOutAll.
  ///
  /// In en, this message translates to:
  /// **'Sign Out From All Devices'**
  String get authSignOutAll;

  /// No description provided for @nutritionMeals.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get nutritionMeals;

  /// No description provided for @scanAnalyze.
  ///
  /// In en, this message translates to:
  /// **'Analyze Food'**
  String get scanAnalyze;

  /// No description provided for @nutritionAddFood.
  ///
  /// In en, this message translates to:
  /// **'Add Food'**
  String get nutritionAddFood;

  /// No description provided for @nutritionAddFoodSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Log any food and its sugar'**
  String get nutritionAddFoodSubtitle;

  /// No description provided for @nutritionLogFoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Your Food'**
  String get nutritionLogFoodTitle;

  /// No description provided for @nutritionFoodName.
  ///
  /// In en, this message translates to:
  /// **'Food name'**
  String get nutritionFoodName;

  /// No description provided for @nutritionFoodNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a food name'**
  String get nutritionFoodNameRequired;

  /// No description provided for @nutritionSugarGrams.
  ///
  /// In en, this message translates to:
  /// **'Sugar (g)'**
  String get nutritionSugarGrams;

  /// No description provided for @nutritionSugarInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter sugar grams (0 or more)'**
  String get nutritionSugarInvalid;

  /// No description provided for @nutritionMoreNutrition.
  ///
  /// In en, this message translates to:
  /// **'More nutrition (optional)'**
  String get nutritionMoreNutrition;

  /// No description provided for @nutritionPortionGramsOptional.
  ///
  /// In en, this message translates to:
  /// **'Portion (g)'**
  String get nutritionPortionGramsOptional;

  /// No description provided for @nutritionCaloriesOptional.
  ///
  /// In en, this message translates to:
  /// **'Calories (kcal)'**
  String get nutritionCaloriesOptional;

  /// No description provided for @nutritionProteinOptional.
  ///
  /// In en, this message translates to:
  /// **'Protein (g)'**
  String get nutritionProteinOptional;

  /// No description provided for @nutritionCarbsOptional.
  ///
  /// In en, this message translates to:
  /// **'Carbohydrates (g)'**
  String get nutritionCarbsOptional;

  /// No description provided for @nutritionFatOptional.
  ///
  /// In en, this message translates to:
  /// **'Fat (g)'**
  String get nutritionFatOptional;

  /// No description provided for @nutritionFiberOptional.
  ///
  /// In en, this message translates to:
  /// **'Fiber (g)'**
  String get nutritionFiberOptional;

  /// No description provided for @nutritionCustomMealSaved.
  ///
  /// In en, this message translates to:
  /// **'Food added to your diary.'**
  String get nutritionCustomMealSaved;

  /// No description provided for @nutritionDailySugar.
  ///
  /// In en, this message translates to:
  /// **'Daily Sugar'**
  String get nutritionDailySugar;

  /// No description provided for @nutritionSugarConsumed.
  ///
  /// In en, this message translates to:
  /// **'Consumed'**
  String get nutritionSugarConsumed;

  /// No description provided for @nutritionSugarLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily limit'**
  String get nutritionSugarLimit;

  /// No description provided for @nutritionSugarRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get nutritionSugarRemaining;

  /// No description provided for @nutritionSugarOver.
  ///
  /// In en, this message translates to:
  /// **'Over limit'**
  String get nutritionSugarOver;

  /// No description provided for @nutritionEditSugarLimit.
  ///
  /// In en, this message translates to:
  /// **'Edit daily sugar limit'**
  String get nutritionEditSugarLimit;

  /// No description provided for @nutritionSugarLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily sugar limit (g)'**
  String get nutritionSugarLimitLabel;

  /// No description provided for @nutritionSugarLimitInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a sugar limit greater than 0'**
  String get nutritionSugarLimitInvalid;

  /// No description provided for @nutritionSugarLimitSaved.
  ///
  /// In en, this message translates to:
  /// **'Daily sugar limit updated.'**
  String get nutritionSugarLimitSaved;

  /// No description provided for @profileDailySugarLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily Sugar Limit (g)'**
  String get profileDailySugarLimit;

  /// No description provided for @profileInvalidSugarLimit.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid sugar limit'**
  String get profileInvalidSugarLimit;

  /// No description provided for @scanAddManually.
  ///
  /// In en, this message translates to:
  /// **'Or add food manually'**
  String get scanAddManually;

  /// No description provided for @scanVitaminsTitle.
  ///
  /// In en, this message translates to:
  /// **'Vitamins & Minerals'**
  String get scanVitaminsTitle;

  /// No description provided for @scanNoVitamins.
  ///
  /// In en, this message translates to:
  /// **'No detailed vitamin data was returned.'**
  String get scanNoVitamins;

  /// No description provided for @scanRecommendationTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Health Guidance'**
  String get scanRecommendationTitle;

  /// No description provided for @scanRecommendationGood.
  ///
  /// In en, this message translates to:
  /// **'Good choice'**
  String get scanRecommendationGood;

  /// No description provided for @scanRecommendationModerate.
  ///
  /// In en, this message translates to:
  /// **'Eat in moderation'**
  String get scanRecommendationModerate;

  /// No description provided for @scanRecommendationLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit / eat less'**
  String get scanRecommendationLimit;

  /// No description provided for @profileFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Members'**
  String get profileFamilyTitle;

  /// No description provided for @profileFamilySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add family members and track their health'**
  String get profileFamilySubtitle;

  /// No description provided for @familyTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Members'**
  String get familyTitle;

  /// No description provided for @familySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage and track your family\'s health'**
  String get familySubtitle;

  /// No description provided for @familyAdd.
  ///
  /// In en, this message translates to:
  /// **'Add Family Member'**
  String get familyAdd;

  /// No description provided for @familyEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit Family Member'**
  String get familyEdit;

  /// No description provided for @familyMemberDetails.
  ///
  /// In en, this message translates to:
  /// **'Family Member Health'**
  String get familyMemberDetails;

  /// No description provided for @familyNoMembers.
  ///
  /// In en, this message translates to:
  /// **'No family members added yet.'**
  String get familyNoMembers;

  /// No description provided for @familyNoMembersBody.
  ///
  /// In en, this message translates to:
  /// **'Add a family member to start tracking their health measurements.'**
  String get familyNoMembersBody;

  /// No description provided for @familyName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get familyName;

  /// No description provided for @familyNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Full name is required'**
  String get familyNameRequired;

  /// No description provided for @familyRelationship.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get familyRelationship;

  /// No description provided for @familyRelationshipHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Spouse, Child, Parent'**
  String get familyRelationshipHint;

  /// No description provided for @familyRelationshipRequired.
  ///
  /// In en, this message translates to:
  /// **'Relationship is required'**
  String get familyRelationshipRequired;

  /// No description provided for @familyDobOptional.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth (optional)'**
  String get familyDobOptional;

  /// No description provided for @familyGenderOptional.
  ///
  /// In en, this message translates to:
  /// **'Gender (optional)'**
  String get familyGenderOptional;

  /// No description provided for @familySugarLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily Sugar Limit (g)'**
  String get familySugarLimit;

  /// No description provided for @familySugarLimitInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid sugar limit'**
  String get familySugarLimitInvalid;

  /// No description provided for @familySaveSuccess.
  ///
  /// In en, this message translates to:
  /// **'Family member saved.'**
  String get familySaveSuccess;

  /// No description provided for @familyUpdateSuccess.
  ///
  /// In en, this message translates to:
  /// **'Family member updated.'**
  String get familyUpdateSuccess;

  /// No description provided for @familyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove family member?'**
  String get familyDeleteTitle;

  /// No description provided for @familyDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'This will remove the member and their health measurements.'**
  String get familyDeleteConfirm;

  /// No description provided for @familyDeleteSuccess.
  ///
  /// In en, this message translates to:
  /// **'Family member removed.'**
  String get familyDeleteSuccess;

  /// No description provided for @familyLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest Health'**
  String get familyLatest;

  /// No description provided for @familyHistory.
  ///
  /// In en, this message translates to:
  /// **'Health History'**
  String get familyHistory;

  /// No description provided for @familyNoMeasurements.
  ///
  /// In en, this message translates to:
  /// **'No health measurements recorded yet.'**
  String get familyNoMeasurements;

  /// No description provided for @familyAddMeasurement.
  ///
  /// In en, this message translates to:
  /// **'Add Measurement'**
  String get familyAddMeasurement;

  /// No description provided for @familyRecordingForMember.
  ///
  /// In en, this message translates to:
  /// **'Recording measurement for a family member.'**
  String get familyRecordingForMember;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'AI rate limit reached. Free OpenRouter models allow about 20 requests per minute and 50 per day. Please wait and try again.'**
  String get errorRateLimited;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'km'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'km':
      return AppLocalizationsKm();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
