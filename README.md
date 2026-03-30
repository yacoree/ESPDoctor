# X2pro Controller

Приложение для ПК на Flutter для обработки запросов и настройки ESP контроллера по COM.

## Возможности

- Подключение к ESP контроллеру по СOM
- Настройка на ESP TCP-сервера 
- Автоматическая обработка входящих команд
- Гибкая система шаблонов команд и ответов
- Логирование всех событий
- Тёмная и светлая темы
- Расширяемая система локализации(по умолчанию поддержка русского и английского языков)
- Удобный UI для мониторинга

## Поддерживаемые команды

По умолчанию приложение обрабатывает следующие команды:

| Команда | Описание | Ответ |
|---------|----------|-------|
| `#HWOU` | Запрос имени устройства | `#DEVNAME:X2pro` |
| `#GETCFG:` | Запрос конфигурации устройства | `#DEVCFG:{...}` |

## Структура проекта

```
lib/
├── main.dart                        # Точка входа
├── core/
│   ├── config/
│   │   ├── app_config.dart          # Конфигурация подключения
|   |   ├── at_preset_config.dart    # Шаблоны наборов команд для настройки
│   │   └── command_config.dart      # Шаблоны команд и ответов
│   ├── services/
│   │   ├── log_service.dart         # Сервис логирования
│   │   └── com_port_service.dart    # COM порт
│   │   └── settings_service.dart    # Настройки
│   └── providers/
│       └── app_providers.dart       # Провайдеры состояния (Riverpod)
└── ui/
    ├── screens/
    │   └── home_screen.dart         # Главный экран
    └── widgets/
        ├── command_view.dart        # Управление командами
        ├── dashboard_view.dart      # Панель мониторинга
        ├── esp_setup_view.dart      # Настройка ESP
        └── log_viewer.dart          # Просмотр логов
        └── settings_view.dart       # Настройки
```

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
