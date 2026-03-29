import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/command_config.dart';
import '../../core/providers/app_providers.dart';
import '../../l10n/app_localizations.dart';

/// Commands view - manage request-response templates
class CommandsView extends ConsumerWidget {
  const CommandsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final commandState = ref.watch(commandConfigProvider);
    final commands = commandState.commands;
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.commandsTitle, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(l10n.commandsSubtitle, style: TextStyle(color: colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showCommandDialog(context, ref, null, l10n),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.addCommand),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Commands List - Compact view
          Expanded(
            child: commands.isEmpty
                ? _buildEmptyState(context, l10n, colorScheme)
                : ListView.builder(
                    itemCount: commands.length,
                    itemBuilder: (context, index) {
                      final cmd = commands[index];
                      return _CommandRow(
                        command: cmd,
                        l10n: l10n,
                        colorScheme: colorScheme,
                        onClone: () => _cloneCommand(ref, cmd),
                        onEdit: () => _showCommandDialog(context, ref, cmd, l10n),
                        onDelete: () => _confirmDelete(context, ref, cmd, l10n),
                        onTest: () => _testCommand(context, ref, cmd, l10n),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _cloneCommand(WidgetRef ref, CommandTemplate cmd) {
    final newCmd = CommandTemplate(
      name: '${cmd.name} (copy)',
      pattern: cmd.pattern,
      type: cmd.type,
      response: cmd.response,
    );
    ref.read(commandConfigProvider.notifier).addCommand(newCmd);
  }

  Widget _buildEmptyState(BuildContext context, AppLocalizations l10n, ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: colorScheme.surfaceContainerHighest, shape: BoxShape.circle),
            child: Icon(Icons.code_off, size: 48, color: colorScheme.outline),
          ),
          const SizedBox(height: 16),
          Text(l10n.noCommands, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(l10n.noCommandsHint, style: TextStyle(color: colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }

  void _showCommandDialog(BuildContext context, WidgetRef ref, CommandTemplate? existing, AppLocalizations l10n) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final patternController = TextEditingController(text: existing?.pattern ?? '');
    final prefixController = TextEditingController(text: existing?.response?.prefix ?? '');
    final responseController = TextEditingController(text: existing?.response?.staticContent ?? '');
    bool isJson = existing?.response?.isJson ?? false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(existing == null ? l10n.addCommand : l10n.editCommand),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameController, decoration: InputDecoration(labelText: l10n.commandName, prefixIcon: const Icon(Icons.label_outline))),
                  const SizedBox(height: 12),
                  TextField(controller: patternController, decoration: InputDecoration(labelText: l10n.commandPattern, prefixIcon: const Icon(Icons.search)), style: const TextStyle(fontFamily: 'monospace')),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(l10n.commandResponse, style: const TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Row(
                        children: [
                          Checkbox(value: isJson, onChanged: (v) => setState(() => isJson = v ?? false)),
                          Text(l10n.jsonFormat, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: prefixController, decoration: InputDecoration(labelText: l10n.responsePrefix, prefixIcon: const Icon(Icons.output)), style: const TextStyle(fontFamily: 'monospace')),
                  const SizedBox(height: 8),
                  TextField(controller: responseController, maxLines: 2, decoration: InputDecoration(labelText: l10n.responseContent), style: const TextStyle(fontFamily: 'monospace')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
            FilledButton(
              onPressed: () {
                if (nameController.text.isEmpty || patternController.text.isEmpty) return;
                final response = ResponseTemplate(prefix: prefixController.text, staticContent: responseController.text.isNotEmpty ? responseController.text : null, isJson: isJson);
                final template = CommandTemplate(name: nameController.text, pattern: patternController.text, type: CommandType.custom, response: response);
                if (existing == null) ref.read(commandConfigProvider.notifier).addCommand(template);
                else ref.read(commandConfigProvider.notifier).updateCommand(template);
                Navigator.pop(context);
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, CommandTemplate cmd, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.confirmDelete),
        content: Text('${l10n.confirmDeletePreset} "${cmd.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () {
              ref.read(commandConfigProvider.notifier).removeCommand(cmd.name);
              Navigator.pop(context);
            },
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
  }

  void _testCommand(BuildContext context, WidgetRef ref, CommandTemplate cmd, AppLocalizations l10n) {
    final response = ref.read(commandConfigProvider.notifier).generateResponse(cmd.pattern);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.testCommand),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CompactCodeRow(label: l10n.request, value: cmd.pattern),
            const SizedBox(height: 8),
            _CompactCodeRow(label: l10n.response, value: response ?? l10n.noResponse),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );
  }
}

/// Compact command row - name + request → response
class _CommandRow extends StatelessWidget {
  final CommandTemplate command;
  final AppLocalizations l10n;
  final ColorScheme colorScheme;
  final VoidCallback onClone;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onTest;

  const _CommandRow({
    required this.command,
    required this.l10n,
    required this.colorScheme,
    required this.onClone,
    required this.onEdit,
    required this.onDelete,
    required this.onTest,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant.withOpacity(0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                // Name
                SizedBox(
                  width: 120,
                  child: Text(
                    command.name,
                    style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13, color: colorScheme.primary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                // Request
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: colorScheme.tertiaryContainer.withOpacity(0.5), borderRadius: BorderRadius.circular(6)),
                    child: Text(command.pattern, style: TextStyle(fontFamily: 'monospace', fontSize: 13, color: colorScheme.onTertiaryContainer), overflow: TextOverflow.ellipsis),
                  ),
                ),
                // Arrow
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward, size: 18, color: colorScheme.outline),
                ),
                // Response
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: colorScheme.primaryContainer.withOpacity(0.5), borderRadius: BorderRadius.circular(6)),
                    child: Text(command.response?.prefix ?? '-', style: TextStyle(fontFamily: 'monospace', fontSize: 13, color: colorScheme.onPrimaryContainer), overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 8),
                // Actions
                IconButton(icon: const Icon(Icons.play_arrow, size: 18), onPressed: onTest, tooltip: l10n.test),
                IconButton(icon: const Icon(Icons.copy, size: 18), onPressed: onClone, tooltip: 'Clone'),
                IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: onEdit),
                IconButton(icon: Icon(Icons.delete, size: 18, color: colorScheme.error), onPressed: onDelete),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactCodeRow extends StatelessWidget {
  final String label;
  final String value;

  const _CompactCodeRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Text('$label: ', style: TextStyle(fontWeight: FontWeight.w500, color: colorScheme.onSurfaceVariant)),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(6)),
            child: Text(value, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
          ),
        ),
      ],
    );
  }
}
