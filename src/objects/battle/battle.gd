extends Control

class_name Battle

@onready var camera:Camera2D=$Camera2D
@onready var popup_layer = $PopupLayer
@onready var menu_button:Button=$MenuButton
@onready var discard:Discard=$Discard

@onready var player: Player=$Player
var pending_curse_debuff: float = 0.0 # Накопится сейчас, сработает в следующем раунде
var active_curse_debuff: float = 0.0  # Действует на игрока в текущем раунде

var turn: int = 0
var active_card: Card = null
var active_enemy: Enemy = null
var enemies: Array[Enemy] = []
var living_enemies: int = 0
var is_acting: bool = false
var boss_archetype: int = 0

@export var combat_music: AudioStream


func _ready() -> void:
	#menu_button.pressed.connect(DataManager.toggle_pause_menu)
	DataManager.current_room_number = DataManager.battle_room_number

	player.experience=DataManager.current_player_experience
	CardGlobalTools.card_picked.connect(_on_card_picked)
	EnemyGlobalTools.enemy_picked.connect(_on_enemy_picked)
	GlobalTools.discard_is_picked.connect(_on_discard_picked)
	
	var tier = 1
	var min_l = 1
	var max_l = 2
	var min_c = 1
	var max_c = 1
	
	if DataManager:
		tier = DataManager.battle_tier
		min_l = DataManager.battle_min_lvl
		max_l = DataManager.battle_max_lvl
		min_c = DataManager.battle_min_enemies
		max_c = DataManager.battle_max_enemies
		
	create_enemies(tier, min_l, max_l, min_c, max_c)
	
	MusicManager.play_music(combat_music, 1.5)
	
func _update_enemy_element_hints() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			if active_card:
				enemy.show_element_hint(active_card)
			else:
				enemy.hide_element_hint()

func set_active_card(new_card: Card) -> void:
	# Если нажали на ту же карту — опускаем её
	if active_card == new_card:
		active_card.is_picked_up = false
		active_card.move_card_down()
		active_card = null
		_update_enemy_element_hints()
		return
	
	# Опускаем предыдущую
	if active_card:
		active_card.is_picked_up = false 
		active_card.move_card_down()
		_update_enemy_element_hints()
	
	active_card = new_card
	
	if active_card:
		active_card.is_picked_up = true
		active_card.move_card_up()
		_update_enemy_element_hints()
		
	# --- ЛЕЧЕНИЕ (Карта Жизни) ---
	if active_card.card_attack and active_card.card_attack.is_heal:
		_reset_enemy_selection()
		_reset_discard_selection()
		is_acting = true
		await get_tree().create_timer(0.3).timeout
		
		if player:
			var heal_amount: float = active_card.card_attack.damage
			var overheal: float = max(0.0, (player.health + heal_amount) - player.max_health)
			player.heal(heal_amount)
			
			# Если есть «Чаша Переполнения» и был избыточный отхил — заряжаем следующую атаку!
			if overheal > 0.0:
				for art in DataManager.player_artifacts:
					if art is ArtifactOverflowChalice:
						art.stored_overheal_bonus += overheal
						_show_curse_warning("ЧАША ЗАРЯЖЕНА (+%d К АТАКЕ)" % roundi(art.stored_overheal_bonus))
						var card_manager = player.get_node_or_null("CardManager")
						if card_manager:
							var is_atk: bool = not active_enemy.current_is_attacking if active_enemy else true
							card_manager.refresh_hand_cards(is_atk, active_curse_debuff)
		else:
			push_error("ОШИБКА: player == null в Battle.gd!")
			
		var _used_card_heal: Card = active_card
		_after_card_is_used()
		CardGlobalTools.card_is_used.emit(_used_card_heal)
		is_acting = false
		return


	
	_check_combat_trigger()
	_check_discard_picked()

		
