extends Node2D

# ============ УЗЛЫ ============
@onready var scroll_container: ScrollContainer = $UI/ScrollContainer
@onready var rooms_container: VBoxContainer = $UI/ScrollContainer/MarginContainer/RoomsContainer
@onready var back_button: Button = $UIT/BackButton

@export var game_map_music: AudioStream

# Паттерн горизонтальных смещений (в пикселях) для создания красивого зигзага
const ZIGZAG_OFFSETS: Array[int] = [95, 25, 165, 95, 175, 35, 110, 170, 30, 100, 95]

var lines_holder: Node2D
var room_buttons_by_num: Dictionary = {}

# ============ СТАРТ ============
func _ready() -> void:
	MusicManager.play_music(game_map_music, 1.5)
	
	if back_button and not back_button.pressed.is_connected(_on_back_button_pressed):
		back_button.pressed.connect(_on_back_button_pressed)
	
	# Генерируем раскладку карты только один раз за забег
	if DataManager.saved_map_layout.is_empty():
		DataManager.saved_map_layout = generate_rooms()
	
	var room_scenes = DataManager.saved_map_layout
	room_buttons_by_num.clear()
	
	if rooms_container:
		var containers = rooms_container.get_children()
		
		for node in containers:
			var actual_button: BaseButton = node if node is BaseButton else node.get_child(0)
			var room_number = _get_room_number_from_name(actual_button.name)
			if room_number == -1 or not room_scenes.has(room_number):
				continue
				
			room_buttons_by_num[room_number] = actual_button
			
			# 1. Применяем горизонтальный зигзаг через отступ MarginContainer
			if node is MarginContainer:
				var offset_x: int = ZIGZAG_OFFSETS[(room_number - 1) % ZIGZAG_OFFSETS.size()]
				node.add_theme_constant_override("margin_left", offset_x)
				
			# 2. Подменяем иконки сундука и кузницы
			if room_scenes[room_number] == FilePath.FORGE:
				actual_button.icon = load("res://src/sprites/UI/icons/upgrade_icon.png")
			elif room_scenes[room_number] == FilePath.CHEST:
				actual_button.icon = load("res://src/sprites/UI/icons/treasure_icon.png")
				
			# 3. Настраиваем состояние комнаты (Пройдена / Активна / Туманный силуэт)
			if room_number < DataManager.unlocked_level:
				actual_button.visible = true
				actual_button.disabled = true
				actual_button.modulate = Color(0.55, 0.55, 0.6, 0.85)
				
			elif room_number == DataManager.unlocked_level:
				actual_button.visible = true
				actual_button.disabled = false
				actual_button.modulate = Color.WHITE
				_pulse_active_button(actual_button)
				
				# Берем параметры боя из централизованного BalanceConfig
				var stats: Array = BalanceConfig.get_room_stats(room_number)
				actual_button.pressed.connect(
					_on_room_pressed.bind(room_scenes[room_number], room_number, stats[0], stats[1], stats[2], stats[3], stats[4])
				)
				
			else:
				actual_button.visible = true
				actual_button.disabled = true
				var distance = room_number - DataManager.unlocked_level
				if distance == 1:
					actual_button.modulate = Color(0.12, 0.1, 0.16, 0.65)
				elif distance == 2:
					actual_button.modulate = Color(0.1, 0.08, 0.14, 0.35)
				else:
					actual_button.modulate = Color(0.08, 0.06, 0.12, 0.15)
					
		# Ждем 2 кадра для расчета позиций контейнеров, затем рисуем линии и скроллим к текущей точке
		await get_tree().process_frame
		await get_tree().process_frame
		_draw_map_connections()
		_scroll_to_current_room()

func _draw_map_connections() -> void:
	if lines_holder and is_instance_valid(lines_holder):
		lines_holder.queue_free()
		
	var parent_box = rooms_container.get_parent()
	lines_holder = Node2D.new()
	lines_holder.name = "MapLines"
	parent_box.add_child(lines_holder)
	parent_box.move_child(lines_holder, 0)
	
	for i in range(1, 11):
		if not room_buttons_by_num.has(i) or not room_buttons_by_num.has(i + 1):
			continue
			
		var btn_a: BaseButton = room_buttons_by_num[i]
		var btn_b: BaseButton = room_buttons_by_num[i + 1]
		
		var pos_a: Vector2 = (btn_a.global_position - parent_box.global_position) + btn_a.size / 2.0
		var pos_b: Vector2 = (btn_b.global_position - parent_box.global_position) + btn_b.size / 2.0
		
		var line := Line2D.new()
		line.width = 4.0
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.add_point(pos_a)
		line.add_point(pos_b)
		
		if i < DataManager.unlocked_level:
			line.default_color = Color(0.85, 0.78, 0.65, 0.75)
		elif i == DataManager.unlocked_level:
			line.default_color = Color(0.45, 0.38, 0.55, 0.5)
		else:
			line.default_color = Color(0.25, 0.2, 0.32, 0.25)
			
		lines_holder.add_child(line)

