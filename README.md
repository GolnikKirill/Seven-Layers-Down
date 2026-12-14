# Seven Layers Down

Мрачный карточный рогалик (Roguelike Deckbuilder) в пиксель-арт стилистике, разработанный на движке **Godot 4** (с поддержкой ОС Аврора). Игрок спускается всё глубже в бездну, сражаясь с порождениями тьмы с помощью колоды стихийных карт, реликвий и рискованных проклятий.

> 🇬🇧 *Looking for English documentation? Click the toggle below.*

<details>
<summary><b>🇬🇧 Read in English (Нажмите, чтобы открыть английскую версию)</b></summary>

<br>

### About the Project
A dark pixel-art **Roguelike Deckbuilder** built with **Godot 4** (supporting Aurora OS). Descend deeper into the abyss and battle creatures of darkness using a deck of elemental cards, relics, and high-risk curses.

### Key Features
* **Tactical Combat & Elemental Wheel:** Turn-based **Attack** and **Defense** phases where elemental matchups (`Fire`, `Water`, `Plant`, `Earth`) determine the outcome: advantage grants **1.5x** power, a neutral block reduces defense by **20%**, and vulnerability incurs a **-30%** penalty.
* **Curse (`Curse`) & Healing (`Life`) Cards:** Instant tactical cards that do not consume a turn. Curses weaken the enemy for the current round but inflict a delayed backlash (`50–100%` of the card's power) on the player next turn.
* **Relic System (`Resource` Architecture):** Artifacts with passive and triggered effects (elemental boosts, lifesteal on kill, damage reflection on perfect blocks, and temporary chaos card generation).
* **Progression & Replayability (New Game+):** 11 rooms per loop (battles, card-drafting chests, and forges for upgrading or purging cards) plus an endless **New Game+ (Loop 2+)** mode that preserves your build against an escalating Abyss debuff.
* **Responsive UI:** Portrait orientation (`360×640`), tailored for both touch controls (smartphones, including Aurora OS) and desktop play.

### Project Architecture
Built on component-based and **Data-Driven Design** principles:
* **`BalanceConfig`:** A centralized static registry for numeric balance constants, elemental multipliers, and room progression.
* **`CombatCalculator` & `DamageContext`:** An isolated pipeline for calculating damage, critical hits, penalties, and artifact modifiers (used both in combat and for inventory stat previews).
* **`ArtifactBase` (Resources):** Base relic class with combat lifecycle hooks (`on_battle_start`, `modify_combat`, `on_player_defended`, `on_enemy_killed`).
* **`DataManager` / `MusicManager`:** Autoload singletons managing run state, UI overlays (`PauseMenu`, `UniversalInventory`, `Options`), and smooth audio mixing (`Master`, `Music`, `SFX`, `Ambient`).
* **`FilePath`:** Centralized directory of project asset and scene paths.

### Repository Structure
```text
├── src/
│   ├── objects/        # Entity scenes and scripts (Player, Enemy, Card, UI overlays)
│   ├── resources/      # Artifact resources (.tres) and balance configuration
│   ├── scripts/        # Global managers, combat calculator, and utilities
│   ├── sprites/        # Pixel-art graphics (characters, cards, icons, UI)
│   └── sounds/         # Soundtrack and sound effects (SFX / Ambient)
├── screenshots/        # Documentation screenshots
└── project.godot       # Godot 4 project configuration file
```

### Setup & Running
1. Install **Godot Engine 4.x** (version 4.3 or newer recommended).
2. Clone the repository:
   ```bash
   git clone https://github.com/GolnikKirill/Seven-Layers-Down
   ```
3. Open Godot, click **Import**, and select `project.godot`.
4. Press **F5** to run the project.

### Development Team
* **Kirill Golnik (`FreeWinterArtist`)** — Game Design, Combat System, Architecture, UI/UX, Pixel Art.
* **Alexander Petrov (`Trogfut`)** — Map Generation, Chest & Forge Scenes, Level Integration, Sound Design, Layout.

</details>

---

## Скриншоты / Screenshots

| Главное меню / Main Menu | Боевая система / Combat | Карта и прогрессия / Map |
| :---: | :---: | :---: |
| ![Главное меню / Main Menu](screenshots/main_menu.png) | ![Бой / Combat](screenshots/battle.png) | ![Карта / Map](screenshots/map.png) |

---

## Ключевые особенности

* **Тактическая боевая система и круг стихий:** Пошаговые фазы **Атаки** и **Защиты**, где выбор стихии (`Огонь`, `Вода`, `Растение`, `Земля`) решает исход столкновения: преимущество даёт **1.5x** мощи, нейтральный блок снижает защиту на **20%**, а уязвимость наказывается штрафом **-30%**.
* **Карты Проклятия (`Curse`) и Лечения (`Life`):** Мгновенные тактические карты, не тратящие ход. Проклятие ослабляет врага на текущий раунд, но накладывает на игрока отложенный откат (`50–100%` силы) в следующем ходу.
* **Система артефактов (`Resource`-архитектура):** Реликвии с пассивными и триггерными эффектами (усиление стихий, вампиризм при убийстве, отражение урона при идеальном блоке, генерация временных карт хаоса).
* **Прогрессия и реиграбельность (Игра+):** 11 комнат на круг (бои, сундуки с выбором карт, кузницы для прокачки и чистки колоды) и бесконечный режим **Игра+ (Круг 2+)** с сохранением собранного билда и нарастающим дебаффом Бездны.
* **Адаптивный интерфейс:** Портретная ориентация (`360×640`), адаптированная как под сенсорное управление (смартфоны, в т.ч. ОС Аврора), так и под запуск на ПК.

---

## Архитектура проекта

Проект построен по компонентному и дата-ориентированному принципу (Data-Driven Design):

* **`BalanceConfig`:** Единый статический реестр числовых констант баланса, стихийных множителей и прогрессии комнат.
* **`CombatCalculator` и `DamageContext`:** Изолированный пайплайн расчёта урона, критических ударов, штрафов и модификаторов от артефактов (используется как в бою, так и для предпросмотра статов в инвентаре).
* **`ArtifactBase` (Resources):** Базовый класс реликвий с хуками жизненного цикла боя (`on_battle_start`, `modify_combat`, `on_player_defended`, `on_enemy_killed`).
* **`DataManager` / `MusicManager`:** Автозагружаемые синглтоны (Autoload) для управления состоянием забега, оверлеями интерфейса (`PauseMenu`, `UniversalInventory`, `Options`) и плавного микширования звука (`Master`, `Music`, `SFX`, `Ambient`).
* **`FilePath`:** Централизованный справочник путей к ресурсам и сценам проекта.

---

## Структура репозитория

```text
├── src/
│   ├── objects/        # Сцены и скрипты сущностей (Player, Enemy, Card, UI-оверлеи)
│   ├── resources/      # Ресурсы артефактов (.tres) и конфигурация баланса
│   ├── scripts/        # Глобальные менеджеры, калькулятор боя и утилиты
│   ├── sprites/        # Пиксель-арт графика (персонажи, карты, иконки, UI)
│   └── sounds/         # Саундтрек и звуковые эффекты (SFX / Ambient)
├── screenshots/        # Скриншоты для документации
└── project.godot       # Файл конфигурации проекта Godot 4
```

---

## Запуск и сборка

1. Установите **Godot Engine 4.x** (рекомендуется версия 4.3 или новее).
2. Клонируйте репозиторий:
   ```bash
   git clone https://github.com/GolnikKirill/Seven-Layers-Down
   ```
3. Откройте Godot, нажмите **Импортировать (Import)** и выберите файл `project.godot`.
4. Нажмите **F5** для запуска проекта.

---

## Команда разработки

* **Кирилл Гольник (`FreeWinterArtist`)** — геймдизайн, боевая система, архитектура, UI/UX, пиксель-арт.
* **Александр Петров (`Trogfut`)** — генерация карты, сцены сундуков и кузницы, интеграция уровней, саунд дизайн, вёрстка.
