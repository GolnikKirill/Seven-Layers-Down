class_name ArtifactBellows
extends ArtifactBase

func on_battle_start(card_manager: CardManager) -> void:
	var weakest: Card = null
	for card in card_manager.hand:
		if card.element in GlobalTools.war_elements: # Только боевые стихии
			if weakest == null or card.power < weakest.power:
				weakest = card
	if weakest:
		weakest.power += 3
		card_manager.refresh_hand_cards()
