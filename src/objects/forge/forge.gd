extends Control

@export var forge_music: AudioStream

func _ready():
	MusicManager.play_music(forge_music, 1.0)
	$AnvilButton.disabled = DataManager.total_upgrade_charges <= 0
	$ChargesLabel.text = "x%d" % DataManager.total_upgrade_charges
	$AnvilButton.pressed.connect(_on_anvil_pressed)
	$DeleteButton.pressed.connect(_on_delete_pressed)
	$InvButton.pressed.connect(_on_inv_pressed)
	$ExitButton.pressed.connect(_on_exit_pressed)

func _on_anvil_pressed():
	if DataManager.total_upgrade_charges > 0:
		get_tree().change_scene_to_file(FilePath.FORGE_UPGRADE)
	else:
		print("Нет прокачек!")
		
func _on_delete_pressed():
	print("Переход в удаление")
	get_tree().change_scene_to_file(FilePath.FORGE_DELETE)

func _on_inv_pressed():
	print("Переход в колоду")
	DataManager.toggle_inventory()

func _on_exit_pressed() -> void:
	if DataManager.total_upgrade_charges <= 0:
		var room_num: int = DataManager.battle_room_number
		if room_num >= DataManager.unlocked_level:
			DataManager.unlocked_level = room_num + 1
			
	MusicManager.fade_out_and_stop(0.5)
	SceneTransition.change_scene(FilePath.GAME_MAP)
