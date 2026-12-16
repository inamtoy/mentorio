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
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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
    Locale('ru'),
    Locale('uz'),
  ];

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
  /// **'Oʻquv markazingiz bergan login ID va parol bilan kiring'**
  String get loginSubtitle;

  /// No description provided for @loginIdLabel.
  ///
  /// In uz, this message translates to:
  /// **'Login ID'**
  String get loginIdLabel;

  /// No description provided for @loginIdHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan, 901234567'**
  String get loginIdHint;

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

  /// No description provided for @sectionInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Bu boʻlim keyingi bosqichda qoʻshiladi.'**
  String get sectionInProgress;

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
  /// **'Tizim boʻyicha'**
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

  /// No description provided for @glassEffect.
  ///
  /// In uz, this message translates to:
  /// **'Shisha effekti'**
  String get glassEffect;

  /// No description provided for @glassAuto.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik'**
  String get glassAuto;

  /// No description provided for @glassFull.
  ///
  /// In uz, this message translates to:
  /// **'Toʻliq'**
  String get glassFull;

  /// No description provided for @glassSimple.
  ///
  /// In uz, this message translates to:
  /// **'Oddiy'**
  String get glassSimple;

  /// No description provided for @glassOff.
  ///
  /// In uz, this message translates to:
  /// **'Oʻchiq'**
  String get glassOff;

  /// No description provided for @glassAutoHint.
  ///
  /// In uz, this message translates to:
  /// **'Qurilma sekinlashsa, oddiy rejimga oʻtadi'**
  String get glassAutoHint;

  /// No description provided for @glassHighContrast.
  ///
  /// In uz, this message translates to:
  /// **'Tizimda yuqori kontrast yoqilgan: shisha oʻchirilgan'**
  String get glassHighContrast;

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
      <String>['ru', 'uz'].contains(locale.languageCode);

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
