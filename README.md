# X2pro Controller

Приложение для ПК на Flutter для обработки запросов от ESP контроллера по TCP.

## Возможности

- Подключение к ESP контроллеру по TCP
- Автоматическая обработка входящих команд
- Гибкая система шаблонов команд и ответов
- Логирование всех событий
- Тёмная и светлая темы
- Удобный UI для мониторинга

## Поддерживаемые команды

По умолчанию приложение обрабатывает следующие команды:

| Команда | Описание | Ответ |
|---------|----------|-------|
| `#HWOU` | Запрос имени устройства | `#DEVNAME:"X2pro"` |
| `#GETCFG:RUS` | Запрос конфигурации | JSON с параметрами устройства |

## Структура проекта

```
lib/
├── main.dart                    # Точка входа
├── core/
│   ├── config/
│   │   ├── app_config.dart      # Конфигурация подключения
│   │   └── command_config.dart  # Шаблоны команд и ответов
│   ├── services/
│   │   ├── log_service.dart     # Сервис логирования
│   │   └── tcp_client_service.dart # TCP клиент
│   └── providers/
│       └── app_providers.dart   # Провайдеры состояния (Riverpod)
└── ui/
    ├── screens/
    │   └── home_screen.dart     # Главный экран
    └── widgets/
        ├── connection_panel.dart  # Панель мониторинга
        ├── command_list.dart      # Управление командами
        ├── log_viewer.dart        # Просмотр логов
        └── settings_panel.dart    # Настройки
```

## Добавление новых команд

Добавить новую команду можно через UI (вкладка "Команды") или программно:

```dart
// В файле lib/core/config/command_config.dart
registerCommand(CommandTemplate(
  name: 'MYCMD',
  pattern: '#MYCMD',
  type: CommandType.custom,
  response: ResponseTemplate(
    prefix: '#MYRESP:',
    staticContent: '{"status":"ok"}',
    isJson: true,
  ),
));
```

## Настройка подключения

По умолчанию:
- IP: `192.168.111.1`
- Порт: `48999`

Изменить настройки можно в разделе "Настройки".

## Сборка

```bash
# Windows
flutter build windows --release

# Linux
flutter build linux --release

# macOS
flutter build macos --release
```

## Зависимости

- flutter_riverpod - управление состоянием
- logging - логирование
- flutter_libserialport - работа с COM портом (опционально)