func _pulse_active_button(btn: BaseButton) -> void:
	btn.pivot_offset = btn.size / 2.0
	var t = create_tween().set_loops()
	t.tween_property(btn, "scale", Vector2(1.1, 1.1), 0.7)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(btn, "scale", Vector2.ONE, 0.7)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Плавно прокручивает карту так, чтобы текущая активная комната оказалась в нижней трети экрана
## (открывая игроку обзор вперед — вверх по карте!).
func _scroll_to_current_room() -> void:
	if not scroll_container or not room_buttons_by_num.has(DataManager.unlocked_level):
		return
		
	var current_btn: BaseButton = room_buttons_by_num[DataManager.unlocked_level]
	# Берем родительский MarginContainer, так как именно его Y-координата задает позицию в списке
	var item_container: Control = current_btn.get_parent() as Control
	var target_y: float = item_container.position.y if item_container else current_btn.global_position.y
	
	# Смещаем камеру так, чтобы активная комната была на 65% высоты экрана (внизу),
	# а сверху игрок сразу видел ближайшие комнаты впереди!
	var desired_scroll: int = clampi(
		int(target_y - scroll_container.size.y * 0.65),
		0,
		int(scroll_container.get_v_scroll_bar().max_value)
	)
	
	# Сначала ставим чуть ниже, а затем плавно подводим камеру к нужной комнате за 0.45 сек
	scroll_container.scroll_vertical = desired_scroll + 80
	var scroll_tween = create_tween()
	scroll_tween.tween_property(scroll_container, "scroll_vertical", desired_scroll, 0.45)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _get_room_number_from_name(node_name: String) -> int:
	var digits = ""
	for c in node_name:
		if c >= "0" and c <= "9":
			digits += c
	return -1 if digits == "" else int(digits)

func generate_rooms() -> Dictionary:
	var rooms = {
		1: FilePath.BATTLE_SCENE, 2: FilePath.BATTLE_SCENE, 3: null,
		4: FilePath.BATTLE_SCENE, 5: FilePath.BATTLE_SCENE, 6: null,
		7: FilePath.BATTLE_SCENE, 8: null, 9: FilePath.BATTLE_SCENE,
		10: null, 11: FilePath.BATTLE_SCENE,
	}
	var random_pool = [FilePath.FORGE, FilePath.FORGE, FilePath.CHEST, FilePath.CHEST]
	random_pool.shuffle()
	var slots = [3, 6, 8, 10]
	for i in range(slots.size()):
		rooms[slots[i]] = random_pool[i]
	return rooms

func _on_room_pressed(scene_path: String, room_number: int, tier: int = 1, min_l: int = 1, max_l: int = 2, min_c: int = 1, max_c: int = 1) -> void:
	DataManager.battle_room_number = room_number 
	if scene_path == FilePath.BATTLE_SCENE:
		DataManager.battle_tier = tier
		DataManager.battle_min_lvl = min_l
		DataManager.battle_max_lvl = max_l
		DataManager.battle_min_enemies = min_c
		DataManager.battle_max_enemies = max_c
	
	if scene_path == FilePath.FORGE:
		if not room_number in DataManager.visited_forges:
			var charges = randi_range(BalanceConfig.FORGE_CHARGES_MIN, BalanceConfig.FORGE_CHARGES_MAX)
			DataManager.total_upgrade_charges += charges
			DataManager.visited_forges.append(room_number)
		
	if scene_path == FilePath.CHEST:
		pass
		
	MusicManager.fade_out_and_stop(1.0)
	await SceneTransition.change_scene(scene_path)

func _on_back_button_pressed() -> void:
	DataManager.toggle_pause_menu()

func _on_options_pressed() -> void:
	DataManager.open_settings()
