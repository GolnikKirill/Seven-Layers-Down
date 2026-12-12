## Всплывающая шпаргалка с кругом стихий и основными правилами боя.
class_name RulesCheatSheet
extends CanvasLayer

@onready var root_ctrl: Control = $RootControl
@onready var panel: PanelContainer = $RootControl/CenterContainer/PanelContainer
@onready var close_btn: Button = $RootControl/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Header/CloseButton
@onready var rules_text: RichTextLabel = $RootControl/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/RulesText

func _ready() -> void:
	close_btn.pressed.connect(_close)
	_fill_rules_text()
	_play_appear()

func _fill_rules_text() -> void:
	var strong_pct: int = roundi((BalanceConfig.ELEMENT_STRONG_MULT - 1.0) * 100)
	var weak_pct: int = roundi((1.0 - BalanceConfig.ELEMENT_WEAK_MULT) * 100)
	var neutral_def_pct: int = roundi((1.0 - BalanceConfig.NEUTRAL_DEFENSE_MULT) * 100)
	
	rules_text.bbcode_enabled = true
	rules_text.text = """[b]1. ФАЗЫ БОЯ[/b]
• Если над врагом [color=#ff5555]МЕЧ[/color] — он атакует, вы защищаетесь картой.
• Если [color=#55aaff]ЩИТ[/color] — он в обороне, вы атакуете его картой.
• Мелкая иконка рядом показывает действие врага на [i]следующий[/i] ход.

[b]2. МНОЖИТЕЛИ СТИХИЙ[/b]
• [color=#39ff5a]Сильная стихия:[/color] +%d%% к мощи (идеальный блок).
• [color=#ff4747]Слабая стихия:[/color] -%d%% к мощи.
• [color=#cccccc]Нейтральная защита:[/color] блок снижен на %d%%.

[b]3. ОСОБЫЕ КАРТЫ И СБРОС[/b]
• [color=#44ff66]Лечение (Life):[/color] мгновенно лечит без траты хода.
• [color=#d57aff]Проклятие (Curse):[/color] ослабляет врага сейчас, но накладывает на вас откат (50–100%%) в следующем раунде.
• [color=#ffcc44]Сброс:[/color] позволяет заменить 1 неудачную карту за раунд.""" % [
		strong_pct,
		weak_pct,
		neutral_def_pct
	]

func _play_appear() -> void:
	root_ctrl.modulate.a = 0.0
	await get_tree().process_frame
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.85, 0.85)
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(root_ctrl, "modulate:a", 1.0, 0.15)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.2)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _close() -> void:
	DataManager.toggle_rules()
