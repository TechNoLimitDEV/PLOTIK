# ПЛОТИК · PLOTIK

**Эхо «Ската»**　/　Выживание в открытом океане　·　Unity 6.3 в разработке　·　Alpha 1 доступна для скачивания

[Скачать Alpha 1 / Download](https://github.com/TechNoLimitDEV/PLOTIK/releases/tag/v0.1.0-alpha.1)　·　[Исходники Unity / Unity sources](game/Unity)　·　[Тесты / Tests](https://github.com/TechNoLimitDEV/PLOTIK/actions)

## Новые модели для Unity · Art preview

[![Парус с рифами и палуба на закате](docs/screens/yard.jpg)](docs/screens/yard.jpg)

*Проверка моделей и материалов в Blender Cycles. Вода и освещение на этом рендере студийные. Клиент Unity ещё не выпущен. / Offline Blender render of the new Unity assets. The water and lighting are specific to this preview. The Unity build is pending.*

## Игровые кадры Alpha 1 · Gameplay

[![Плот у тропического острова](docs/screens/frame.jpg)](docs/screens/frame.jpg)

<p align="center">
  <a href="docs/screens/deck.jpg"><img width="49%" alt="Палуба с парусом и сундуком" src="docs/screens/deck.jpg"></a>
  <a href="docs/screens/shore.jpg"><img width="49%" alt="Пальмы и берег первого острова" src="docs/screens/shore.jpg"></a>
</p>

*Кадры игровой сессии Stride. Интерфейс скрыт для съёмки. Нажмите на изображение, чтобы открыть его в полном размере.*

[Сборки / Releases](https://github.com/TechNoLimitDEV/PLOTIK/releases) · [Проверки / Tests](https://github.com/TechNoLimitDEV/PLOTIK/actions) · [Кадры ранней версии на Godot](https://github.com/TechNoLimitDEV/PLOTIK/tree/screenshots/screens)

[Установка и управление](docs/PLAY-RU.md) · [English field guide](docs/PLAY-EN.md) · [Требования, тесты и ограничения / Known issues](docs/TESTS.md)

## Эхо «Ската»

Экспедиция перестала выходить на связь. Последний сигнал пришёл с острова к северу от плота. Держите курс на радиобуй, запасайтесь пресной водой и найдите ещё два сигнала в архипелаге из 20 островов.

**Первое плавание.** Выберите слот клавишей Tab и нажмите Enter. Повернитесь к острову и нажмите H, чтобы взять курс. G бросает якорь. На берегу найдите красный радиобуй и нажмите E. Для инвентаря нажмите I, для строительства — B, для карты — M.

**Ранняя Alpha.** В скачиваемой версии Windows и Mac ARM64 используется Stride. Новый клиент на Unity находится в разработке. Игровые правила, миры и ENet обслуживает общий процесс на Godot 4.5.1. Для Mac Intel сохранён прежний клиент. Смешанные сессии и нагрузка в 16 игроков пока не подтверждены. Используйте доверенную локальную сеть или VPN.

## English

Follow the missing research vessel's signal north. Choose a slot with Tab and press Enter. Face the island and press H to set course, G to anchor and E to scan the red buoy. Open your pack with I, build with B, and chart the archipelago with M.

Early Alpha. The gameplay stills show the released Stride client running with a live world. A bundled Godot worker runs the simulation, saves and ENet sessions. Intel Mac retains the earlier renderer. Use a trusted LAN or VPN. Mixed-platform sessions and 16-player capacity are unverified.

## Интерфейс / In game

[![Русский интерфейс на палубе](docs/screens/hud.jpg)](docs/screens/hud.jpg)

## Для разработчиков / Development

The Unity port is in [game/Unity](game/Unity). The released Stride client lives in [game/Stride](game/Stride). The authoritative [simulation](game/world.gd) and [network](game/network.gd) run in the bundled PlotikRules worker. The [launcher](launcher) is an independent Godot project. [Frontend CI](.github/workflows/stride.yml) builds Stride with .NET 10 and captures gameplay using a virtual display. [Packaging](.github/workflows/portable.yml) builds self-contained Windows binaries and tests local server connections. The [Apple pipeline](.github/workflows/apple.yml) targets separate native bundles. Packages are free to play. No paid services, Steam account or telemetry are required.

For contributors with Godot 4.5.1 and .NET 10 on Linux, put godot on PATH, then run these commands from the repository root. Tests use disposable profiles.

```bash
bash tests/check.sh
bash tools/stride-restore.sh
python3 tools/stride-build.py
PLOTIK_RULES="$(command -v godot)" PLOTIK_PROJECT="$PWD/game" dotnet run --no-build -c Release --project game/Stride/Plotik.csproj
```

[Original procedural assets](assets/README.md) · [Stride license](https://github.com/stride3d/stride/blob/master/LICENSE.md) · [Godot license](https://godotengine.org/license/) · [Font notice](game/Stride/FONT-LICENSE.txt)
