# StudyHelper
Учебный планировщик для студентов. Автор: Тохтар Азамат.

[Смотреть демонстрацию App Showcase 2026](https://studyhelper-turan-showcase.agilestarfish8.chatgpt.site/)

## Запуск
1. На Mac с Xcode 15 или новее открыть `StudyHelper.xcodeproj`.
2. Выбрать схему StudyHelper и симулятор iPhone с iOS 17 или новее.
3. Нажать Run (Cmd+R). Для физического iPhone выбрать свою команду в Signing & Capabilities.

На iPad откройте пакет `StudyHelper.swiftpm` в Swift Playgrounds.

## Возможности
Задания, редактирование, дедлайны, приоритеты, поиск, фильтры, календарь, предметы, прогресс. Данные хранятся локально в UserDefaults. Интернет и сервер не требуются. Уведомления не реализованы.

## Статус
GitHub Actions собирает приложение в Xcode. Выставочная запись снята в симуляторе iPhone через `simctl recordVideo`. [Сценарий XCUITest и результаты запусков](https://github.com/atokhtar-creator/StudyHelper/actions/workflows/showcase.yml).
