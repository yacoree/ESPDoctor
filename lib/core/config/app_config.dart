/// Конфигурация подключения к ESP контроллеру
class AppConfig {
  /// Имя COM порта
  final String comPortName;
  
  /// Скорость передачи (baud rate)
  final int baudRate;
  
  /// Таймаут подключения в секундах
  final int connectionTimeout;
  
  /// Включить логирование
  final bool enableLogging;
  
  /// Уровень логирования
  final String logLevel;

  const AppConfig({
    this.comPortName = 'COM3',
    this.baudRate = 115200,
    this.connectionTimeout = 10,
    this.enableLogging = true,
    this.logLevel = 'INFO',
  });

  /// Создает копию с изменениями
  AppConfig copyWith({
    String? comPortName,
    int? baudRate,
    int? connectionTimeout,
    bool? enableLogging,
    String? logLevel,
  }) {
    return AppConfig(
      comPortName: comPortName ?? this.comPortName,
      baudRate: baudRate ?? this.baudRate,
      connectionTimeout: connectionTimeout ?? this.connectionTimeout,
      enableLogging: enableLogging ?? this.enableLogging,
      logLevel: logLevel ?? this.logLevel,
    );
  }

  /// Загружает конфигурацию из JSON
  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      comPortName: json['comPortName'] as String? ?? 'COM3',
      baudRate: json['baudRate'] as int? ?? 115200,
      connectionTimeout: json['connectionTimeout'] as int? ?? 10,
      enableLogging: json['enableLogging'] as bool? ?? true,
      logLevel: json['logLevel'] as String? ?? 'INFO',
    );
  }

  /// Конвертирует в JSON
  Map<String, dynamic> toJson() {
    return {
      'comPortName': comPortName,
      'baudRate': baudRate,
      'connectionTimeout': connectionTimeout,
      'enableLogging': enableLogging,
      'logLevel': logLevel,
    };
  }
}
