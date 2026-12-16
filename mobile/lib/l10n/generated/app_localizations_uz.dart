// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

  @override
  String get appTitle => 'Mentorio';

  @override
  String get loginTitle => 'Xush kelibsiz';

  @override
  String get loginSubtitle =>
      'Oʻquv markazingiz bergan login ID va parol bilan kiring';

  @override
  String get loginIdLabel => 'Login ID';

  @override
  String get loginIdHint => 'Masalan, 901234567';

  @override
  String get passwordLabel => 'Parol';

  @override
  String get showPassword => 'Parolni koʻrsatish';

  @override
  String get hidePassword => 'Parolni yashirish';

  @override
  String get signIn => 'Kirish';

  @override
  String get forgotPassword => 'Parolni unutdingizmi?';

  @override
  String get sessionExpired => 'Sessiya muddati tugadi. Qaytadan kiring.';

  @override
  String get errorRequired => 'Bu maydonni toʻldiring';

  @override
  String get errorInvalidCredentials => 'Login ID yoki parol notoʻgʻri';

  @override
  String get errorLockedOut =>
      'Urinishlar juda koʻp boʻldi. 30 daqiqadan soʻng qayta urinib koʻring yoki markaz administratoriga murojaat qiling.';

  @override
  String get errorAccountInactive =>
      'Hisobingiz faol emas. Markaz administratoriga murojaat qiling.';

  @override
  String get errorOffline =>
      'Internet aloqasi yoʻq. Ulanishni tekshirib, qayta urinib koʻring.';

  @override
  String get errorTimeout =>
      'Server javob bermadi. Birozdan soʻng qayta urinib koʻring.';

  @override
  String get errorRateLimited =>
      'Soʻrovlar juda koʻp. Bir daqiqa kutib, qayta urinib koʻring.';

  @override
  String get errorServer =>
      'Serverda xatolik yuz berdi. Birozdan soʻng qayta urinib koʻring.';

  @override
  String get errorForbidden => 'Bu amalni bajarishga ruxsatingiz yoʻq.';

  @override
  String get errorUnknown =>
      'Kutilmagan xatolik yuz berdi. Qayta urinib koʻring.';

  @override
  String get unsupportedTitle => 'Ilova bu rol uchun emas';

  @override
  String get unsupportedBody =>
      'Mobil ilova oʻquvchi va oʻqituvchilar uchun. Bu rol uchun mentorio.uz saytidan foydalaning.';

  @override
  String get openWebsite => 'mentorio.uz ni ochish';

  @override
  String get useAnotherAccount => 'Boshqa hisob bilan kirish';

  @override
  String get resetTitle => 'Parolni tiklash';

  @override
  String get resetIntro =>
      'Login ID ni kiriting. Kodni Telegram bot orqali olasiz.';

  @override
  String get resetContinue => 'Davom etish';

  @override
  String get resetOpenTelegram => 'Telegram botni ochish';

  @override
  String get resetBotHint =>
      'Botni oching va «Start» ni bosing: bot 6 xonali kod yuboradi.';

  @override
  String get resetCodeLabel => 'Telegramdagi kod';

  @override
  String get resetCodeInvalid => '6 xonali kodni kiriting';

  @override
  String get resetCodeWrong =>
      'Kod notoʻgʻri yoki muddati oʻtgan. Telegramdagi oxirgi kodni kiriting.';

  @override
  String get newPasswordLabel => 'Yangi parol';

  @override
  String get confirmPasswordLabel => 'Yangi parolni takrorlang';

  @override
  String get passwordsDontMatch => 'Parollar mos emas';

  @override
  String get passwordTooShort => 'Kamida 8 ta belgi boʻlsin';

  @override
  String get resetSubmit => 'Parolni oʻzgartirish';

  @override
  String resetExpiresIn(String time) {
    return 'Kod $time dan soʻng eskiradi';
  }

  @override
  String get resetExpired => 'Kod muddati tugadi. Qaytadan boshlang.';

  @override
  String get resetStartOver => 'Qaytadan boshlash';

  @override
  String get resetDone => 'Parol oʻzgartirildi. Yangi parol bilan kiring.';

  @override
  String get resetUnavailable =>
      'Telegram orqali tiklash hozir ishlamayapti. Markaz administratoriga murojaat qiling.';

  @override
  String get telegramOpenFailed =>
      'Telegram ochilmadi. Telegram ilovasi oʻrnatilganini tekshiring.';

  @override
  String get changePasswordTitle => 'Yangi parol oʻrnating';

  @override
  String get changePasswordBody =>
      'Bu parolni administrator bergan. Davom etish uchun oʻzingiz yangi parol oʻrnating.';

  @override
  String get currentPasswordLabel => 'Joriy parol';

  @override
  String get currentPasswordWrong => 'Joriy parol notoʻgʻri';

  @override
  String get save => 'Saqlash';

  @override
  String get passwordChanged => 'Parol saqlandi';

  @override
  String get navHome => 'Bosh sahifa';

  @override
  String get navSchedule => 'Jadval';

  @override
  String get navHomework => 'Vazifalar';

  @override
  String get navGroups => 'Guruhlar';

  @override
  String get navProfile => 'Profil';

  @override
  String get roleStudent => 'Oʻquvchi';

  @override
  String get roleTeacher => 'Oʻqituvchi';

  @override
  String greeting(String name) {
    return 'Salom, $name!';
  }

  @override
  String get sectionInProgress => 'Bu boʻlim keyingi bosqichda qoʻshiladi.';

  @override
  String get settingsTitle => 'Sozlamalar';

  @override
  String get language => 'Til';

  @override
  String get languageUz => 'Oʻzbekcha';

  @override
  String get languageRu => 'Русский';

  @override
  String get theme => 'Mavzu';

  @override
  String get themeSystem => 'Tizim boʻyicha';

  @override
  String get themeLight => 'Yorugʻ';

  @override
  String get themeDark => 'Qorongʻi';

  @override
  String get glassEffect => 'Shisha effekti';

  @override
  String get glassAuto => 'Avtomatik';

  @override
  String get glassFull => 'Toʻliq';

  @override
  String get glassSimple => 'Oddiy';

  @override
  String get glassOff => 'Oʻchiq';

  @override
  String get glassAutoHint => 'Qurilma sekinlashsa, oddiy rejimga oʻtadi';

  @override
  String get glassHighContrast =>
      'Tizimda yuqori kontrast yoqilgan: shisha oʻchirilgan';

  @override
  String get logout => 'Chiqish';

  @override
  String get logoutConfirmTitle => 'Hisobdan chiqasizmi?';

  @override
  String get logoutConfirmBody => 'Ushbu qurilmadagi maʼlumotlar oʻchiriladi.';

  @override
  String get cancel => 'Bekor qilish';

  @override
  String get retry => 'Qayta urinish';

  @override
  String get offlineBanner =>
      'Internet yoʻq — saqlangan maʼlumotlar koʻrsatilmoqda';

  @override
  String staleData(String time) {
    return '$time holatiga koʻra';
  }

  @override
  String currencySum(String amount) {
    return '$amount soʻm';
  }
}
