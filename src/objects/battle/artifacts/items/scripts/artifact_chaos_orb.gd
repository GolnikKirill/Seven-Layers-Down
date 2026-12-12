## В начале каждого боя добавляет в боевую колоду 1 мощную карту (+30..50% от максимума)
## и 1 слабую мусорную карту (-25..50% от минимума).
class_name ArtifactChaosOrb
extends ArtifactBase

func on_battle_start(card_manager: CardManager) -> void:
	if not card_manager:
		return
		
	var all_cards: Array[Card] = card_manager.hand + card_manager.deck
	if all_cards.is_empty():
		return
		
	# 1. Ищем самую сильную и самую слабую боевую карту (исключая Лечение и Проклятие)
	var max_p: int = 20
	var min_p: int = 30
	var has_combat_cards: bool = false
	
	for c in all_cards:
		if c.element in [
			GlobalTools.ElementType.Water,
			GlobalTools.ElementType.Fire,
			GlobalTools.ElementType.Plant,
			GlobalTools.ElementType.Earth
		]:
			if not has_combat_cards:
				max_p = c.power
				min_p = c.power
				has_combat_cards = true
			else:
				max_p = max(max_p, c.power)
				min_p = min(min_p, c.power)
				
	if not has_combat_cards:
		return
		
	# 2. Считаем силу новой супер-карты (+30%..+50%) и мусорной карты (-25%..-50%)
	var strong_power: int = roundi(max_p * randf_range(1.30, 1.50))
	var weak_power: int = max(1, roundi(min_p * randf_range(0.50, 0.75)))
	
	# 3. Замешиваем обе карты только на текущий бой (после боя они исчезнут)
	card_manager.add_temporary_combat_card(strong_power)
	card_manager.add_temporary_combat_card(weak_power)
