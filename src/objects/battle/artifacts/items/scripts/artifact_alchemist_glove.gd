## Артефакт «Перчатка Алхимика»: сброс карты в Discard усиливает
## следующую атаку игрока на +4 (заряды суммируются до удара).
class_name ArtifactAlchemistGlove
extends ArtifactBase

const BONUS_PER_DISCARD: float = 4.0
var stored_bonus: float = 0.0

func modify_combat(ctx: DamageContext) -> void:
	if ctx.is_player_attacking and stored_bonus > 0.0:
		ctx.attack_value += stored_bonus