func set_active_enemy(new_enemy: Enemy) -> void:
	if !new_enemy.is_alive or is_acting or new_enemy.is_turn_taken: return
	
	if active_enemy == new_enemy:
		active_enemy.is_picked_up = false
		active_enemy.zoom_out()
		active_enemy = null
		return
	
	if active_enemy:
		active_enemy.is_picked_up = false 
		active_enemy.zoom_out()
	
	active_enemy = new_enemy
	if active_enemy:
		active_enemy.is_picked_up = true
		active_enemy.zoom_in()
		
		# Обновляем цифры карт в руке под стойку выбранного врага
		var card_manager = player.get_node_or_null("CardManager")
		if card_manager:
			card_manager.refresh_hand_cards(not active_enemy.current_is_attacking, active_curse_debuff)

	
	_check_combat_trigger()

func _check_combat_trigger() -> void:
	if not active_card or not active_enemy:
		return
		
	is_acting = true
	await _wait_for_animations()
	
	# --- НОВОЕ: КАРТА ПРОКЛЯТИЯ (Тактический дебафф без траты хода) ---
	if active_card.card_attack and active_card.card_attack.is_debuff:
		var curse_power: float = active_card.card_attack.damage
		active_enemy.apply_curse(curse_power, turn)
		
		# Базовый расчет отката (50% - 100%)
		var backlash: float = curse_power * randf_range(
			BalanceConfig.CURSE_BACKLASH_MIN,
			BalanceConfig.CURSE_BACKLASH_MAX
		)
		
		# Пропускаем откат через все активные артефакты
		for art in DataManager.player_artifacts:
			if art is ArtifactChaosPendulum:
				art.base_curse_power = curse_power
			backlash = art.on_curse_used(player, backlash)
			
		pending_curse_debuff += roundf(backlash)
		_show_curse_warning("У этого будут последствия...")
		for art in DataManager.player_artifacts:
			if art is ArtifactVoidShard and player:
				player.heal(art.HEAL_ON_VOID_PLAY)

		
		var used_curse_card: Card = active_card
		_after_card_is_used()
		CardGlobalTools.card_is_used.emit(used_curse_card)
		
		await get_tree().create_timer(0.35).timeout
		_reset_enemy_selection()
		is_acting = false
		return
	# ------------------------------------------------------------------
	
		# 1. ЕДИНЫЙ РАСЧЕТ БОЯ ЧЕРЕЗ КАЛЬКУЛЯТОР И АРТЕФАКТЫ
	var enemy_step = active_enemy.move_set[active_enemy.current_step_index]
	var is_player_attacking: bool = not active_enemy.current_is_attacking
	var artifacts = DataManager.player_artifacts
	
	var has_metronome: bool = artifacts.any(func(a): return a is ArtifactMetronome)
	var boss_requires_timing: bool = active_enemy.get("requires_timing_minigame") == true
	
	var ctx: DamageContext
	
	# СЦЕНАРИЙ А: ИГРОК АТАКУЕТ (Тайминг срабатывает, если есть артефакт Метроном)
	if is_player_attacking:
		var atk_timing_mult: float = 1.0
		if has_metronome:
			atk_timing_mult = await _run_timing_minigame(340.0, "УСИЛЬ УДАР!")
			
		ctx = CombatCalculator.calculate(active_card.card_attack, enemy_step, true, artifacts, active_curse_debuff)
		ctx.attack_value *= atk_timing_mult
		ctx.final_damage = max(0, roundi(ctx.attack_value - ctx.defense_value))
		active_enemy.take_damage(ctx.final_damage, ctx.is_critical)
		
		# Разряжаем Перчатку Алхимика (и Чашу Переполнения) после удара
		for art in artifacts:
			if art is ArtifactAlchemistGlove:
				art.stored_bonus = 0.0
			elif art is ArtifactOverflowChalice:
				art.stored_overheal_bonus = 0.0


		
		# Если это Зеркальные Стражи — босс перенимает стихию удара игрока!
		if DataManager.current_room_number >= 11 and boss_archetype == 1 and active_enemy.is_alive:
			var cur_step = active_enemy.move_set[active_enemy.current_step_index]
			cur_step.element = active_card.card_attack.element
			active_enemy._refresh_intent_ui()

		
	# СЦЕНАРИЙ Б: ИГРОК ЗАЩИЩАЕТСЯ (Тайминг срабатывает, если это Босс с механикой парирования!)
	else:
		var def_timing_mult: float = 1.0
		if boss_requires_timing:
			def_timing_mult = await _run_timing_minigame(420.0, "ПАРИРУЙ!")

			
		ctx = CombatCalculator.calculate(enemy_step, active_card.card_attack, false, artifacts, active_curse_debuff)
		# Применяем множитель парирования (1.2x при попадании или 0.8x при промахе) к защите игрока!
		ctx.defense_value *= def_timing_mult
		ctx.final_damage = max(0, roundi(ctx.attack_value - ctx.defense_value))
		
		active_enemy.play_attack_animation()
		player.take_damage(ctx.final_damage, ctx.is_critical)
		
		for art in artifacts:
			art.on_player_defended(player, active_enemy, ctx.final_damage)

	if active_card.is_temporary:
		for art in DataManager.player_artifacts:
			if art is ArtifactVoidShard and player:
				player.heal(art.HEAL_ON_VOID_PLAY)

	
	# 2. ПРОВЕРКА ПОБЕДЫ ИЛИ ПОРАЖЕНИЯ
	if await _check_battle_end():
		return
		
	# 3. ЗАВЕРШЕНИЕ ХОДА ЦЕЛИ И ПЕРЕХОД НА СЛЕДУЮЩИЙ РАУНД
	active_enemy.is_turn_taken = true
	_advance_turn_if_all_acted()
	
	# 4. ОЧИСТКА КАРТЫ И СБРОС ВЫДЕЛЕНИЯ
	var used_card = active_card
	_after_card_is_used()
	CardGlobalTools.card_is_used.emit(used_card)
	
	await get_tree().create_timer(0.5).timeout
	_reset_enemy_selection()
	is_acting = false

