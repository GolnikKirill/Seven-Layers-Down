@tool
extends Control


class_name Enemy


@onready var enemy_rect: TextureRect = $EnemyRect
@onready var enemy_level: Label = $LevelBackground/Level
@onready var act_rect: TextureRect = $TurnData/Act
@onready var element_rect: TextureRect = $TurnData/Element 
@onready var power_rect: Label = $TurnData/Act/Power 
@onready var next_turn_data: HBoxContainer = $NextTurnData
@onready var next_act_rect: TextureRect = $NextTurnData/Act
@onready var next_element_rect: TextureRect = $NextTurnData/Element
@onready var next_power_rect: Label =$NextTurnData/Act/Power

@onready var HP: Label = $HPBackground/HP
@onready var HP_bar: ColorRect = $HPBackground/HPBar
@onready var turn_data: HBoxContainer = $TurnData
@onready var hp_background: ColorRect = $HPBackground
@onready var damage_bar: ColorRect = $HPBackground/DamageBar

@onready var damage_player: AudioStreamPlayer = $DamagePlayer
@onready var parry_player: AudioStreamPlayer = $ParryPlayer
@onready var sfx_player: AudioStreamPlayer = $SFX

var tier:int=1:
	set(value):
		tier=value
		experience = roundi(10*BalanceConfig.\
ENEMY_EXP_DROP_PER_LEVEL**level_multiplyer*BalanceConfig.ENEMY_EXP_DROP_PER_TIER**max(0,tier-1))

var level_multiplyer: int = 0
@export var level: int = 1:
	set(value):
		level = value
		level_multiplyer = max(0, level - 1)
		experience = roundi(10*BalanceConfig.\
ENEMY_EXP_DROP_PER_LEVEL**level_multiplyer*BalanceConfig.ENEMY_EXP_DROP_PER_TIER**max(0,tier-1))
		_recalculate_stats()
		_update_graphics()
		update_level()

var experience: int = roundi(10*BalanceConfig.\
ENEMY_EXP_DROP_PER_LEVEL**level_multiplyer*BalanceConfig.ENEMY_EXP_DROP_PER_TIER**max(0,tier-1))

var base_health: float = 1.0:
	set(value):
		base_health = value
		_recalculate_stats()

var base_power: float = 1.0:
	set(value):
		base_power = value
		_recalculate_stats()

var resulting_power: float = 1.0

@export var max_health: float = 1.0:
	set(value):
		max_health = value
		health = value
		update_enemy_health()

@export var health: float = 1.0:
	set(value):
		if value < 1.0:
			health = 0.0
			if is_alive: # Защита от повторного вызова смерти
				death()
		else:
			health = value
		update_enemy_health()

var width: float
var scale_tween: Tween
var exhausted_tween: Tween
var damage_tween: Tween
var idle_tween: Tween
var action_tween: Tween
var health_tween: Tween
var damage_bar_tween: Tween
var hp_shake_tween: Tween
var default_hp_bg_pos: Vector2
var is_picked_up: bool = false
var is_turn_taken: bool = false:
	set(value):
		is_turn_taken = value
		if is_alive:
			set_exhausted_status(value)



const DAMAGE_NUMBER_SCENE = preload(FilePath.DAMAGE_NUMBER)

var default_HP_bar_size_x: float = 0.0
var is_alive: bool = true
var is_cursed: bool = false
var current_curse_amount: float = 0.0
var effectiveness_label: Label = null
var move_set: Array[Attack]

var current_step_index: int = 0
var current_is_attacking: bool = false # true = враг АТАКУЕТ в этот ход, false = ЗАЩИЩАЕТСЯ
var next_is_attacking: bool = true     # что враг будет делать на СЛЕДУЮЩИЙ ход
var requires_timing_minigame: bool = false

func _ready() -> void:
	if sfx_player:
		sfx_player.volume_db = -10
		sfx_player.play()
	if HP_bar:
		default_HP_bar_size_x = HP_bar.size.x
	default_hp_bg_pos=hp_background.position
	
	_update_graphics()
	_init_move_set()
	init_random_intents()
	update_enemy_health(true)
	update_level()
	width = size.x
	if not Engine.is_editor_hint():
		start_idle_animation()
	
	HP_bar.color = Color("#ff2222")
	damage_bar.color = Color("#ffd500")

