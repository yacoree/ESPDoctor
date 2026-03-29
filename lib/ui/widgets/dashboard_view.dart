import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/com_port_service.dart';
import '../../l10n/app_localizations.dart';
import 'log_viewer.dart';

/// Dashboard view - connection monitoring and event log
class DashboardView extends ConsumerWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comState = ref.watch(comPortProvider);
    final config = ref.watch(appConfigProvider);
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Panel - Connection Info
          Expanded(
            flex: 1,
            child: _buildConnectionCard(context, ref, comState, config, l10n, colorScheme),
          ),
          const SizedBox(width: 20),
          // Right Panel - Event Log
          Expanded(
            flex: 2,
            child: _buildLogCard(context, ref, l10n, colorScheme),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionCard(
    BuildContext context,
    WidgetRef ref,
    ComPortState comState,
    dynamic config,
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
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
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: colorScheme.primaryContainer, borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.usb, color: colorScheme.onPrimaryContainer, size: 22),
                ),
                const SizedBox(width: 12),
                Text(l10n.connectionTitle, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 20),
            
            // Connection Status
            _StatusIndicator(comState: comState, colorScheme: colorScheme),
            const SizedBox(height: 20),
            
            // Stats
            _StatRow(label: 'COM Port:', value: config.comPortName, colorScheme: colorScheme),
            _StatRow(label: 'Baud Rate:', value: '${config.baudRate}', colorScheme: colorScheme),
            _StatRow(label: 'Requests:', value: '${comState.events.where((e) => e.type == ComEventType.dataReceived).length}', colorScheme: colorScheme),
            _StatRow(label: 'Responses:', value: '${comState.events.where((e) => e.type == ComEventType.commandResponded).length}', colorScheme: colorScheme),
            
            const Spacer(),
            
            // Clear Events Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => ref.read(comPortProvider.notifier).clearEvents(),
                icon: const Icon(Icons.clear_all, size: 18),
                label: const Text('Clear Log'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogCard(BuildContext context, WidgetRef ref, AppLocalizations l10n, ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant.withOpacity(0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.article_outlined, color: colorScheme.onSecondaryContainer, size: 22),
                ),
                const SizedBox(width: 12),
                Text('Event Log', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const Divider(height: 1),
          const Expanded(child: LogViewer()),
        ],
      ),
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  final ComPortState comState;
  final ColorScheme colorScheme;

  const _StatusIndicator({required this.comState, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    String text;

    switch (comState.connectionState) {
      case ComConnectionState.connected:
        color = colorScheme.primary;
        icon = Icons.check_circle;
        text = 'Connected';
        break;
      case ComConnectionState.connecting:
        color = colorScheme.tertiary;
        icon = Icons.sync;
        text = 'Connecting...';
        break;
      case ComConnectionState.error:
        color = colorScheme.error;
        icon = Icons.error;
        text = 'Error';
        break;
      case ComConnectionState.disconnected:
      default:
        color = colorScheme.outline;
        icon = Icons.circle_outlined;
        text = 'Disconnected';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          if (comState.connectionState == ComConnectionState.connecting)
            SizedBox(width: 32, height: 32, child: CircularProgressIndicator(strokeWidth: 3, color: color))
          else
            Icon(icon, size: 32, color: color),
          const SizedBox(width: 12),
          Text(text, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final ColorScheme colorScheme;

  const _StatRow({required this.label, required this.value, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: colorScheme.onSurfaceVariant)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