## Запускает мини-игру тайминга в свободном коридоре по центру экрана и возвращает множитель (1.2 или 0.8).
func _run_timing_minigame(cursor_speed: float, prompt_text: String = "ЖМИ В ЗОНУ!") -> float:
	var bar: TimingBar = load(FilePath.TIMING_BAR_SCENE).instantiate()
	popup_layer.add_child(bar)
	bar.speed = cursor_speed
	bar.set_prompt(prompt_text)
	bar.position = Vector2(
		(get_viewport_rect().size.x - bar.size.x) / 2.0,
		get_viewport_rect().size.y * 0.54
	)
	return await bar.timing_finished



func _check_discard_picked():
	if !active_card or discard.is_turn_taken:return 
	
	if active_card.card_tween and active_card.card_tween.is_running():
		await active_card.card_tween.finished
	if discard.scale_tween and discard.scale_tween.is_running():
		await discard.scale_tween.finished
	
	if active_card and discard.is_picked:
		is_acting = true
		discard.is_turn_taken = true
		discard.play_damage_flash()
		
		# Активируем Перчатку Алхимика при сбросе карты
		for art in DataManager.player_artifacts:
			if art is ArtifactAlchemistGlove:
				art.stored_bonus += art.BONUS_PER_DISCARD
				_show_curse_warning("АЛХИМИЯ: +%d К АТАКЕ" % roundi(art.stored_bonus))
				
		var _used_card: Card = active_card
		_reset_discard_selection()
		_after_card_is_used()
		CardGlobalTools.card_is_used.emit(_used_card)
		
		# Обновляем цифры карт в руке, чтобы показать накопленный бонус
		var card_manager = player.get_node_or_null("CardManager")
		if card_manager:
			var is_atk: bool = not active_enemy.current_is_attacking if active_enemy else true
			card_manager.refresh_hand_cards(is_atk, active_curse_debuff)
			
		await get_tree().create_timer(0.5).timeout
		is_acting = false


func _input(event: InputEvent) -> void:
	if is_acting: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		await get_tree().process_frame
		if is_acting: return
		
		var is_card_selected: bool = false
		if active_card and Rect2(Vector2.ZERO, active_card.size).has_point(active_card.get_local_mouse_position()):
			is_card_selected = true
		
		var is_enemy_selected: bool = false
		if active_enemy and Rect2(Vector2.ZERO, active_enemy.size).has_point(active_enemy.get_local_mouse_position()):
			is_enemy_selected = true
		
		var is_discard_selected:bool=false
		if discard and Rect2(Vector2.ZERO, discard.size).has_point(discard.get_local_mouse_position()):
			is_discard_selected = true
		
		if !is_card_selected and !is_enemy_selected and !is_discard_selected:
			_reset_selection()

