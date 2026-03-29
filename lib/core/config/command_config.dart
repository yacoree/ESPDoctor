import 'dart:convert';
import 'package:logging/logging.dart';

/// Результат парсинга входящей команды от ESP
class ParsedCommand {
  final String linkId;      // ID соединения (0, 1, 2...)
  final String rawCommand;  // Оригинальная строка
  final String command;     // Извлечённая команда (без +IPD,...)
  final bool isValid;

  const ParsedCommand({
    required this.linkId,
    required this.rawCommand,
    required this.command,
    required this.isValid,
  });

  /// Парсит входящую строку от ESP
  /// Формат: +IPD,0,6:#HWOU  или  +IPD,0,6:#HWOU\r\n
  static ParsedCommand? parse(String input) {
    final trimmed = input.trim();
    
    // Проверяем, начинается ли с +IPD
    if (!trimmed.startsWith('+IPD,')) {
      // Возможно это просто команда без +IPD (например, при прямом подключении)
      return ParsedCommand(
        linkId: '0', // По умолчанию
        rawCommand: trimmed,
        command: trimmed,
        isValid: trimmed.startsWith('#'),
      );
    }

    try {
      // Парсим формат +IPD,link_id,length:command
      // Пример: +IPD,0,6:#HWOU
      final colonIndex = trimmed.indexOf(':');
      if (colonIndex == -1) {
        return null; // Неполные данные
      }

      // Часть до двоеточия: +IPD,0,6
      final header = trimmed.substring(0, colonIndex);
      // Команда после двоеточия
      final command = trimmed.substring(colonIndex + 1);

      // Парсим header: разбиваем по запятым
      final parts = header.split(',');
      if (parts.length < 3) {
        return null;
      }

      // parts[0] = "+IPD", parts[1] = link_id, parts[2] = length
      final linkId = parts[1];
      final cleanCommand = command.trim();

      return ParsedCommand(
        linkId: linkId,
        rawCommand: trimmed,
        command: cleanCommand,
        isValid: cleanCommand.startsWith('#'),
      );
    } catch (e) {
      return null;
    }
  }
}

/// Модель команды, которую ожидает приложение
class CommandTemplate {
  final String name;
  final String pattern;
  final CommandType type;
  final ResponseTemplate? response;
  final bool Function(String)? customValidator;

  const CommandTemplate({
    required this.name,
    required this.pattern,
    required this.type,
    this.response,
    this.customValidator,
  });

  /// Проверяет, соответствует ли входящая команда этому шаблону
  bool matches(String command) {
    // Убираем \r и \n
    final cleanCommand = command.trim();
    
    if (customValidator != null) {
      return customValidator!(cleanCommand);
    }

    // Простая проверка по началу команды
    return cleanCommand.startsWith(pattern);
  }
}

/// Тип команды
enum CommandType {
  hardwareQuery,    // Запрос информации об устройстве
  configQuery,      // Запрос конфигурации
  dataRequest,      // Запрос данных
  custom,           // Пользовательская команда
}

/// Модель шаблона ответа
class ResponseTemplate {
  final String prefix;
  final String? staticContent;
  final Map<String, dynamic> Function()? dynamicContent;
  final bool isJson;

  const ResponseTemplate({
    required this.prefix,
    this.staticContent,
    this.dynamicContent,
    this.isJson = false,
  });

  /// Генерирует ответ на основе шаблона
  String generate() {
    final buffer = StringBuffer();
    buffer.write(prefix);
    
    if (staticContent != null) {
      if (isJson) {
        // Форматируем JSON с отступами для читаемости
        try {
          final jsonObj = jsonDecode(staticContent!);
          buffer.write(jsonEncode(jsonObj));
        } catch (_) {
          buffer.write(staticContent);
        }
      } else {
        buffer.write(staticContent);
      }
    } else if (dynamicContent != null) {
      final content = dynamicContent!();
      if (isJson) {
        buffer.write(jsonEncode(content));
      } else {
        buffer.write(content);
      }
    }
    
    return buffer.toString();
  }

  /// Генерирует ответ с завершающим \r
  String generateWithTerminator() {
    return generate() + '\r';
  }

