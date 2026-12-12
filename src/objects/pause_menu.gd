## Глобальное мини-меню паузы. Открывается поверх любой сцены через DataManager.toggle_pause_menu().
class_name PauseMenu
extends CanvasLayer

@onready var root_ctrl: Control = $RootControl
@onready var panel: PanelContainer = $RootControl/CenterContainer/PanelContainer

@onready var resume_btn: Button = $RootControl/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ResumeButton
@onready var inventory_btn: Button = $RootControl/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/InventoryButton
@onready var map_btn: Button = $RootControl/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/MapButton
@onready var options_btn: Button = $RootControl/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/OptionsButton
@onready var main_menu_btn: Button = $RootControl/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/MainMenuButton
@onready var quit_btn: Button = $RootControl/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/QuitButton


func _ready() -> void:
	get_tree().paused = true
	
	resume_btn.pressed.connect(_on_resume_pressed)
	inventory_btn.pressed.connect(_on_inventory_pressed)
	map_btn.pressed.connect(_on_map_pressed)
	options_btn.pressed.connect(_on_options_pressed)
	main_menu_btn.pressed.connect(_on_main_menu_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	
	_adapt_buttons_to_current_scene()
	_play_appear_animation()


## Прячет лишние кнопки в зависимости от того, где сейчас находится игрок.
func _adapt_buttons_to_current_scene() -> void:
	var current_scene = get_tree().current_scene
	if not current_scene:
		return
		
	var scene_path: String = current_scene.scene_file_path
	# Если игрок уже на карте — кнопка "На карту" не нужна
	if scene_path == FilePath.GAME_MAP:
		map_btn.visible = false
	# Если игрок в главном меню — скрываем "На карту", "Инвентарь" и "В главное меню"
	elif scene_path == FilePath.MAIN_MENU:
		map_btn.visible = false
		inventory_btn.visible = false
		main_menu_btn.visible = false


func _play_appear_animation() -> void:
	root_ctrl.modulate.a = 0.0
	await get_tree().process_frame
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.85, 0.85)
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(root_ctrl, "modulate:a", 1.0, 0.15)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.2)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _close_menu() -> void:
	get_tree().paused = false
	DataManager.close_pause_menu()


func _on_resume_pressed() -> void:
	_close_menu()


func _on_inventory_pressed() -> void:
	DataManager.toggle_inventory()


func _on_map_pressed() -> void:
	_close_menu()
	MusicManager.fade_out_and_stop(0.4)
	SceneTransition.change_scene(FilePath.GAME_MAP)


func _on_options_pressed() -> void:
	DataManager.open_settings()


func _on_main_menu_pressed() -> void:
	_close_menu()
	MusicManager.fade_out_and_stop(0.4)
	SceneTransition.change_scene(FilePath.MAIN_MENU)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_help_button_pressed() -> void:
	DataManager.toggle_rules()
