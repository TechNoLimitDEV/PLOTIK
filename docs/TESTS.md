# Проверки / Validation

Обозначения Alpha относятся к текущей разработке. Каждый отчёт Actions привязан к конкретному коммиту. Проверка двух процессов на одной машине не подтверждает соединение компьютеров в разных сетях.

| Проверка / Check | Статус / Evidence |
|---|---|
| Seed, 20 islands, recipe cost, conflicting placements, double collection, station cooldowns, backup recovery | [Passed, Linux](https://github.com/TechNoLimitDEV/PLOTIK/actions/runs/51298239553) |
| ENet host and separate client, movement, action, reconnect and inventory | [Passed, Linux loopback](https://github.com/TechNoLimitDEV/PLOTIK/actions/runs/51298239553) |
| Launcher pause, resume, damaged files and invalid SHA, disposable HTTP fixture | [Passed, Linux](https://github.com/TechNoLimitDEV/PLOTIK/actions/runs/51298239553) |
| Stride + live local simulation, crafting and GPU frame capture | [Passed, Linux software Vulkan](https://github.com/TechNoLimitDEV/PLOTIK/actions/runs/51298239798) |
| Windows x64 ↔ Windows x64 | [Alpha client on one Windows Server 2022 runner](https://github.com/TechNoLimitDEV/PLOTIK/actions/runs/51299216221). Standalone C# client exercised the rules process. Two packaged rules processes tested local ENet and reconnect. A separate machine, graphical joining and WAN were not tested. |
| Intel & ARM64 archives | [Linux cross-build](https://github.com/TechNoLimitDEV/PLOTIK/actions/runs/51298762331). Checked Mach-O architecture, local signature bundle records and ZIP integrity. Mac execution pending. |
| Windows ↔ macOS Intel | Pending |
| Windows ↔ Apple Silicon | Pending |
| macOS Intel ↔ Apple Silicon | Pending |
| 16 concurrent players, real NAT, prolonged simulation, FPS and GPU memory on player hardware | Pending |

## Требования и пределы / Requirements and limits

- Windows 10/11 x64, Direct3D 11 для Stride. Apple Silicon использует Vulkan через слой совместимости. Для Intel сохранён клиент OpenGL 3.3 на Godot. Это целевые платформы, реальный минимум CPU, GPU, RAM и версии macOS ещё не измерены. [Stride 4.4](https://doc.stride3d.net/en/release-notes/4.4.html) · [Godot 4.5](https://docs.godotengine.org/en/4.5/about/system_requirements.html).
- Внешность, анимация, ИИ и физика упрощены. Строительство по сетке без многоэтажных домов. Ограничены торговля, сюжет и разнообразие биомов. Полноценные пещеры, водопады, сложные поселения и расписания NPC отсутствуют.
- У Stride пока нет звука, текстового чата, графической настройки персонажа, расширенного меню графики и полноценного предпросмотра построек. Некоторые функции доступны в прежнем клиенте. Погода меняет свет и волны. У Stride пока нет полноценной подводной оптики, объёмного тумана и продвинутого апскейлинга. Предметы и животные могут пересекаться. На границах островов возможны задержки.
- Доверенная сеть обязательна для безопасного тестирования. Нет сквозного шифрования, защиты от всех некорректных пакетов, компенсации задержек, гарантии сохранности при аварийной остановке или сетевого аудита. Сделайте копию перед обновлением.
- Сценарий ранних тестов Godot выдавал предупреждение ObjectDB при выходе. Планировщик сборки Stride выводит предупреждения NuGet для транзитивных зависимостей. Не импортируйте недоверенные сохранения или ресурсы. Официальной подписи и нотарификации нет.

The target Windows client uses Direct3D 11. The Apple Silicon target uses Vulkan translation. Intel retains Godot OpenGL 3.3. No measured minimum CPU, RAM, GPU or frame rate is claimed. The Stride port currently lacks sound, chat, full settings, avatar editing and full build previews. Wildlife, settlement AI, economy, weather, underwater effects and construction are simplified. Long sessions, untrusted networks and cross-OS operation remain unverified. Early tests reported Godot shutdown warnings and NuGet advisories on transitive dependencies. Use trusted saves, trusted peers and backups.

## Повторяемая проверка двух компьютеров / Two-machine protocol

1. Record OS, CPU architecture, GPU, game version, package checksum and network type. Start a new world on A, protect it with a unique test password. Check a wrong password and a valid join from B.
2. Collect one item simultaneously, build a still and a chest, transfer items and reconnect. Verify the total inventory, chest contents and persistent identity. Steer to a buoy, swim ashore and compare weather, raft, position and quest count.
3. Save, disconnect both, reopen the world and compare again. Swap host and client. Repeat on each OS pair, a separate dedicated server, and a private routed network. Attach actual logs and observations to the run report before changing any pending status.
