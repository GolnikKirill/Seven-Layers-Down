class_name ArtifactChaosPendulum
extends ArtifactBase

var base_curse_power: float = 0.0

func on_curse_used(player: Player, _current_backlash: float) -> float:
	if player:
		player.heal(1.0)
	# Пересчитываем откат в диапазоне от 25% до 125%
	return base_curse_power * randf_range(0.25, 1.25)
