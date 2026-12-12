## Центральный реестр файловых путей проекта (Resource Registry).
## Хранит строковые пути к сценам, папкам с ресурсами и иконкам, чтобы избежать хардкода в скриптах.
class_name FilePaths
extends Node

# --- БОЕВЫЕ СЦЕНЫ И ОБЪЕКТЫ ИГРОКА ---

## Шаблон игровой карты в руке и колоде.
const CARD_SCENE: String = "res://src/objects/battle/player/card.tscn"

## Менеджер управления колодой, рукой и сбросом карт.
const CARD_MANAGER_SCENE: String = "res://src/objects/battle/player/card_manager.tscn"

## Сцена игрока с интерфейсом здоровья, опыта и эффектами урона.
const PLAYER_SCENE: String = "res://src/objects/battle/player/player.tscn"

## Основная сцена пошагового боя.
const BATTLE_SCENE: String = "res://src/objects/battle/battle.tscn"

## Окно экрана победы после зачистки комнаты.
const VICTORY_SCENE: String = "res://src/objects/battle/ui/victory.tscn"

## Окно экрана поражения при гибели игрока.
const DEFEAT_SCENE: String = "res://src/objects/battle/ui/defeat2.tscn"


# --- СЦЕНЫ ЛОКАЦИЙ, КАРТЫ И ИНТЕРФЕЙСА ---

## Основная сцена карты подземелья / выбора комнат.
const GAME_MAP: String = "res://src/objects/game_map.tscn"

## Сцена инвентаря и редактирования колоды игрока.
const INVENTORY: String = "res://src/objects/inventory.tscn"

## Сцена главного меню игры.
const MAIN_MENU: String = "res://src/objects/main_menu.tscn"

## Сцена настройек игры
const OPTIONS_SCENE: String = "res://options.tscn"

## Основная сцена кузницы (выбор действия с картами).
const FORGE: String = "res://src/objects/forge/forge.tscn"

## Экран удаления лишней карты из колоды в кузнице.
const FORGE_DELETE: String = "res://src/objects/forge/forge_delete.tscn"

## Экран улучшения характеристик карты в кузнице.
const FORGE_UPGRADE: String = "res://src/objects/forge/forge_upgrade.tscn"

## Сцена комнаты с сундуком сокровищ.
const CHEST: String = "res://src/objects/treasure/chest.tscn"

## Окно выбора награды (артефакта или карты) из сундука.
const CHEST_REWARD: String = "res://src/objects/treasure/chest_reward.tscn"

## Окно выбора награды за повышение уровня
const LEVEL_UP_POPUP: String="res://src/objects/battle/ui/level_up_popup.tscn"

## Окно инвентаря
const UNIVERSAL_INVENTORY: String ="res://src/objects/universal_inventory.tscn"

## Мобильное меню паузы
const PAUSE_MENU: String ="res://src/objects/pause_menu.tscn"

const RUN_COMPLETE_SCENE: String = "res://src/objects/battle/run_complete.tscn"

const RULES_CHEAT_SHEET: String = "res://rules_cheat_sheet.tscn"


# --- ГЛОБАЛЬНЫЕ СЦЕНЫ И ЭФФЕКТЫ (src/global_scripts/) ---

## Сцена всплывающих цифр урона и лечения.
const DAMAGE_NUMBER: String = "res://src/global_scripts/damage_number_scene.tscn"

## Глобальный менеджер фоновой музыки с плавными переходами.
const MUSIC_MANAGER: String = "res://src/global_scripts/music_manager.tscn"

## Сцена плавного затемнения при переходе между экранами.
const SCENE_TRANSITION: String = "res://src/global_scripts/scene_transition.tscn"

const TIMING_BAR_SCENE: String="res://src/objects/battle/timing_bar.tscn"


# --- ДИРЕКТОРИИ И ИКОНКИ ---

## Путь к папке со спрайтами иконок стихий.
const DIR_ELEMENT: String = "res://src/sprites/elements/"

## Путь к папке с текстурами рубашек и фонов карт.
const DIR_CARDS: String = "res://src/sprites/cards/"

## Путь к папке со сценами врагов.
const DIR_ENEMIES: String = "res://src/objects/enemies/"

## Иконка намерения врага: фаза Атаки (меч).
const ICON_SWORD: String = "res://src/sprites/type/Sword.png"

## Иконка намерения врага: фаза Защиты (щит).
const ICON_SHIELD: String = "res://src/sprites/type/Shield.png"
