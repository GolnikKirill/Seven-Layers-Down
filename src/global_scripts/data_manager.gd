extends Node

var is_game_initialized: bool = false

var ng_plus_cycle: int = 0 # 0 = обычный забег, 1 = Игра+, 2 = Игра++ и т.д.

var active_deck_data: Array = []
var collection_data: Array = []
var current_player_experience:int=0
var current_player_level:int=1
var default_player_exp_bar_size_x:float
var current_player_HP:float
var player_artifacts: Array[ArtifactBase]=[]

var battle_room_number: int = 1
var battle_tier: int = 1
var battle_min_lvl: int = 1
var battle_max_lvl: int = 2

# --- НОВОЕ ---
var battle_min_enemies: int = 1
var battle_max_enemies: int = 1
var current_room_number: int = 1
# ------------

var saved_map_layout: Dictionary = {}
var chest_rewards: Array = []

# --- ПРОГРЕСС ИГРОКА ---
var unlocked_level: int = 1
var visited_special_rooms: Array[int] = [] # Оставим на всякий случай

# НОВОЕ: Разделяем сундуки и кузницы
var visited_chests: Array[int] = [] 
var visited_forges: Array[int] = []
var total_upgrade_charges: int = 0 # Общий запас прокачек
var pending_level_ups: int = 0 # Сколько раз нужно показать окно выбора награды за уровень

# Пул всех доступных артефактов/трейтов (подгружаются автоматически из папки)
var all_artifacts_pool: Array[ArtifactBase] = []
var _inventory_overlay: UniversalInventory = null
var _pause_menu_overlay: PauseMenu = null
var _options_overlay: CanvasLayer = null
var _rules_overlay: CanvasLayer = null

func _ready() -> void:
	_load_artifacts_pool("res://src/objects/battle/artifacts/items/")

## Запускает следующий круг (Игра+) с сохранением колоды, артефактов и уровня,
## но сбрасывает карту комнат и усиливает дебаффы Бездны.
func start_next_ng_plus_cycle() -> void:
	ng_plus_cycle += 1
	unlocked_level = 1
	current_room_number = 1
	saved_map_layout.clear()
	visited_chests.clear()
	visited_forges.clear()
	# Восстанавливаем игроку 50% от его максимального ХП перед новым кругом
	var max_hp = BalanceConfig.PLAYER_BASE_HP * pow(BalanceConfig.PLAYER_HP_PER_LVL_MULT, current_player_level - 1)
	current_player_HP = max(current_player_HP, max_hp * 0.5)

