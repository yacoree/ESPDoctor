import 'dart:async';
import 'dart:convert';

import 'package:flutter_libserialport/flutter_libserialport.dart';
import 'package:logging/logging.dart';

import '../config/app_config.dart';

/// Состояние подключения к COM порту
enum ComConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

/// Событие для логирования
class ComEvent {
  final DateTime timestamp;
  final ComEventType type;
  final String? data;
  final String? error;

  ComEvent({
    required this.timestamp,
    required this.type,
    this.data,
    this.error,
  });

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.write('[${timestamp.toIso8601String()}] ');
    buffer.write(type.name);
    if (data != null) buffer.write(': $data');
    if (error != null) buffer.write(': $error');
    return buffer.toString();
  }
}

enum ComEventType {
  connected,
  disconnected,
  dataReceived,
  dataSent,
  error,
  commandReceived,
  commandResponded,
}

/// Доступный COM порт
class ComPortInfo {
  final String name;
  final String description;

  const ComPortInfo({
    required this.name,
    this.description = '',
  });

  @override
  String toString() => description.isNotEmpty ? '$name - $description' : name;
}

/// Сервис для работы с COM портом
class ComPortService {
  final Logger _logger = Logger('ComPort');
  
  final AppConfig config;
  
  SerialPort? _serialPort;
  SerialPortReader? _reader;
  ComConnectionState _state = ComConnectionState.disconnected;
  
  final _stateController = StreamController<ComConnectionState>.broadcast();
  final _eventController = StreamController<ComEvent>.broadcast();
  
  final void Function(String request)? onCommandReceived;
  final String Function(String command)? commandHandler;
  
  StreamSubscription? _readSubscription;
  String _buffer = '';

  // Очередь ожидающих отправок
  final List<_PendingSend> _pendingSends = [];
  bool _isSending = false;

  ComPortService({
    required this.config,
    this.onCommandReceived,
    this.commandHandler,
  });

  /// Текущее состояние подключения
  ComConnectionState get state => _state;
  
  /// Поток состояния подключения
  Stream<ComConnectionState> get stateStream => _stateController.stream;
  
  /// Поток событий
  Stream<ComEvent> get eventStream => _eventController.stream;

