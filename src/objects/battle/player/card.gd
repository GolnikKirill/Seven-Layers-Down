@tool
class_name Card
extends Control


@export var element: GlobalTools.ElementType = GlobalTools.ElementType.Fire:
	set(value):
		element = value
		_update_attack_data()
		_update_graphics()
@export var power: int = 1:
	set(value):
		power = value
		_update_attack_data()
		_update_graphics()
@export var cardEnemy: Enemy
@onready var cardRect: TextureRect = $CardRect
@onready var cardValue: Label= $CardRect/Power 
@onready var bonus_label: Label = $CardRect/BonusLabel
var card_attack: Attack


var card_tween:Tween
var is_picked_up:bool=false

var start_y:float=0.0
var max_y:float=0.0

func _ready() -> void:
	update_modified_power(true, DataManager.current_player_level)
	_update_graphics()
	
	# Задаем размер, чтобы GridContainer и HBoxContainer могли их расставить
	custom_minimum_size = Vector2(80, 160)
	size = Vector2(80, 160)
	
	# ВАЖНО: Принудительно показываем карту (она по умолчанию скрыта)
	show() 
	
	max_y = size.y / 2
	if not Engine.is_editor_hint():
		start_y = global_position.y


func _gui_input(event: InputEvent) -> void:
	if has_meta("is_preview_only"):
		return
	# Если мы в инвентаре — не реагируем на клики (чтобы работал Drag & Drop)
	var current_scene = get_tree().current_scene
	if current_scene and current_scene.name == "inventory":
		return
		
	if Engine.is_editor_hint():
		return
		
	# В битве — при клике левой кнопкой мыши выбираем карту
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		CardGlobalTools.card_picked.emit(self)

func _update_graphics() -> void:
	if not is_inside_tree() or cardRect == null:
		return
	var element_name: String = GlobalTools.ElementType.keys()[element].to_lower()		
	var cardPath = FilePath.DIR_CARDS + element_name + "_card" + ".png"
	if ResourceLoader.exists(cardPath):
		cardRect.texture = load(cardPath)
	if cardValue:
		cardValue.text = str(power)
	if cardValue:
		cardValue.text = str(power)
		cardValue.add_theme_color_override("font_color", Color.BLACK)


# Измените методы внутри скрипта Card:
func _update_attack_data() -> void:
	card_attack = Attack.new(power, element)

func move_card_up():
	# ИСПРАВЛЕНИЕ: Убиваем именно сохраненный в классе твин
	if card_tween and card_tween.is_running():
		card_tween.kill()
		
	card_tween = create_tween()
	# ИСПРАВЛЕНИЕ: Работаем через локальный position, так как картой управляет менеджер Control
	card_tween.tween_property(self, "position:y", start_y - max_y, 0.5)\
	.set_trans(Tween.TRANS_CUBIC)\
	.set_ease(Tween.EASE_OUT)

## Обновляет отображаемую мощь карты с учетом уровня игрока и активных артефактов.
## [param is_attack_phase]: true — показывать силу атаки, false — показывать силу защиты.
## [param player_lvl]: текущий уровень игрока (по умолчанию 1).
func update_modified_power(is_attack_phase: bool = true, player_debuff: float = 0.0) -> void:
	if not is_inside_tree() or not cardValue:
		return
		
	var stats = CombatCalculator.get_card_preview(
		power, 
		element, 
		DataManager.player_artifacts,
		player_debuff
	)
	
	var base_val: int = stats["base"]
	var final_val: int = stats["attack"] if is_attack_phase else stats["defense"]
	var diff: int = final_val - base_val
	
	cardValue.text = str(final_val)
	
	# Красим основную цифру и показываем дельту (+4 / -3), если есть изменение
	if diff > 0:
		cardValue.add_theme_color_override("font_color", Color("5f737b")) # Зелёный (усилено)
		if bonus_label:
			bonus_label.visible = true
			bonus_label.text = "+" + str(diff)
			bonus_label.add_theme_color_override("font_color", Color("5f737b"))
	elif diff < 0:
		cardValue.add_theme_color_override("font_color", Color("a53551")) # Красный (ослаблено)
		if bonus_label:
			bonus_label.visible = true
			bonus_label.text = str(diff) # Минус уже есть у отрицательного числа
			bonus_label.add_theme_color_override("font_color", Color("a53551"))
	else:
		cardValue.add_theme_color_override("font_color", Color.BLACK)
		if bonus_label:
			bonus_label.visible = false

func move_card_down():
	# ИСПРАВЛЕНИЕ: Убиваем именно сохраненный в классе твин
	if card_tween and card_tween.is_running():
		card_tween.kill()
		
	card_tween = create_tween()
	# ИСПРАВЛЕНИЕ: Возвращаем строго на start_y, который ей насчитал CardManager
	card_tween.tween_property(self, "position:y", start_y, 0.5)\
	.set_trans(Tween.TRANS_CUBIC)\
	.set_ease(Tween.EASE_OUT)

var is_temporary: bool = false

## Помечает карту как временную (созданную в бою) и запускает мягкое свечение.
func mark_as_temporary() -> void:
	is_temporary = true
	if not cardRect:
		return
		
	var glow_tween = create_tween().set_loops()
	glow_tween.tween_property(cardRect, "modulate", Color(1.25, 1.05, 1.45), 0.9)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glow_tween.tween_property(cardRect, "modulate", Color(1.0, 1.0, 1.0), 0.9)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