# Единый пересчет характеристик при смене уровня или базовых статов
func _recalculate_stats() -> void:
	var ng_hp_mult: float = pow(1.35, DataManager.ng_plus_cycle)
	var ng_atk_mult: float = pow(1.20, DataManager.ng_plus_cycle)
	
	max_health = base_health * pow(BalanceConfig.ENEMY_HP_PER_LVL_MULT, level_multiplyer) * ng_hp_mult
	resulting_power = base_power * pow(BalanceConfig.ENEMY_ATK_PER_LVL_MULT, level_multiplyer) * ng_atk_mult

func _gui_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or is_turn_taken or not is_alive:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		EnemyGlobalTools.enemy_picked.emit(self)

func _update_graphics() -> void:
	pass

func take_damage(damage: float, is_crit: bool = false) -> void:
	health = max(0.0, health - damage)
	_spawn_popup_number(roundi(damage), Color.WHITE, is_crit)
	
	if damage > 0:
		play_damage_flash(is_crit)
	else:
		play_block_animation()
		if parry_player:
			parry_player.play()

# Накладывает проклятие на врага на текущий ход.
func apply_curse(amount: float, _current_turn: int = 0) -> void:
	is_cursed = true
	current_curse_amount += amount
	
	# Снижаем силу каждого шага в паттерне врага (не ниже 0)
	for step in move_set:
		step.damage = max(0.0, step.damage - amount)
		
	_refresh_intent_ui()
	if power_rect:
		power_rect.add_theme_color_override("font_color", Color("#c85aff"))
		
	_spawn_popup_number(roundi(amount), Color("#c85aff"), false)
	if damage_tween and damage_tween.is_running():
		damage_tween.kill()
	damage_tween = create_tween()
	enemy_rect.modulate = Color(1.4, 0.4, 2.2, 1.0)
	damage_tween.tween_property(enemy_rect, "modulate", Color.WHITE, 0.3)

## Снимает эффект проклятия с врага в конце раунда и возвращает обычный цвет цифры.
func clear_curse(_current_turn: int = 0) -> void:
	if not is_cursed:
		return
		
	for step in move_set:
		step.damage += current_curse_amount
		
	is_cursed = false
	current_curse_amount = 0.0
	
	if power_rect:
		power_rect.remove_theme_color_override("font_color")
		
	if is_alive:
		_refresh_intent_ui()

func death() -> void:
	is_alive = false
	if idle_tween and idle_tween.is_running():
		idle_tween.kill()
	if turn_data:
		turn_data.visible = false
	if next_turn_data:
		next_turn_data.visible = false
	hide_element_hint()

	var death_tween = create_tween().set_parallel(true)
	death_tween.tween_property(enemy_rect, "scale", Vector2(1.2, 0.1), 0.4).set_trans(Tween.TRANS_QUAD)
	death_tween.tween_property(self, "modulate:a", 0.35, 0.4)

	CardGlobalTools.enemy_died.emit(experience)
	if sfx_player:
		sfx_player.stop()


func update_level() -> void:
	if not is_inside_tree(): return
	if not enemy_level: enemy_level = $EnemyRect/LevelBackground/Level
	enemy_level.text = str(level)

# 1. АНИМИРОВАННАЯ ПОЛОСКА ЗДОРОВЬЯ (УРОН И ХИЛ В СТИЛЕ DARK SOULS)
func update_enemy_health(instant: bool = false) -> void:
	if not is_inside_tree() or not HP:
		return
		
	HP.text = ("%.0f" % health) + "/" + ("%.0f" % max_health)
	if not HP_bar or max_health <= 0:
		return
		
	var target_width: float = default_HP_bar_size_x * (health / max_health)
	
	# Мгновенное обновление при спавне врага
	if instant:
		HP_bar.size.x = target_width
		if damage_bar:
			damage_bar.size.x = target_width
		return
		
	if health_tween and health_tween.is_running():
		health_tween.kill()
	if damage_bar_tween and damage_bar_tween.is_running():
		damage_bar_tween.kill()
		
	# СЦЕНАРИЙ А: ВРАГ ПОЛУЧИЛ УРОН
	if target_width < HP_bar.size.x:
		# Основная полоска падает резко
		health_tween = create_tween()
		health_tween.tween_property(HP_bar, "size:x", target_width, 0.15)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			
		# Желтая полоска ждет 0.35 сек и плавно доезжает вниз
		if damage_bar:
			damage_bar_tween = create_tween()
			damage_bar_tween.tween_interval(0.35)
			damage_bar_tween.tween_property(damage_bar, "size:x", target_width, 0.45)\
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				
	# СЦЕНАРИЙ Б: ВРАГ ВЫЛЕЧИЛСЯ (strict > чтобы не срабатывало при равной ширине!)
	elif target_width > HP_bar.size.x:
		if damage_bar:
			damage_bar.size.x = target_width
			
		health_tween = create_tween().set_parallel(true)
		health_tween.tween_property(HP_bar, "size:x", target_width, 0.35)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		
		HP_bar.modulate = Color(0.4, 2.0, 0.6) # Зеленое свечение при лечении
		health_tween.tween_property(HP_bar, "modulate", Color.WHITE, 0.35)


