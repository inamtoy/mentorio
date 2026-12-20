// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Mentorio';

  @override
  String get loginTitle => 'Добро пожаловать';

  @override
  String get loginSubtitle => 'Войдите с данными от учебного центра';

  @override
  String get loginIdLabel => 'Логин';

  @override
  String get passwordLabel => 'Пароль';

  @override
  String get showPassword => 'Показать пароль';

  @override
  String get hidePassword => 'Скрыть пароль';

  @override
  String get signIn => 'Войти';

  @override
  String get forgotPassword => 'Забыли пароль?';

  @override
  String get sessionExpired => 'Сессия истекла. Войдите снова.';

  @override
  String get errorRequired => 'Заполните это поле';

  @override
  String get errorInvalidCredentials => 'Неверный логин или пароль';

  @override
  String get errorLockedOut =>
      'Слишком много попыток. Попробуйте через 30 минут или обратитесь к администратору центра.';

  @override
  String get errorAccountInactive => 'Ваша учётная запись неактивна. Обратитесь к администратору центра.';

  @override
  String get errorOffline => 'Нет подключения к интернету. Проверьте сеть и попробуйте снова.';

  @override
  String get errorTimeout => 'Сервер не ответил. Попробуйте чуть позже.';

  @override
  String get errorRateLimited => 'Слишком много запросов. Подождите минуту и попробуйте снова.';

  @override
  String get errorServer => 'Ошибка на сервере. Попробуйте чуть позже.';

  @override
  String get errorForbidden => 'У вас нет прав на это действие.';

  @override
  String get errorUnknown => 'Непредвиденная ошибка. Попробуйте снова.';

  @override
  String get unsupportedTitle => 'Приложение не для этой роли';

  @override
  String get unsupportedBody =>
      'Мобильное приложение — для учеников и преподавателей. Для этой роли используйте сайт mentorio.uz.';

  @override
  String get openWebsite => 'Открыть mentorio.uz';

  @override
  String get useAnotherAccount => 'Войти в другой аккаунт';

  @override
  String get resetTitle => 'Восстановление пароля';

  @override
  String get resetIntro => 'Введите логин. Код придёт через Telegram-бота.';

  @override
  String get resetContinue => 'Продолжить';

  @override
  String get resetOpenTelegram => 'Открыть Telegram-бота';

  @override
  String get resetBotHint => 'Откройте бота и нажмите «Start»: бот пришлёт 6-значный код.';

  @override
  String get resetCodeLabel => 'Код из Telegram';

  @override
  String get resetCodeInvalid => 'Введите 6-значный код';

  @override
  String get resetCodeWrong => 'Код неверный или устарел. Введите последний код из Telegram.';

  @override
  String get newPasswordLabel => 'Новый пароль';

  @override
  String get confirmPasswordLabel => 'Повторите новый пароль';

  @override
  String get passwordsDontMatch => 'Пароли не совпадают';

  @override
  String get passwordTooShort => 'Не менее 8 символов';

  @override
  String get resetSubmit => 'Сменить пароль';

  @override
  String resetExpiresIn(String time) {
    return 'Код истечёт через $time';
  }

  @override
  String get resetExpired => 'Срок действия кода истёк. Начните заново.';

  @override
  String get resetStartOver => 'Начать заново';

  @override
  String get resetDone => 'Пароль изменён. Войдите с новым паролем.';

  @override
  String get resetUnavailable => 'Восстановление через Telegram сейчас недоступно. Обратитесь к администратору центра.';

  @override
  String get telegramOpenFailed => 'Не удалось открыть Telegram. Проверьте, что приложение установлено.';

  @override
  String get changePasswordTitle => 'Установите новый пароль';

  @override
  String get changePasswordBody => 'Этот пароль выдал администратор. Чтобы продолжить, задайте свой новый пароль.';

  @override
  String get currentPasswordLabel => 'Текущий пароль';

  @override
  String get currentPasswordWrong => 'Неверный текущий пароль';

  @override
  String get save => 'Сохранить';

  @override
  String get passwordChanged => 'Пароль сохранён';

  @override
  String get navHome => 'Главная';

  @override
  String get navSchedule => 'Расписание';

  @override
  String get navHomework => 'Задания';

  @override
  String get navGroups => 'Группы';

  @override
  String get navProfile => 'Профиль';

  @override
  String get roleStudent => 'Ученик';

  @override
  String get roleTeacher => 'Преподаватель';

  @override
  String greeting(String name) {
    return 'Привет, $name!';
  }

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get language => 'Язык';

  @override
  String get languageUz => 'Oʻzbekcha';

  @override
  String get languageRu => 'Русский';

  @override
  String get theme => 'Тема';

  @override
  String get themeSystem => 'Система';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get logout => 'Выйти';

  @override
  String get logoutConfirmTitle => 'Выйти из аккаунта?';

  @override
  String get logoutConfirmBody => 'Данные на этом устройстве будут удалены.';

  @override
  String get cancel => 'Отмена';

  @override
  String get retry => 'Повторить';

  @override
  String get offlineBanner => 'Нет интернета — показаны сохранённые данные';

  @override
  String staleData(String time) {
    return 'По состоянию на $time';
  }

  @override
  String currencySum(String amount) {
    return '$amount сум';
  }

  @override
  String get loading => 'Загрузка';

  @override
  String get today => 'Сегодня';

  @override
  String get tomorrow => 'Завтра';

  @override
  String get seeAll => 'Все';

  @override
  String get previousWeek => 'Предыдущая неделя';

  @override
  String get nextWeek => 'Следующая неделя';

  @override
  String get hasLessons => 'есть занятия';

  @override
  String get weekdayShortMon => 'Пн';

  @override
  String get weekdayShortTue => 'Вт';

  @override
  String get weekdayShortWed => 'Ср';

  @override
  String get weekdayShortThu => 'Чт';

  @override
  String get weekdayShortFri => 'Пт';

  @override
  String get weekdayShortSat => 'Сб';

  @override
  String get weekdayShortSun => 'Вс';

  @override
  String get weekdayMon => 'Понедельник';

  @override
  String get weekdayTue => 'Вторник';

  @override
  String get weekdayWed => 'Среда';

  @override
  String get weekdayThu => 'Четверг';

  @override
  String get weekdayFri => 'Пятница';

  @override
  String get weekdaySat => 'Суббота';

  @override
  String get weekdaySun => 'Воскресенье';

  @override
  String lessonRoom(String room) {
    return 'Каб.: $room';
  }

  @override
  String get lessonCancelled => 'Отменено';

  @override
  String get noLessonsDay => 'В этот день занятий нет';

  @override
  String get homeNextLesson => 'Следующее занятие';

  @override
  String get homeNoUpcoming => 'В ближайшие две недели занятий нет';

  @override
  String get homeProgress => 'Показатели';

  @override
  String get homeAttendance => 'Посещаемость';

  @override
  String get homeOpenHomework => 'Осталось сдать';

  @override
  String get homeDueSoon => 'Скоро сдавать';

  @override
  String get homeNothingDue => 'На ближайшую неделю заданий нет';

  @override
  String get hwTabNew => 'Новые';

  @override
  String get hwTabSubmitted => 'Сданы';

  @override
  String get hwTabGraded => 'Оценены';

  @override
  String get hwNew => 'Новое';

  @override
  String get hwSubmitted => 'На проверке';

  @override
  String get hwGraded => 'Оценено';

  @override
  String get hwOverdue => 'Просрочено';

  @override
  String get hwLate => 'Сдано с опозданием';

  @override
  String get hwClosed => 'Закрыто';

  @override
  String hwDue(String date) {
    return 'Срок: $date';
  }

  @override
  String hwMaxScore(int score) {
    return 'Максимальный балл: $score';
  }

  @override
  String hwScoreOf(int score, int max) {
    return '$score баллов из $max';
  }

  @override
  String get hwEmptyNew => 'Новых заданий нет';

  @override
  String get hwEmptySubmitted => 'Нет заданий на проверке';

  @override
  String get hwEmptyGraded => 'Оценённых заданий пока нет';

  @override
  String get hwDetailTitle => 'Задание';

  @override
  String get hwNotFound => 'Задание не найдено. Возможно, оно удалено или не относится к вашей группе.';

  @override
  String get hwTeacherFiles => 'Файлы преподавателя';

  @override
  String get hwYourAnswer => 'Ваш ответ';

  @override
  String hwSubmittedAt(String time) {
    return 'Отправлено: $time';
  }

  @override
  String get hwGrade => 'Оценка';

  @override
  String get hwFeedback => 'Комментарий преподавателя';

  @override
  String get hwSubmitAction => 'Отправить ответ';

  @override
  String get hwEditAction => 'Изменить ответ';

  @override
  String get hwClosedNoSubmit => 'Задание закрыто, ответы больше не принимаются.';

  @override
  String get hwOfflineSubmit => 'Чтобы отправить ответ, подключитесь к интернету.';

  @override
  String get hwCannotEdit => 'Ответ на это задание нельзя отправить или изменить.';

  @override
  String get hwAnswerLabel => 'Текст ответа';

  @override
  String get hwAnswerHint => 'Напишите ответ или прикрепите файл';

  @override
  String get hwAnswerEmpty => 'Напишите ответ или прикрепите хотя бы один файл';

  @override
  String hwFiles(int count, int max) {
    return 'Файлы ($count/$max)';
  }

  @override
  String get hwSendButton => 'Отправить';

  @override
  String get hwSent => 'Ответ отправлен';

  @override
  String get hwUpdated => 'Ответ обновлён';

  @override
  String get hwDraftKept => 'Введённое сохранено — отправьте ещё раз.';

  @override
  String get hwLeaveTitle => 'Ответ не сохранится';

  @override
  String get hwLeaveBody => 'Неотправленные изменения будут потеряны.';

  @override
  String get hwLeaveConfirm => 'Выйти';

  @override
  String get fileAdd => 'Добавить файл';

  @override
  String get fileRules => 'JPG, PNG, HEIC, PDF, DOC, DOCX · до 10 МБ каждый';

  @override
  String get fileRemove => 'Убрать файл';

  @override
  String get fileOpenHint => 'открыть';

  @override
  String get fileNoApp => 'Нет приложения, чтобы открыть этот файл';

  @override
  String get fileOpenFailed => 'Не удалось открыть файл';

  @override
  String get filePickFailed => 'Не удалось выбрать файл. Попробуйте ещё раз.';

  @override
  String fileBadType(String name) {
    return 'Тип файла «$name» не поддерживается';
  }

  @override
  String fileTooBig(String name) {
    return '«$name» больше 10 МБ';
  }

  @override
  String fileTooMany(int max) {
    return 'Можно прикрепить не больше $max файлов';
  }

  @override
  String fileUploading(int percent) {
    return 'Загрузка… $percent%';
  }

  @override
  String get fileUploadFailed => 'Не загружен — повторим при следующей отправке';

  @override
  String get fileNotUploaded => 'загрузится при отправке';

  @override
  String get profileRecords => 'Учёба';

  @override
  String get profileGroups => 'Мои группы';

  @override
  String get profileAttendance => 'История посещаемости';

  @override
  String get profileGrades => 'Оценки';

  @override
  String get profilePayments => 'Оплаты';

  @override
  String get profilePhone => 'Телефон';

  @override
  String get profileStudentCode => 'Код ученика';

  @override
  String get profileBranch => 'Филиал';

  @override
  String get groupsEmpty => 'Вы пока не состоите ни в одной группе';

  @override
  String get memberActive => 'Учится';

  @override
  String get memberCompleted => 'Окончил(а)';

  @override
  String get memberSuspended => 'Приостановлено';

  @override
  String get memberTransferred => 'Переведён(а)';

  @override
  String get memberDropped => 'Выбыл(а)';

  @override
  String get attPresent => 'Присутствовал';

  @override
  String get attAbsent => 'Отсутствовал';

  @override
  String get attLate => 'Опоздал';

  @override
  String get attExcused => 'Уважительная причина';

  @override
  String get attEarlyLeave => 'Ушёл раньше';

  @override
  String get attSick => 'Болел';

  @override
  String get attendanceEmpty => 'Посещаемость пока не отмечалась';

  @override
  String attendanceRate(int percent) {
    return 'Общая посещаемость: $percent%';
  }

  @override
  String get gradesEmpty => 'Оценок пока нет';

  @override
  String get gradeFinal => 'Итог';

  @override
  String get gradeHomework => 'Задания';

  @override
  String get gradeExams => 'Экзамены';

  @override
  String get trendUp => 'Растёт';

  @override
  String get trendDown => 'Снижается';

  @override
  String get trendStable => 'Стабильно';

  @override
  String get paymentsEmpty => 'Счетов пока нет';

  @override
  String get paymentsDebt => 'К оплате';

  @override
  String get paymentsAllPaid => 'Задолженности нет';

  @override
  String get paymentsWebHint => 'Оплата — в учебном центре или на сайте mentorio.uz.';

  @override
  String get invPending => 'Не оплачен';

  @override
  String get invPartial => 'Оплачен частично';

  @override
  String get invPaid => 'Оплачен';

  @override
  String get invOverdue => 'Просрочен';

  @override
  String get invCancelled => 'Отменён';

  @override
  String get invRefunded => 'Возвращён';

  @override
  String get invDraft => 'Черновик';

  @override
  String invPeriod(String month, String year) {
    return 'за $month.$year';
  }

  @override
  String invDue(String date) {
    return 'Срок: $date';
  }

  @override
  String get invTotal => 'Сумма';

  @override
  String get invPaidAmount => 'Оплачено';

  @override
  String get invBalance => 'Остаток';

  @override
  String get fieldGroup => 'Группа';

  @override
  String get fieldTitle => 'Название';

  @override
  String get fieldDescription => 'Текст задания';

  @override
  String get fieldDueDate => 'Срок сдачи';

  @override
  String get fieldMaxScore => 'Макс. балл';

  @override
  String get fieldRequired => 'Обязательное поле';

  @override
  String fieldMaxScoreError(int max) {
    return 'Целое число от 1 до $max';
  }

  @override
  String get gradeTitle => 'Оценка работы';

  @override
  String gradeScoreLabel(int max) {
    return 'Балл (0–$max)';
  }

  @override
  String gradeScoreError(int max) {
    return 'Введите целое число от 0 до $max';
  }

  @override
  String get gradeFeedbackLabel => 'Комментарий (необязательно)';

  @override
  String get gradeSave => 'Сохранить оценку';

  @override
  String get gradeSaved => 'Оценка сохранена';

  @override
  String get gradeNoText => 'Текста нет — только файлы';

  @override
  String get gradeLeaveTitle => 'Оценка не сохранится';

  @override
  String get groupActive => 'Активна';

  @override
  String get groupForming => 'Набор';

  @override
  String get groupCompleted => 'Завершена';

  @override
  String get groupCancelled => 'Отменена';

  @override
  String get groupArchived => 'В архиве';

  @override
  String get groupNoTimetable => 'Расписание не задано';

  @override
  String get groupRoster => 'Ученики';

  @override
  String groupStudents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count учеников',
      few: '$count ученика',
      one: '$count ученик',
    );
    return '$_temp0';
  }

  @override
  String get groupsEmptyTeacher => 'Вам пока не назначены группы';

  @override
  String get profileWork => 'Работа';

  @override
  String get profileMyWeek => 'Расписание на неделю';

  @override
  String get profileSalary => 'Зарплата';

  @override
  String get rcTitle => 'Посещаемость';

  @override
  String get rcHint => 'Нажмите на имя, чтобы отметить отсутствие. Опоздание и другие статусы — справа.';

  @override
  String get rcPickStatus => 'Выбрать статус';

  @override
  String get rcTapAbsent => 'Нажмите — Отсутствовал';

  @override
  String get rcTapPresent => 'Нажмите — Присутствовал';

  @override
  String rcSaveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Сохранить · $count учеников',
      few: 'Сохранить · $count ученика',
      one: 'Сохранить · $count ученик',
    );
    return '$_temp0';
  }

  @override
  String get rcSaved => 'Посещаемость сохранена';

  @override
  String get rcAlreadySaved => 'Сегодня уже сохранено. Если что-то измените — сохраните снова.';

  @override
  String get rcDraftKept => 'Отметки сохранены на телефоне — сохраните ещё раз.';

  @override
  String get rcEmptyRoster => 'В группе нет активных учеников';

  @override
  String get salaryCurrent => 'Текущие условия';

  @override
  String get salaryHistory => 'Прежние условия';

  @override
  String get salaryEmpty => 'Условия оплаты пока не внесены';

  @override
  String salarySince(String date) {
    return 'С $date';
  }

  @override
  String get salaryFixed => 'Фиксированный оклад';

  @override
  String get salaryHourly => 'Почасовая';

  @override
  String get salaryPerLesson => 'За урок';

  @override
  String get salaryPerStudent => 'За ученика';

  @override
  String get salaryPercentage => 'Процент';

  @override
  String get salaryViewOnly => 'Условия оплаты меняет администратор центра.';

  @override
  String get thTodayLessons => 'Занятия сегодня';

  @override
  String get thMyWeek => 'Неделя';

  @override
  String get thNoLessonsToday => 'Сегодня занятий нет';

  @override
  String get thStatUnmarked => 'Без отметки';

  @override
  String get thStatUngraded => 'Не проверено';

  @override
  String get thAttendanceDone => 'Отмечено';

  @override
  String get thAttendanceTodo => 'Не отмечено';

  @override
  String get thTakeAttendance => 'Отметить';

  @override
  String get thEditAttendance => 'Изменить';

  @override
  String get thwNew => 'Новое задание';

  @override
  String get thwFilterToGrade => 'Проверить';

  @override
  String get thwFilterAll => 'Все';

  @override
  String get thwEmpty => 'Вы ещё не давали заданий';

  @override
  String get thwNothingToGrade => 'Нечего проверять';

  @override
  String thwToGrade(int count) {
    return '$count не проверено';
  }

  @override
  String get thwAllGraded => 'Всё проверено';

  @override
  String thwHandedIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ответов',
      few: '$count ответа',
      one: '$count ответ',
    );
    return '$_temp0';
  }

  @override
  String get thwSubmissions => 'Ответы';

  @override
  String get thwNotHandedIn => 'Не сдал(а)';

  @override
  String get thwNeedsGrade => 'Проверить';

  @override
  String get thwNoRunningGroups => 'Нет активных групп для задания';

  @override
  String get thwCreateButton => 'Дать задание';

  @override
  String get thwCreated => 'Задание отправлено';

  @override
  String get thwLeaveTitle => 'Задание не сохранится';

  @override
  String get everyDay => 'Ежедневно';

  @override
  String groupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count групп',
      few: '$count группы',
      one: '$count группа',
    );
    return '$_temp0';
  }

  @override
  String get hwEmptyNewHint => 'Когда учитель задаст работу, она появится здесь.';

  @override
  String get hwEmptySubmittedHint => 'Отправленные ответы ждут проверки здесь.';

  @override
  String get hwEmptyGradedHint => 'Когда учитель поставит оценку, она появится здесь.';

  @override
  String get forgotPasswordHelp => 'Восстановите пароль через Telegram или обратитесь к администратору учебного центра';

  @override
  String get understood => 'Понятно';

  @override
  String get resetViaTelegram => 'Восстановить через Telegram';
}
