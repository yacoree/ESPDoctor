import 'package:logging/logging.dart';

/// Модель AT команды
class AtCommand {
  final String id;
  final String name;
  final String command;
  final bool isEnabled;
  final int delayMs; // Задержка после выполнения команды
  final String expectedResponse; // Ожидаемый ответ от ESP (по умолчанию OK)

  const AtCommand({
    required this.id,
    required this.name,
    required this.command,
    this.isEnabled = true,
    this.delayMs = 0,
    this.expectedResponse = 'OK',
  });

  AtCommand copyWith({
    String? id,
    String? name,
    String? command,
    bool? isEnabled,
    int? delayMs,
    String? expectedResponse,
  }) {
    return AtCommand(
      id: id ?? this.id,
      name: name ?? this.name,
      command: command ?? this.command,
      isEnabled: isEnabled ?? this.isEnabled,
      delayMs: delayMs ?? this.delayMs,
      expectedResponse: expectedResponse ?? this.expectedResponse,
    );
  }

  /// Получить команду с завершающим \r\n
  String getCommandWithTerminator() {
    return '$command\r\n';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'command': command,
      'isEnabled': isEnabled,
      'delayMs': delayMs,
      'expectedResponse': expectedResponse,
    };
  }

  factory AtCommand.fromJson(Map<String, dynamic> json) {
    return AtCommand(
      id: json['id'] as String,
      name: json['name'] as String,
      command: json['command'] as String,
      isEnabled: json['isEnabled'] as bool? ?? true,
      delayMs: json['delayMs'] as int? ?? 0,
      expectedResponse: json['expectedResponse'] as String? ?? 'OK',
    );
  }
}

/// Пресет - набор команд для последовательной отправки
class AtPreset {
  final String id;
  final String name;
  final List<AtCommand> commands;
  final bool isDefault;

  const AtPreset({
    required this.id,
    required this.name,
    required this.commands,
    this.isDefault = false,
  });

  AtPreset copyWith({
    String? id,
    String? name,
    List<AtCommand>? commands,
    bool? isDefault,
  }) {
    return AtPreset(
      id: id ?? this.id,
      name: name ?? this.name,
      commands: commands ?? this.commands,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'commands': commands.map((c) => c.toJson()).toList(),
      'isDefault': isDefault,
    };
  }

  factory AtPreset.fromJson(Map<String, dynamic> json) {
    return AtPreset(
      id: json['id'] as String,
      name: json['name'] as String,
      commands: (json['commands'] as List)
          .map((c) => AtCommand.fromJson(c as Map<String, dynamic>))
          .toList(),
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }
}

/// Менеджер пресетов AT команд
class AtPresetManager {
  final Logger _logger = Logger('AtPreset');
  
  final Map<String, AtPreset> _presets = {};
  final Map<String, AtCommand> _allCommands = {};

  AtPresetManager() {
    _loadDefaultPresets();
  }

  /// Загрузить пресеты по умолчанию
  void _loadDefaultPresets() {
    // Команды по умолчанию
    final defaultCommands = [
      const AtCommand(
        id: 'cmd_1',
        name: 'Перезагрузка',
        command: 'AT+RST',
        isEnabled: true,
        delayMs: 3000,
      ),
      const AtCommand(
        id: 'cmd_2',
        name: 'Режим AP',
        command: 'AT+CWMODE=2',
        isEnabled: true,
        delayMs: 500,
      ),
      const AtCommand(
        id: 'cmd_3',
        name: 'Мультисоединение',
        command: 'AT+CIPMUX=1',
        isEnabled: true,
        delayMs: 500,
      ),
      const AtCommand(
        id: 'cmd_4',
        name: 'Настройка WiFi',
        command: r'AT+CWSAP="RMS-X2pro","$0T0NA2000",4,3,2,0',
        isEnabled: true,
        delayMs: 2000,
      ),
      const AtCommand(
        id: 'cmd_5',
        name: 'Запуск сервера',
        command: 'AT+CIPSERVER=1,48999',
        isEnabled: true,
        delayMs: 1000,
      ),
      const AtCommand(
        id: 'cmd_6',
        name: 'IP адрес',
        command: 'AT+CIPAP="192.168.111.1"',
        isEnabled: true,
        delayMs: 500,
      ),
    ];

    final defaultPreset = AtPreset(
      id: 'preset_default',
      name: 'Настройка ESP (по умолчанию)',
      commands: defaultCommands,
      isDefault: true,
    );

    _presets[defaultPreset.id] = defaultPreset;
    
    // Добавляем команды в общий список
    for (final cmd in defaultCommands) {
      _allCommands[cmd.id] = cmd;
    }

    _logger.info('Загружен пресет по умолчанию с ${defaultCommands.length} командами');
  }

