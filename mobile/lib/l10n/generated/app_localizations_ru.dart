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
  String get loginSubtitle =>
      'Войдите с логином и паролем, которые выдал ваш учебный центр';

  @override
  String get loginIdLabel => 'Логин';

  @override
  String get loginIdHint => 'Например, 901234567';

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
  String get errorAccountInactive =>
      'Ваша учётная запись неактивна. Обратитесь к администратору центра.';

  @override
  String get errorOffline =>
      'Нет подключения к интернету. Проверьте сеть и попробуйте снова.';

  @override
  String get errorTimeout => 'Сервер не ответил. Попробуйте чуть позже.';

  @override
  String get errorRateLimited =>
      'Слишком много запросов. Подождите минуту и попробуйте снова.';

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
  String get resetBotHint =>
      'Откройте бота и нажмите «Start»: бот пришлёт 6-значный код.';

  @override
  String get resetCodeLabel => 'Код из Telegram';

  @override
  String get resetCodeInvalid => 'Введите 6-значный код';

  @override
  String get resetCodeWrong =>
      'Код неверный или устарел. Введите последний код из Telegram.';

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
  String get resetUnavailable =>
      'Восстановление через Telegram сейчас недоступно. Обратитесь к администратору центра.';

  @override
  String get telegramOpenFailed =>
      'Не удалось открыть Telegram. Проверьте, что приложение установлено.';

  @override
  String get changePasswordTitle => 'Установите новый пароль';

  @override
  String get changePasswordBody =>
      'Этот пароль выдал администратор. Чтобы продолжить, задайте свой новый пароль.';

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
  String get sectionInProgress => 'Этот раздел появится на следующем этапе.';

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
  String get themeSystem => 'Как в системе';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get glassEffect => 'Эффект стекла';

  @override
  String get glassAuto => 'Автоматически';

  @override
  String get glassFull => 'Полный';

  @override
  String get glassSimple => 'Простой';

  @override
  String get glassOff => 'Выключен';

  @override
  String get glassAutoHint =>
      'Переключится на простой режим, если устройство тормозит';

  @override
  String get glassHighContrast =>
      'В системе включён высокий контраст: стекло выключено';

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
}
