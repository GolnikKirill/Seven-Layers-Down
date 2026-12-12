## Сцена сундука: анимация срыва крышки и выбор 1 из 3 карт напрямую в активную колоду.
extends Control

@onready var open_btn: Button = $OpenButton
@onready var chest_box: Sprite2D = $ChestBoxHi
@onready var chest_lid: Sprite2D = $ChestTrapdoorHi
@onready var cards_container: HBoxContainer = $HBoxContainer
@onready var confirm_btn: Button = $ConfirmButton

@export var chest_music: AudioStream

const CARD_SCENE: PackedScene = preload(FilePath.CARD_SCENE)

var generated_rewards: Array[Dictionary] = []
var selected_index: int = -1
var is_opened: bool = false
var is_taken: bool = false

func _ready() -> void:
	if chest_music:
		MusicManager.play_music(chest_music, 1.0)
		
	cards_container.visible = false
	confirm_btn.visible = false
	
	open_btn.pressed.connect(_on_open_pressed)
	confirm_btn.pressed.connect(_on_confirm_pressed)
	_generate_balanced_rewards()

func _generate_balanced_rewards() -> void:
	generated_rewards.clear()
	var depth_bonus: int = max(0, DataManager.current_room_number - 1)
	
	for i in range(3):
		var el: int = randi_range(0, 5)
		var pwr: int = 20
		
		if el == GlobalTools.ElementType.Life:
			pwr = randi_range(BalanceConfig.START_HEAL_MIN, BalanceConfig.START_HEAL_MAX) + roundi(depth_bonus * 0.5)
		elif el == GlobalTools.ElementType.Curse:
			pwr = randi_range(BalanceConfig.START_CURSE_MIN, BalanceConfig.START_CURSE_MAX) + depth_bonus
		else:
			pwr = randi_range(22, 30) + depth_bonus
			
		generated_rewards.append({"element": el, "power": pwr})

func _on_open_pressed() -> void:
	if is_opened:
		return
	is_opened = true
	open_btn.disabled = true
	open_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# 1. Встряска корпуса сундука
	if chest_box:
		var orig_pos = chest_box.position
		var shake = create_tween()
		shake.tween_property(chest_box, "position", orig_pos + Vector2(-6, 4), 0.04)
		shake.tween_property(chest_box, "position", orig_pos + Vector2(6, -3), 0.04)
		shake.tween_property(chest_box, "position", orig_pos, 0.05)
		
	# 2. Крышка срывается, крутится вокруг центра Sprite2D и улетает вправо
	if chest_lid:
		var lid_tween = create_tween().set_parallel(true)
		lid_tween.tween_property(chest_lid, "position", chest_lid.position + Vector2(260.0, -180.0), 0.55)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		lid_tween.tween_property(chest_lid, "rotation_degrees", 145.0, 0.55)\
			.set_trans(Tween.TRANS_LINEAR)
		lid_tween.tween_property(chest_lid, "modulate:a", 0.0, 0.45).set_delay(0.15)
		
	await get_tree().create_timer(0.3).timeout
	_spawn_reward_cards()

func _spawn_reward_cards() -> void:
	for child in cards_container.get_children():
		child.queue_free()
		
	cards_container.visible = true
	
	for i in range(generated_rewards.size()):
		var data = generated_rewards[i]
		var card: Card = CARD_SCENE.instantiate()
		card.set_meta("is_preview_only", true)
		card.element = data["element"]
		card.power = data["power"]
		
		cards_container.add_child(card)
		card.show()
		card.gui_input.connect(_on_card_clicked.bind(i))
		
		card.modulate.a = 0.0
		var t = create_tween()
		t.tween_interval(i * 0.08)
		t.tween_property(card, "modulate:a", 1.0, 0.25)

func _on_card_clicked(event: InputEvent, index: int) -> void:
	if is_taken:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		selected_index = index
		
		for i in range(cards_container.get_child_count()):
			var c: Card = cards_container.get_child(i)
			if i == index:
				c.modulate = Color(1.25, 1.25, 0.85, 1.0)
				c.scale = Vector2(1.06, 1.06)
			else:
				c.modulate = Color(0.85, 0.85, 0.85, 1.0)
				c.scale = Vector2.ONE
				
		confirm_btn.visible = true

func _on_confirm_pressed() -> void:
	if selected_index == -1 or is_taken:
		return
	is_taken = true
	confirm_btn.disabled = true
	
	DataManager.active_deck_data.append(generated_rewards[selected_index])
	
	# Помечаем сундук пройденным только после того, как награда забрана!
	var room_num: int = DataManager.battle_room_number
	if not room_num in DataManager.visited_chests:
		DataManager.visited_chests.append(room_num)
	if room_num >= DataManager.unlocked_level:
		DataManager.unlocked_level = room_num + 1
		
	MusicManager.fade_out_and_stop(0.6)
	await SceneTransition.change_scene(FilePath.GAME_MAP)