  /// Получить все пресеты
  List<AtPreset> get presets => _presets.values.toList();

  /// Получить пресет по ID
  AtPreset? getPreset(String id) => _presets[id];

  /// Получить пресет по умолчанию
  AtPreset? get defaultPreset {
    for (final preset in _presets.values) {
      if (preset.isDefault) return preset;
    }
    return _presets.isNotEmpty ? _presets.values.first : null;
  }

  /// Добавить пресет
  void addPreset(AtPreset preset) {
    _presets[preset.id] = preset;
    _logger.info('Добавлен пресет: ${preset.name}');
  }

  /// Обновить пресет
  void updatePreset(AtPreset preset) {
    _presets[preset.id] = preset;
    _logger.info('Обновлён пресет: ${preset.name}');
  }

  /// Удалить пресет
  void removePreset(String id) {
    final preset = _presets[id];
    if (preset != null && !preset.isDefault) {
      _presets.remove(id);
      _logger.info('Удалён пресет: ${preset.name}');
    }
  }

  /// Добавить команду в пресет
  void addCommandToPreset(String presetId, AtCommand command) {
    final preset = _presets[presetId];
    if (preset != null) {
      final updatedCommands = [...preset.commands, command];
      _presets[presetId] = preset.copyWith(commands: updatedCommands);
      _allCommands[command.id] = command;
      _logger.info('Добавлена команда ${command.name} в пресет ${preset.name}');
    }
  }

  /// Удалить команду из пресета
  void removeCommandFromPreset(String presetId, String commandId) {
    final preset = _presets[presetId];
    if (preset != null && !preset.isDefault) {
      final updatedCommands = preset.commands.where((c) => c.id != commandId).toList();
      _presets[presetId] = preset.copyWith(commands: updatedCommands);
      _logger.info('Удалена команда $commandId из пресета ${preset.name}');
    }
  }

  /// Обновить команду
  void updateCommand(AtCommand command) {
    _allCommands[command.id] = command;
    
    // Обновляем во всех пресетах
    for (final preset in _presets.values) {
      final cmdIndex = preset.commands.indexWhere((c) => c.id == command.id);
      if (cmdIndex >= 0) {
        final updatedCommands = List<AtCommand>.from(preset.commands);
        updatedCommands[cmdIndex] = command;
        _presets[preset.id] = preset.copyWith(commands: updatedCommands);
      }
    }
    
    _logger.info('Обновлена команда: ${command.name}');
  }

  /// Создать новую команду
  AtCommand createCommand({
    required String name,
    required String command,
    bool isEnabled = true,
    int delayMs = 0,
  }) {
    final id = 'cmd_${DateTime.now().millisecondsSinceEpoch}';
    return AtCommand(
      id: id,
      name: name,
      command: command,
      isEnabled: isEnabled,
      delayMs: delayMs,
    );
  }

  /// Создать новый пресет
  AtPreset createPreset({
    required String name,
    List<AtCommand>? commands,
  }) {
    final id = 'preset_${DateTime.now().millisecondsSinceEpoch}';
    return AtPreset(
      id: id,
      name: name,
      commands: commands ?? [],
      isDefault: false,
    );
  }
}
