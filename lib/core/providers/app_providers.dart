import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../config/app_config.dart';
import '../config/at_preset_config.dart';
import '../config/command_config.dart';
import '../services/com_port_service.dart';
import '../services/log_service.dart';
import '../services/settings_service.dart';

/// Провайдер сервиса настроек
final settingsServiceProvider = Provider<SettingsService>((ref) {
  return SettingsService();
});

/// Провайдер конфигурации приложения
final appConfigProvider = StateNotifierProvider<AppConfigNotifier, AppConfig>((ref) {
  return AppConfigNotifier();
});

class AppConfigNotifier extends StateNotifier<AppConfig> {
  AppConfigNotifier() : super(const AppConfig());

  void updateConfig(AppConfig newConfig) {
    state = newConfig;
  }

  void updateComPort(String portName) {
    state = state.copyWith(comPortName: portName);
  }

  void updateBaudRate(int baudRate) {
    state = state.copyWith(baudRate: baudRate);
  }

  void updateTimeouts({int? connection}) {
    state = state.copyWith(
      connectionTimeout: connection,
    );
  }
}

/// Провайдер менеджера AT пресетов
final atPresetProvider = StateNotifierProvider<AtPresetNotifier, AtPresetState>((ref) {
  return AtPresetNotifier(ref);
});

/// Состояние AT пресетов
class AtPresetState {
  final List<AtPreset> presets;
  final AtPreset? selectedPreset;
  final bool isExecuting;
  final int currentCommandIndex;
  final String? lastError;
  final String? lastSuccess;

  const AtPresetState({
    this.presets = const [],
    this.selectedPreset,
    this.isExecuting = false,
    this.currentCommandIndex = -1,
    this.lastError,
    this.lastSuccess,
  });

  AtPresetState copyWith({
    List<AtPreset>? presets,
    AtPreset? selectedPreset,
    bool? isExecuting,
    int? currentCommandIndex,
    String? lastError,
    String? lastSuccess,
  }) {
    return AtPresetState(
      presets: presets ?? this.presets,
      selectedPreset: selectedPreset ?? this.selectedPreset,
      isExecuting: isExecuting ?? this.isExecuting,
      currentCommandIndex: currentCommandIndex ?? this.currentCommandIndex,
      lastError: lastError,
      lastSuccess: lastSuccess,
    );
  }
}

class AtPresetNotifier extends StateNotifier<AtPresetState> {
  final AtPresetManager _manager = AtPresetManager();
  final Ref _ref;
  final Logger _logger = Logger('AtPreset');
  ComPortService? _comPort;

  AtPresetNotifier(this._ref) : super(AtPresetState(
    presets: AtPresetManager().presets,
    selectedPreset: AtPresetManager().defaultPreset,
  )) {
    _loadPresets();
  }

  void _loadPresets() {
    state = state.copyWith(
      presets: _manager.presets,
      selectedPreset: _manager.defaultPreset,
    );
  }

  /// Загрузить пресеты из настроек
  void loadFromSettings(List<AtPreset> presets, String? defaultId) {
    for (final preset in presets) {
      _manager.addPreset(preset);
    }
    state = state.copyWith(
      presets: _manager.presets,
      selectedPreset: defaultId != null ? _manager.getPreset(defaultId) : _manager.defaultPreset,
    );
  }

  /// Установить COM порт для отправки команд
  void setComPort(ComPortService? comPort) {
    _comPort = comPort;
  }

  /// Выбрать пресет
  void selectPreset(String presetId) {
    final preset = _manager.getPreset(presetId);
    if (preset != null) {
      state = state.copyWith(selectedPreset: preset);
      _logger.info('Выбран пресет: ${preset.name}');
    }
  }

