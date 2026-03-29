import 'dart:async';

import 'package:logging/logging.dart';

import '../config/app_config.dart';

/// Сервис логирования приложения
class LogService {
  static final LogService _instance = LogService._internal();
  factory LogService() => _instance;
  LogService._internal();

  final List<LogEntry> _entries = [];
  final _entriesController = StreamController<List<LogEntry>>.broadcast();
  
  bool _initialized = false;
  Level _currentLevel = Level.INFO;

  /// Поток записей логов
  Stream<List<LogEntry>> get entriesStream => _entriesController.stream;
  
  /// Текущий уровень логирования
  Level get currentLevel => _currentLevel;

  /// Инициализирует логирование
  void initialize(AppConfig config) {
    if (_initialized) return;

    if (config.enableLogging) {
      _currentLevel = _parseLevel(config.logLevel);
      
      Logger.root.level = _currentLevel;
      
      // Настраиваем вывод логов
      Logger.root.onRecord.listen((record) {
        final entry = LogEntry(
          timestamp: record.time,
          level: record.level,
          loggerName: record.loggerName,
          message: record.message,
          error: record.error?.toString(),
          stackTrace: record.stackTrace?.toString(),
        );
        
        _addEntry(entry);
        
        // Также выводим в консоль
        _printToConsole(record);
      });
      
      _initialized = true;
    }
  }

  /// Устанавливает уровень логирования
  void setLevel(String levelName) {
    _currentLevel = _parseLevel(levelName);
    Logger.root.level = _currentLevel;
  }

  /// Получает все записи
  List<LogEntry> get entries => List.unmodifiable(_entries);

  /// Очищает логи
  void clear() {
    _entries.clear();
    _entriesController.add(_entries);
  }

  /// Добавляет запись
  void _addEntry(LogEntry entry) {
    _entries.add(entry);
    
    // Ограничиваем количество записей (последние 1000)
    if (_entries.length > 1000) {
      _entries.removeRange(0, _entries.length - 1000);
    }
    
    _entriesController.add(_entries);
  }

  /// Выводит в консоль
  void _printToConsole(LogRecord record) {
    final color = _getLevelColor(record.level);
    final levelStr = record.level.name.padRight(7);
    print('$color[$levelStr] ${record.loggerName}: ${record.message}');
  }

  /// Получает цвет для уровня
  String _getLevelColor(Level level) {
    if (level >= Level.SEVERE) return '\x1B[31m'; // Red
    if (level >= Level.WARNING) return '\x1B[33m'; // Yellow
    if (level >= Level.INFO) return '\x1B[32m';    // Green
    if (level >= Level.FINE) return '\x1B[36m';    // Cyan
    return '\x1B[0m';                               // Reset
  }

  /// Парсит уровень из строки
  Level _parseLevel(String levelName) {
    switch (levelName.toUpperCase()) {
      case 'ALL':
        return Level.ALL;
      case 'FINEST':
        return Level.FINEST;
      case 'FINER':
        return Level.FINER;
      case 'FINE':
        return Level.FINE;
      case 'CONFIG':
        return Level.CONFIG;
      case 'INFO':
        return Level.INFO;
      case 'WARNING':
        return Level.WARNING;
      case 'SEVERE':
        return Level.SEVERE;
      case 'SHOUT':
        return Level.SHOUT;
      case 'OFF':
        return Level.OFF;
      default:
        return Level.INFO;
    }
  }

  /// Освобождает ресурсы
  void dispose() {
    _entriesController.close();
  }
}

/// Запись лога
class LogEntry {
  final DateTime timestamp;
  final Level level;
  final String loggerName;
  final String message;
  final String? error;
  final String? stackTrace;

  LogEntry({
    required this.timestamp,
    required this.level,
    required this.loggerName,
    required this.message,
    this.error,
    this.stackTrace,
  });

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.write('[${timestamp.toIso8601String()}] ');
    buffer.write('[${level.name}] ');
    buffer.write('$loggerName: ');
    buffer.write(message);
    if (error != null) {
      buffer.write('\nError: $error');
    }
    return buffer.toString();
  }
}