# 2. ЗАДЕЛ ПОД ЛЕЧЕНИЕ ВРАГА (для будущих способностей/паттернов)
func heal(amount: float) -> void:
	if not is_alive:
		return
	var old_hp = health
	health = min(max_health, health + amount)
	var actual_heal = roundi(health - old_hp)
	
	if actual_heal > 0:
		_spawn_popup_number(actual_heal, Color(0.3, 1.0, 0.4), false)


func update_turn_data(enemy_attack: Attack, turn: int) -> void:
	if not is_inside_tree(): return
	update_Act_Rect(turn)
	update_element_Rect(enemy_attack.element)
	update_act_power(enemy_attack.damage)

func update_Act_Rect(turn: int) -> void:
	if not act_rect: return
	var path: String = FilePath.ICON_SWORD if turn % 2 == 1 else FilePath.ICON_SHIELD
	if ResourceLoader.exists(path):
		act_rect.texture = load(path)

func update_element_Rect(_element: GlobalTools.ElementType) -> void:
	if not element_rect: return 
	var element_name: String = GlobalTools.ElementType.keys()[_element]
	var path: String = FilePath.DIR_ELEMENT + element_name + ".png"
	if ResourceLoader.exists(path):
		element_rect.texture = load(path)

func update_act_power(damage: float) -> void:
	if not power_rect: return
	power_rect.text = "%.0f" % damage

