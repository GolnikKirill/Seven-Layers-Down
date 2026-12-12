extends Control

const CARD_SCENE = preload(FilePath.CARD_SCENE)

var selected_index: int = -1
var selected_visual_card: Control = null
var mouse_start_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	$BackButton.pressed.connect(_on_back_pressed)
	$VBoxContainer/UpgradeButton.pressed.connect(_on_upgrade_pressed)
	$VBoxContainer/UpgradeButton.visible = false
	
	load_all_cards()

func load_all_cards() -> void:
	for child in $VBoxContainer/ScrollContainer/CardGrid.get_children():
		child.queue_free()
		
	# Загружаем карты ТОЛЬКО из активной колоды
	for i in range(DataManager.active_deck_data.size()):
		var vis: Card = CARD_SCENE.instantiate()
		vis.set_meta("is_preview_only", true)
		vis.element = DataManager.active_deck_data[i]["element"]
		vis.power = DataManager.active_deck_data[i]["power"]
		$VBoxContainer/ScrollContainer/CardGrid.add_child(vis)
		vis.show()
		vis.gui_input.connect(_on_card_clicked.bind(i, vis))

func update_ui() -> void:
	if selected_index == -1:
		$VBoxContainer/UpgradeButton.visible = false
		return
		
	$VBoxContainer/UpgradeButton.visible = true
	$VBoxContainer/UpgradeButton.disabled = DataManager.total_upgrade_charges <= 0
	$VBoxContainer/UpgradeButton.text = "УЛУЧШИТЬ (%d ост.)" % DataManager.total_upgrade_charges

func _on_card_clicked(event: InputEvent, index: int, visual_node: Control) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			mouse_start_pos = event.position
		else:
			if mouse_start_pos.distance_to(event.position) < 10:
				if is_instance_valid(selected_visual_card):
					selected_visual_card.modulate = Color.WHITE
					
				selected_index = index
				selected_visual_card = visual_node
				selected_visual_card.modulate = Color(1.25, 1.25, 0.85, 1.0)
				update_ui()

func _on_upgrade_pressed() -> void:
	if selected_index == -1 or DataManager.total_upgrade_charges <= 0:
		return
		
	var card_data: Dictionary = DataManager.active_deck_data[selected_index]
	var el: int = card_data["element"]
	
	# Сбалансированный прирост в зависимости от типа карты (из BalanceConfig)
	if el == GlobalTools.ElementType.Life or el == GlobalTools.ElementType.Curse:
		card_data["power"] += BalanceConfig.FORGE_UTILITY_UPGRADE_BONUS # например, +2
	else:
		card_data["power"] += BalanceConfig.FORGE_COMBAT_UPGRADE_BONUS  # например, +5
		
	DataManager.total_upgrade_charges -= 1
	
	selected_index = -1
	selected_visual_card = null
	load_all_cards()
	update_ui()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(FilePath.FORGE)
