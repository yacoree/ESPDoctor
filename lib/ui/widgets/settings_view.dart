import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

import '../../core/config/app_config.dart';
import '../../core/config/at_preset_config.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/com_port_service.dart';
import '../../core/services/settings_service.dart';
import '../../l10n/app_localizations.dart';
import '../../main.dart';

/// Settings view - theme, language, connection, and profile management
class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  String? _selectedPort;
  int _selectedBaudRate = 115200;
  final List<int> _baudRates = [9600, 19200, 38400, 57600, 115200, 230400, 460800, 921600];

  @override
  void initState() {
    super.initState();
    final config = ref.read(appConfigProvider);
    _selectedPort = config.comPortName;
    _selectedBaudRate = config.baudRate;
  }

  @override
  Widget build(BuildContext context) {
    final themeType = ref.watch(themeTypeProvider);
    final locale = ref.watch(localeProvider);
    final availablePorts = ComPortService.getAvailablePorts();
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(l10n.settingsTitle, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),

          // Appearance Section
          _SectionCard(
            colorScheme: colorScheme,
            icon: Icons.palette_outlined,
            title: l10n.appearance,
            subtitle: l10n.appearanceSubtitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Theme Selection
                Text(l10n.theme, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _ThemeChip(
                      label: l10n.themeSystem,
                      icon: Icons.brightness_auto,
                      isSelected: themeType == AppThemeType.system,
                      onTap: () => ref.read(themeTypeProvider.notifier).setTheme(AppThemeType.system),
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(width: 8),
                    _ThemeChip(
                      label: l10n.themeLight,
                      icon: Icons.light_mode,
                      isSelected: themeType == AppThemeType.light,
                      onTap: () => ref.read(themeTypeProvider.notifier).setTheme(AppThemeType.light),
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(width: 8),
                    _ThemeChip(
                      label: l10n.themeDark,
                      icon: Icons.dark_mode,
                      isSelected: themeType == AppThemeType.dark,
                      onTap: () => ref.read(themeTypeProvider.notifier).setTheme(AppThemeType.dark),
                      colorScheme: colorScheme,
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                // Language Selection
                Text(l10n.language, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Row(
                  children: AppLocales.all.map((loc) {
                    final isSelected = locale.languageCode == loc.languageCode;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _LanguageChip(
                        label: AppLocales.getName(loc.languageCode),
                        isSelected: isSelected,
                        onTap: () => ref.read(localeProvider.notifier).setLocale(loc),
                        colorScheme: colorScheme,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Connection Section
          _SectionCard(
            colorScheme: colorScheme,
            icon: Icons.usb,
            title: l10n.connectionSettings,
            subtitle: l10n.connectionSettingsSubtitle,
            child: Column(
              children: [
                if (availablePorts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: colorScheme.errorContainer, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        Icon(Icons.warning, color: colorScheme.onErrorContainer),
                        const SizedBox(width: 12),
                        Expanded(child: Text(l10n.noComPortsFound, style: TextStyle(color: colorScheme.onErrorContainer))),
                      ],
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    value: _selectedPort,
                    decoration: InputDecoration(labelText: l10n.selectComPort, prefixIcon: const Icon(Icons.usb)),
                    items: availablePorts.map((p) => DropdownMenuItem(value: p.name, child: Text(p.toString()))).toList(),
                    onChanged: (v) => setState(() => _selectedPort = v),
                  ),
                
                const SizedBox(height: 16),
                
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _selectedBaudRate,
                        decoration: InputDecoration(labelText: l10n.baudRate, prefixIcon: const Icon(Icons.speed)),
                        items: _baudRates.map((r) => DropdownMenuItem(value: r, child: Text('$r'))).toList(),
                        onChanged: (v) => setState(() => _selectedBaudRate = v ?? 115200),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: colorScheme.primaryContainer.withOpacity(0.5), borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.recommendedBaud, style: Theme.of(context).textTheme.labelSmall),
                          const SizedBox(height: 4),
                          Text('115200', style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary)),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(onPressed: () => setState(() {}), icon: const Icon(Icons.refresh), label: Text(l10n.refreshPorts)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Profile Management Section
          _SectionCard(
            colorScheme: colorScheme,
            icon: Icons.folder_outlined,
            title: l10n.profileManagement,
            subtitle: l10n.profileManagementSubtitle,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _importProfile(context, l10n),
                    icon: const Icon(Icons.file_download),
                    label: Text(l10n.importProfile),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _exportProfile(context, l10n),
                    icon: const Icon(Icons.file_upload),
                    label: Text(l10n.exportProfile),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(onPressed: _resetDefaults, icon: const Icon(Icons.restore), label: Text(l10n.resetDefaults)),
              const SizedBox(width: 12),
              FilledButton.icon(onPressed: _saveSettings, icon: const Icon(Icons.save), label: Text(l10n.save)),
            ],
          ),

          const SizedBox(height: 32),

          // About Section
          _SectionCard(
            colorScheme: colorScheme,
            icon: Icons.info_outline,
            title: l10n.about,
            subtitle: l10n.aboutSubtitle,
            child: Column(
              children: [
                _InfoRow(label: l10n.appName, value: 'ESP Doctor'),
                _InfoRow(label: l10n.appVersion, value: '1.0.0'),
                _InfoRow(label: l10n.platform, value: 'Flutter Desktop (Windows)'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _saveSettings() {
    if (_selectedPort == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).selectComPort), behavior: SnackBarBehavior.floating));
      return;
    }
    
    final newConfig = AppConfig(
      comPortName: _selectedPort!,
      baudRate: _selectedBaudRate,
      connectionTimeout: ref.read(appConfigProvider).connectionTimeout,
      enableLogging: ref.read(appConfigProvider).enableLogging,
      logLevel: ref.read(appConfigProvider).logLevel,
    );
    
    ref.read(appConfigProvider.notifier).updateConfig(newConfig);
    
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).settingsSaved), behavior: SnackBarBehavior.floating));
  }

  void _resetDefaults() {
    final defaultConfig = const AppConfig();
    setState(() {
      _selectedPort = defaultConfig.comPortName;
      _selectedBaudRate = defaultConfig.baudRate;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).settingsReset), behavior: SnackBarBehavior.floating));
  }

  Future<void> _exportProfile(BuildContext context, AppLocalizations l10n) async {
    try {
      final result = await FilePicker.platform.saveFile(dialogTitle: l10n.exportProfile, fileName: 'esp_doctor_profile.json', type: FileType.custom, allowedExtensions: ['json']);
      if (result != null) {
        final settingsService = ref.read(settingsServiceProvider);
        final config = ref.read(appConfigProvider);
        final presetNotifier = ref.read(atPresetProvider.notifier);
        final commandNotifier = ref.read(commandConfigProvider.notifier);
        final settings = AppSettings(appConfig: config, commands: commandNotifier.getCommands(), presets: presetNotifier.getPresets());
        await settingsService.exportToFile(settings, result);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${l10n.profileExported}: $result')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _importProfile(BuildContext context, AppLocalizations l10n) async {
    try {
      final result = await FilePicker.platform.pickFiles(dialogTitle: l10n.importProfile, type: FileType.custom, allowedExtensions: ['json']);
      if (result != null && result.files.single.path != null) {
        final settingsService = ref.read(settingsServiceProvider);
        final settings = await settingsService.importFromFile(result.files.single.path!);
        if (settings != null) {
          final presetNotifier = ref.read(atPresetProvider.notifier);
          final commandNotifier = ref.read(commandConfigProvider.notifier);
          for (final cmd in settings.commands) commandNotifier.addCommand(cmd);
          for (final preset in settings.presets) {
            final newPreset = AtPreset(id: 'imported_${DateTime.now().millisecondsSinceEpoch}_${preset.id}', name: '${preset.name} (import)', commands: preset.commands, isDefault: false);
            presetNotifier.addPreset(newPreset);
          }
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${l10n.profileImported}: ${settings.commands.length} ${l10n.importedCommands}, ${settings.presets.length} ${l10n.importedPresets}')));
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }
}

class _SectionCard extends StatelessWidget {
  final ColorScheme colorScheme;
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  const _SectionCard({required this.colorScheme, required this.icon, required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant.withOpacity(0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: colorScheme.primaryContainer, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: colorScheme.onPrimaryContainer, size: 22),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    Text(subtitle, style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final ColorScheme colorScheme;

  const _ThemeChip({required this.label, required this.icon, required this.isSelected, required this.onTap, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? colorScheme.primaryContainer : colorScheme.surfaceContainerHighest.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? colorScheme.primary : colorScheme.outline.withOpacity(0.3), width: isSelected ? 2 : 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal, color: isSelected ? colorScheme.primary : colorScheme.onSurface)),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final ColorScheme colorScheme;

  const _LanguageChip({required this.label, required this.isSelected, required this.onTap, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? colorScheme.secondaryContainer : colorScheme.surfaceContainerHighest.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? colorScheme.secondary : colorScheme.outline.withOpacity(0.3), width: isSelected ? 2 : 1),
          ),
          child: Text(label, style: TextStyle(fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal, color: isSelected ? colorScheme.onSecondaryContainer : colorScheme.onSurface)),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label: ', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
