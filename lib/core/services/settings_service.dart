import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../config/app_config.dart';
import '../config/at_preset_config.dart';
import '../config/command_config.dart';

/// Конфигурация приложения для сохранения
class AppSettings {
  final AppConfig appConfig;
  final List<CommandTemplate> commands;
  final List<AtPreset> presets;
  final String? defaultPresetId;
  final String themeType; // 'system', 'light', 'dark'
  final String languageCode; // 'en', 'ru'

  const AppSettings({
    required this.appConfig,
    required this.commands,
    required this.presets,
    this.defaultPresetId,
    this.themeType = 'system',
    this.languageCode = 'en',
  });

  Map<String, dynamic> toJson() {
    return {
      'appConfig': appConfig.toJson(),
      'commands': commands.map((c) => _commandTemplateToJson(c)).toList(),
      'presets': presets.map((p) => p.toJson()).toList(),
      'defaultPresetId': defaultPresetId,
      'themeType': themeType,
      'languageCode': languageCode,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      appConfig: AppConfig.fromJson(json['appConfig'] as Map<String, dynamic>),
      commands: (json['commands'] as List?)
              ?.map((c) => _commandTemplateFromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
      presets: (json['presets'] as List?)
              ?.map((p) => AtPreset.fromJson(p as Map<String, dynamic>))
              .toList() ??
          [],
      defaultPresetId: json['defaultPresetId'] as String?,
      themeType: json['themeType'] as String? ?? 'system',
      languageCode: json['languageCode'] as String? ?? 'en',
    );
  }

  static Map<String, dynamic> _commandTemplateToJson(CommandTemplate cmd) {
    return {
      'name': cmd.name,
      'pattern': cmd.pattern,
      'type': cmd.type.name,
      'response': cmd.response != null
          ? {
              'prefix': cmd.response!.prefix,
              'staticContent': cmd.response!.staticContent,
              'isJson': cmd.response!.isJson,
            }
          : null,
    };
  }

  static CommandTemplate _commandTemplateFromJson(Map<String, dynamic> json) {
    ResponseTemplate? response;
    if (json['response'] != null) {
      final resp = json['response'] as Map<String, dynamic>;
      response = ResponseTemplate(
        prefix: resp['prefix'] as String,
        staticContent: resp['staticContent'] as String?,
        isJson: resp['isJson'] as bool? ?? false,
      );
    }

    return CommandTemplate(
      name: json['name'] as String,
      pattern: json['pattern'] as String,
      type: CommandType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => CommandType.custom,
      ),
      response: response,
    );
  }
}

/// Сервис для сохранения и загрузки настроек
class SettingsService {
  static const String _settingsFileName = 'settings.json';
  static const String _presetsFileName = 'presets.json';

  /// Получить путь к директории настроек
  Future<Directory> get _settingsDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final settingsDir = Directory('${appDir.path}/X2pro');
    if (!await settingsDir.exists()) {
      await settingsDir.create(recursive: true);
    }
    return settingsDir;
  }

  /// Сохранить настройки приложения
  Future<void> saveSettings(AppSettings settings) async {
    try {
      final dir = await _settingsDir;
      final file = File('${dir.path}/$_settingsFileName');
      final jsonString = const JsonEncoder.withIndent('  ').convert(settings.toJson());
      await file.writeAsString(jsonString);
      debugPrint('Настройки сохранены: ${file.path}');
    } catch (e) {
      debugPrint('Ошибка сохранения настроек: $e');
      rethrow;
    }
  }

  /// Загрузить настройки приложения
  Future<AppSettings?> loadSettings() async {
    try {
      final dir = await _settingsDir;
      final file = File('${dir.path}/$_settingsFileName');
      if (!await file.exists()) {
        return null;
      }
      final jsonString = await file.readAsString();
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      return AppSettings.fromJson(json);
    } catch (e) {
      debugPrint('Ошибка загрузки настроек: $e');
      return null;
    }
  }

  /// Экспорт настроек в файл (профиль)
  Future<String> exportToFile(AppSettings settings, String filePath) async {
    try {
      final file = File(filePath);
      final jsonString = const JsonEncoder.withIndent('  ').convert(settings.toJson());
      await file.writeAsString(jsonString);
      return file.path;
    } catch (e) {
      debugPrint('Ошибка экспорта настроек: $e');
      rethrow;
    }
  }

  /// Импорт настроек из файла (профиль)
  Future<AppSettings?> importFromFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Файл не найден: $filePath');
      }
      final jsonString = await file.readAsString();
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      return AppSettings.fromJson(json);
    } catch (e) {
      debugPrint('Ошибка импорта настроек: $e');
      rethrow;
    }
  }

  /// Получить список профилей (файлов настроек)
  Future<List<String>> getProfileFiles() async {
    try {
      final dir = await _settingsDir;
      final files = await dir.list().toList();
      return files
          .whereType<File>()
          .where((f) => f.path.endsWith('.json') && f.path != '${dir.path}/$_settingsFileName')
          .map((f) => f.path)
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Удалить файл профиля
  Future<void> deleteProfile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Ошибка удаления профиля: $e');
      rethrow;
    }
  }
}
