# ПЛОТИК • Ранняя Alpha для тестирования

Двадцать островов, плавучая база, выживание, радиобуи пропавшей экспедиции и экспериментальная игра по IP. Клиент Stride рисует мир, а встроенный процесс Godot ведёт симуляцию и сохранения. Исполняемые файлы уже включают среду выполнения.

| Система | Как запустить |
|---|---|
| Windows x64 | Откройте PLOTIK-Launcher-Windows-x64.exe и нажмите «Установить». В автономном ZIP запускайте Plotik.exe из полностью распакованной папки |
| Apple Silicon | Выберите macOS-ARM64. Распакуйте приложение из ZIP в «Программы» |
| Intel Mac | Выберите macOS-Intel. Сохранён клиент совместимости на Godot с прежней графикой |
| Linux x86_64 | Выделенный сервер запускается с `--headless -- --server` |

**Состояние Mac.** Кросс-сборки проверены по структуре файлов и архитектуре. Запуск на macOS и сессии между системами пока не подтверждены. Лаунчеры для Mac упакованы в ZIP. Подпись ad hoc без Developer ID и нотарификации. Сборка Windows без подписи издателя. Этот пакет собран на Linux. Сетевой тест на Windows проводился на более ранней ревизии. Сверяйте SHA-256. Не отключайте системную защиту.

**Stride.** Enter открывает выбранный мир. H в меню создаёт сервер, J подключается к указанному в лаунчере адресу. В игре H направляет плот, G переключает якорь, E взаимодействует, B выбирает постройку, ЛКМ размещает. I открывает инвентарь, F5 сохраняет мир. У Stride пока нет звука и части меню. Возможны сбои и потеря прогресса. Используйте доверенную LAN или VPN. Данные сетевой игры не зашифрованы.

**Early testing Alpha.** Windows x64 and Apple Silicon use Stride with an included simulation worker. Intel Mac retains the earlier renderer. Use the Launcher for your CPU or extract the entire standalone game ZIP. Mac launchers are ZIP archives with ad-hoc signatures, without Apple notarization. Windows files are unsigned. This package was cross-built. Windows loopback was tested on an earlier revision. Mac executables were cross-compiled and have not yet been run on a Mac. Mixed-platform and 16-player operation are unverified. F2 toggles language. No sound in the Stride client yet. Use a trusted LAN or private VPN. Keep backups.

[Русское руководство](https://github.com/TechNoLimitDEV/PLOTIK/blob/main/docs/PLAY-RU.md) · [English guide](https://github.com/TechNoLimitDEV/PLOTIK/blob/main/docs/PLAY-EN.md) · [Проверки и ограничения / Known issues](https://github.com/TechNoLimitDEV/PLOTIK/blob/main/docs/TESTS.md)
