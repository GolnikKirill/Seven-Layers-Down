class_name ArtifactBloodAltar
extends ArtifactBase

func modify_combat(ctx: DamageContext) -> void:
	if DataManager.current_player_HP <= BalanceConfig.PLAYER_BASE_HP * 0.5:
		if ctx.is_player_attacking:
			ctx.attack_value += 4.0
		else:
			ctx.defense_value += 4.0
