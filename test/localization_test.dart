import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:esp_doctor/l10n/app_localizations.dart';

void main() {
  group('AppLocalizations', () {
    test('should provide English translations', () {
      final l10n = AppLocalizations(const Locale('en'));
      
      expect(l10n.appName, 'ESP Doctor');
      expect(l10n.navDashboard, 'Dashboard');
      expect(l10n.navCommands, 'Commands');
      expect(l10n.navEspSetup, 'ESP Setup');
      expect(l10n.navSettings, 'Settings');
      expect(l10n.connect, 'Connect');
      expect(l10n.disconnect, 'Disconnect');
    });

    test('should provide Russian translations', () {
      final l10n = AppLocalizations(const Locale('ru'));
      
      expect(l10n.appName, 'ESP Doctor');
      expect(l10n.navDashboard, 'Панель');
      expect(l10n.navCommands, 'Команды');
      expect(l10n.navEspSetup, 'Настройка ESP');
      expect(l10n.navSettings, 'Настройки');
      expect(l10n.connect, 'Подключить');
      expect(l10n.disconnect, 'Отключить');
    });

    test('should fallback to English for unknown locale', () {
      final l10n = AppLocalizations(const Locale('fr'));
      
      expect(l10n.appName, 'ESP Doctor'); // Falls back to English
    });

    test('delegate should support en and ru', () {
      expect(AppLocalizations.delegate.isSupported(const Locale('en')), isTrue);
      expect(AppLocalizations.delegate.isSupported(const Locale('ru')), isTrue);
      expect(AppLocalizations.delegate.isSupported(const Locale('fr')), isFalse);
    });

    test('delegate should load localization', () async {
      final delegate = AppLocalizations.delegate;
      final l10n = await delegate.load(const Locale('en'));
      
      expect(l10n, isA<AppLocalizations>());
      expect(l10n.appName, 'ESP Doctor');
    });
  });
}
