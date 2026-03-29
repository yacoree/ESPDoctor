import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/providers/app_providers.dart';
import 'core/services/settings_service.dart';
import 'l10n/app_localizations.dart';
import 'ui/screens/home_screen.dart';

// ============================================================
// THEME SYSTEM - Легко расширяемая система тем
// ============================================================

/// Доступные темы
enum AppThemeType { system, light, dark }

/// Провайдер для управления темой
final themeTypeProvider = StateNotifierProvider<ThemeTypeNotifier, AppThemeType>((ref) {
  return ThemeTypeNotifier();
});

class ThemeTypeNotifier extends StateNotifier<AppThemeType> {
  ThemeTypeNotifier() : super(AppThemeType.system);
  
  void setTheme(AppThemeType type) => state = type;
}

/// Провайдер для управления локалью
final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(const Locale('en'));
  
  void setLocale(Locale locale) => state = locale;
}

/// Конфигурация цветов темы - легко изменяемая
class AppColors {
  // Основной цвет - приятный синий с фиолетовым оттенком
  static const Color primarySeed = Color(0xFF6366F1); // Indigo 500
  static const Color primarySeedDark = Color(0xFF818CF8); // Indigo 400
  
  // Дополнительные акцентные цвета
  static const Color accent = Color(0xFF06B6D4); // Cyan 500
  static const Color success = Color(0xFF10B981); // Emerald 500
  static const Color warning = Color(0xFFF59E0B); // Amber 500
  static const Color error = Color(0xFFEF4444); // Red 500
}

/// Билдер тем - создаёт полностью настроенные темы
class AppThemeBuilder {
  static ThemeData buildLight() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primarySeed,
      brightness: Brightness.light,
    );
    
    return _buildTheme(colorScheme, false);
  }
  
  static ThemeData buildDark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primarySeedDark,
      brightness: Brightness.dark,
    );
    
    return _buildTheme(colorScheme, true);
  }
  
  static ThemeData _buildTheme(ColorScheme colorScheme, bool isDark) {
    final radius = BorderRadius.circular(16);
    final smallRadius = BorderRadius.circular(12);
    
    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      
      // AppBar
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      
      // Cards
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colorScheme.outlineVariant.withOpacity(isDark ? 0.2 : 0.4)),
        ),
        color: colorScheme.surface,
      ),
      
      // Navigation Rail
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: colorScheme.primary),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
      ),
      
      // Inputs
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: smallRadius),
        enabledBorder: OutlineInputBorder(
          borderRadius: smallRadius,
          borderSide: BorderSide(color: colorScheme.outline.withOpacity(0.4)),
        ),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withOpacity(isDark ? 0.15 : 0.3),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      
      // Buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: smallRadius),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: smallRadius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: smallRadius),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: smallRadius),
        ),
      ),
      
      // Chips
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      
      // Dialogs
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      
      // List Tiles
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: smallRadius),
      ),
      
      // Dividers
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withOpacity(isDark ? 0.2 : 0.4),
      ),
      
      // SnackBar
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: smallRadius),
      ),
    );
  }
}

// ============================================================
// MAIN APPLICATION
// ============================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  runApp(const ProviderScope(child: EspDoctorApp()));
}

class EspDoctorApp extends ConsumerStatefulWidget {
  const EspDoctorApp({super.key});

  @override
  ConsumerState<EspDoctorApp> createState() => _EspDoctorAppState();
}

class _EspDoctorAppState extends ConsumerState<EspDoctorApp> {
  bool _settingsLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(logServiceProvider);
      _loadSettings();
    });
  }

  Future<void> _loadSettings() async {
    try {
      final settingsService = ref.read(settingsServiceProvider);
      final settings = await settingsService.loadSettings();
      
      if (settings != null) {
        ref.read(appConfigProvider.notifier).updateConfig(settings.appConfig);
        
        if (settings.commands.isNotEmpty) {
          ref.read(commandConfigProvider.notifier).loadFromSettings(settings.commands);
        }
        
        if (settings.presets.isNotEmpty) {
          ref.read(atPresetProvider.notifier).loadFromSettings(
            settings.presets,
            settings.defaultPresetId,
          );
        }
        
        // Загрузить тему
        final themeType = settings.themeType;
        if (themeType == 'light') {
          ref.read(themeTypeProvider.notifier).setTheme(AppThemeType.light);
        } else if (themeType == 'dark') {
          ref.read(themeTypeProvider.notifier).setTheme(AppThemeType.dark);
        } else {
          ref.read(themeTypeProvider.notifier).setTheme(AppThemeType.system);
        }
        
        // Загрузить язык
        ref.read(localeProvider.notifier).setLocale(Locale(settings.languageCode));
      }
    } catch (e) {
      debugPrint('Error loading settings: $e');
    }
    
    setState(() => _settingsLoaded = true);
  }

  @override
  Widget build(BuildContext context) {
    final themeType = ref.watch(themeTypeProvider);
    final locale = ref.watch(localeProvider);
    
    // Слушатель для appConfig
    ref.listen(appConfigProvider, (previous, next) {
      if (_settingsLoaded && previous != null) _saveSettings();
    });

    // Слушатель для команд
    ref.listen(commandConfigProvider, (previous, next) {
      if (_settingsLoaded && previous != null) _saveSettings();
    });

    // Слушатель для пресетов
    ref.listen(atPresetProvider, (previous, next) {
      if (_settingsLoaded && previous != null) _saveSettings();
    });

    // Слушатель для темы
    ref.listen(themeTypeProvider, (previous, next) {
      if (_settingsLoaded && previous != null) _saveSettings();
    });

    // Слушатель для языка
    ref.listen(localeProvider, (previous, next) {
      if (_settingsLoaded && previous != null) _saveSettings();
    });

    return MaterialApp(
      title: 'ESP Doctor',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      theme: AppThemeBuilder.buildLight(),
      darkTheme: AppThemeBuilder.buildDark(),
      themeMode: _getThemeMode(themeType),
      home: const HomeScreen(),
    );
  }

  ThemeMode _getThemeMode(AppThemeType type) {
    switch (type) {
      case AppThemeType.light: return ThemeMode.light;
      case AppThemeType.dark: return ThemeMode.dark;
      case AppThemeType.system: return ThemeMode.system;
    }
  }

  Future<void> _saveSettings() async {
    try {
      final settingsService = ref.read(settingsServiceProvider);
      final config = ref.read(appConfigProvider);
      final presetNotifier = ref.read(atPresetProvider.notifier);
      final commandNotifier = ref.read(commandConfigProvider.notifier);
      final themeType = ref.read(themeTypeProvider);
      final locale = ref.read(localeProvider);

      final settings = AppSettings(
        appConfig: config,
        commands: commandNotifier.getCommands(),
        presets: presetNotifier.getPresets(),
        themeType: themeType.name,
        languageCode: locale.languageCode,
      );

      await settingsService.saveSettings(settings);
    } catch (e) {
      debugPrint('Error saving settings: $e');
    }
  }
}