func create_enemies(tier: int, min_level: int, max_level: int, min_enemy_amount: int, max_enemy_amount: int) -> void:
	var enemy_amount: int = randi_range(min_enemy_amount, max_enemy_amount)
	for i in range(enemy_amount):
		var new_enemy = EnemyGlobalTools.spawn_enemy_by_tier(tier)
		var random_level: int = randi_range(min_level, max_level)
		new_enemy.level = random_level
		add_child(new_enemy)
		enemies.append(new_enemy)
		# Если это финальная комната (11 этаж) — превращаем врагов в парных боссов!
		if DataManager.current_room_number >= 11:
			if i == 0:
				boss_archetype = randi_range(0, 2)
				var boss_names = ["БЛИЗНЕЦЫ КРОВИ", "ЗЕРКАЛЬНЫЕ СТРАЖИ", "СИНХРОННЫЙ МОНОЛИТ"]
				_show_curse_warning("БОСС: " + boss_names[boss_archetype])
				
			new_enemy.set("requires_timing_minigame", true)
			
			match boss_archetype:
				0: # Близнецы Крови: оба начинают с атаки
					new_enemy.current_is_attacking = true
					new_enemy.next_is_attacking = false
					if new_enemy.enemy_rect:
						new_enemy.enemy_rect.modulate = Color(1.25, 0.8, 0.8)
				1: # Зеркальные Стражи: перенимают стихию удара
					if new_enemy.enemy_rect:
						new_enemy.enemy_rect.modulate = Color(0.8, 0.95, 1.35)
				2: # Синхронный Монолит: первый атакует (+15%), второй защищает (+20% щит)
					new_enemy.current_is_attacking = (i == 0)
					new_enemy.next_is_attacking = not new_enemy.current_is_attacking
					for step in new_enemy.move_set:
						step.damage *= (1.15 if i == 0 else 1.20)
					if new_enemy.enemy_rect:
						new_enemy.enemy_rect.modulate = Color(1.3, 1.2, 0.8)
						
			new_enemy._refresh_intent_ui()
	living_enemies = enemies.size()
	_update_enemy_ui()
	
func _update_enemy_ui() -> void:
	var enemies_count = enemies.size()
	if enemies_count == 0: return
	
	var screen_width = get_viewport_rect().size.x
	var enemy_width: float = 128.0
	var total_enemies_width = enemies_count * enemy_width
	var remaining_space = screen_width - total_enemies_width
	var gap = remaining_space / (enemies_count + 1)
	
	for i in range(enemies_count):
		enemies[i].show()
		var enemy_x = gap + i * (enemy_width + gap)
		var enemy_y = get_viewport_rect().size.y / 2 - 200
		enemies[i].position = Vector2(enemy_x, enemy_y)

func _on_card_picked(new_card: Card):
	if is_acting: return
	set_active_card(new_card)
	
func _on_enemy_picked(new_enemy:Enemy):
	if is_acting: return
	if discard.is_picked:
		_reset_discard_selection()
	set_active_enemy(new_enemy)
	
func _on_discard_picked():
	if is_acting: return
	if discard.is_picked:
		discard.is_picked=false
		discard.zoom_out()
		return
	if active_enemy:
		_reset_enemy_selection()
	discard.zoom_in()	
	discard.is_picked=true
	_check_discard_picked()

func _reset_selection() -> void:
	_reset_card_selection()
	_reset_enemy_selection()
	_reset_discard_selection()

func _after_card_is_used() -> void:
	if active_card:
		active_card.is_picked_up = false
		active_card = null
		_update_enemy_element_hints()


func _reset_card_selection() -> void:
	if active_card:
		active_card.is_picked_up = false
		active_card.move_card_down()
		active_card = null
		_update_enemy_element_hints()

func _reset_enemy_selection() -> void:
	if active_enemy:
		active_enemy.is_picked_up = false
		active_enemy.zoom_out()
		active_enemy = null
		
func _reset_discard_selection():
	discard.is_picked=false
	discard.zoom_out()


