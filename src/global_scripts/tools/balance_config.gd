## Единый реестр всех числовых констант баланса игры.
## Позволяет настраивать сложность, прогрессию и стихии из одной точки.
class_name BalanceConfig
extends RefCounted

# --- 1. СТИХИЙНЫЕ МНОЖИТЕЛИ ---
const ELEMENT_STRONG_MULT: float = 1.50     # Преимущество стихии (+50%)
const ELEMENT_WEAK_MULT: float = 0.70       # Слабость стихии (-30%)
const NEUTRAL_DEFENSE_MULT: float = 0.80    # Штраф нейтрального блока игрока (-20%)

# --- 2. ХАРАКТЕРИСТИКИ И ПРОГРЕССИЯ ИГРОКА ---
const PLAYER_BASE_HP: float = 20.0
const PLAYER_HP_PER_LVL_MULT: float = 1.11  # +11% ХП за уровень
const PLAYER_ATK_PER_LVL_MULT: float = 1.06 # +6% силы карт за уровень
const PLAYER_LEVELUP_HEAL_RATIO: float = 0.20 # Лечение при взятии уровня (20% от макс. ХП)

# --- 3. СТАРТОВАЯ КОЛОДА ---
const START_CARD_WEAK_MIN: int = 19
const START_CARD_WEAK_MAX: int = 21
const START_CARD_STRONG_MIN: int = 22
const START_CARD_STRONG_MAX: int = 25
const START_HEAL_MIN: int = 3
const START_HEAL_MAX: int = 6
const START_CURSE_MIN: int = 6
const START_CURSE_MAX: int = 9
const MIN_DECK_SIZE: int = 6                # Минимальный размер колоды в кузнице

# --- 4. ПРОГРЕССИЯ ВРАГОВ ---
const ENEMY_HP_PER_LVL_MULT: float = 1.20   # +20% ХП врага за уровень
const ENEMY_ATK_PER_LVL_MULT: float = 1.10  # +10% силы врага за уровень
const ENEMY_EXP_DROP_PER_LEVEL:float=1.10
const ENEMY_EXP_DROP_PER_TIER:float=2.5

# --- 5. МЕХАНИКА ПРОКЛЯТИЯ (CURSE) ---
const CURSE_BACKLASH_MIN: float = 0.50      # Минимальный откат на игрока (50%)
const CURSE_BACKLASH_MAX: float = 1.00      # Максимальный откат на игрока (100%)

# --- 6. НАСТРОЙКИ КОМНАТ КАРТЫ И КУЗНИЦЫ ---
const FORGE_CHARGES_MIN: int = 2
const FORGE_CHARGES_MAX: int = 4
const FORGE_COMBAT_UPGRADE_BONUS: int = 5
const FORGE_UTILITY_UPGRADE_BONUS: int = 2

## Параметры боевых комнат: [tier, min_lvl, max_lvl, min_enemies, max_enemies]
const ROOM_ENCOUNTER_CONFIG: Dictionary = {
	1:[1,1,1,1,1],
	2:[1,1,2,1,2],
	4:[1,2,3,2,2],
	5:[1,3,4,2,3],
	7:[2,1,2,1,1],
	9:[2,1,2,2,2],
	11:[2,3,3,2,2],
}

## Возвращает параметры боя для указанной комнаты (или дефолтные 1-го тира).
static func get_room_stats(room_number: int) -> Array:
	return ROOM_ENCOUNTER_CONFIG.get(room_number, [1, 1, 1, 1, 1])
