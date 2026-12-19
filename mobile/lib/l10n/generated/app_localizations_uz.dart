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
  String get loginSubtitle => 'Oʻquv markazingiz bergan maʼlumotlar bilan kiring';

  @override
  String get loginIdLabel => 'Login ID';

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
  String get errorAccountInactive => 'Hisobingiz faol emas. Markaz administratoriga murojaat qiling.';

  @override
  String get errorOffline => 'Internet aloqasi yoʻq. Ulanishni tekshirib, qayta urinib koʻring.';

  @override
  String get errorTimeout => 'Server javob bermadi. Birozdan soʻng qayta urinib koʻring.';

  @override
  String get errorRateLimited => 'Soʻrovlar juda koʻp. Bir daqiqa kutib, qayta urinib koʻring.';

  @override
  String get errorServer => 'Serverda xatolik yuz berdi. Birozdan soʻng qayta urinib koʻring.';

  @override
  String get errorForbidden => 'Bu amalni bajarishga ruxsatingiz yoʻq.';

  @override
  String get errorUnknown => 'Kutilmagan xatolik yuz berdi. Qayta urinib koʻring.';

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
  String get resetIntro => 'Login ID ni kiriting. Kodni Telegram bot orqali olasiz.';

  @override
  String get resetContinue => 'Davom etish';

  @override
  String get resetOpenTelegram => 'Telegram botni ochish';

  @override
  String get resetBotHint => 'Botni oching va «Start» ni bosing: bot 6 xonali kod yuboradi.';

  @override
  String get resetCodeLabel => 'Telegramdagi kod';

  @override
  String get resetCodeInvalid => '6 xonali kodni kiriting';

  @override
  String get resetCodeWrong => 'Kod notoʻgʻri yoki muddati oʻtgan. Telegramdagi oxirgi kodni kiriting.';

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
  String get resetUnavailable => 'Telegram orqali tiklash hozir ishlamayapti. Markaz administratoriga murojaat qiling.';

  @override
  String get telegramOpenFailed => 'Telegram ochilmadi. Telegram ilovasi oʻrnatilganini tekshiring.';

  @override
  String get changePasswordTitle => 'Yangi parol oʻrnating';

  @override
  String get changePasswordBody => 'Bu parolni administrator bergan. Davom etish uchun oʻzingiz yangi parol oʻrnating.';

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
  String get themeSystem => 'Tizim';

  @override
  String get themeLight => 'Yorugʻ';

  @override
  String get themeDark => 'Qorongʻi';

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
  String get offlineBanner => 'Internet yoʻq — saqlangan maʼlumotlar koʻrsatilmoqda';

  @override
  String staleData(String time) {
    return '$time holatiga koʻra';
  }

  @override
  String currencySum(String amount) {
    return '$amount soʻm';
  }

  @override
  String get loading => 'Yuklanmoqda';

  @override
  String get today => 'Bugun';

  @override
  String get tomorrow => 'Ertaga';

  @override
  String get seeAll => 'Hammasi';

  @override
  String get previousWeek => 'Oldingi hafta';

  @override
  String get nextWeek => 'Keyingi hafta';

  @override
  String get hasLessons => 'dars bor';

  @override
  String get weekdayShortMon => 'Du';

  @override
  String get weekdayShortTue => 'Se';

  @override
  String get weekdayShortWed => 'Ch';

  @override
  String get weekdayShortThu => 'Pa';

  @override
  String get weekdayShortFri => 'Ju';

  @override
  String get weekdayShortSat => 'Sh';

  @override
  String get weekdayShortSun => 'Ya';

  @override
  String get weekdayMon => 'Dushanba';

  @override
  String get weekdayTue => 'Seshanba';

  @override
  String get weekdayWed => 'Chorshanba';

  @override
  String get weekdayThu => 'Payshanba';

  @override
  String get weekdayFri => 'Juma';

  @override
  String get weekdaySat => 'Shanba';

  @override
  String get weekdaySun => 'Yakshanba';

  @override
  String lessonRoom(String room) {
    return 'Xona: $room';
  }

  @override
  String get lessonCancelled => 'Bekor qilingan';

  @override
  String get noLessonsDay => 'Bu kuni dars yoʻq';

  @override
  String get homeNextLesson => 'Keyingi dars';

  @override
  String get homeNoUpcoming => 'Yaqin ikki hafta ichida dars yoʻq';

  @override
  String get homeProgress => 'Koʻrsatkichlar';

  @override
  String get homeAttendance => 'Davomat';

  @override
  String get homeOpenHomework => 'Vazifa qoldi';

  @override
  String get homeDueSoon => 'Muddati yaqin vazifalar';

  @override
  String get homeNothingDue => 'Yaqin bir hafta ichida topshiriladigan vazifa yoʻq';

  @override
  String get hwTabNew => 'Yangi';

  @override
  String get hwTabSubmitted => 'Topshirilgan';

  @override
  String get hwTabGraded => 'Baholangan';

  @override
  String get hwNew => 'Yangi';

  @override
  String get hwSubmitted => 'Tekshirilmoqda';

  @override
  String get hwGraded => 'Baholandi';

  @override
  String get hwOverdue => 'Muddati oʻtgan';

  @override
  String get hwLate => 'Kechikib topshirilgan';

  @override
  String get hwClosed => 'Yopilgan';

  @override
  String hwDue(String date) {
    return 'Muddat: $date';
  }

  @override
  String hwMaxScore(int score) {
    return 'Maksimal ball: $score';
  }

  @override
  String hwScoreOf(int score, int max) {
    return '$score ball, $max dan';
  }

  @override
  String get hwEmptyNew => 'Yangi vazifa yoʻq';

  @override
  String get hwEmptySubmitted => 'Tekshirilayotgan vazifa yoʻq';

  @override
  String get hwEmptyGraded => 'Hali baholangan vazifa yoʻq';

  @override
  String get hwDetailTitle => 'Vazifa';

  @override
  String get hwNotFound => 'Vazifa topilmadi. U oʻchirilgan yoki sizning guruhingizga tegishli emas.';

  @override
  String get hwTeacherFiles => 'Oʻqituvchi fayllari';

  @override
  String get hwYourAnswer => 'Sizning javobingiz';

  @override
  String hwSubmittedAt(String time) {
    return 'Yuborilgan: $time';
  }

  @override
  String get hwGrade => 'Baho';

  @override
  String get hwFeedback => 'Oʻqituvchi izohi';

  @override
  String get hwSubmitAction => 'Javob yuborish';

  @override
  String get hwEditAction => 'Javobni oʻzgartirish';

  @override
  String get hwClosedNoSubmit => 'Vazifa yopilgan, endi javob qabul qilinmaydi.';

  @override
  String get hwOfflineSubmit => 'Javob yuborish uchun internetga ulaning.';

  @override
  String get hwCannotEdit => 'Bu vazifaga javob yuborib yoki uni oʻzgartirib boʻlmaydi.';

  @override
  String get hwAnswerLabel => 'Javob matni';

  @override
  String get hwAnswerHint => 'Javobingizni yozing yoki fayl biriktiring';

  @override
  String get hwAnswerEmpty => 'Javob yozing yoki kamida bitta fayl biriktiring';

  @override
  String hwFiles(int count, int max) {
    return 'Fayllar ($count/$max)';
  }

  @override
  String get hwSendButton => 'Yuborish';

  @override
  String get hwSent => 'Javob yuborildi';

  @override
  String get hwUpdated => 'Javob yangilandi';

  @override
  String get hwDraftKept => 'Yozganlaringiz saqlanib qoldi, qayta yuboring.';

  @override
  String get hwLeaveTitle => 'Javob saqlanmaydi';

  @override
  String get hwLeaveBody => 'Yuborilmagan oʻzgarishlar oʻchib ketadi.';

  @override
  String get hwLeaveConfirm => 'Chiqish';

  @override
  String get fileAdd => 'Fayl qoʻshish';

  @override
  String get fileRules => 'JPG, PNG, HEIC, PDF, DOC, DOCX · har biri 10 MB gacha';

  @override
  String get fileRemove => 'Faylni olib tashlash';

  @override
  String get fileOpenHint => 'ochish';

  @override
  String get fileNoApp => 'Bu faylni ochadigan ilova topilmadi';

  @override
  String get fileOpenFailed => 'Faylni ochib boʻlmadi';

  @override
  String get filePickFailed => 'Fayl tanlab boʻlmadi. Qayta urinib koʻring.';

  @override
  String fileBadType(String name) {
    return '«$name» turi qoʻllab-quvvatlanmaydi';
  }

  @override
  String fileTooBig(String name) {
    return '«$name» 10 MB dan katta';
  }

  @override
  String fileTooMany(int max) {
    return 'Koʻpi bilan $max ta fayl biriktirish mumkin';
  }

  @override
  String fileUploading(int percent) {
    return 'Yuklanmoqda… $percent%';
  }

  @override
  String get fileUploadFailed => 'Yuklanmadi — qayta yuborishda yana urinadi';

  @override
  String get fileNotUploaded => 'yuborishda yuklanadi';

  @override
  String get profileRecords => 'Oʻqish';

  @override
  String get profileGroups => 'Guruhlarim';

  @override
  String get profileAttendance => 'Davomat tarixi';

  @override
  String get profileGrades => 'Baholar';

  @override
  String get profilePayments => 'Toʻlovlar';

  @override
  String get profilePhone => 'Telefon';

  @override
  String get profileStudentCode => 'Oʻquvchi kodi';

  @override
  String get profileBranch => 'Filial';

  @override
  String get groupsEmpty => 'Siz hali hech qaysi guruhda emassiz';

  @override
  String get memberActive => 'Oʻqimoqda';

  @override
  String get memberCompleted => 'Tugatgan';

  @override
  String get memberSuspended => 'Toʻxtatilgan';

  @override
  String get memberTransferred => 'Koʻchirilgan';

  @override
  String get memberDropped => 'Chiqib ketgan';

  @override
  String get attPresent => 'Keldi';

  @override
  String get attAbsent => 'Kelmadi';

  @override
  String get attLate => 'Kechikdi';

  @override
  String get attExcused => 'Sababli';

  @override
  String get attEarlyLeave => 'Erta ketdi';

  @override
  String get attSick => 'Kasal';

  @override
  String get attendanceEmpty => 'Davomat hali belgilanmagan';

  @override
  String attendanceRate(int percent) {
    return 'Umumiy davomat: $percent%';
  }

  @override
  String get gradesEmpty => 'Hali baholar yoʻq';

  @override
  String get gradeFinal => 'Umumiy';

  @override
  String get gradeHomework => 'Vazifalar';

  @override
  String get gradeExams => 'Imtihonlar';

  @override
  String get trendUp => 'Oʻsmoqda';

  @override
  String get trendDown => 'Pasaymoqda';

  @override
  String get trendStable => 'Barqaror';

  @override
  String get paymentsEmpty => 'Hali hisob-faktura yoʻq';

  @override
  String get paymentsDebt => 'Toʻlanmagan qoldiq';

  @override
  String get paymentsAllPaid => 'Qarzdorlik yoʻq';

  @override
  String get paymentsWebHint => 'Toʻlov oʻquv markazida yoki mentorio.uz saytida qilinadi.';

  @override
  String get invPending => 'Toʻlanmagan';

  @override
  String get invPartial => 'Qisman toʻlangan';

  @override
  String get invPaid => 'Toʻlangan';

  @override
  String get invOverdue => 'Muddati oʻtgan';

  @override
  String get invCancelled => 'Bekor qilingan';

  @override
  String get invRefunded => 'Qaytarilgan';

  @override
  String get invDraft => 'Qoralama';

  @override
  String invPeriod(String month, String year) {
    return '$month.$year uchun';
  }

  @override
  String invDue(String date) {
    return 'Muddat: $date';
  }

  @override
  String get invTotal => 'Summa';

  @override
  String get invPaidAmount => 'Toʻlandi';

  @override
  String get invBalance => 'Qoldiq';

  @override
  String get fieldGroup => 'Guruh';

  @override
  String get fieldTitle => 'Sarlavha';

  @override
  String get fieldDescription => 'Topshiriq matni';

  @override
  String get fieldDueDate => 'Topshirish muddati';

  @override
  String get fieldMaxScore => 'Maksimal ball';

  @override
  String get fieldRequired => 'Toʻldirilishi shart';

  @override
  String fieldMaxScoreError(int max) {
    return '1 dan $max gacha butun son';
  }

  @override
  String get gradeTitle => 'Baholash';

  @override
  String gradeScoreLabel(int max) {
    return 'Ball (0–$max)';
  }

  @override
  String gradeScoreError(int max) {
    return '0 dan $max gacha butun son kiriting';
  }

  @override
  String get gradeFeedbackLabel => 'Izoh (ixtiyoriy)';

  @override
  String get gradeSave => 'Bahoni saqlash';

  @override
  String get gradeSaved => 'Baho saqlandi';

  @override
  String get gradeNoText => 'Matnli javob yoʻq — faqat fayllar';

  @override
  String get gradeLeaveTitle => 'Baho saqlanmaydi';

  @override
  String get groupActive => 'Faol';

  @override
  String get groupForming => 'Yigʻilmoqda';

  @override
  String get groupCompleted => 'Tugagan';

  @override
  String get groupCancelled => 'Bekor qilingan';

  @override
  String get groupArchived => 'Arxivda';

  @override
  String get groupNoTimetable => 'Jadval belgilanmagan';

  @override
  String get groupRoster => 'Oʻquvchilar';

  @override
  String groupStudents(int count) {
    return '$count oʻquvchi';
  }

  @override
  String get groupsEmptyTeacher => 'Sizga hali guruh biriktirilmagan';

  @override
  String get profileWork => 'Ish';

  @override
  String get profileMyWeek => 'Haftalik jadval';

  @override
  String get profileSalary => 'Maosh';

  @override
  String get rcTitle => 'Davomat';

  @override
  String get rcHint => 'Kelmaganni belgilash uchun ismini bosing. Kechikkan va boshqa holatlar — oʻngdagi belgida.';

  @override
  String get rcPickStatus => 'Holatni tanlash';

  @override
  String get rcTapAbsent => 'Bosing — Kelmadi';

  @override
  String get rcTapPresent => 'Bosing — Keldi';

  @override
  String rcSaveCount(int count) {
    return 'Saqlash · $count oʻquvchi';
  }

  @override
  String get rcSaved => 'Davomat saqlandi';

  @override
  String get rcAlreadySaved => 'Bugungi davomat saqlangan. Oʻzgartirsangiz, qayta saqlang.';

  @override
  String get rcDraftKept => 'Belgilar telefonda saqlanib qoldi — qayta saqlang.';

  @override
  String get rcEmptyRoster => 'Guruhda faol oʻquvchi yoʻq';

  @override
  String get salaryCurrent => 'Joriy shart';

  @override
  String get salaryHistory => 'Oldingi shartlar';

  @override
  String get salaryEmpty => 'Maosh shartlari hali kiritilmagan';

  @override
  String salarySince(String date) {
    return '$date dan beri';
  }

  @override
  String get salaryFixed => 'Belgilangan oylik';

  @override
  String get salaryHourly => 'Soatbay';

  @override
  String get salaryPerLesson => 'Har bir dars uchun';

  @override
  String get salaryPerStudent => 'Har bir oʻquvchi uchun';

  @override
  String get salaryPercentage => 'Foizli';

  @override
  String get salaryViewOnly => 'Maosh shartlarini oʻquv markazi administratori oʻzgartiradi.';

  @override
  String get thTodayLessons => 'Bugungi darslar';

  @override
  String get thMyWeek => 'Hafta';

  @override
  String get thNoLessonsToday => 'Bugun dars yoʻq';

  @override
  String get thStatUnmarked => 'Davomatsiz dars';

  @override
  String get thStatUngraded => 'Tekshirilmagan ish';

  @override
  String get thAttendanceDone => 'Davomat qilingan';

  @override
  String get thAttendanceTodo => 'Davomat qilinmagan';

  @override
  String get thTakeAttendance => 'Davomat qilish';

  @override
  String get thEditAttendance => 'Oʻzgartirish';

  @override
  String get thwNew => 'Yangi vazifa';

  @override
  String get thwFilterToGrade => 'Tekshirish kerak';

  @override
  String get thwFilterAll => 'Hammasi';

  @override
  String get thwEmpty => 'Hali vazifa bermagansiz';

  @override
  String get thwNothingToGrade => 'Tekshiriladigan ish yoʻq';

  @override
  String thwToGrade(int count) {
    return '$count ta tekshirilmagan';
  }

  @override
  String get thwAllGraded => 'Hammasi tekshirilgan';

  @override
  String thwHandedIn(int count) {
    return '$count ta javob';
  }

  @override
  String get thwSubmissions => 'Javoblar';

  @override
  String get thwNotHandedIn => 'Topshirmagan';

  @override
  String get thwNeedsGrade => 'Tekshirish';

  @override
  String get thwNoRunningGroups => 'Vazifa berish uchun faol guruh yoʻq';

  @override
  String get thwCreateButton => 'Vazifani berish';

  @override
  String get thwCreated => 'Vazifa berildi';

  @override
  String get thwLeaveTitle => 'Vazifa saqlanmaydi';

  @override
  String get everyDay => 'Har kuni';

  @override
  String groupsCount(int count) {
    return '$count ta guruh';
  }

  @override
  String get hwEmptyNewHint => 'Oʻqituvchi vazifa bersa, shu yerda chiqadi.';

  @override
  String get hwEmptySubmittedHint => 'Yuborgan javoblaringiz tekshirilguncha shu yerda turadi.';

  @override
  String get hwEmptyGradedHint => 'Oʻqituvchi baho qoʻygach, natija shu yerda koʻrinadi.';

  @override
  String get forgotPasswordHelp =>
      'Parolni Telegram orqali oʻzingiz tiklang yoki oʻquv markazingiz administratoriga murojaat qiling';

  @override
  String get understood => 'Tushunarli';

  @override
  String get resetViaTelegram => 'Telegram orqali tiklash';
}