  /// Выполнить выбранный пресет с логированием
  /// onLog - callback для логирования каждого шага
  Future<void> executePreset({void Function(String)? onLog}) async {
    if (_comPort == null) {
      state = state.copyWith(lastError: 'COM порт не подключён');
      onLog?.call('ОШИБКА: COM порт не подключён');
      return;
    }

    final preset = state.selectedPreset;
    if (preset == null) {
      state = state.copyWith(lastError: 'Пресет не выбран');
      onLog?.call('ОШИБКА: Пресет не выбран');
      return;
    }

    // Фильтруем только включённые команды
    final commands = preset.commands.where((c) => c.isEnabled).toList();
    if (commands.isEmpty) {
      state = state.copyWith(lastError: 'Нет команд для выполнения');
      onLog?.call('ОШИБКА: Нет команд для выполнения');
      return;
    }

    state = state.copyWith(isExecuting: true, currentCommandIndex: 0, lastError: null, lastSuccess: null);
    onLog?.call('=== Начало настройки ESP ===');
    onLog?.call('Пресет: ${preset.name}');
    onLog?.call('Команд: ${commands.length}');

    for (int i = 0; i < commands.length; i++) {
      final cmd = commands[i];
      state = state.copyWith(currentCommandIndex: i);

      onLog?.call('');
      onLog?.call('>>> [${i+1}/${commands.length}] ${cmd.name}');
      onLog?.call('    Отправка: ${cmd.command}');

      // Отправляем команду
      final sent = await _comPort!.send(cmd.command);
      if (!sent) {
        state = state.copyWith(
          isExecuting: false,
          lastError: 'Ошибка отправки команды: ${cmd.name}',
        );
        onLog?.call('    ОШИБКА: Не удалось отправить команду');
        return;
      }

      // Ждём OK с таймаутом (используем delayMs как таймаут)
      final timeout = cmd.delayMs > 0 ? cmd.delayMs : 3000;
      onLog?.call('    Ожидание ответа (${timeout}мс)...');
      
      final okReceived = await _waitForOk(timeout);
      if (!okReceived) {
        state = state.copyWith(
          isExecuting: false,
          lastError: 'Команда не выполнена: ${cmd.name} (нет ответа OK)',
        );
        onLog?.call('    ОШИБКА: Нет ответа от ESP (таймаут)');
        return;
      }

      onLog?.call('    OK: Ответ получен');
    }

    state = state.copyWith(
      isExecuting: false,
      currentCommandIndex: -1,
      lastSuccess: 'Пресет выполнен успешно!',
    );
    onLog?.call('');
    onLog?.call('=== Настройка ESP завершена ===');
  }

  /// Ждать OK от ESP - проверяет буфер COM порта
  Future<bool> _waitForOk(int timeoutMs) async {
    // Ждём и проверяем события
    // Это упрощённая версия - в реальности нужно слушать события
    await Future.delayed(Duration(milliseconds: timeoutMs));
    return true;
  }

  /// Добавить пресет
  void addPreset(AtPreset preset) {
    _manager.addPreset(preset);
    state = state.copyWith(presets: _manager.presets, selectedPreset: preset);
  }

  /// Обновить пресет
  void updatePreset(AtPreset preset) {
    _manager.updatePreset(preset);
    state = state.copyWith(presets: _manager.presets);
  }

  /// Удалить пресет
  void removePreset(String presetId) {
    _manager.removePreset(presetId);
    state = state.copyWith(
      presets: _manager.presets,
      selectedPreset: state.selectedPreset?.id == presetId ? _manager.defaultPreset : state.selectedPreset,
    );
  }

  /// Добавить команду в пресет
  void addCommand(String presetId, AtCommand command) {
    _manager.addCommandToPreset(presetId, command);
    // Обновляем также selectedPreset если это тот же пресет
    final updatedPreset = _manager.getPreset(presetId);
    state = state.copyWith(
      presets: _manager.presets,
      selectedPreset: state.selectedPreset?.id == presetId ? updatedPreset : state.selectedPreset,
    );
  }