  /// Получить список доступных COM портов
  static List<ComPortInfo> getAvailablePorts() {
    try {
      final ports = SerialPort.availablePorts;
      return ports.map((name) {
        String description = '';
        try {
          final port = SerialPort(name);
          description = port.description ?? '';
          port.dispose();
        } catch (_) {}
        return ComPortInfo(name: name, description: description);
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Подключиться к COM порту
  Future<bool> connect(String portName, int baudRate) async {
    if (_state == ComConnectionState.connected || 
        _state == ComConnectionState.connecting) {
      _logger.warning('Уже подключено или выполняется подключение');
      return true;
    }

    _updateState(ComConnectionState.connecting);
    _addEvent(ComEvent(
      timestamp: DateTime.now(),
      type: ComEventType.connected,
      data: 'Подключение к $portName с скоростью $baudRate...',
    ));

    try {
      _serialPort = SerialPort(portName);
      
      if (!_serialPort!.openReadWrite()) {
        _serialPort?.dispose();
        _serialPort = null;
        throw Exception('Не удалось открыть порт');
      }

      final portConfig = SerialPortConfig();
      portConfig.baudRate = baudRate;
      portConfig.bits = 8;
      portConfig.parity = SerialPortParity.none;
      portConfig.stopBits = 1;
      portConfig.setFlowControl(SerialPortFlowControl.none);
      
      _serialPort!.config = portConfig;

      _updateState(ComConnectionState.connected);
      _addEvent(ComEvent(
        timestamp: DateTime.now(),
        type: ComEventType.connected,
        data: 'Подключено к $portName ($baudRate baud)',
      ));

      _logger.info('Подключено к COM порту: $portName');
      
      _startReading();

      return true;
    } catch (e) {
      _logger.severe('Ошибка подключения: $e');
      _updateState(ComConnectionState.error);
      _addEvent(ComEvent(
        timestamp: DateTime.now(),
        type: ComEventType.error,
        error: 'Ошибка подключения: $e',
      ));
      return false;
    }
  }

  /// Отключиться от COM порта
  Future<void> disconnect() async {
    _readSubscription?.cancel();
    _readSubscription = null;
    
    _reader?.close();
    _reader = null;
    
    _serialPort?.close();
    _serialPort?.dispose();
    _serialPort = null;
    
    _buffer = '';
    _pendingSends.clear();
    _isSending = false;
    
    _updateState(ComConnectionState.disconnected);
    _addEvent(ComEvent(
      timestamp: DateTime.now(),
      type: ComEventType.disconnected,
      data: 'Отключено от COM порта',
    ));
    _logger.info('Отключено от COM порта');
  }

  /// Отправить данные в порт (обычная отправка)
  Future<bool> send(String data) async {
    if (_serialPort == null || _state != ComConnectionState.connected) {
      _logger.warning('Нет подключения для отправки данных');
      return false;
    }

    // Если это AT+CIPSEND команда - используем специальную логику
    if (data.contains('AT+CIPSEND=')) {
      return await _sendWithPrompt(data);
    }

    try {
      // Добавляем \r\n если нужно
      var dataToSend = data;
      if (!dataToSend.endsWith('\r\n')) {
        dataToSend = '$dataToSend\r\n';
      }
      
      final bytes = utf8.encode(dataToSend);
      final written = _serialPort!.write(bytes);
      _serialPort!.flush();
      
      _addEvent(ComEvent(
        timestamp: DateTime.now(),
        type: ComEventType.dataSent,
        data: dataToSend.replaceAll('\r', '\\r').replaceAll('\n', '\\n'),
      ));
      
      _logger.info('Отправлено: "${dataToSend.replaceAll('\r', '\\r').replaceAll('\n', '\\n')}" ($written байт)');
      return true;
    } catch (e) {
      _logger.severe('Ошибка отправки: $e');
      _addEvent(ComEvent(
        timestamp: DateTime.now(),
        type: ComEventType.error,
        error: 'Ошибка отправки: $e',
      ));
      return false;
    }
  }
      
  /// Отправить данные с ожиданием prompt (для AT+CIPSEND)
  Future<bool> _sendWithPrompt(String data) async {
    try {
      // Разделяем на команду AT+CIPSEND и данные
      // Формат: AT+CIPSEND=0,16\r\n#DEVNAME:"X2pro"\r\n
      final lines = data.split('\n');
      
      String? cmdLine;
      String? dataLine;
      
      for (final line in lines) {
        if (line.contains('AT+CIPSEND=')) {
          cmdLine = line.trim();
        } else if (line.trim().isNotEmpty) {
          dataLine = line.trim();
        }
      }
      
      if (cmdLine == null || dataLine == null) {
        _logger.severe('Неверный формат AT+CIPSEND: $data');
        return false;
      }
      
      _logger.info('Шаг 1: Отправка AT+CIPSEND: $cmdLine');
      
      // Отправляем команду с \r\n
      var cmdToSend = '$cmdLine\r\n';
      var bytes = utf8.encode(cmdToSend);
      var written = _serialPort!.write(bytes);
      _serialPort!.flush();
      
      _logger.info('Записано $written байт в порт: "${cmdToSend.replaceAll('\r', '\\r').replaceAll('\n', '\\n')}"');
      
      _addEvent(ComEvent(
        timestamp: DateTime.now(),
        type: ComEventType.dataSent,
        data: cmdLine,
      ));

      // Небольшая пауза чтобы данные дошли
      await Future.delayed(const Duration(milliseconds: 100));
      
      // Ждём prompt с таймаутом
      _logger.info('Шаг 2: Ожидание prompt от ESP...');
      final promptFound = await _waitForPrompt(3000);
      
      if (!promptFound) {
        _logger.warning('Не дождались prompt от ESP. Буфер сейчас: "${_buffer.replaceAll('\r', '\\r').replaceAll('\n', '\\n')}"');
        return false;
      }
      
      _logger.info('Шаг 3: Получен prompt >, отправляем данные: $dataLine');
      
      // Отправляем данные с \r\n
      var dataToSend = '$dataLine\r\n';
      
      bytes = utf8.encode(dataToSend);
      written = _serialPort!.write(bytes);
      _serialPort!.flush();
      
      _logger.info('Записано $written байт данных: "${dataToSend.replaceAll('\r', '\\r').replaceAll('\n', '\\n')}"');
      
      _addEvent(ComEvent(
        timestamp: DateTime.now(),
        type: ComEventType.dataSent,
        data: dataToSend.replaceAll('\r', '\\r').replaceAll('\n', '\\n'),
      ));
      
      // Ждём SEND OK
      _logger.info('Шаг 4: Ожидание SEND OK...');
      final sendOk = await _waitForSendOk(3000);
      
      if (sendOk) {
        _logger.info('SEND OK - данные отправлены успешно');
        return true;
      } else {
        _logger.warning('Не дождались SEND OK. Буфер: "${_buffer.replaceAll('\r', '\\r').replaceAll('\n', '\\n')}"');
        return false;
      }
      
    } catch (e) {
      _logger.severe('Ошибка отправки с prompt: $e');
      return false;
    }
  }
    
  /// Ждать prompt > от ESP (после OK)
  Future<bool> _waitForPrompt(int timeoutMs) async {
    final startTime = DateTime.now();
    
    while (DateTime.now().difference(startTime).inMilliseconds < timeoutMs) {
      // Ищем или OK или >
      if (_buffer.contains('OK') || _buffer.contains('>')) {
        _logger.info('Получен ответ от ESP: ${_buffer.substring(0, _buffer.length > 20 ? 20 : _buffer.length)}');
        
        // Если есть > - сразу возвращаем
        if (_buffer.contains('>')) {
          final idx = _buffer.indexOf('>');
          _buffer = _buffer.substring(idx + 1);
          return true;
        }
        
        // Если есть OK но нет > - нужно подождать еще
        if (_buffer.contains('OK')) {
          final okIdx = _buffer.indexOf('OK');
          // Очищаем до OK
          _buffer = _buffer.substring(okIdx + 2);
          
          // Теперь ждем >
          final startTime2 = DateTime.now();
          while (DateTime.now().difference(startTime2).inMilliseconds < 1000) {
            if (_buffer.contains('>')) {
              final idx = _buffer.indexOf('>');
              _buffer = _buffer.substring(idx + 1);
              return true;
            }
            await Future.delayed(const Duration(milliseconds: 50));
          }
        }
        
        return _buffer.contains('>');
      }
      await Future.delayed(const Duration(milliseconds: 50));
    }
    
    _logger.warning('Таймаут ожидания prompt. Буфер: "${_buffer.replaceAll('\r', '\\r').replaceAll('\n', '\\n')}"');
    return false;
  }

  /// Ждать SEND OK от ESP
  Future<bool> _waitForSendOk(int timeoutMs) async {
    final startTime = DateTime.now();
    
    while (DateTime.now().difference(startTime).inMilliseconds < timeoutMs) {
      if (_buffer.contains('SEND OK')) {
        // Очищаем буфер
        final idx = _buffer.indexOf('SEND OK');
        _buffer = _buffer.substring(idx + 7);
        return true;
      }
      await Future.delayed(const Duration(milliseconds: 50));
    }
    return false;
  }

  /// Отправить TCP данные через AT+CIPSEND (с ожиданием prompt)
  Future<bool> sendTcpData(String linkId, String data) async {
    if (_serialPort == null || _state != ComConnectionState.connected) {
      _logger.warning('Нет подключения для отправки данных');
      return false;
    }

    final completer = Completer<bool>();
    _pendingSends.add(_PendingSend(
      linkId: linkId,
      data: data,
      completer: completer,
    ));
    
    _processSendQueue();
    return completer.future;
  }

  /// Обработать очередь отправок
  void _processSendQueue() async {
    if (_isSending || _pendingSends.isEmpty) return;
    
    _isSending = true;
    final pending = _pendingSends.removeAt(0);
    
    try {
      // Шаг 1: Отправляем AT+CIPSEND=link,length
      final length = pending.data.length;
      final cmd = 'AT+CIPSEND=${pending.linkId},$length';
      
      _logger.info('Отправка CIPSEND: $cmd');
      
      var cmdToSend = '$cmd\r';
      final bytes = utf8.encode(cmdToSend);
      _serialPort!.write(bytes);
      
      _addEvent(ComEvent(
        timestamp: DateTime.now(),
        type: ComEventType.dataSent,
        data: cmd,
      ));
      
      // Ждём OK или prompt - запоминаем что ждём prompt
      // Обработка ответа происходит в _handleIncomingData
      // После получения prompt отправим данные
      
    } catch (e) {
      pending.completer.completeError(e);
      _isSending = false;
      _processSendQueue();
    }
  }

  /// Начать чтение из порта
  void _startReading() {
    _logger.info('Starting reader...');
    _reader = SerialPortReader(_serialPort!, timeout: 100);
    
    _readSubscription = _reader!.stream.listen(
      (data) {
        final message = utf8.decode(data, allowMalformed: true);
        _logger.info('>>> ЧТЕНИЕ ИЗ ПОРТА: ${data.length} байт: "${message.replaceAll('\r', '\\r').replaceAll('\n', '\\n')}"');
        _handleIncomingData(message);
      },
      onError: (error) {
        _logger.severe('Ошибка чтения: $error');
        _addEvent(ComEvent(
          timestamp: DateTime.now(),
          type: ComEventType.error,
          error: 'Ошибка чтения: $error',
        ));
      },
      onDone: () {
        _logger.info('Поток чтения завершён');
        _addEvent(ComEvent(
          timestamp: DateTime.now(),
          type: ComEventType.disconnected,
          data: 'Поток чтения завершён',
        ));
      },
    );
  }

  /// Обработать входящие данные
  void _handleIncomingData(String data) {
    // Логируем ВСЕ сырые данные для отладки
    _logger.info('RX: "${data.replaceAll('\r', '\\r').replaceAll('\n', '\\n')}"');
    _addEvent(ComEvent(
      timestamp: DateTime.now(),
      type: ComEventType.dataReceived,
      data: data.replaceAll('\r', '\\r').replaceAll('\n', '\\n'),
    ));
    
    // Добавляем в буфер
    _buffer += data;
    
    // Разбиваем на строки по \r или \n
    final lines = _buffer.split(RegExp(r'[\r\n]+'));
    
    // Последний элемент может быть неполным, оставляем в буфере
    _buffer = lines.last;
    
    for (int i = 0; i < lines.length - 1; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      
      _logger.info('LINE: "$line"');
      
      // Обрабатываем ответы на AT команды
      _handleAtResponse(line);
    }
  }

  /// Обработать ответ от AT команды
  void _handleAtResponse(String response) {
    // Проверяем, ждём ли мы prompt для отправки данных
    if (_pendingSends.isNotEmpty && response == '>') {
      final pending = _pendingSends.first;
      
      _logger.info('Получен prompt >, отправляем данные: ${pending.data}');
      
      // Отправляем данные
      var dataToSend = pending.data;
      if (!dataToSend.endsWith('\r')) {
        dataToSend = '$dataToSend\r';
      }
      
      final bytes = utf8.encode(dataToSend);
      _serialPort!.write(bytes);
      
      _addEvent(ComEvent(
        timestamp: DateTime.now(),
        type: ComEventType.dataSent,
        data: dataToSend.replaceAll('\r', '\\r'),
      ));

      return;
    }
    
    // Проверяем на ошибки
    if (response.contains('ERROR') || response.contains('FAIL')) {
      _addEvent(ComEvent(
        timestamp: DateTime.now(),
        type: ComEventType.error,
        data: response,
      ));
      
      if (_pendingSends.isNotEmpty) {
        final pending = _pendingSends.removeAt(0);
        pending.completer.complete(false);
        _isSending = false;
        _processSendQueue();
      }
      return;
    }
    
    // Проверяем SEND OK - данные отправлены успешно
    if (response.contains('SEND OK')) {
      _logger.info('SEND OK - данные отправлены');
      
      if (_pendingSends.isNotEmpty) {
        final pending = _pendingSends.removeAt(0);
        pending.completer.complete(true);
        _isSending = false;
        _processSendQueue();
      }
      return;
    }
    
    // Проверяем, не команда ли это от мобильного приложения (+IPD)
    if (response.startsWith('+IPD,')) {
      _addEvent(ComEvent(
        timestamp: DateTime.now(),
        type: ComEventType.commandReceived,
        data: response,
      ));

      // Вызываем callback если есть
      onCommandReceived?.call(response);

      // Обрабатываем команду через handler если есть
      if (commandHandler != null) {
        final responseData = commandHandler!(response);
        if (responseData.isNotEmpty) {
          _addEvent(ComEvent(
            timestamp: DateTime.now(),
            type: ComEventType.commandResponded,
            data: responseData.replaceAll('\r', '\\r').replaceAll('\n', '\\n'),
          ));
          // Отправка обрабатывается в commandHandler - он возвращает готовую строку
        }
      }
    }
  }

  /// Обновить состояние и уведомить подписчиков
  void _updateState(ComConnectionState newState) {
    _state = newState;
    _stateController.add(newState);
  }

  /// Добавить событие в лог
  void _addEvent(ComEvent event) {
    _eventController.add(event);
    _logger.info(event.toString());
  }

  /// Освободить ресурсы
  void dispose() {
    disconnect();
    _stateController.close();
    _eventController.close();
  }
}

/// Ожидающая отправка
class _PendingSend {
  final String linkId;
  final String data;
  final Completer<bool> completer;

  _PendingSend({
    required this.linkId,
    required this.data,
    required this.completer,
  });
}
