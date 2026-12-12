extends Control

@onready var cage: Sprite2D = $CageMainMenu
@onready var dust_particles: CPUParticles2D = $AbyssDust
@onready var descent_sound: AudioStreamPlayer = $CageGettingDownSound
@onready var breaking_sound: AudioStreamPlayer = $CageBreaking
@onready var wind_sound: AudioStreamPlayer = $Wind

@onready var buttons_container: Control = $CenterContainer
@onready var start_button: Button = $CenterContainer/VBoxContainer/StartButton
@onready var options_button: Button = $CenterContainer/VBoxContainer/OptionsButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton

@export var menu_music: AudioStream

var sway_tween: Tween
var is_starting: bool = false

func _ready() -> void:
	MusicManager.play_music(menu_music, 1.5)
	
	# Запускаем фоновые звуки спуска и ветра
	if descent_sound and not descent_sound.playing:
		descent_sound.play()
	if wind_sound and not wind_sound.playing:
		wind_sound.play()
		
	if DataManager:
		DataManager.init_starting_cards()
		
	_setup_buttons()
	_start_abyss_descent()

func _setup_buttons() -> void:
	start_button.pressed.connect(_on_start_pressed)
	options_button.pressed.connect(_on_options_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	
	var buttons: Array[Button] = [start_button, options_button, quit_button]
	for i in range(buttons.size()):
		var btn = buttons[i]
		if not btn:
			continue
		btn.modulate.a = 0.0
		var t = create_tween()
		t.tween_interval(0.15 + i * 0.1)
		t.tween_property(btn, "modulate:a", 1.0, 0.3)

## Плавное маятниковое покачивание клетки во время спуска в бездну
func _start_abyss_descent() -> void:
	if not cage:
		return
	cage.rotation_degrees = -1.8
	
	sway_tween = create_tween().set_loops()
	sway_tween.tween_property(cage, "rotation_degrees", 1.8, 2.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sway_tween.tween_property(cage, "rotation_degrees", -1.8, 2.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Обрыв троса и стремительное падение клетки при нажатии "Играть"
func _on_start_pressed() -> void:
	if is_starting:
		return
	is_starting = true
	
	MusicManager.fade_out_and_stop(1.0)
	
	# 1. Останавливаем скрип троса и включаем звук обрыва
	if descent_sound:
		descent_sound.stop()
	if breaking_sound:
		breaking_sound.play()
		
	# 2. Ветер усиливается при свободном падении, а затем затухает перед сменой сцены
	if wind_sound:
		var wind_tween = create_tween()
		wind_tween.tween_property(wind_sound, "pitch_scale", 1.35, 0.45)
		wind_tween.tween_property(wind_sound, "volume_db", -40.0, 0.5)
		
	if sway_tween and sway_tween.is_running():
		sway_tween.kill()
		
	var ui_tween = create_tween()
	ui_tween.tween_property(buttons_container, "modulate:a", 0.0, 0.2)
	
	if dust_particles:
		dust_particles.speed_scale = 3.2
		
	if cage:
		var fall_tween = create_tween()
		# Микро-рывок вверх от обрыва троса
		fall_tween.tween_property(cage, "position:y", cage.position.y - 12.0, 0.08)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		
		# Падение вниз с ускорением и креном
		fall_tween.chain().set_parallel(true)
		fall_tween.tween_property(cage, "position:y", get_viewport_rect().size.y + 450.0, 0.75)\
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		fall_tween.tween_property(cage, "rotation_degrees", cage.rotation_degrees + 14.0, 0.75)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			
		await get_tree().create_timer(0.45).timeout
		
	await SceneTransition.change_scene(FilePath.GAME_MAP)

func _on_options_pressed() -> void:
	if is_starting: return
	DataManager.open_settings()

func _on_quit_pressed() -> void:
	if is_starting: return
	is_starting = true
	if descent_sound:
		descent_sound.stop()
	if wind_sound:
		wind_sound.stop()
	MusicManager.fade_out_and_stop(1.0)
	await SceneTransition.quit_game()
	get_tree().quit()


func _on_help_button_pressed() -> void:
	DataManager.toggle_rules()