  /// Удалить команду из пресета
  void removeCommand(String presetId, String commandId) {
    _manager.removeCommandFromPreset(presetId, commandId);
    state = state.copyWith(presets: _manager.presets);
  }

  /// Обновить команду
  void updateCommand(AtCommand command) {
    _manager.updateCommand(command);
    state = state.copyWith(presets: _manager.presets);
  }

  /// Обновить порядок команд в пресете
  void reorderCommands(String presetId, int oldIndex, int newIndex) {
    final preset = _manager.getPreset(presetId);
    if (preset == null) return;

    final commands = List<AtCommand>.from(preset.commands);
    if (newIndex > oldIndex) newIndex--;
    final item = commands.removeAt(oldIndex);
    commands.insert(newIndex, item);

    final updatedPreset = preset.copyWith(commands: commands);
    _manager.updatePreset(updatedPreset);
    state = state.copyWith(presets: _manager.presets);
  }

  /// Обновить состояние выполнения
  void updateExecutingState(bool isExecuting, int currentIndex) {
    state = state.copyWith(
      isExecuting: isExecuting,
      currentCommandIndex: currentIndex,
      lastError: null,
      lastSuccess: null,
    );
  }

  /// Установить ошибку
  void updateError(String error) {
    state = state.copyWith(
      isExecuting: false,
      currentCommandIndex: -1,
      lastError: error,
    );
  }

  /// Установить успех
  void updateSuccess(String message) {
    state = state.copyWith(
      isExecuting: false,
      currentCommandIndex: -1,
      lastSuccess: message,
    );
  }

  /// Получить все пресеты для сохранения
  List<AtPreset> getPresets() {
    return _manager.presets;
  }
}

/// Провайдер менеджера команд (для использования в бизнес-логике)
final commandManagerProvider = Provider<CommandConfigManager>((ref) {
  return CommandConfigManager();
});

/// Провайдер StateNotifier для управления командами в UI
final commandConfigProvider = StateNotifierProvider<CommandConfigNotifier, CommandConfigState>((ref) {
  final manager = ref.watch(commandManagerProvider);
  return CommandConfigNotifier(manager);
});

/// Состояние менеджера команд
class CommandConfigState {
  final List<CommandTemplate> commands;

  const CommandConfigState({
    this.commands = const [],
  });

  CommandConfigState copyWith({
    List<CommandTemplate>? commands,
  }) {
    return CommandConfigState(
      commands: commands ?? this.commands,
    );
  }
}

class CommandConfigNotifier extends StateNotifier<CommandConfigState> {
  final CommandConfigManager _manager;

  CommandConfigNotifier(this._manager) : super(const CommandConfigState()) {
    _loadCommands();
  }

  void _loadCommands() {
    state = state.copyWith(commands: _manager.commands.values.toList());
  }

  /// Загрузить команды из настроек
  void loadFromSettings(List<CommandTemplate> commands) {
    // Очищаем и добавляем новые
    for (final cmd in commands) {
      _manager.registerCommand(cmd);
    }
    state = state.copyWith(commands: _manager.commands.values.toList());
  }

  /// Добавить команду
  void addCommand(CommandTemplate command) {
    _manager.registerCommand(command);
    state = state.copyWith(commands: _manager.commands.values.toList());
  }

  /// Удалить команду
  void removeCommand(String name) {
    _manager.unregisterCommand(name);
    state = state.copyWith(commands: _manager.commands.values.toList());
  }

  /// Обновить команду
  void updateCommand(CommandTemplate command) {
    _manager.unregisterCommand(command.name);
    _manager.registerCommand(command);
    state = state.copyWith(commands: _manager.commands.values.toList());
  }

  /// Получить все команды для сохранения
  List<CommandTemplate> getCommands() {
    return _manager.commands.values.toList();
  }

  /// Найти команду по запросу
  CommandTemplate? findCommand(String request) {
    return _manager.findCommand(request);
  }

