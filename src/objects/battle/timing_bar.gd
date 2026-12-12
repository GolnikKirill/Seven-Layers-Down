class_name TimingBar
extends Control

signal timing_finished(multiplier: float)

# Сюда в инспекторе перетащите ваши аудиофайлы!
@export var hit_sound: AudioStream
@export var miss_sound: AudioStream

@onready var target_zone: ColorRect = $TargetZone
@onready var sweet_glow: ColorRect = get_node_or_null("SweetSpotGlow")
@onready var center_tick: ColorRect = get_node_or_null("CenterTick")
@onready var cursor: ColorRect = $Cursor
@onready var cursor_trail: ColorRect = get_node_or_null("CursorTrail")
@onready var hint_label: Label = $HintLabel

var _sfx_player: AudioStreamPlayer
var speed: float = 340.0
var is_running: bool = false
var is_resolved: bool = false

func _ready() -> void:
	# Создаем встроенный плеер на шине SFX (чтобы работала регулировка громкости из настроек)
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = "SFX"
	add_child(_sfx_player)
	
	# Случайная позиция зелёной зоны
	var min_x: float = size.x * 0.45
	var max_x: float = size.x * 0.82 - target_zone.size.x
	target_zone.position.x = randf_range(min_x, max_x)
	
	if sweet_glow:
		sweet_glow.size.x = target_zone.size.x + 12.0
		sweet_glow.position.x = target_zone.position.x - 6.0
	if center_tick:
		center_tick.position.x = target_zone.position.x + (target_zone.size.x / 2.0) - 1.0
		
	cursor.position.x = 4.0
	if cursor_trail:
		cursor_trail.position.x = 4.0
		
	pivot_offset = size / 2.0
	scale = Vector2(0.85, 0.85)
	modulate.a = 0.0
	var appear = create_tween().set_parallel(true)
	appear.tween_property(self, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	appear.tween_property(self, "modulate:a", 1.0, 0.12)
	
	is_running = true

func _process(delta: float) -> void:
	if not is_running or is_resolved:
		return
		
	cursor.position.x += speed * delta
	
	if cursor_trail:
		cursor_trail.size.x = clamp(cursor.position.x - 4.0, 0.0, 26.0)
		cursor_trail.position.x = cursor.position.x - cursor_trail.size.x
		
	if cursor.position.x >= size.x - cursor.size.x - 4.0:
		cursor.position.x = size.x - cursor.size.x - 4.0
		_resolve_hit(false)

func _input(event: InputEvent) -> void:
	if not is_running or is_resolved:
		return
		
	var is_tap: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed())
	var is_key: bool = (event is InputEventKey and event.keycode == KEY_SPACE and event.is_pressed())
	
	if is_tap or is_key:
		get_viewport().set_input_as_handled()
		var cursor_center: float = cursor.position.x + (cursor.size.x / 2.0)
		var hit: bool = (cursor_center >= target_zone.position.x and cursor_center <= target_zone.position.x + target_zone.size.x)
		_resolve_hit(hit)

func _resolve_hit(is_hit: bool) -> void:
	is_resolved = true
	is_running = false
	if cursor_trail:
		cursor_trail.visible = false
		
	# Проигрываем соответствующий звук
	if _sfx_player:
		_sfx_player.stream = hit_sound if is_hit else miss_sound
		if _sfx_player.stream:
			_sfx_player.play()
			
	var fx_tween = create_tween().set_parallel(true)
	
	if is_hit:
		hint_label.text = "ТОЧНО! (+20%)"
		hint_label.add_theme_color_override("font_color", Color("#39ff5a"))
		cursor.color = Color("#39ff5a")
		target_zone.color = Color.WHITE
		
		target_zone.pivot_offset = target_zone.size / 2.0
		fx_tween.tween_property(target_zone, "scale", Vector2(1.25, 1.4), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fx_tween.tween_property(target_zone, "color", Color("#39ff5a"), 0.2)
		fx_tween.tween_property(self, "scale", Vector2(1.06, 1.06), 0.12)
	else:
		hint_label.text = "МИМО! (-20%)"
		hint_label.add_theme_color_override("font_color", Color("#ff4747"))
		cursor.color = Color("#ff4747")
		target_zone.color = Color(0.35, 0.25, 0.35, 0.8)
		
		var orig_x = position.x
		var shake = create_tween()
		shake.tween_property(self, "position:x", orig_x - 6.0, 0.04)
		shake.tween_property(self, "position:x", orig_x + 6.0, 0.04)
		shake.tween_property(self, "position:x", orig_x, 0.04)
		
	await get_tree().create_timer(0.32).timeout
	
	var fade = create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.12)
	await fade.finished
	
	timing_finished.emit(1.20 if is_hit else 0.80)
	queue_free()

## Задает текст подсказки над шкалой (например, "АТАКУЙ!" или "ПАРИРУЙ!").
func set_prompt(text: String) -> void:
	if hint_label:
		hint_label.text = text