func zoom_in() -> void:
	if scale_tween and scale_tween.is_running():
		scale_tween.kill()
	scale_tween = create_tween()
	scale_tween.tween_property(self, "scale", Vector2(1.2, 1.2), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func zoom_out() -> void:
	if scale_tween and scale_tween.is_running():
		scale_tween.kill()
	scale_tween = create_tween()
	scale_tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func play_damage_flash(is_crit: bool = false) -> void:
	if damage_tween and damage_tween.is_running():
		damage_tween.kill()
	damage_tween = create_tween()
	
	# Вспышка спрайта (при крите чуть ярче)
	enemy_rect.modulate = Color(2.5, 0.25, 0.25, 1.0) if is_crit else Color(2.0, 0.4, 0.4, 1.0)
	damage_tween.tween_property(enemy_rect, "modulate", Color.WHITE, 0.22)
	
	# Резкая встряска полоски здоровья и спрайта
	if hp_background:
		if hp_shake_tween and hp_shake_tween.is_running():
			hp_shake_tween.kill()
		hp_shake_tween = create_tween()
		var power = 6.0 if is_crit else 3.0
		hp_shake_tween.tween_property(hp_background, "position", default_hp_bg_pos + Vector2(-power, -1), 0.04)
		hp_shake_tween.tween_property(hp_background, "position", default_hp_bg_pos + Vector2(power, 1), 0.04)
		hp_shake_tween.tween_property(hp_background, "position", default_hp_bg_pos, 0.04)
	
	if damage_player:
		damage_player.play()

func _spawn_popup_number(amount: int, custom_color: Color = Color.WHITE, is_crit: bool = false) -> void:
	if not DAMAGE_NUMBER_SCENE:
		return
	var num = DAMAGE_NUMBER_SCENE.instantiate()
	get_tree().current_scene.add_child(num)
	
	# Позиция появления — примерно по центру спрайта врага
	var spawn_pos = global_position + (size / 2.0)
	num.show_damage(amount, spawn_pos, is_crit)
	
	# Меняем цвет только для не-критов (например, зеленый для лечения), 
	# чтобы не перебить ярко-красный цвет крита внутри show_damage()
	if not is_crit and custom_color != Color.WHITE:
		num.modulate = custom_color

	
# 1. IDLE-АНИМАЦИЯ В СТИЛЕ BLACK SOULS (живое "дыхание" и легкий сдвиг)
func start_idle_animation() -> void:
	if not enemy_rect:
		return
	if idle_tween and idle_tween.is_running():
		idle_tween.kill()
		
	# Небольшой случайный сдвиг старта, чтобы 3 врага в комнате не дышали синхронно как роботы
	await get_tree().create_timer(randf_range(0.0, 0.6)).timeout
	if not is_alive:
		return
		
	idle_tween = create_tween().set_loops()
	
	# Вдох: слегка вытягивается вверх и сужается по бокам + микро-наклон
	idle_tween.tween_property(enemy_rect, "scale", Vector2(0.95, 1.06), 0.9)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	idle_tween.parallel().tween_property(enemy_rect, "rotation_degrees", 1.5, 0.9)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		
	# Выдох: слегка приседает и расширяется + наклон в другую сторону
	idle_tween.tween_property(enemy_rect, "scale", Vector2(1.05, 0.94), 0.9)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	idle_tween.parallel().tween_property(enemy_rect, "rotation_degrees", -1.5, 0.9)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# 2. АНИМАЦИЯ АТАКИ ВРАГА (Резкий выпад вниз на игрока)
func play_attack_animation() -> void:
	if not enemy_rect:
		return
	if action_tween and action_tween.is_running():
		action_tween.kill()
		
	var orig_pos = enemy_rect.position
	action_tween = create_tween()
	
	# Замах вверх
	action_tween.tween_property(enemy_rect, "position:y", orig_pos.y - 18.0, 0.15)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# Резкий удар вниз
	action_tween.tween_property(enemy_rect, "position:y", orig_pos.y + 35.0, 0.1)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	# Возврат на место
	action_tween.tween_property(enemy_rect, "position:y", orig_pos.y, 0.25)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# 3. АНИМАЦИЯ БЛОКА (Когда игрок не пробил защиту врага: damage == 0)
func play_block_animation() -> void:
	if not enemy_rect:
		return
	if action_tween and action_tween.is_running():
		action_tween.kill()
		
	action_tween = create_tween()
	# Холодный металлический отблеск и уплотнение
	enemy_rect.modulate = Color(0.7, 1.3, 2.0)
	action_tween.tween_property(enemy_rect, "scale", Vector2(1.15, 0.85), 0.1)
	action_tween.tween_property(enemy_rect, "scale", Vector2(1.0, 1.0), 0.2)
	action_tween.parallel().tween_property(enemy_rect, "modulate", Color.WHITE, 0.25)

func set_exhausted_status(exhausted: bool) -> void:
	if damage_tween and damage_tween.is_running():
		await damage_tween.finished
	if exhausted_tween and exhausted_tween.is_running():
		await exhausted_tween.finished
	exhausted_tween = create_tween()
	
	if exhausted:
		var target_color = Color(0.4, 0.4, 0.4, 1.0) 
		exhausted_tween.tween_property(enemy_rect, "modulate", target_color, 0.3)
		hide_element_hint()
	else:
		exhausted_tween.tween_property(enemy_rect, "modulate", Color.WHITE, 0.3)



func _init_move_set() -> void:
	pass

## Инициализирует случайное стартовое намерение врага в начале боя,
## но гарантирует строгое чередование (Атака <-> Защита) в дальнейшем.
func init_random_intents() -> void:
	if move_set.is_empty():
		return
	current_step_index = randi() % move_set.size()
	current_is_attacking = (randf() < 0.5) # 50% шанс начать с атаки, 50% — с защиты
	next_is_attacking = not current_is_attacking # Следующий ход строго противоположный!
	_refresh_intent_ui()

## Сдвигает намерения врага на следующий ход со строгим чередованием стойки.
func advance_intent() -> void:
	if move_set.is_empty():
		return
	current_step_index = (current_step_index + 1) % move_set.size()
	current_is_attacking = next_is_attacking
	next_is_attacking = not current_is_attacking # Никаких повторов стойки подряд!
	_refresh_intent_ui()

## Обновляет отображение ТЕКУЩЕГО (TurnData) и СЛЕДУЮЩЕГО (NextTurnData) намерения врага.
func _refresh_intent_ui() -> void:
	if not is_alive or move_set.is_empty():
		return
		
	var cur_step: Attack = move_set[current_step_index]
	var next_idx: int = (current_step_index + 1) % move_set.size()
	var next_step: Attack = move_set[next_idx]
	
	# 1. Обновляем ТЕКУЩЕЕ намерение (1 = меч, 0 = щит)
	update_turn_data(cur_step, 1 if current_is_attacking else 0)
	
	# 2. Обновляем предпросмотр СЛЕДУЮЩЕГО намерения в NextTurnData
	if next_act_rect:
		var act_path: String = FilePath.ICON_SWORD if next_is_attacking else FilePath.ICON_SHIELD
		if ResourceLoader.exists(act_path):
			next_act_rect.texture = load(act_path)
			
	if next_element_rect:
		var el_name: String = GlobalTools.ElementType.keys()[next_step.element]
		var el_path: String = FilePath.DIR_ELEMENT + el_name + ".png"
		if ResourceLoader.exists(el_path):
			next_element_rect.texture = load(el_path)
			
	if next_power_rect:
		next_power_rect.text = "%.0f" % next_step.damage

## Показывает или скрывает подсказку множителя стихии относительно выбранной игроком карты.
func show_element_hint(card: Card) -> void:
	if not is_alive or is_turn_taken or move_set.is_empty():
		hide_element_hint()
		return
		
	# Если карта не выбрана или это карта Лечения/Проклятия — прячем подсказку
	if not card or card.element == GlobalTools.ElementType.Life or card.element == GlobalTools.ElementType.Curse:
		hide_element_hint()
		return
		
	# Создаем метку программно при первом вызове
	if not effectiveness_label:
		effectiveness_label = Label.new()
		effectiveness_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		effectiveness_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		effectiveness_label.add_theme_color_override("font_outline_color", Color.BLACK)
		effectiveness_label.add_theme_constant_override("outline_size", 4)
		effectiveness_label.add_theme_font_size_override("font_size", 20)
		add_child(effectiveness_label)
		# Размещаем над иконками намерения (подправьте смещение при необходимости)
		effectiveness_label.position = turn_data.position + Vector2(40, 40)
		effectiveness_label.size = Vector2(turn_data.size.x, 20)
		
	var cur_step: Attack = move_set[current_step_index]
	var mult: float = 1.0
	
	# Считаем множитель в зависимости от того, кто атакует в этот ход
	if current_is_attacking:
		# Враг атакует -> игрок защищается (стихия врага против стихии карты)
		mult = GlobalTools.check_element_multiplier(cur_step.element, card.element)
		# Для защиты игрока выгодно, когда множитель атаки врага МАЛЕНЬКИЙ (0.7x)
		if mult < 1.0:
			effectiveness_label.text = "▲ БЛОК"
			effectiveness_label.add_theme_color_override("font_color", Color("#39ff5a"))
		elif mult > 1.0:
			effectiveness_label.text = "▼ ПРОБИТИЕ"
			effectiveness_label.add_theme_color_override("font_color", Color("#ff4747"))
		else:
			effectiveness_label.text = "• 80%"
			effectiveness_label.add_theme_color_override("font_color", Color("#cccccc"))
	else:
		# Враг защищается -> игрок атакует (стихия карты против стихии врага)
		mult = GlobalTools.check_element_multiplier(card.element, cur_step.element)
		if mult > 1.0:
			effectiveness_label.text = "▲ 1.5x"
			effectiveness_label.add_theme_color_override("font_color", Color("#39ff5a"))
		elif mult < 1.0:
			effectiveness_label.text = "▼ 0.7x"
			effectiveness_label.add_theme_color_override("font_color", Color("#ff4747"))
		else:
			effectiveness_label.text = "• 1.0x"
			effectiveness_label.add_theme_color_override("font_color", Color("#cccccc"))
			
	effectiveness_label.visible = true

func hide_element_hint() -> void:
	if effectiveness_label:
		effectiveness_label.visible = false
