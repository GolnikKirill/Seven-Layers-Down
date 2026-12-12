class_name ArtifactAbyssHourglass
extends ArtifactBase

func on_curse_used(_player: Player, current_backlash: float) -> float:
	return current_backlash * 0.80
