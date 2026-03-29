import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/at_preset_config.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/com_port_service.dart';
import '../../l10n/app_localizations.dart';

/// ESP Setup view - manage and execute AT command presets
class EspSetupView extends ConsumerStatefulWidget {
  const EspSetupView({super.key});

  @override
  ConsumerState<EspSetupView> createState() => _EspSetupViewState();
}

class _EspSetupViewState extends ConsumerState<EspSetupView> {
  bool _showLog = false; // По умолчанию показываем команды

  @override
  Widget build(BuildContext context) {
    final presetState = ref.watch(atPresetProvider);
    final comState = ref.watch(comPortProvider);
    final logs = ref.watch(presetLogsProvider);
    final isConnected = comState.connectionState == ComConnectionState.connected;
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left - Preset List
          Expanded(
            flex: 1,
            child: _buildPresetList(context, presetState, isConnected, l10n, colorScheme),
          ),
          const SizedBox(width: 20),
          // Right - Commands & Log
          Expanded(
            flex: 2,
            child: _buildCommandsCard(context, presetState, isConnected, logs, l10n, colorScheme),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetList(BuildContext context, AtPresetState state, bool isConnected, AppLocalizations l10n, ColorScheme colorScheme) {
    return Container(
      decoration: _cardDecoration(colorScheme),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: colorScheme.primaryContainer, borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.folder_special, color: colorScheme.onPrimaryContainer, size: 22),
                ),
                const SizedBox(width: 12),
                Text(l10n.presetsTitle, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            
            // Preset List
            Expanded(
              child: ListView.builder(
                itemCount: state.presets.length,
                itemBuilder: (context, index) {
                  final preset = state.presets[index];
                  final isSelected = state.selectedPreset?.id == preset.id;
                  return _PresetListItem(
                    preset: preset,
                    isSelected: isSelected,
                    colorScheme: colorScheme,
                    onTap: !state.isExecuting ? () => ref.read(atPresetProvider.notifier).selectPreset(preset.id) : null,
                    onClone: () => _clonePreset(preset),
                    onRename: () => _showPresetDialog(context, l10n, preset: preset),
                    onDelete: !preset.isDefault && !state.isExecuting ? () => _confirmDeletePreset(context, preset, l10n) : null,
                  );
                },
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Add Preset Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: !state.isExecuting ? () => _showPresetDialog(context, l10n) : null,
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.newPreset),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Execute Button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isConnected && !state.isExecuting && state.selectedPreset != null ? () => _executePreset(l10n) : null,
                icon: state.isExecuting ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.onPrimary)) : const Icon(Icons.play_arrow),
                label: Text(state.isExecuting ? l10n.executing : l10n.executePreset),
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ),
            if (!isConnected) Padding(padding: const EdgeInsets.only(top: 8), child: Text(l10n.connectToRun, style: TextStyle(color: colorScheme.tertiary, fontSize: 12))),
            
            // Status
            if (state.lastError != null || state.lastSuccess != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: state.lastError != null ? colorScheme.errorContainer : colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(state.lastError != null ? Icons.error : Icons.check_circle, size: 18, color: state.lastError != null ? colorScheme.onErrorContainer : colorScheme.onPrimaryContainer),
                      const SizedBox(width: 8),
                      Expanded(child: Text(state.lastError ?? state.lastSuccess ?? '', style: TextStyle(color: state.lastError != null ? colorScheme.onErrorContainer : colorScheme.onPrimaryContainer, fontSize: 12))),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommandsCard(BuildContext context, AtPresetState state, bool isConnected, List<PresetLogEntry> logs, AppLocalizations l10n, ColorScheme colorScheme) {
    return Container(
      decoration: _cardDecoration(colorScheme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.code, color: colorScheme.onSecondaryContainer, size: 22),
                ),
                const SizedBox(width: 12),
                Text(l10n.presetCommands, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                // Toggle Log/Commands with text
                Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ToggleButton(
                        icon: Icons.list,
                        label: l10n.commands,
                        isSelected: !_showLog,
                        onTap: () => setState(() => _showLog = false),
                      ),
                      _ToggleButton(
                        icon: Icons.article,
                        label: l10n.logs,
                        isSelected: _showLog,
                        onTap: () => setState(() => _showLog = true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.add, size: 20),
                  onPressed: !state.isExecuting && state.selectedPreset != null ? () => _showCommandDialog(context, state.selectedPreset!.id, l10n) : null,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          
          // Content
          Expanded(
            child: _showLog ? _buildLogPanel(context, logs, l10n, colorScheme) : _buildCommandsList(context, state, l10n, colorScheme),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration(ColorScheme colorScheme) {
    return BoxDecoration(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: colorScheme.outlineVariant.withOpacity(0.3)),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 4))],
    );
  }

  Widget _buildLogPanel(BuildContext context, List<PresetLogEntry> logs, AppLocalizations l10n, ColorScheme colorScheme) {
    if (logs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.article_outlined, size: 48, color: colorScheme.outline),
            const SizedBox(height: 8),
            Text(l10n.logEmpty, style: TextStyle(color: colorScheme.outline)),
            Text(l10n.runLogHint, style: TextStyle(color: colorScheme.outline, fontSize: 12)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: logs.length,
      itemBuilder: (context, index) {
        final log = logs[index];
        return _LogEntryWidget(entry: log, colorScheme: colorScheme);
      },
    );
  }

  Widget _buildCommandsList(BuildContext context, AtPresetState state, AppLocalizations l10n, ColorScheme colorScheme) {
    if (state.selectedPreset == null) return Center(child: Text(l10n.noPresetSelected));
    final commands = state.selectedPreset!.commands;
    
    if (commands.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.post_add, size: 48, color: colorScheme.outline),
            const SizedBox(height: 8),
            Text(l10n.noCommandsInPreset),
            TextButton.icon(
              onPressed: () => _showCommandDialog(context, state.selectedPreset!.id, l10n),
              icon: const Icon(Icons.add),
              label: Text(l10n.addCommandToPreset),
            ),
          ],
        ),
      );
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.all(12),
      buildDefaultDragHandles: false,
      itemCount: commands.length,
      onReorder: !state.isExecuting ? (oldIdx, newIdx) {
        if (newIdx > oldIdx) newIdx--;
        ref.read(atPresetProvider.notifier).reorderCommands(state.selectedPreset!.id, oldIdx, newIdx);
      } : (_, __) {},
      itemBuilder: (context, index) {
        final cmd = commands[index];
        final isCurrent = state.isExecuting && state.currentCommandIndex == index;
        return _CommandItem(
          key: ValueKey(cmd.id),
          index: index,
          command: cmd,
          isCurrent: isCurrent,
          l10n: l10n,
          colorScheme: colorScheme,
          onClone: () => _cloneCommand(state.selectedPreset!.id, cmd),
          onEdit: !state.isExecuting ? () => _showCommandDialog(context, state.selectedPreset!.id, l10n, command: cmd) : null,
          onDelete: !state.isExecuting ? () => ref.read(atPresetProvider.notifier).removeCommand(state.selectedPreset!.id, cmd.id) : null,
        );
      },
    );
  }

  void _clonePreset(AtPreset preset) {
    final newPreset = AtPreset(
      id: 'preset_${DateTime.now().millisecondsSinceEpoch}',
      name: '${preset.name} (copy)',
      commands: preset.commands.map((c) => c.copyWith(id: 'cmd_${DateTime.now().millisecondsSinceEpoch}_${c.id}')).toList(),
      isDefault: false,
    );
    ref.read(atPresetProvider.notifier).addPreset(newPreset);
    ref.read(atPresetProvider.notifier).selectPreset(newPreset.id);
  }

  void _cloneCommand(String presetId, AtCommand command) {
    final newCommand = command.copyWith(
      id: 'cmd_${DateTime.now().millisecondsSinceEpoch}',
      name: '${command.name} (copy)',
    );
    ref.read(atPresetProvider.notifier).addCommand(presetId, newCommand);
  }

  void _showPresetDialog(BuildContext context, AppLocalizations l10n, {AtPreset? preset}) {
    final nameController = TextEditingController(text: preset?.name ?? '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(preset == null ? l10n.newPreset : l10n.editPreset),
        content: TextField(controller: nameController, decoration: InputDecoration(labelText: l10n.presetName), autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () {
              if (nameController.text.isEmpty) return;
              final newPreset = AtPreset(
                id: preset?.id ?? 'preset_${DateTime.now().millisecondsSinceEpoch}',
                name: nameController.text,
                commands: preset?.commands ?? [],
                isDefault: preset?.isDefault ?? false,
              );
              if (preset == null) ref.read(atPresetProvider.notifier).addPreset(newPreset);
              else ref.read(atPresetProvider.notifier).updatePreset(newPreset);
              Navigator.pop(context);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  void _showCommandDialog(BuildContext context, String presetId, AppLocalizations l10n, {AtCommand? command}) {
    final nameController = TextEditingController(text: command?.name ?? '');
    final cmdController = TextEditingController(text: command?.command ?? '');
    final delayController = TextEditingController(text: (command?.delayMs ?? 3000).toString());
    final expectedController = TextEditingController(text: command?.expectedResponse ?? 'OK');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(command == null ? l10n.addCommand : l10n.editCommand),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: InputDecoration(labelText: l10n.commandName, prefixIcon: const Icon(Icons.label_outline))),
              const SizedBox(height: 12),
              TextField(controller: cmdController, decoration: InputDecoration(labelText: 'AT Command', prefixIcon: const Icon(Icons.send)), style: const TextStyle(fontFamily: 'monospace')),
              const SizedBox(height: 12),
              TextField(controller: expectedController, decoration: InputDecoration(labelText: 'Expected Response', prefixIcon: const Icon(Icons.check_circle_outline)), style: const TextStyle(fontFamily: 'monospace')),
              const SizedBox(height: 12),
              TextField(controller: delayController, decoration: InputDecoration(labelText: l10n.timeout, prefixIcon: const Icon(Icons.timer)), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () {
              if (nameController.text.isEmpty || cmdController.text.isEmpty) return;
              final cmd = AtCommand(
                id: command?.id ?? 'cmd_${DateTime.now().millisecondsSinceEpoch}',
                name: nameController.text,
                command: cmdController.text,
                delayMs: int.tryParse(delayController.text) ?? 3000,
                expectedResponse: expectedController.text.isNotEmpty ? expectedController.text : 'OK',
              );
              if (command == null) ref.read(atPresetProvider.notifier).addCommand(presetId, cmd);
              else ref.read(atPresetProvider.notifier).updateCommand(cmd);
              Navigator.pop(context);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  void _confirmDeletePreset(BuildContext context, AtPreset preset, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.confirmDelete),
        content: Text('${l10n.confirmDeletePreset} "${preset.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () {
              ref.read(atPresetProvider.notifier).removePreset(preset.id);
              Navigator.pop(context);
            },
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
  }

  Future<void> _executePreset(AppLocalizations l10n) async {
    final presetState = ref.read(atPresetProvider);
    final preset = presetState.selectedPreset;
    if (preset == null) return;

    final commands = preset.commands;
    if (commands.isEmpty) return;

    // Очищаем и добавляем начальные логи через провайдер
    ref.read(presetLogsProvider.notifier).clear();
    ref.read(presetLogsProvider.notifier).addLog(l10n.logStartSetup, PresetLogType.info);
    ref.read(presetLogsProvider.notifier).addLog('${l10n.logPresetName} ${preset.name}', PresetLogType.info);
    ref.read(presetLogsProvider.notifier).addLog('${l10n.logCommandsCount} ${commands.length}', PresetLogType.info);

    ref.read(atPresetProvider.notifier).updateExecutingState(true, 0);

    for (int i = 0; i < commands.length; i++) {
      final cmd = commands[i];
      ref.read(atPresetProvider.notifier).updateExecutingState(true, i);
      final comNotifier = ref.read(comPortProvider.notifier);

      ref.read(presetLogsProvider.notifier).addLog('>>> [${i + 1}/${commands.length}] ${cmd.name}', PresetLogType.sent);
      ref.read(presetLogsProvider.notifier).addLog('    TX: ${cmd.command}', PresetLogType.sent);

      final sent = await comNotifier.sendCommand(cmd.command);
      if (!sent) {
        ref.read(presetLogsProvider.notifier).addLog('    ${l10n.logSendError}', PresetLogType.error);
        ref.read(atPresetProvider.notifier).updateError('Error: ${cmd.name}');
        return;
      }

      final timeout = cmd.delayMs > 0 ? cmd.delayMs : 3000;
      ref.read(presetLogsProvider.notifier).addLog('    ${l10n.logWaitingResponse} (${timeout}${l10n.milliseconds})...', PresetLogType.info);

      await Future.delayed(Duration(milliseconds: timeout));

      final comState = ref.read(comPortProvider);
      final expected = cmd.expectedResponse.toUpperCase();
      bool hasExpected = false;
      bool hasError = false;
      
      for (final event in comState.events.reversed.take(10)) {
        final data = event.data.toString().toUpperCase();
        if (data.contains(expected)) { hasExpected = true; break; }
        if (data.contains('ERROR') || data.contains('FAIL')) { hasError = true; break; }
      }

      if (hasError) {
        ref.read(presetLogsProvider.notifier).addLog('    RX: ${l10n.logResponseError}', PresetLogType.error);
        ref.read(atPresetProvider.notifier).updateError('Error: ${cmd.name}');
        return;
      } else if (hasExpected) {
        ref.read(presetLogsProvider.notifier).addLog('    RX: $expected', PresetLogType.received);
      } else {
        ref.read(presetLogsProvider.notifier).addLog('    RX: ${l10n.logTimeout}', PresetLogType.info);
      }
    }

    ref.read(atPresetProvider.notifier).updateSuccess(l10n.executionComplete);
    ref.read(presetLogsProvider.notifier).addLog(l10n.logComplete, PresetLogType.info);
  }
}

class _ToggleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ToggleButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? colorScheme.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetListItem extends StatelessWidget {
  final AtPreset preset;
  final bool isSelected;
  final ColorScheme colorScheme;
  final VoidCallback? onTap;
  final VoidCallback? onClone;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  const _PresetListItem({
    required this.preset,
    required this.isSelected,
    required this.colorScheme,
    this.onTap,
    this.onClone,
    this.onRename,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected ? colorScheme.primaryContainer : colorScheme.surfaceContainerHighest.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? colorScheme.primary : colorScheme.outline.withOpacity(0.2),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  preset.isDefault ? Icons.star : Icons.folder,
                  size: 20,
                  color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(preset.name, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text('${preset.commands.length} commands', style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, size: 18, color: colorScheme.onSurfaceVariant),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'rename', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Rename')])),
                    const PopupMenuItem(value: 'clone', child: Row(children: [Icon(Icons.copy, size: 18), SizedBox(width: 8), Text('Clone')])),
                    if (onDelete != null) const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18), SizedBox(width: 8), Text('Delete')])),
                  ],
                  onSelected: (value) {
                    if (value == 'clone') onClone?.call();
                    if (value == 'rename') onRename?.call();
                    if (value == 'delete') onDelete?.call();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogEntryWidget extends StatelessWidget {
  final PresetLogEntry entry;
  final ColorScheme colorScheme;
  const _LogEntryWidget({required this.entry, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (entry.type) {
      case PresetLogType.sent: color = colorScheme.onSurfaceVariant; icon = Icons.arrow_upward; break;
      case PresetLogType.received: color = colorScheme.primary; icon = Icons.arrow_downward; break;
      case PresetLogType.error: color = colorScheme.error; icon = Icons.error_outline; break;
      case PresetLogType.info: color = colorScheme.tertiary; icon = Icons.info_outline; break;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 8),
          Text('${entry.time.hour.toString().padLeft(2, '0')}:${entry.time.minute.toString().padLeft(2, '0')}:${entry.time.second.toString().padLeft(2, '0')}', style: TextStyle(fontFamily: 'monospace', fontSize: 11, color: colorScheme.outline)),
          const SizedBox(width: 8),
          Expanded(child: Text(entry.message, style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: color))),
        ],
      ),
    );
  }
}

class _CommandItem extends StatelessWidget {
  final int index;
  final AtCommand command;
  final bool isCurrent;
  final AppLocalizations l10n;
  final ColorScheme colorScheme;
  final VoidCallback? onClone;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _CommandItem({
    super.key,
    required this.index,
    required this.command,
    required this.isCurrent,
    required this.l10n,
    required this.colorScheme,
    this.onClone,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isCurrent ? colorScheme.primaryContainer : colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isCurrent ? colorScheme.primary : colorScheme.outlineVariant.withOpacity(0.3)),
      ),
      child: ListTile(
        leading: ReorderableDragStartListener(index: index, child: const Icon(Icons.drag_handle, size: 20)),
        title: Text(command.name, style: TextStyle(fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500, fontSize: 14)),
        subtitle: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: colorScheme.tertiaryContainer, borderRadius: BorderRadius.circular(4)),
              child: Text(command.command, style: TextStyle(fontFamily: 'monospace', fontSize: 11, color: colorScheme.onTertiaryContainer), overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward, size: 12, color: colorScheme.outline),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: colorScheme.primaryContainer, borderRadius: BorderRadius.circular(4)),
              child: Text(command.expectedResponse, style: TextStyle(fontFamily: 'monospace', fontSize: 11, color: colorScheme.onPrimaryContainer)),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(4)),
              child: Text('${command.delayMs}ms', style: TextStyle(fontSize: 10, color: colorScheme.onSecondaryContainer)),
            ),
            IconButton(icon: const Icon(Icons.copy, size: 18), onPressed: onClone, tooltip: 'Clone'),
            if (onEdit != null) IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: onEdit),
            if (onDelete != null) IconButton(icon: Icon(Icons.delete, size: 18, color: colorScheme.error), onPressed: onDelete),
          ],
        ),
      ),
    );
  }
}
