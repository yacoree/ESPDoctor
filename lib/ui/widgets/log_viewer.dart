import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/com_port_service.dart';

/// Виджет просмотра логов событий
class LogViewer extends ConsumerStatefulWidget {
  const LogViewer({super.key});

  @override
  ConsumerState<LogViewer> createState() => _LogViewerState();
}

class _LogViewerState extends ConsumerState<LogViewer> {
  final ScrollController _scrollController = ScrollController();
  bool _autoScroll = true;
  ComEventType? _filterType;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final comState = ref.watch(comPortProvider);
    
    // Автоскролл при новых событиях
    ref.listen(comPortProvider, (previous, next) {
      if (_autoScroll && next.events.length > (previous?.events.length ?? 0)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          }
        });
      }
    });

    final filteredEvents = _filterType == null
        ? comState.events
        : comState.events.where((e) => e.type == _filterType).toList();

    return Column(
      children: [
        // Панель фильтров
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Text('Фильтр: '),
              const SizedBox(width: 8),
              DropdownButton<ComEventType?>(
                value: _filterType,
                hint: const Text('Все события'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Все события'),
                  ),
                  ...ComEventType.values.map((type) => DropdownMenuItem(
                        value: type,
                        child: Text(_getEventTypeName(type)),
                      )),
                ],
                onChanged: (value) {
                  setState(() {
                    _filterType = value;
                  });
                },
              ),
              const Spacer(),
              Row(
                children: [
                  Checkbox(
                    value: _autoScroll,
                    onChanged: (value) {
                      setState(() {
                        _autoScroll = value ?? true;
                      });
                    },
                  ),
                  const Text('Автоскролл'),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Список событий
        Expanded(
          child: filteredEvents.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        size: 48,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Нет событий',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  itemCount: filteredEvents.length,
                  itemBuilder: (context, index) {
                    final event = filteredEvents[index];
                    return _buildEventItem(context, event);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEventItem(BuildContext context, ComEvent event) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Время
          SizedBox(
            width: 80,
            child: Text(
              _formatTime(event.timestamp),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    color: Theme.of(context).colorScheme.outline,
                  ),
            ),
          ),
          // Иконка типа события
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Icon(
              _getEventIcon(event.type),
              size: 16,
              color: _getEventColor(event.type),
            ),
          ),
          // Название типа
          SizedBox(
            width: 140,
            child: Text(
              _getEventTypeName(event.type),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: _getEventColor(event.type),
                  ),
            ),
          ),
          // Данные
          Expanded(
            child: Text(
              event.data ?? event.error ?? '',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                  ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}:'
        '${time.second.toString().padLeft(2, '0')}';
  }

  IconData _getEventIcon(ComEventType type) {
    switch (type) {
      case ComEventType.connected:
        return Icons.link;
      case ComEventType.disconnected:
        return Icons.link_off;
      case ComEventType.dataReceived:
        return Icons.download;
      case ComEventType.dataSent:
        return Icons.upload;
      case ComEventType.error:
        return Icons.error_outline;
      case ComEventType.commandReceived:
        return Icons.call_received;
      case ComEventType.commandResponded:
        return Icons.call_made;
    }
  }

  Color _getEventColor(ComEventType type) {
    switch (type) {
      case ComEventType.connected:
        return Colors.green;
      case ComEventType.disconnected:
        return Colors.grey;
      case ComEventType.dataReceived:
        return Colors.blue;
      case ComEventType.dataSent:
        return Colors.teal;
      case ComEventType.error:
        return Colors.red;
      case ComEventType.commandReceived:
        return Colors.purple;
      case ComEventType.commandResponded:
        return Colors.green;
    }
  }

  String _getEventTypeName(ComEventType type) {
    switch (type) {
      case ComEventType.connected:
        return 'Подключение';
      case ComEventType.disconnected:
        return 'Отключение';
      case ComEventType.dataReceived:
        return 'Получено';
      case ComEventType.dataSent:
        return 'Отправлено';
      case ComEventType.error:
        return 'Ошибка';
      case ComEventType.commandReceived:
        return 'Команда пол.';
      case ComEventType.commandResponded:
        return 'Ответ отпр.';
    }
  }
}
