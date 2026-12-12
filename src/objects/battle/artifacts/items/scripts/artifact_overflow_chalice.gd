## Артефакт «Чаша Переполнения»: весь избыточный отхил (оверхил) сверх макс. ХП
## накапливается и добавляется к силе следующей атаки игрока.
class_name ArtifactOverflowChalice
extends ArtifactBase

var stored_overheal_bonus: float = 0.0

func modify_combat(ctx: DamageContext) -> void:
	if ctx.is_player_attacking and stored_overheal_bonus > 0.0:
		ctx.attack_value += stored_overheal_bonus
