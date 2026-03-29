import 'package:flutter/material.dart';

/// ============================================================
/// LOCALIZATION SYSTEM - Легко расширяемая система локализации
/// ============================================================

/// Доступные языки - легко добавить новые
class AppLocales {
  static const all = [
    Locale('en'), // English
    Locale('ru'), // Russian
    // Добавить новые языки здесь:
    // Locale('es'), // Spanish
    // Locale('de'), // German
    // Locale('zh'), // Chinese
    // Locale('ja'), // Japanese
  ];
  
  static const names = {
    'en': 'English',
    'ru': 'Русский',
    // Добавить названия новых языков
  };
  
  /// Получить название языка по коду
  static String getName(String code) => names[code] ?? code;
  
  /// Проверить поддерживается ли язык
  static bool isSupported(String code) => names.containsKey(code);
}

/// Переводы - расширяемый словарь
/// Формат: 'код_языка': { 'ключ': 'значение' }
class _Translations {
  static const Map<String, Map<String, String>> data = {
    'en': _en,
    'ru': _ru,
  };
  
  /// Получить перевод
  static String get(String langCode, String key) {
    return data[langCode]?[key] ?? data['en']?[key] ?? key;
  }
}

/// ============================================================
/// LOCALIZATIONS CLASS
/// ============================================================

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ?? AppLocalizations(const Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();
  
  static const supportedLocales = AppLocales.all;

  String get _lang => locale.languageCode;

  // Shorthand for translations
  String _t(String key) => _Translations.get(_lang, key);

  // ========== APP ==========
  String get appName => _t('appName');
  String get appVersion => _t('appVersion');

  // ========== NAVIGATION ==========
  String get navDashboard => _t('navDashboard');
  String get navCommands => _t('navCommands');
  String get navEspSetup => _t('navEspSetup');
  String get navSettings => _t('navSettings');

  // ========== CONNECTION ==========
  String get connectionTitle => _t('connectionTitle');
  String get connectionSubtitle => _t('connectionSubtitle');
  String get selectComPort => _t('selectComPort');
  String get noComPortsFound => _t('noComPortsFound');
  String get refreshPorts => _t('refreshPorts');
  String get baudRate => _t('baudRate');
  String get recommendedBaud => _t('recommendedBaud');
  String get connect => _t('connect');
  String get disconnect => _t('disconnect');
  String get connecting => _t('connecting');
  String get connected => _t('connected');
  String get disconnected => _t('disconnected');
  String get connectionError => _t('connectionError');
  String get connectionTimeout => _t('connectionTimeout');
  String get statusConnected => _t('statusConnected');
  String get statusDisconnected => _t('statusDisconnected');

  // ========== COMMANDS ==========
  String get commandsTitle => _t('commandsTitle');
  String get commandsSubtitle => _t('commandsSubtitle');
  String get addCommand => _t('addCommand');
  String get editCommand => _t('editCommand');
  String get deleteCommand => _t('deleteCommand');
  String get noCommands => _t('noCommands');
  String get noCommandsHint => _t('noCommandsHint');
  String get commandName => _t('commandName');
  String get commandPattern => _t('commandPattern');
  String get commandResponse => _t('commandResponse');
  String get responsePrefix => _t('responsePrefix');
  String get responseContent => _t('responseContent');
  String get jsonFormat => _t('jsonFormat');
  String get test => _t('test');
  String get testCommand => _t('testCommand');
  String get request => _t('request');
  String get response => _t('response');
  String get noResponse => _t('noResponse');

  // ========== PRESETS ==========
  String get presetsTitle => _t('presetsTitle');
  String get selectPreset => _t('selectPreset');
  String get newPreset => _t('newPreset');
  String get editPreset => _t('editPreset');
  String get deletePreset => _t('deletePreset');
  String get presetName => _t('presetName');
  String get presetCommands => _t('presetCommands');
  String get noPresetSelected => _t('noPresetSelected');
  String get selectPresetHint => _t('selectPresetHint');
  String get addPresetCommand => _t('addPresetCommand');
  String get noCommandsInPreset => _t('noCommandsInPreset');
  String get addCommandToPreset => _t('addCommandToPreset');

  // ========== ESP SETUP ==========
  String get espSetupTitle => _t('espSetupTitle');
  String get executePreset => _t('executePreset');
  String get executing => _t('executing');
  String get executionComplete => _t('executionComplete');
  String get executionError => _t('executionError');
  String get commands => _t('commands');
  String get logs => _t('logs');
  String get showLog => _t('showLog');
  String get hideLog => _t('hideLog');
  String get logEmpty => _t('logEmpty');
  String get runLogHint => _t('runLogHint');
  String get connectToRun => _t('connectToRun');

  // ========== LOG ==========
  String get logStartSetup => _t('logStartSetup');
  String get logPresetName => _t('logPresetName');
  String get logCommandsCount => _t('logCommandsCount');
  String get logSending => _t('logSending');
  String get logWaitingResponse => _t('logWaitingResponse');
  String get logTimeout => _t('logTimeout');
  String get logComplete => _t('logComplete');
  String get logSendError => _t('logSendError');
  String get logResponseOk => _t('logResponseOk');
  String get logResponseError => _t('logResponseError');

  // ========== SETTINGS ==========
  String get settingsTitle => _t('settingsTitle');
  String get appearance => _t('appearance');
  String get appearanceSubtitle => _t('appearanceSubtitle');
  String get theme => _t('theme');
  String get themeSystem => _t('themeSystem');
  String get themeLight => _t('themeLight');
  String get themeDark => _t('themeDark');
  String get language => _t('language');
  String get languageSubtitle => _t('languageSubtitle');
  String get connectionSettings => _t('connectionSettings');
  String get connectionSettingsSubtitle => _t('connectionSettingsSubtitle');
  String get timeouts => _t('timeouts');
  String get save => _t('save');
  String get reset => _t('reset');
  String get resetDefaults => _t('resetDefaults');
  String get settingsSaved => _t('settingsSaved');
  String get settingsReset => _t('settingsReset');
  String get profileManagement => _t('profileManagement');
  String get profileManagementSubtitle => _t('profileManagementSubtitle');
  String get exportProfile => _t('exportProfile');
  String get importProfile => _t('importProfile');
  String get profileExported => _t('profileExported');
  String get profileImported => _t('profileImported');
  String get importedCommands => _t('importedCommands');
  String get importedPresets => _t('importedPresets');
  String get about => _t('about');
  String get aboutSubtitle => _t('aboutSubtitle');
  String get platform => _t('platform');
  String get mode => _t('mode');
  String get purpose => _t('purpose');

  // ========== DIALOGS ==========
  String get cancel => _t('cancel');
  String get delete => _t('delete');
  String get confirmDelete => _t('confirmDelete');
  String get confirmDeletePreset => _t('confirmDeletePreset');

  // ========== COMMON ==========
  String get enabled => _t('enabled');
  String get disabled => _t('disabled');
  String get timeout => _t('timeout');
  String get milliseconds => _t('milliseconds');
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocales.isSupported(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async => AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

// ============================================================
// TRANSLATIONS - English (Default)
// ============================================================

const Map<String, String> _en = {
  // App
  'appName': 'ESP Doctor',
  'appVersion': '1.0.0',

  // Navigation
  'navDashboard': 'Dashboard',
  'navCommands': 'Commands',
  'navEspSetup': 'ESP Setup',
  'navSettings': 'Settings',

  // Connection
  'connectionTitle': 'Connection',
  'connectionSubtitle': 'Connect to ESP device via COM port',
  'selectComPort': 'Select COM port',
  'noComPortsFound': 'No COM ports found. Connect ESP and click Refresh.',
  'refreshPorts': 'Refresh',
  'baudRate': 'Baud rate',
  'recommendedBaud': 'Recommended',
  'connect': 'Connect',
  'disconnect': 'Disconnect',
  'connecting': 'Connecting...',
  'connected': 'Connected',
  'disconnected': 'Disconnected',
  'connectionError': 'Connection error',
  'connectionTimeout': 'Timeout (sec)',
  'statusConnected': 'Connected',
  'statusDisconnected': 'Disconnected',

  // Commands
  'commandsTitle': 'Commands',
  'commandsSubtitle': 'Configure request-response templates',
  'addCommand': 'Add Command',
  'editCommand': 'Edit Command',
  'deleteCommand': 'Delete Command',
  'noCommands': 'No commands registered',
  'noCommandsHint': 'Add a command to handle ESP requests',
  'commandName': 'Command name',
  'commandPattern': 'Request pattern',
  'commandResponse': 'Response template',
  'responsePrefix': 'Response prefix',
  'responseContent': 'Response content',
  'jsonFormat': 'JSON format',
  'test': 'Test',
  'testCommand': 'Test Command',
  'request': 'Request',
  'response': 'Response',
  'noResponse': '(no response)',

  // Presets
  'presetsTitle': 'Presets',
  'selectPreset': 'Select preset',
  'newPreset': 'New Preset',
  'editPreset': 'Edit Preset',
  'deletePreset': 'Delete Preset',
  'presetName': 'Preset name',
  'presetCommands': 'Commands',
  'noPresetSelected': 'Select a preset',
  'selectPresetHint': 'Select a preset',
  'addPresetCommand': 'Add Command',
  'noCommandsInPreset': 'No commands',
  'addCommandToPreset': 'Add command',

  // ESP Setup
  'espSetupTitle': 'ESP Setup',
  'executePreset': 'Run Setup',
  'executing': 'Executing...',
  'executionComplete': 'Setup completed!',
  'executionError': 'Setup failed',
  'commands': 'Commands',
  'logs': 'Logs',
  'showLog': 'Show Log',
  'hideLog': 'Hide Log',
  'logEmpty': 'Log is empty',
  'runLogHint': 'Run setup to view logs',
  'connectToRun': 'Connect to run setup',

  // Log
  'logStartSetup': '=== Setup Started ===',
  'logPresetName': 'Preset:',
  'logCommandsCount': 'Commands:',
  'logSending': 'Sending',
  'logWaitingResponse': 'Waiting...',
  'logTimeout': '(timeout)',
  'logComplete': '=== Complete ===',
  'logSendError': 'ERROR: Send failed',
  'logResponseOk': 'OK',
  'logResponseError': 'ERROR',

  // Settings
  'settingsTitle': 'Settings',
  'appearance': 'Appearance',
  'appearanceSubtitle': 'Theme and language settings',
  'theme': 'Theme',
  'themeSystem': 'System',
  'themeLight': 'Light',
  'themeDark': 'Dark',
  'language': 'Language',
  'languageSubtitle': 'Select application language',
  'connectionSettings': 'Connection',
  'connectionSettingsSubtitle': 'COM port configuration',
  'timeouts': 'Timeouts',
  'save': 'Save',
  'reset': 'Reset',
  'resetDefaults': 'Reset',
  'settingsSaved': 'Settings saved',
  'settingsReset': 'Settings reset',
  'profileManagement': 'Profiles',
  'profileManagementSubtitle': 'Save and load configurations',
  'exportProfile': 'Export',
  'importProfile': 'Import',
  'profileExported': 'Profile exported',
  'profileImported': 'Profile imported',
  'importedCommands': 'commands',
  'importedPresets': 'presets',
  'about': 'About',
  'aboutSubtitle': 'Application info',
  'platform': 'Platform',
  'mode': 'Mode',
  'purpose': 'Purpose',

  // Dialogs
  'cancel': 'Cancel',
  'delete': 'Delete',
  'confirmDelete': 'Delete?',
  'confirmDeletePreset': 'Delete preset',

  // Common
  'enabled': 'Enabled',
  'disabled': 'Disabled',
  'timeout': 'Timeout',
  'milliseconds': 'ms',
};

// ============================================================
// TRANSLATIONS - Russian
// ============================================================

const Map<String, String> _ru = {
  // App
  'appName': 'ESP Doctor',
  'appVersion': '1.0.0',

  // Navigation
  'navDashboard': 'Панель',
  'navCommands': 'Команды',
  'navEspSetup': 'Настройка ESP',
  'navSettings': 'Настройки',

  // Connection
  'connectionTitle': 'Подключение',
  'connectionSubtitle': 'Подключение к ESP через COM порт',
  'selectComPort': 'Выберите COM порт',
  'noComPortsFound': 'COM порты не найдены',
  'refreshPorts': 'Обновить',
  'baudRate': 'Скорость',
  'recommendedBaud': 'Рекомендуемая',
  'connect': 'Подключить',
  'disconnect': 'Отключить',
  'connecting': 'Подключение...',
  'connected': 'Подключено',
  'disconnected': 'Отключено',
  'connectionError': 'Ошибка',
  'connectionTimeout': 'Таймаут (сек)',
  'statusConnected': 'Подключено',
  'statusDisconnected': 'Отключено',

  // Commands
  'commandsTitle': 'Команды',
  'commandsSubtitle': 'Шаблоны запросов и ответов',
  'addCommand': 'Добавить',
  'editCommand': 'Редактировать',
  'deleteCommand': 'Удалить',
  'noCommands': 'Нет команд',
  'noCommandsHint': 'Добавьте команду',
  'commandName': 'Название',
  'commandPattern': 'Запрос',
  'commandResponse': 'Ответ',
  'responsePrefix': 'Префикс',
  'responseContent': 'Содержимое',
  'jsonFormat': 'JSON',
  'test': 'Тест',
  'testCommand': 'Тест команды',
  'request': 'Запрос',
  'response': 'Ответ',
  'noResponse': '(нет)',

  // Presets
  'presetsTitle': 'Пресеты',
  'selectPreset': 'Выберите',
  'newPreset': 'Новый',
  'editPreset': 'Редактировать',
  'deletePreset': 'Удалить',
  'presetName': 'Название',
  'presetCommands': 'Команды',
  'noPresetSelected': 'Выберите пресет',
  'selectPresetHint': 'Выберите',
  'addPresetCommand': 'Добавить',
  'noCommandsInPreset': 'Нет команд',
  'addCommandToPreset': 'Добавить',

  // ESP Setup
  'espSetupTitle': 'Настройка ESP',
  'executePreset': 'Запустить',
  'executing': 'Выполнение...',
  'executionComplete': 'Готово!',
  'executionError': 'Ошибка',
  'commands': 'Команды',
  'logs': 'Логи',
  'showLog': 'Лог',
  'hideLog': 'Скрыть',
  'logEmpty': 'Лог пуст',
  'runLogHint': 'Запустите настройку',
  'connectToRun': 'Подключитесь',

  // Log
  'logStartSetup': '=== Начало ===',
  'logPresetName': 'Пресет:',
  'logCommandsCount': 'Команд:',
  'logSending': 'Отправка',
  'logWaitingResponse': 'Ожидание...',
  'logTimeout': '(таймаут)',
  'logComplete': '=== Готово ===',
  'logSendError': 'ОШИБКА',
  'logResponseOk': 'OK',
  'logResponseError': 'ERROR',

  // Settings
  'settingsTitle': 'Настройки',
  'appearance': 'Оформление',
  'appearanceSubtitle': 'Тема и язык',
  'theme': 'Тема',
  'themeSystem': 'Системная',
  'themeLight': 'Светлая',
  'themeDark': 'Тёмная',
  'language': 'Язык',
  'languageSubtitle': 'Выберите язык',
  'connectionSettings': 'Подключение',
  'connectionSettingsSubtitle': 'Настройка COM порта',
  'timeouts': 'Таймауты',
  'save': 'Сохранить',
  'reset': 'Сброс',
  'resetDefaults': 'Сбросить',
  'settingsSaved': 'Сохранено',
  'settingsReset': 'Сброшено',
  'profileManagement': 'Профили',
  'profileManagementSubtitle': 'Сохранение и загрузка',
  'exportProfile': 'Экспорт',
  'importProfile': 'Импорт',
  'profileExported': 'Экспортировано',
  'profileImported': 'Импортировано',
  'importedCommands': 'команд',
  'importedPresets': 'пресетов',
  'about': 'О приложении',
  'aboutSubtitle': 'Информация',
  'platform': 'Платформа',
  'mode': 'Режим',
  'purpose': 'Назначение',

  // Dialogs
  'cancel': 'Отмена',
  'delete': 'Удалить',
  'confirmDelete': 'Удалить?',
  'confirmDeletePreset': 'Удалить пресет',

  // Common
  'enabled': 'Включено',
  'disabled': 'Отключено',
  'timeout': 'Таймаут',
  'milliseconds': 'мс',
};