func _load_artifacts_pool(folder_path: String) -> void:
	var dir = DirAccess.open(folder_path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and (file_name.ends_with(".tres") or file_name.ends_with(".remap")):
				var clean_name = file_name.replace(".remap", "")
				var res = load(folder_path + clean_name)
				if res is ArtifactBase:
					all_artifacts_pool.append(res)
			file_name = dir.get_next()
		dir.list_dir_end()


# Возвращает до 3 случайных уникальных артефактов, которых еще нет у игрока
func get_random_artifact_choices(count: int = 3) -> Array[ArtifactBase]:
	var available: Array[ArtifactBase] = []
	for art in all_artifacts_pool:
		# Проверяем, нет ли уже такого артефакта у игрока по id
		var already_has = false
		for owned in player_artifacts:
			if owned.id == art.id:
				already_has = true
				break
		if not already_has:
			available.append(art)
			
	available.shuffle()
	return available.slice(0, min(count, available.size()))
	
	
# Функция для сохранения прогресса после боя
func complete_battle(room_number: int):
	if room_number + 1 > unlocked_level:
		unlocked_level = room_number + 1
		print("Открыт новый уровень! Теперь доступно: ", unlocked_level)

# Функция для генерации стартовой колоды при первом запуске
## Генерирует сбалансированную стартовую колоду из 10 карт при начале нового забега.
func init_starting_cards() -> void:
	if is_game_initialized or not active_deck_data.is_empty():
		return
		
	# 1. Гарантируем по 2 карты каждой из 4 основных стихий (8 карт)
	# Первая карта слабее (20-23), вторая сильнее (26-30) — честный старт без перекосов
	for element in range(4):
		active_deck_data.append({
			"element": element,
			"power": randi_range(BalanceConfig.START_CARD_WEAK_MIN, 
			BalanceConfig.START_CARD_WEAK_MAX)
		})
		active_deck_data.append({
			"element": element,
			"power": randi_range(BalanceConfig.START_CARD_STRONG_MIN,
			BalanceConfig.START_CARD_STRONG_MAX)
		})
		
	# 2. Добавляем 1 карту Лечения (Life = 4) с адекватным номиналом под 40 ХП игрока
	active_deck_data.append({
		"element": GlobalTools.ElementType.Life,
		"power": randi_range(BalanceConfig.START_HEAL_MIN, 
		BalanceConfig.START_HEAL_MAX)
	})
	
	# 3. Добавляем 1 карту Проклятия (Curse = 5) для тактики против сильных атак боссов
	active_deck_data.append({
		"element": GlobalTools.ElementType.Curse,
		"power": randi_range(BalanceConfig.START_CURSE_MIN, 
		BalanceConfig.START_CURSE_MAX)
	})
	
	# Перемешиваем колоду перед стартом
	active_deck_data.shuffle()
	is_game_initialized = true
	#var test_art: ArtifactBase = load("res://src/objects/battle/artifacts/items/metronome.tres")
	#if test_art and not player_artifacts.has(test_art):
		#player_artifacts.append(test_art)

## Сбрасывает прогресс текущего забега при смерти или старте новой игры.
func reset_run() -> void:
	is_game_initialized = false
	active_deck_data.clear()
	collection_data.clear()
	player_artifacts.clear()
	
	ng_plus_cycle = 0
	
	battle_tier = 1
	battle_min_lvl = 1
	battle_max_lvl = 1
	battle_min_enemies = 1
	battle_max_enemies = 1
	
	current_player_experience = 0
	current_player_HP = BalanceConfig.PLAYER_BASE_HP
	battle_room_number = 1
	current_room_number = 1
	unlocked_level = 1
	pending_level_ups = 0
	
	saved_map_layout.clear()
	visited_chests.clear()
	visited_forges.clear()
	total_upgrade_charges = 0
	



func _unhandled_input(event: InputEvent) -> void:
	# Открытие/закрытие по клавише Esc на ПК или кнопке "Назад" на смартфоне
	if event.is_action_pressed("ui_cancel"):
		if _inventory_overlay and is_instance_valid(_inventory_overlay):
			toggle_inventory()
		else:
			toggle_pause_menu()

func toggle_inventory() -> void:
	if _inventory_overlay and is_instance_valid(_inventory_overlay):
		_inventory_overlay.queue_free()
		_inventory_overlay = null
		return
		
	_inventory_overlay = load(FilePath.UNIVERSAL_INVENTORY).instantiate()
	get_tree().root.add_child(_inventory_overlay)

func toggle_pause_menu() -> void:
	if _pause_menu_overlay and is_instance_valid(_pause_menu_overlay):
		close_pause_menu()
		return

	_pause_menu_overlay = load(FilePath.PAUSE_MENU).instantiate()
	get_tree().root.add_child(_pause_menu_overlay)

func close_pause_menu() -> void:
	get_tree().paused = false
	if _pause_menu_overlay and is_instance_valid(_pause_menu_overlay):
		_pause_menu_overlay.queue_free()
		_pause_menu_overlay = null

func open_settings() -> void:
	if _options_overlay and is_instance_valid(_options_overlay):
		return
	_options_overlay = load(FilePath.OPTIONS_SCENE).instantiate()
	get_tree().root.add_child(_options_overlay)
	if _options_overlay.has_method("open_settings"):
		_options_overlay.open_settings()

func close_settings() -> void:
	if _options_overlay and is_instance_valid(_options_overlay):
		_options_overlay.queue_free()
	_options_overlay = null

func toggle_rules() -> void:
	if _rules_overlay and is_instance_valid(_rules_overlay):
		_rules_overlay.queue_free()
		_rules_overlay = null
		return

	_rules_overlay = load(FilePath.RULES_CHEAT_SHEET).instantiate()
	get_tree().root.add_child(_rules_overlay)