func _on_victory() -> void:
	is_acting = true
	_reset_selection()
	
	DataManager.current_player_experience = player.experience
	DataManager.current_player_HP = player.health
	DataManager.current_player_level = player.level
	
	# Открываем следующую комнату на игровой карте (сундук, кузницу или бой)!
	DataManager.complete_battle(DataManager.current_room_number)
	
	# Если побежден финальный босс (11 комната) — открываем экран завершения забега с выбором Игры+
	var scene_path: String = FilePath.RUN_COMPLETE_SCENE if DataManager.current_room_number >= 11 else FilePath.VICTORY_SCENE
	var victory_screen = load(scene_path).instantiate()
	popup_layer.add_child(victory_screen)




func _on_defeat():
	is_acting = true
	_reset_selection()
	MusicManager.fade_out_and_stop(1.0)
	show_result_popup(FilePath.DEFEAT_SCENE)

func show_result_popup(scene_path: String):
	var popup = load(scene_path).instantiate()
	$PopupLayer.add_child(popup)
	# Никакой анимации здесь! Вся анимация в victory.gd

func _wait_for_animations() -> void:
	if active_card and active_card.card_tween and active_card.card_tween.is_running():
		await active_card.card_tween.finished
	if active_enemy and active_enemy.scale_tween and active_enemy.scale_tween.is_running():
		await active_enemy.scale_tween.finished

func _check_battle_end() -> bool:
	# 1. Сначала проверяем гибель игрока
	if player.health <= 0:
		_on_defeat()
		return true
		
	# 2. Считаем живых врагов по всему массиву и проверяем, не умер ли кто-то только что
	var alive_count: int = 0
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
			
		if enemy.is_alive and enemy.health >= 1:
			alive_count += 1
		else:
			# Если враг мертв, но мы еще не начислили за него награды от артефактов
			if not enemy.has_meta("death_processed"):
				enemy.set_meta("death_processed", true)
				for art in DataManager.player_artifacts:
					art.on_enemy_killed(player, enemy)
					
				# Механика парного босса: выживший напарник впадает в ярость!
				if DataManager.current_room_number >= 11 and boss_archetype==0:
					_enrage_surviving_boss()

					
	living_enemies = alive_count
	
	# 3. Если кто-то из убитых врагов дал уровень — показываем окно выбора награды
	if DataManager.pending_level_ups > 0:
		await _show_pending_level_ups()
		
	# 4. Если живых врагов не осталось — победа!
	if living_enemies <= 0:
		_on_victory()
		return true
		
	return false

## Показывает окна выбора артефактов за все накопленные уровни прямо посреди боя
## и сразу обновляет статы карт в руке игрока.
func _show_pending_level_ups() -> void:
	# Даем игроку 0.4 сек насладиться анимацией смерти врага, прежде чем выскочит окно
	await get_tree().create_timer(0.4).timeout
	
	while DataManager.pending_level_ups > 0:
		var popup: LevelUpPopup = load(FilePath.LEVEL_UP_POPUP).instantiate()
		popup_layer.add_child(popup)
		await popup.choice_made
		
	# Сразу после выбора артефакта обновляем цифры и бонусы на картах в руке!
	var card_manager = player.get_node_or_null("CardManager")
	if card_manager:
		card_manager.refresh_hand_cards(turn % 2 == 0)


func _advance_turn_if_all_acted() -> void:
	for enemy in enemies:
		if enemy.is_alive and not enemy.is_turn_taken:
			return

	turn += 1
	active_curse_debuff = pending_curse_debuff
	pending_curse_debuff = 0.0

	for enemy in enemies:
		enemy.is_turn_taken = not enemy.is_alive
		if enemy.is_alive:
			enemy.clear_curse(turn)
			enemy.advance_intent()
	
	var card_manager = player.card_manager
	if card_manager:
		# Если выделен враг — берем его стойку, иначе по умолчанию считаем фазу атаки
		var is_atk: bool = not active_enemy.current_is_attacking if active_enemy else true
		card_manager.refresh_hand_cards(is_atk, active_curse_debuff)
	
	discard.is_turn_taken = false