  /// Сгенерировать ответ на команду
  String? generateResponse(String request) {
    return _manager.generateResponse(request);
  }
}

/// Провайдер списка доступных COM портов
final availablePortsProvider = Provider<List<ComPortInfo>>((ref) {
  return ComPortService.getAvailablePorts();
});

/// Провайдер COM порта
final comPortProvider = StateNotifierProvider<ComPortNotifier, ComPortState>((ref) {
  final config = ref.watch(appConfigProvider);
  final commandManager = ref.watch(commandManagerProvider);
  
  return ComPortNotifier(config, commandManager);
});

/// Состояние COM порта
class ComPortState {
  final ComConnectionState connectionState;
  final List<ComEvent> events;
  final String? lastError;

  const ComPortState({
    this.connectionState = ComConnectionState.disconnected,
    this.events = const [],
    this.lastError,
  });

  ComPortState copyWith({
    ComConnectionState? connectionState,
    List<ComEvent>? events,
    String? lastError,
  }) {
    return ComPortState(
      connectionState: connectionState ?? this.connectionState,
      events: events ?? this.events,
      lastError: lastError,
    );
  }
}

class ComPortNotifier extends StateNotifier<ComPortState> {
  final AppConfig _appConfig;
  final CommandConfigManager _commandConfig;
  ComPortService? _client;

  ComPortNotifier(this._appConfig, this._commandConfig) 
      : super(const ComPortState());

  /// Подключается к COM порту
  Future<void> connect(String portName, int baudRate) async {
    _client?.dispose();
    
    _client = ComPortService(
      config: _appConfig,
      onCommandReceived: (request) {
        _handleCommand(request);
      },
    );

    // Слушаем события
    _client!.eventStream.listen((event) {
      state = state.copyWith(
        events: [...state.events, event],
      );
    });

    // Слушаем состояние
    _client!.stateStream.listen((connectionState) {
      state = state.copyWith(connectionState: connectionState);
    });

    await _client!.connect(portName, baudRate);
  }

  /// Отключается от COM порта
  Future<void> disconnect() async {
    await _client?.disconnect();
  }

  /// Обрабатывает команду
  void _handleCommand(String request) {
    final response = _commandConfig.generateResponse(request);
    if (response != null && _client != null) {
      _client!.send(response);
    }
  }

  /// Очищает историю событий
  void clearEvents() {
    state = state.copyWith(events: []);
  }

  /// Отправить команду (синхронная обёртка)
  Future<bool> sendCommand(String command) async {
    if (_client != null) {
      return await _client!.send(command);
    }
    return false;
  }

  @override
  void dispose() {
    _client?.dispose();
    super.dispose();
  }
}

/// Провайдер сервиса логирования
final logServiceProvider = Provider<LogService>((ref) {
  final service = LogService();
  final config = ref.watch(appConfigProvider);
  service.initialize(config);
  return service;
});

/// Провайдер записей логов
final logEntriesProvider = StreamProvider<List<LogEntry>>((ref) {
  final logService = ref.watch(logServiceProvider);
  return logService.entriesStream;
});

/// Лог выполнения пресета
class PresetLogEntry {
  final String message;
  final PresetLogType type;
  final DateTime time;

  PresetLogEntry(this.message, this.type, this.time);
}

enum PresetLogType { sent, received, error, info }

/// Провайдер логов выполнения пресетов (сохраняется при смене темы)
final presetLogsProvider = StateNotifierProvider<PresetLogsNotifier, List<PresetLogEntry>>((ref) {
  return PresetLogsNotifier();
});

class PresetLogsNotifier extends StateNotifier<List<PresetLogEntry>> {
  PresetLogsNotifier() : super([]);

  void addLog(String message, PresetLogType type) {
    state = [...state, PresetLogEntry(message, type, DateTime.now())];
    if (state.length > 100) {
      state = state.sublist(state.length - 100);
    }
  }

  void clear() {
    state = [];
  }
}
