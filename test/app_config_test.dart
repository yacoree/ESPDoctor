import 'package:flutter_test/flutter_test.dart';
import 'package:esp_doctor/core/config/app_config.dart';

void main() {
  group('AppConfig', () {
    test('should have default values', () {
      const config = AppConfig();
      
      expect(config.comPortName, isNotEmpty);
      expect(config.baudRate, greaterThan(0));
      expect(config.connectionTimeout, greaterThan(0));
    });

    test('should create with custom values', () {
      const config = AppConfig(
        comPortName: 'COM3',
        baudRate: 9600,
        connectionTimeout: 30,
      );
      
      expect(config.comPortName, 'COM3');
      expect(config.baudRate, 9600);
      expect(config.connectionTimeout, 30);
    });

    test('should serialize to JSON', () {
      const config = AppConfig(
        comPortName: 'COM5',
        baudRate: 115200,
      );
      
      final json = config.toJson();
      
      expect(json['comPortName'], 'COM5');
      expect(json['baudRate'], 115200);
    });

    test('should deserialize from JSON', () {
      final json = {
        'comPortName': 'COM10',
        'baudRate': 57600,
        'connectionTimeout': 15,
        'enableLogging': true,
        'logLevel': 'INFO',
      };
      
      final config = AppConfig.fromJson(json);
      
      expect(config.comPortName, 'COM10');
      expect(config.baudRate, 57600);
      expect(config.connectionTimeout, 15);
      expect(config.enableLogging, true);
    });
  });
}