## Показывает атмосферное текстовое предупреждение при использовании проклятия.
func _show_curse_warning(message: String) -> void:
	var warning_label := Label.new()
	warning_label.text = message
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Оформление: фиолетовый текст с черной обводкой
	warning_label.add_theme_color_override("font_color", Color("#d57aff"))
	warning_label.add_theme_color_override("font_outline_color", Color.BLACK)
	warning_label.add_theme_constant_override("outline_size", 4)
	warning_label.add_theme_font_size_override("font_size", 16)
	
	popup_layer.add_child(warning_label)
	warning_label.size = Vector2(get_viewport_rect().size.x, 30)
	warning_label.position = Vector2(0, get_viewport_rect().size.y * 0.42)
	warning_label.modulate.a = 0.0
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(warning_label, "modulate:a", 1.0, 0.25)
	tween.tween_property(warning_label, "position:y", warning_label.position.y - 28.0, 1.4)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(warning_label, "modulate:a", 0.0, 0.4)
	
	await tween.finished
	warning_label.queue_free()


## Плавно скрывает интерфейс, приближает камеру к дверному проходу и запускает переход на следующую сцену.
## [param next_scene_path]: путь к следующей сцене (по умолчанию карта или следующий бой).
func play_door_transition(next_scene_path: String = FilePath.GAME_MAP) -> void:
	is_acting = true
	
	# 1. Плавно скрываем интерфейс боя (окно победы, игрока, сброс, верхние кнопки)
	var ui_tween = create_tween().set_parallel(true)
	if popup_layer:
		for child in popup_layer.get_children():
			ui_tween.tween_property(child, "modulate:a", 0.0, 0.25)
	if player:
		ui_tween.tween_property(player, "modulate:a", 0.0, 0.25)
	if discard:
		ui_tween.tween_property(discard, "modulate:a", 0.0, 0.25)
	if menu_button:
		ui_tween.tween_property(menu_button, "modulate:a", 0.0, 0.25)
		
	# Если у вас есть кнопка рюкзака (Backpack), тоже плавно скрываем её:
	var backpack = get_node_or_null("Backpack")
	if backpack:
		ui_tween.tween_property(backpack, "modulate:a", 0.0, 0.25)
		
	await ui_tween.finished
	
	# 2. Включаем камеру сцены Battle и делаем её активной (перехватываем управление у камеры Player)
	if camera:
		camera.enabled = true
		camera.make_current()
		camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
		
		# Ставим стартовую позицию камеры в центр экрана (для 360x640 это 180, 320),
		# чтобы зум начался плавно без скачка!
		camera.global_position = get_viewport_rect().size / 2.0
		
		var door_target = Vector2(180.0, 140.0)
		var cam_tween = create_tween().set_parallel(true)
		
		# Позиция поднимается к двери СРАЗУ (TRANS_OUT), чтобы взгляд не цеплял пол
		cam_tween.tween_property(camera, "global_position", door_target, 0.95)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			
		# А увеличение (zoom) плавно ускоряется следом
		cam_tween.tween_property(camera, "zoom", Vector2(6.0, 6.0), 0.95)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			
		await get_tree().create_timer(0.6).timeout


		
	# 3. Запускаем ваш готовый переход SceneTransition (из scene_transition.tscn)
	SceneTransition.change_scene(next_scene_path)

func _enrage_surviving_boss() -> void:
	for survivor in enemies:
		if is_instance_valid(survivor) and survivor.is_alive and survivor.health >= 1:
			# Лечим на 30% от макс. ХП и усиливаем все атаки/щиты на +25%
			survivor.heal(survivor.max_health * 0.30)
			for step in survivor.move_set:
				step.damage *= 1.25
			survivor._refresh_intent_ui()
			
			# Визуальное увеличение и багровое свечение ярости
			var t = create_tween().set_parallel(true)
			t.tween_property(survivor, "scale", Vector2(1.15, 1.15), 0.4).set_trans(Tween.TRANS_BACK)
			if survivor.enemy_rect:
				survivor.enemy_rect.modulate = Color(1.4, 0.75, 0.75)
			_show_curse_warning("НАПАРНИК ВПАЛ В ЯРОСТЬ!")


func _on_killall_pressed() -> void:
	for i in enemies:
		i.death()
	await _check_battle_end() 


func _on_help_button_pressed() -> void:
	DataManager.toggle_rules()
