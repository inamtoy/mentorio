import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';
import 'app_localizations_uz.dart';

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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ru'), Locale('uz')];

  /// No description provided for @appTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mentorio'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xush kelibsiz'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Oʻquv markazingiz bergan maʼlumotlar bilan kiring'**
  String get loginSubtitle;

  /// No description provided for @loginIdLabel.
  ///
  /// In uz, this message translates to:
  /// **'Login ID'**
  String get loginIdLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In uz, this message translates to:
  /// **'Parol'**
  String get passwordLabel;

  /// No description provided for @showPassword.
  ///
  /// In uz, this message translates to:
  /// **'Parolni koʻrsatish'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In uz, this message translates to:
  /// **'Parolni yashirish'**
  String get hidePassword;

  /// No description provided for @signIn.
  ///
  /// In uz, this message translates to:
  /// **'Kirish'**
  String get signIn;

  /// No description provided for @forgotPassword.
  ///
  /// In uz, this message translates to:
  /// **'Parolni unutdingizmi?'**
  String get forgotPassword;

  /// No description provided for @sessionExpired.
  ///
  /// In uz, this message translates to:
  /// **'Sessiya muddati tugadi. Qaytadan kiring.'**
  String get sessionExpired;

  /// No description provided for @errorRequired.
  ///
  /// In uz, this message translates to:
  /// **'Bu maydonni toʻldiring'**
  String get errorRequired;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In uz, this message translates to:
  /// **'Login ID yoki parol notoʻgʻri'**
  String get errorInvalidCredentials;

  /// No description provided for @errorLockedOut.
  ///
  /// In uz, this message translates to:
  /// **'Urinishlar juda koʻp boʻldi. 30 daqiqadan soʻng qayta urinib koʻring yoki markaz administratoriga murojaat qiling.'**
  String get errorLockedOut;

  /// No description provided for @errorAccountInactive.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz faol emas. Markaz administratoriga murojaat qiling.'**
  String get errorAccountInactive;

  /// No description provided for @errorOffline.
  ///
  /// In uz, this message translates to:
  /// **'Internet aloqasi yoʻq. Ulanishni tekshirib, qayta urinib koʻring.'**
  String get errorOffline;

  /// No description provided for @errorTimeout.
  ///
  /// In uz, this message translates to:
  /// **'Server javob bermadi. Birozdan soʻng qayta urinib koʻring.'**
  String get errorTimeout;

  /// No description provided for @errorRateLimited.
  ///
  /// In uz, this message translates to:
  /// **'Soʻrovlar juda koʻp. Bir daqiqa kutib, qayta urinib koʻring.'**
  String get errorRateLimited;

  /// No description provided for @errorServer.
  ///
  /// In uz, this message translates to:
  /// **'Serverda xatolik yuz berdi. Birozdan soʻng qayta urinib koʻring.'**
  String get errorServer;

  /// No description provided for @errorForbidden.
  ///
  /// In uz, this message translates to:
  /// **'Bu amalni bajarishga ruxsatingiz yoʻq.'**
  String get errorForbidden;

  /// No description provided for @errorUnknown.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmagan xatolik yuz berdi. Qayta urinib koʻring.'**
  String get errorUnknown;

  /// No description provided for @unsupportedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ilova bu rol uchun emas'**
  String get unsupportedTitle;

  /// No description provided for @unsupportedBody.
  ///
  /// In uz, this message translates to:
  /// **'Mobil ilova oʻquvchi va oʻqituvchilar uchun. Bu rol uchun mentorio.uz saytidan foydalaning.'**
  String get unsupportedBody;

  /// No description provided for @openWebsite.
  ///
  /// In uz, this message translates to:
  /// **'mentorio.uz ni ochish'**
  String get openWebsite;

  /// No description provided for @useAnotherAccount.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa hisob bilan kirish'**
  String get useAnotherAccount;

  /// No description provided for @resetTitle.
  ///
  /// In uz, this message translates to:
  /// **'Parolni tiklash'**
  String get resetTitle;

  /// No description provided for @resetIntro.
  ///
  /// In uz, this message translates to:
  /// **'Login ID ni kiriting. Kodni Telegram bot orqali olasiz.'**
  String get resetIntro;

  /// No description provided for @resetContinue.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish'**
  String get resetContinue;

  /// No description provided for @resetOpenTelegram.
  ///
  /// In uz, this message translates to:
  /// **'Telegram botni ochish'**
  String get resetOpenTelegram;

  /// No description provided for @resetBotHint.
  ///
  /// In uz, this message translates to:
  /// **'Botni oching va «Start» ni bosing: bot 6 xonali kod yuboradi.'**
  String get resetBotHint;

  /// No description provided for @resetCodeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Telegramdagi kod'**
  String get resetCodeLabel;

  /// No description provided for @resetCodeInvalid.
  ///
  /// In uz, this message translates to:
  /// **'6 xonali kodni kiriting'**
  String get resetCodeInvalid;

  /// No description provided for @resetCodeWrong.
  ///
  /// In uz, this message translates to:
  /// **'Kod notoʻgʻri yoki muddati oʻtgan. Telegramdagi oxirgi kodni kiriting.'**
  String get resetCodeWrong;

  /// No description provided for @newPasswordLabel.
  ///
  /// In uz, this message translates to:
  /// **'Yangi parol'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In uz, this message translates to:
  /// **'Yangi parolni takrorlang'**
  String get confirmPasswordLabel;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In uz, this message translates to:
  /// **'Parollar mos emas'**
  String get passwordsDontMatch;

  /// No description provided for @passwordTooShort.
  ///
  /// In uz, this message translates to:
  /// **'Kamida 8 ta belgi boʻlsin'**
  String get passwordTooShort;

  /// No description provided for @resetSubmit.
  ///
  /// In uz, this message translates to:
  /// **'Parolni oʻzgartirish'**
  String get resetSubmit;

  /// No description provided for @resetExpiresIn.
  ///
  /// In uz, this message translates to:
  /// **'Kod {time} dan soʻng eskiradi'**
  String resetExpiresIn(String time);

  /// No description provided for @resetExpired.
  ///
  /// In uz, this message translates to:
  /// **'Kod muddati tugadi. Qaytadan boshlang.'**
  String get resetExpired;

  /// No description provided for @resetStartOver.
  ///
  /// In uz, this message translates to:
  /// **'Qaytadan boshlash'**
  String get resetStartOver;

  /// No description provided for @resetDone.
  ///
  /// In uz, this message translates to:
  /// **'Parol oʻzgartirildi. Yangi parol bilan kiring.'**
  String get resetDone;

  /// No description provided for @resetUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Telegram orqali tiklash hozir ishlamayapti. Markaz administratoriga murojaat qiling.'**
  String get resetUnavailable;

  /// No description provided for @telegramOpenFailed.
  ///
  /// In uz, this message translates to:
  /// **'Telegram ochilmadi. Telegram ilovasi oʻrnatilganini tekshiring.'**
  String get telegramOpenFailed;

  /// No description provided for @changePasswordTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi parol oʻrnating'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordBody.
  ///
  /// In uz, this message translates to:
  /// **'Bu parolni administrator bergan. Davom etish uchun oʻzingiz yangi parol oʻrnating.'**
  String get changePasswordBody;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In uz, this message translates to:
  /// **'Joriy parol'**
  String get currentPasswordLabel;

  /// No description provided for @currentPasswordWrong.
  ///
  /// In uz, this message translates to:
  /// **'Joriy parol notoʻgʻri'**
  String get currentPasswordWrong;

  /// No description provided for @save.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash'**
  String get save;

  /// No description provided for @passwordChanged.
  ///
  /// In uz, this message translates to:
  /// **'Parol saqlandi'**
  String get passwordChanged;

  /// No description provided for @navHome.
  ///
  /// In uz, this message translates to:
  /// **'Bosh sahifa'**
  String get navHome;

  /// No description provided for @navSchedule.
  ///
  /// In uz, this message translates to:
  /// **'Jadval'**
  String get navSchedule;

  /// No description provided for @navHomework.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalar'**
  String get navHomework;

  /// No description provided for @navGroups.
  ///
  /// In uz, this message translates to:
  /// **'Guruhlar'**
  String get navGroups;

  /// No description provided for @navProfile.
  ///
  /// In uz, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @roleStudent.
  ///
  /// In uz, this message translates to:
  /// **'Oʻquvchi'**
  String get roleStudent;

  /// No description provided for @roleTeacher.
  ///
  /// In uz, this message translates to:
  /// **'Oʻqituvchi'**
  String get roleTeacher;

  /// No description provided for @greeting.
  ///
  /// In uz, this message translates to:
  /// **'Salom, {name}!'**
  String greeting(String name);

  /// No description provided for @settingsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar'**
  String get settingsTitle;

  /// No description provided for @language.
  ///
  /// In uz, this message translates to:
  /// **'Til'**
  String get language;

  /// No description provided for @languageUz.
  ///
  /// In uz, this message translates to:
  /// **'Oʻzbekcha'**
  String get languageUz;

  /// No description provided for @languageRu.
  ///
  /// In uz, this message translates to:
  /// **'Русский'**
  String get languageRu;

  /// No description provided for @theme.
  ///
  /// In uz, this message translates to:
  /// **'Mavzu'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In uz, this message translates to:
  /// **'Tizim'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In uz, this message translates to:
  /// **'Yorugʻ'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In uz, this message translates to:
  /// **'Qorongʻi'**
  String get themeDark;

  /// No description provided for @logout.
  ///
  /// In uz, this message translates to:
  /// **'Chiqish'**
  String get logout;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisobdan chiqasizmi?'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmBody.
  ///
  /// In uz, this message translates to:
  /// **'Ushbu qurilmadagi maʼlumotlar oʻchiriladi.'**
  String get logoutConfirmBody;

  /// No description provided for @cancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get cancel;

  /// No description provided for @retry.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinish'**
  String get retry;

  /// No description provided for @offlineBanner.
  ///
  /// In uz, this message translates to:
  /// **'Internet yoʻq — saqlangan maʼlumotlar koʻrsatilmoqda'**
  String get offlineBanner;

  /// No description provided for @staleData.
  ///
  /// In uz, this message translates to:
  /// **'{time} holatiga koʻra'**
  String staleData(String time);

  /// No description provided for @currencySum.
  ///
  /// In uz, this message translates to:
  /// **'{amount} soʻm'**
  String currencySum(String amount);

  /// No description provided for @loading.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmoqda'**
  String get loading;

  /// No description provided for @today.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In uz, this message translates to:
  /// **'Ertaga'**
  String get tomorrow;

  /// No description provided for @seeAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get seeAll;

  /// No description provided for @previousWeek.
  ///
  /// In uz, this message translates to:
  /// **'Oldingi hafta'**
  String get previousWeek;

  /// No description provided for @nextWeek.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi hafta'**
  String get nextWeek;

  /// No description provided for @hasLessons.
  ///
  /// In uz, this message translates to:
  /// **'dars bor'**
  String get hasLessons;

  /// No description provided for @weekdayShortMon.
  ///
  /// In uz, this message translates to:
  /// **'Du'**
  String get weekdayShortMon;

  /// No description provided for @weekdayShortTue.
  ///
  /// In uz, this message translates to:
  /// **'Se'**
  String get weekdayShortTue;

  /// No description provided for @weekdayShortWed.
  ///
  /// In uz, this message translates to:
  /// **'Ch'**
  String get weekdayShortWed;

  /// No description provided for @weekdayShortThu.
  ///
  /// In uz, this message translates to:
  /// **'Pa'**
  String get weekdayShortThu;

  /// No description provided for @weekdayShortFri.
  ///
  /// In uz, this message translates to:
  /// **'Ju'**
  String get weekdayShortFri;

  /// No description provided for @weekdayShortSat.
  ///
  /// In uz, this message translates to:
  /// **'Sh'**
  String get weekdayShortSat;

  /// No description provided for @weekdayShortSun.
  ///
  /// In uz, this message translates to:
  /// **'Ya'**
  String get weekdayShortSun;

  /// No description provided for @weekdayMon.
  ///
  /// In uz, this message translates to:
  /// **'Dushanba'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In uz, this message translates to:
  /// **'Seshanba'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In uz, this message translates to:
  /// **'Chorshanba'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In uz, this message translates to:
  /// **'Payshanba'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In uz, this message translates to:
  /// **'Juma'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In uz, this message translates to:
  /// **'Shanba'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In uz, this message translates to:
  /// **'Yakshanba'**
  String get weekdaySun;

  /// No description provided for @lessonRoom.
  ///
  /// In uz, this message translates to:
  /// **'Xona: {room}'**
  String lessonRoom(String room);

  /// No description provided for @lessonCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get lessonCancelled;

  /// No description provided for @noLessonsDay.
  ///
  /// In uz, this message translates to:
  /// **'Bu kuni dars yoʻq'**
  String get noLessonsDay;

  /// No description provided for @homeNextLesson.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi dars'**
  String get homeNextLesson;

  /// No description provided for @homeNoUpcoming.
  ///
  /// In uz, this message translates to:
  /// **'Yaqin ikki hafta ichida dars yoʻq'**
  String get homeNoUpcoming;

  /// No description provided for @homeProgress.
  ///
  /// In uz, this message translates to:
  /// **'Koʻrsatkichlar'**
  String get homeProgress;

  /// No description provided for @homeAttendance.
  ///
  /// In uz, this message translates to:
  /// **'Davomat'**
  String get homeAttendance;

  /// No description provided for @homeOpenHomework.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa qoldi'**
  String get homeOpenHomework;

  /// No description provided for @homeDueSoon.
  ///
  /// In uz, this message translates to:
  /// **'Muddati yaqin vazifalar'**
  String get homeDueSoon;

  /// No description provided for @homeNothingDue.
  ///
  /// In uz, this message translates to:
  /// **'Yaqin bir hafta ichida topshiriladigan vazifa yoʻq'**
  String get homeNothingDue;

  /// No description provided for @hwTabNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get hwTabNew;

  /// No description provided for @hwTabSubmitted.
  ///
  /// In uz, this message translates to:
  /// **'Topshirilgan'**
  String get hwTabSubmitted;

  /// No description provided for @hwTabGraded.
  ///
  /// In uz, this message translates to:
  /// **'Baholangan'**
  String get hwTabGraded;

  /// No description provided for @hwNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get hwNew;

  /// No description provided for @hwSubmitted.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirilmoqda'**
  String get hwSubmitted;

  /// No description provided for @hwGraded.
  ///
  /// In uz, this message translates to:
  /// **'Baholandi'**
  String get hwGraded;

  /// No description provided for @hwOverdue.
  ///
  /// In uz, this message translates to:
  /// **'Muddati oʻtgan'**
  String get hwOverdue;

  /// No description provided for @hwLate.
  ///
  /// In uz, this message translates to:
  /// **'Kechikib topshirilgan'**
  String get hwLate;

  /// No description provided for @hwClosed.
  ///
  /// In uz, this message translates to:
  /// **'Yopilgan'**
  String get hwClosed;

  /// No description provided for @hwDue.
  ///
  /// In uz, this message translates to:
  /// **'Muddat: {date}'**
  String hwDue(String date);

  /// No description provided for @hwMaxScore.
  ///
  /// In uz, this message translates to:
  /// **'Maksimal ball: {score}'**
  String hwMaxScore(int score);

  /// No description provided for @hwScoreOf.
  ///
  /// In uz, this message translates to:
  /// **'{score} ball, {max} dan'**
  String hwScoreOf(int score, int max);

  /// No description provided for @hwEmptyNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi vazifa yoʻq'**
  String get hwEmptyNew;

  /// No description provided for @hwEmptySubmitted.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirilayotgan vazifa yoʻq'**
  String get hwEmptySubmitted;

  /// No description provided for @hwEmptyGraded.
  ///
  /// In uz, this message translates to:
  /// **'Hali baholangan vazifa yoʻq'**
  String get hwEmptyGraded;

  /// No description provided for @hwDetailTitle.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa'**
  String get hwDetailTitle;

  /// No description provided for @hwNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa topilmadi. U oʻchirilgan yoki sizning guruhingizga tegishli emas.'**
  String get hwNotFound;

  /// No description provided for @hwTeacherFiles.
  ///
  /// In uz, this message translates to:
  /// **'Oʻqituvchi fayllari'**
  String get hwTeacherFiles;

  /// No description provided for @hwYourAnswer.
  ///
  /// In uz, this message translates to:
  /// **'Sizning javobingiz'**
  String get hwYourAnswer;

  /// No description provided for @hwSubmittedAt.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilgan: {time}'**
  String hwSubmittedAt(String time);

  /// No description provided for @hwGrade.
  ///
  /// In uz, this message translates to:
  /// **'Baho'**
  String get hwGrade;

  /// No description provided for @hwFeedback.
  ///
  /// In uz, this message translates to:
  /// **'Oʻqituvchi izohi'**
  String get hwFeedback;

  /// No description provided for @hwSubmitAction.
  ///
  /// In uz, this message translates to:
  /// **'Javob yuborish'**
  String get hwSubmitAction;

  /// No description provided for @hwEditAction.
  ///
  /// In uz, this message translates to:
  /// **'Javobni oʻzgartirish'**
  String get hwEditAction;

  /// No description provided for @hwClosedNoSubmit.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa yopilgan, endi javob qabul qilinmaydi.'**
  String get hwClosedNoSubmit;

  /// No description provided for @hwOfflineSubmit.
  ///
  /// In uz, this message translates to:
  /// **'Javob yuborish uchun internetga ulaning.'**
  String get hwOfflineSubmit;

  /// No description provided for @hwCannotEdit.
  ///
  /// In uz, this message translates to:
  /// **'Bu vazifaga javob yuborib yoki uni oʻzgartirib boʻlmaydi.'**
  String get hwCannotEdit;

  /// No description provided for @hwAnswerLabel.
  ///
  /// In uz, this message translates to:
  /// **'Javob matni'**
  String get hwAnswerLabel;

  /// No description provided for @hwAnswerHint.
  ///
  /// In uz, this message translates to:
  /// **'Javobingizni yozing yoki fayl biriktiring'**
  String get hwAnswerHint;

  /// No description provided for @hwAnswerEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Javob yozing yoki kamida bitta fayl biriktiring'**
  String get hwAnswerEmpty;

  /// No description provided for @hwFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayllar ({count}/{max})'**
  String hwFiles(int count, int max);

  /// No description provided for @hwSendButton.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get hwSendButton;

  /// No description provided for @hwSent.
  ///
  /// In uz, this message translates to:
  /// **'Javob yuborildi'**
  String get hwSent;

  /// No description provided for @hwUpdated.
  ///
  /// In uz, this message translates to:
  /// **'Javob yangilandi'**
  String get hwUpdated;

  /// No description provided for @hwDraftKept.
  ///
  /// In uz, this message translates to:
  /// **'Yozganlaringiz saqlanib qoldi, qayta yuboring.'**
  String get hwDraftKept;

  /// No description provided for @hwLeaveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Javob saqlanmaydi'**
  String get hwLeaveTitle;

  /// No description provided for @hwLeaveBody.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilmagan oʻzgarishlar oʻchib ketadi.'**
  String get hwLeaveBody;

  /// No description provided for @hwLeaveConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Chiqish'**
  String get hwLeaveConfirm;

  /// No description provided for @fileAdd.
  ///
  /// In uz, this message translates to:
  /// **'Fayl qoʻshish'**
  String get fileAdd;

  /// No description provided for @fileRules.
  ///
  /// In uz, this message translates to:
  /// **'JPG, PNG, HEIC, PDF, DOC, DOCX · har biri 10 MB gacha'**
  String get fileRules;

  /// No description provided for @fileRemove.
  ///
  /// In uz, this message translates to:
  /// **'Faylni olib tashlash'**
  String get fileRemove;

  /// No description provided for @fileOpenHint.
  ///
  /// In uz, this message translates to:
  /// **'ochish'**
  String get fileOpenHint;

  /// No description provided for @fileNoApp.
  ///
  /// In uz, this message translates to:
  /// **'Bu faylni ochadigan ilova topilmadi'**
  String get fileNoApp;

  /// No description provided for @fileOpenFailed.
  ///
  /// In uz, this message translates to:
  /// **'Faylni ochib boʻlmadi'**
  String get fileOpenFailed;

  /// No description provided for @filePickFailed.
  ///
  /// In uz, this message translates to:
  /// **'Fayl tanlab boʻlmadi. Qayta urinib koʻring.'**
  String get filePickFailed;

  /// No description provided for @fileBadType.
  ///
  /// In uz, this message translates to:
  /// **'«{name}» turi qoʻllab-quvvatlanmaydi'**
  String fileBadType(String name);

  /// No description provided for @fileTooBig.
  ///
  /// In uz, this message translates to:
  /// **'«{name}» 10 MB dan katta'**
  String fileTooBig(String name);

  /// No description provided for @fileTooMany.
  ///
  /// In uz, this message translates to:
  /// **'Koʻpi bilan {max} ta fayl biriktirish mumkin'**
  String fileTooMany(int max);

  /// No description provided for @fileUploading.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmoqda… {percent}%'**
  String fileUploading(int percent);

  /// No description provided for @fileUploadFailed.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmadi — qayta yuborishda yana urinadi'**
  String get fileUploadFailed;

  /// No description provided for @fileNotUploaded.
  ///
  /// In uz, this message translates to:
  /// **'yuborishda yuklanadi'**
  String get fileNotUploaded;

  /// No description provided for @profileRecords.
  ///
  /// In uz, this message translates to:
  /// **'Oʻqish'**
  String get profileRecords;

  /// No description provided for @profileGroups.
  ///
  /// In uz, this message translates to:
  /// **'Guruhlarim'**
  String get profileGroups;

  /// No description provided for @profileAttendance.
  ///
  /// In uz, this message translates to:
  /// **'Davomat tarixi'**
  String get profileAttendance;

  /// No description provided for @profileGrades.
  ///
  /// In uz, this message translates to:
  /// **'Baholar'**
  String get profileGrades;

  /// No description provided for @profilePayments.
  ///
  /// In uz, this message translates to:
  /// **'Toʻlovlar'**
  String get profilePayments;

  /// No description provided for @profilePhone.
  ///
  /// In uz, this message translates to:
  /// **'Telefon'**
  String get profilePhone;

  /// No description provided for @profileStudentCode.
  ///
  /// In uz, this message translates to:
  /// **'Oʻquvchi kodi'**
  String get profileStudentCode;

  /// No description provided for @profileBranch.
  ///
  /// In uz, this message translates to:
  /// **'Filial'**
  String get profileBranch;

  /// No description provided for @groupsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Siz hali hech qaysi guruhda emassiz'**
  String get groupsEmpty;

  /// No description provided for @memberActive.
  ///
  /// In uz, this message translates to:
  /// **'Oʻqimoqda'**
  String get memberActive;

  /// No description provided for @memberCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Tugatgan'**
  String get memberCompleted;

  /// No description provided for @memberSuspended.
  ///
  /// In uz, this message translates to:
  /// **'Toʻxtatilgan'**
  String get memberSuspended;

  /// No description provided for @memberTransferred.
  ///
  /// In uz, this message translates to:
  /// **'Koʻchirilgan'**
  String get memberTransferred;

  /// No description provided for @memberDropped.
  ///
  /// In uz, this message translates to:
  /// **'Chiqib ketgan'**
  String get memberDropped;

  /// No description provided for @attPresent.
  ///
  /// In uz, this message translates to:
  /// **'Keldi'**
  String get attPresent;

  /// No description provided for @attAbsent.
  ///
  /// In uz, this message translates to:
  /// **'Kelmadi'**
  String get attAbsent;

  /// No description provided for @attLate.
  ///
  /// In uz, this message translates to:
  /// **'Kechikdi'**
  String get attLate;

  /// No description provided for @attExcused.
  ///
  /// In uz, this message translates to:
  /// **'Sababli'**
  String get attExcused;

  /// No description provided for @attEarlyLeave.
  ///
  /// In uz, this message translates to:
  /// **'Erta ketdi'**
  String get attEarlyLeave;

  /// No description provided for @attSick.
  ///
  /// In uz, this message translates to:
  /// **'Kasal'**
  String get attSick;

  /// No description provided for @attendanceEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Davomat hali belgilanmagan'**
  String get attendanceEmpty;

  /// No description provided for @attendanceRate.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy davomat: {percent}%'**
  String attendanceRate(int percent);

  /// No description provided for @gradesEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hali baholar yoʻq'**
  String get gradesEmpty;

  /// No description provided for @gradeFinal.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy'**
  String get gradeFinal;

  /// No description provided for @gradeHomework.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalar'**
  String get gradeHomework;

  /// No description provided for @gradeExams.
  ///
  /// In uz, this message translates to:
  /// **'Imtihonlar'**
  String get gradeExams;

  /// No description provided for @trendUp.
  ///
  /// In uz, this message translates to:
  /// **'Oʻsmoqda'**
  String get trendUp;

  /// No description provided for @trendDown.
  ///
  /// In uz, this message translates to:
  /// **'Pasaymoqda'**
  String get trendDown;

  /// No description provided for @trendStable.
  ///
  /// In uz, this message translates to:
  /// **'Barqaror'**
  String get trendStable;

  /// No description provided for @paymentsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hali hisob-faktura yoʻq'**
  String get paymentsEmpty;

  /// No description provided for @paymentsDebt.
  ///
  /// In uz, this message translates to:
  /// **'Toʻlanmagan qoldiq'**
  String get paymentsDebt;

  /// No description provided for @paymentsAllPaid.
  ///
  /// In uz, this message translates to:
  /// **'Qarzdorlik yoʻq'**
  String get paymentsAllPaid;

  /// No description provided for @paymentsWebHint.
  ///
  /// In uz, this message translates to:
  /// **'Toʻlov oʻquv markazida yoki mentorio.uz saytida qilinadi.'**
  String get paymentsWebHint;

  /// No description provided for @invPending.
  ///
  /// In uz, this message translates to:
  /// **'Toʻlanmagan'**
  String get invPending;

  /// No description provided for @invPartial.
  ///
  /// In uz, this message translates to:
  /// **'Qisman toʻlangan'**
  String get invPartial;

  /// No description provided for @invPaid.
  ///
  /// In uz, this message translates to:
  /// **'Toʻlangan'**
  String get invPaid;

  /// No description provided for @invOverdue.
  ///
  /// In uz, this message translates to:
  /// **'Muddati oʻtgan'**
  String get invOverdue;

  /// No description provided for @invCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get invCancelled;

  /// No description provided for @invRefunded.
  ///
  /// In uz, this message translates to:
  /// **'Qaytarilgan'**
  String get invRefunded;

  /// No description provided for @invDraft.
  ///
  /// In uz, this message translates to:
  /// **'Qoralama'**
  String get invDraft;

  /// No description provided for @invPeriod.
  ///
  /// In uz, this message translates to:
  /// **'{month}.{year} uchun'**
  String invPeriod(String month, String year);

  /// No description provided for @invDue.
  ///
  /// In uz, this message translates to:
  /// **'Muddat: {date}'**
  String invDue(String date);

  /// No description provided for @invTotal.
  ///
  /// In uz, this message translates to:
  /// **'Summa'**
  String get invTotal;

  /// No description provided for @invPaidAmount.
  ///
  /// In uz, this message translates to:
  /// **'Toʻlandi'**
  String get invPaidAmount;

  /// No description provided for @invBalance.
  ///
  /// In uz, this message translates to:
  /// **'Qoldiq'**
  String get invBalance;

  /// No description provided for @fieldGroup.
  ///
  /// In uz, this message translates to:
  /// **'Guruh'**
  String get fieldGroup;

  /// No description provided for @fieldTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sarlavha'**
  String get fieldTitle;

  /// No description provided for @fieldDescription.
  ///
  /// In uz, this message translates to:
  /// **'Topshiriq matni'**
  String get fieldDescription;

  /// No description provided for @fieldDueDate.
  ///
  /// In uz, this message translates to:
  /// **'Topshirish muddati'**
  String get fieldDueDate;

  /// No description provided for @fieldMaxScore.
  ///
  /// In uz, this message translates to:
  /// **'Maksimal ball'**
  String get fieldMaxScore;

  /// No description provided for @fieldRequired.
  ///
  /// In uz, this message translates to:
  /// **'Toʻldirilishi shart'**
  String get fieldRequired;

  /// No description provided for @fieldMaxScoreError.
  ///
  /// In uz, this message translates to:
  /// **'1 dan {max} gacha butun son'**
  String fieldMaxScoreError(int max);

  /// No description provided for @gradeTitle.
  ///
  /// In uz, this message translates to:
  /// **'Baholash'**
  String get gradeTitle;

  /// No description provided for @gradeScoreLabel.
  ///
  /// In uz, this message translates to:
  /// **'Ball (0–{max})'**
  String gradeScoreLabel(int max);

  /// No description provided for @gradeScoreError.
  ///
  /// In uz, this message translates to:
  /// **'0 dan {max} gacha butun son kiriting'**
  String gradeScoreError(int max);

  /// No description provided for @gradeFeedbackLabel.
  ///
  /// In uz, this message translates to:
  /// **'Izoh (ixtiyoriy)'**
  String get gradeFeedbackLabel;

  /// No description provided for @gradeSave.
  ///
  /// In uz, this message translates to:
  /// **'Bahoni saqlash'**
  String get gradeSave;

  /// No description provided for @gradeSaved.
  ///
  /// In uz, this message translates to:
  /// **'Baho saqlandi'**
  String get gradeSaved;

  /// No description provided for @gradeNoText.
  ///
  /// In uz, this message translates to:
  /// **'Matnli javob yoʻq — faqat fayllar'**
  String get gradeNoText;

  /// No description provided for @gradeLeaveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Baho saqlanmaydi'**
  String get gradeLeaveTitle;

  /// No description provided for @groupActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get groupActive;

  /// No description provided for @groupForming.
  ///
  /// In uz, this message translates to:
  /// **'Yigʻilmoqda'**
  String get groupForming;

  /// No description provided for @groupCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Tugagan'**
  String get groupCompleted;

  /// No description provided for @groupCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get groupCancelled;

  /// No description provided for @groupArchived.
  ///
  /// In uz, this message translates to:
  /// **'Arxivda'**
  String get groupArchived;

  /// No description provided for @groupNoTimetable.
  ///
  /// In uz, this message translates to:
  /// **'Jadval belgilanmagan'**
  String get groupNoTimetable;

  /// No description provided for @groupRoster.
  ///
  /// In uz, this message translates to:
  /// **'Oʻquvchilar'**
  String get groupRoster;

  /// No description provided for @groupStudents.
  ///
  /// In uz, this message translates to:
  /// **'{count} oʻquvchi'**
  String groupStudents(int count);

  /// No description provided for @groupsEmptyTeacher.
  ///
  /// In uz, this message translates to:
  /// **'Sizga hali guruh biriktirilmagan'**
  String get groupsEmptyTeacher;

  /// No description provided for @profileWork.
  ///
  /// In uz, this message translates to:
  /// **'Ish'**
  String get profileWork;

  /// No description provided for @profileMyWeek.
  ///
  /// In uz, this message translates to:
  /// **'Haftalik jadval'**
  String get profileMyWeek;

  /// No description provided for @profileSalary.
  ///
  /// In uz, this message translates to:
  /// **'Maosh'**
  String get profileSalary;

  /// No description provided for @rcTitle.
  ///
  /// In uz, this message translates to:
  /// **'Davomat'**
  String get rcTitle;

  /// No description provided for @rcHint.
  ///
  /// In uz, this message translates to:
  /// **'Kelmaganni belgilash uchun ismini bosing. Kechikkan va boshqa holatlar — oʻngdagi belgida.'**
  String get rcHint;

  /// No description provided for @rcPickStatus.
  ///
  /// In uz, this message translates to:
  /// **'Holatni tanlash'**
  String get rcPickStatus;

  /// No description provided for @rcTapAbsent.
  ///
  /// In uz, this message translates to:
  /// **'Bosing — Kelmadi'**
  String get rcTapAbsent;

  /// No description provided for @rcTapPresent.
  ///
  /// In uz, this message translates to:
  /// **'Bosing — Keldi'**
  String get rcTapPresent;

  /// No description provided for @rcSaveCount.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash · {count} oʻquvchi'**
  String rcSaveCount(int count);

  /// No description provided for @rcSaved.
  ///
  /// In uz, this message translates to:
  /// **'Davomat saqlandi'**
  String get rcSaved;

  /// No description provided for @rcAlreadySaved.
  ///
  /// In uz, this message translates to:
  /// **'Bugungi davomat saqlangan. Oʻzgartirsangiz, qayta saqlang.'**
  String get rcAlreadySaved;

  /// No description provided for @rcDraftKept.
  ///
  /// In uz, this message translates to:
  /// **'Belgilar telefonda saqlanib qoldi — qayta saqlang.'**
  String get rcDraftKept;

  /// No description provided for @rcEmptyRoster.
  ///
  /// In uz, this message translates to:
  /// **'Guruhda faol oʻquvchi yoʻq'**
  String get rcEmptyRoster;

  /// No description provided for @salaryCurrent.
  ///
  /// In uz, this message translates to:
  /// **'Joriy shart'**
  String get salaryCurrent;

  /// No description provided for @salaryHistory.
  ///
  /// In uz, this message translates to:
  /// **'Oldingi shartlar'**
  String get salaryHistory;

  /// No description provided for @salaryEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Maosh shartlari hali kiritilmagan'**
  String get salaryEmpty;

  /// No description provided for @salarySince.
  ///
  /// In uz, this message translates to:
  /// **'{date} dan beri'**
  String salarySince(String date);

  /// No description provided for @salaryFixed.
  ///
  /// In uz, this message translates to:
  /// **'Belgilangan oylik'**
  String get salaryFixed;

  /// No description provided for @salaryHourly.
  ///
  /// In uz, this message translates to:
  /// **'Soatbay'**
  String get salaryHourly;

  /// No description provided for @salaryPerLesson.
  ///
  /// In uz, this message translates to:
  /// **'Har bir dars uchun'**
  String get salaryPerLesson;

  /// No description provided for @salaryPerStudent.
  ///
  /// In uz, this message translates to:
  /// **'Har bir oʻquvchi uchun'**
  String get salaryPerStudent;

  /// No description provided for @salaryPercentage.
  ///
  /// In uz, this message translates to:
  /// **'Foizli'**
  String get salaryPercentage;

  /// No description provided for @salaryViewOnly.
  ///
  /// In uz, this message translates to:
  /// **'Maosh shartlarini oʻquv markazi administratori oʻzgartiradi.'**
  String get salaryViewOnly;

  /// No description provided for @thTodayLessons.
  ///
  /// In uz, this message translates to:
  /// **'Bugungi darslar'**
  String get thTodayLessons;

  /// No description provided for @thMyWeek.
  ///
  /// In uz, this message translates to:
  /// **'Hafta'**
  String get thMyWeek;

  /// No description provided for @thNoLessonsToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun dars yoʻq'**
  String get thNoLessonsToday;

  /// No description provided for @thStatUnmarked.
  ///
  /// In uz, this message translates to:
  /// **'Davomatsiz dars'**
  String get thStatUnmarked;

  /// No description provided for @thStatUngraded.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirilmagan ish'**
  String get thStatUngraded;

  /// No description provided for @thAttendanceDone.
  ///
  /// In uz, this message translates to:
  /// **'Davomat qilingan'**
  String get thAttendanceDone;

  /// No description provided for @thAttendanceTodo.
  ///
  /// In uz, this message translates to:
  /// **'Davomat qilinmagan'**
  String get thAttendanceTodo;

  /// No description provided for @thTakeAttendance.
  ///
  /// In uz, this message translates to:
  /// **'Davomat qilish'**
  String get thTakeAttendance;

  /// No description provided for @thEditAttendance.
  ///
  /// In uz, this message translates to:
  /// **'Oʻzgartirish'**
  String get thEditAttendance;

  /// No description provided for @thwNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi vazifa'**
  String get thwNew;

  /// No description provided for @thwFilterToGrade.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirish kerak'**
  String get thwFilterToGrade;

  /// No description provided for @thwFilterAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get thwFilterAll;

  /// No description provided for @thwEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hali vazifa bermagansiz'**
  String get thwEmpty;

  /// No description provided for @thwNothingToGrade.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiriladigan ish yoʻq'**
  String get thwNothingToGrade;

  /// No description provided for @thwToGrade.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta tekshirilmagan'**
  String thwToGrade(int count);

  /// No description provided for @thwAllGraded.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi tekshirilgan'**
  String get thwAllGraded;

  /// No description provided for @thwHandedIn.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta javob'**
  String thwHandedIn(int count);

  /// No description provided for @thwSubmissions.
  ///
  /// In uz, this message translates to:
  /// **'Javoblar'**
  String get thwSubmissions;

  /// No description provided for @thwNotHandedIn.
  ///
  /// In uz, this message translates to:
  /// **'Topshirmagan'**
  String get thwNotHandedIn;

  /// No description provided for @thwNeedsGrade.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirish'**
  String get thwNeedsGrade;

  /// No description provided for @thwNoRunningGroups.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa berish uchun faol guruh yoʻq'**
  String get thwNoRunningGroups;

  /// No description provided for @thwCreateButton.
  ///
  /// In uz, this message translates to:
  /// **'Vazifani berish'**
  String get thwCreateButton;

  /// No description provided for @thwCreated.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa berildi'**
  String get thwCreated;

  /// No description provided for @thwLeaveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa saqlanmaydi'**
  String get thwLeaveTitle;

  /// No description provided for @everyDay.
  ///
  /// In uz, this message translates to:
  /// **'Har kuni'**
  String get everyDay;

  /// No description provided for @groupsCount.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta guruh'**
  String groupsCount(int count);

  /// No description provided for @hwEmptyNewHint.
  ///
  /// In uz, this message translates to:
  /// **'Oʻqituvchi vazifa bersa, shu yerda chiqadi.'**
  String get hwEmptyNewHint;

  /// No description provided for @hwEmptySubmittedHint.
  ///
  /// In uz, this message translates to:
  /// **'Yuborgan javoblaringiz tekshirilguncha shu yerda turadi.'**
  String get hwEmptySubmittedHint;

  /// No description provided for @hwEmptyGradedHint.
  ///
  /// In uz, this message translates to:
  /// **'Oʻqituvchi baho qoʻygach, natija shu yerda koʻrinadi.'**
  String get hwEmptyGradedHint;

  /// No description provided for @forgotPasswordHelp.
  ///
  /// In uz, this message translates to:
  /// **'Parolni Telegram orqali oʻzingiz tiklang yoki oʻquv markazingiz administratoriga murojaat qiling'**
  String get forgotPasswordHelp;

  /// No description provided for @understood.
  ///
  /// In uz, this message translates to:
  /// **'Tushunarli'**
  String get understood;

  /// No description provided for @resetViaTelegram.
  ///
  /// In uz, this message translates to:
  /// **'Telegram orqali tiklash'**
  String get resetViaTelegram;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ru', 'uz'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
    case 'uz':
      return AppLocalizationsUz();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