  /// Генерирует AT команду для отправки ответа
  /// Формат: AT+CIPSEND=link_id,length\r\nответ\r\n
  /// Примечание: длина указывается БЕЗ завершающих \r\n
  String generateForEsp(String linkId) {
    final response = generate();  // Без \r\n для подсчёта длины
    final length = response.length;
    // Команда и данные разделяются \r\n
    return 'AT+CIPSEND=$linkId,$length\r\n$response\r\n';
  }
}

/// Менеджер конфигурации команд
class CommandConfigManager {
  final Logger _logger = Logger('CommandConfig');
  
  final Map<String, CommandTemplate> _commands = {};
  
  CommandConfigManager() {
    _registerDefaultCommands();
  }

  /// Регистрирует команды по умолчанию
  void _registerDefaultCommands() {
    // Команда #HWOU - запрос имени устройства
    registerCommand(CommandTemplate(
      name: 'HWOU',
      pattern: '#HWOU',
      type: CommandType.hardwareQuery,
      response: ResponseTemplate(
        prefix: '#DEVNAME:',
        staticContent: '"X2pro"',
        isJson: false,
      ),
    ));

    // Команда #GETCFG - запрос конфигурации
    registerCommand(CommandTemplate(
      name: 'GETCFG',
      pattern: '#GETCFG:',
      type: CommandType.configQuery,
      response: ResponseTemplate(
        prefix: '#DEVCFG:',
        staticContent: '''{"DevId":"X2pro","FWVer":"4.567","Data":[{"GrDisp":"LAYOUT SETTINGS:","Prm":[{"Type":"STR","Id":1,"Disp":"Layout Name:","Len":10,"Cur":"Layout 2"},{"Type":"DEC","Id":2,"Disp":" Channel:","Max":31,"Min":0,"Def":0,"Stp":1,"Cur":5},{"Type":"BLL","Id":3,"Disp":"Enable FLUSH","DispBool":["En","Dis"],"Cur":true}]}]}''',
        isJson: true,
      ),
    ));
  }

  /// Регистрирует новую команду
  void registerCommand(CommandTemplate command) {
    _commands[command.name] = command;
    _logger.info('Зарегистрирована команда: ${command.name}');
  }

  /// Удаляет команду
  void unregisterCommand(String name) {
    _commands.remove(name);
    _logger.info('Удалена команда: $name');
  }

  /// Находит команду по входящему запросу
  CommandTemplate? findCommand(String request) {
    for (final command in _commands.values) {
      if (command.matches(request)) {
        return command;
      }
    }
    return null;
  }

  /// Генерирует ответ на команду (обычный текст)
  String? generateResponse(String request) {
    final parsed = ParsedCommand.parse(request);
    if (parsed == null || !parsed.isValid) {
      _logger.warning('Не удалось распознать команду: $request');
      return null;
    }

    return generateResponseWithLink(parsed.command, parsed.linkId);
  }

  /// Генерирует ответ с указанием link_id
  String? generateResponseWithLink(String command, String linkId) {
    final cmdTemplate = findCommand(command);
    if (cmdTemplate == null) {
      _logger.warning('Неизвестная команда: $command');
      return null;
    }

    if (cmdTemplate.response == null) {
      _logger.warning('Команда ${cmdTemplate.name} не имеет шаблона ответа');
      return null;
    }

    // Генерируем AT команду для ESP
    final response = cmdTemplate.response!.generateForEsp(linkId);
    _logger.info('Сгенерирован ответ для ${cmdTemplate.name} (link=$linkId): $response');
    return response;
  }

  /// Генерирует ответ на команду (старая версия для совместимости)
  String? generateResponseOld(String request) {
    final command = findCommand(request);
    if (command == null) {
      _logger.warning('Неизвестная команда: $request');
      return null;
    }

    if (command.response == null) {
      _logger.warning('Команда ${command.name} не имеет шаблона ответа');
      return null;
    }

    final response = command.response!.generateWithTerminator();
    _logger.info('Сгенерирован ответ для ${command.name}: $response');
    return response;
  }

  /// Получает все зарегистрированные команды
  Map<String, CommandTemplate> get commands => Map.unmodifiable(_commands);

  /// Получает команду по имени
  CommandTemplate? getCommand(String name) => _commands[name];
}
