## Глобальный менеджер (Autoload) базовых правил игры, стихийных взаимодействий и общих сигналов.
extends Node

## Перечисление всех типов стихий и особых карт в игре.
## Боевые стихии образуют цикл: Water > Fire > Plant > Earth > Water.
## Life — лечение, Curse — проклятие.
enum ElementType { Water, Fire, Plant, Earth, Life, Curse }
var war_elements:Array[ElementType]=[
	ElementType.Water,
	ElementType.Fire,
	ElementType.Plant,
	ElementType.Earth]

## Вызывается при нажатии игрока на зону сброса для замены выбранной карты.
@warning_ignore("unused_signal")
signal discard_is_picked()

## Таблица стихийных преимуществ (ключ наносит повышенный урон x1.5 по значению).
const ADVANTAGES: Dictionary = {
	ElementType.Water: ElementType.Fire,
	ElementType.Fire: ElementType.Plant,
	ElementType.Plant: ElementType.Earth,
	ElementType.Earth: ElementType.Water,
}

## Таблица стихийных слабостей (ключ наносит сниженный урон x0.75 по значению).
const DISADVANTAGES: Dictionary = {
	ElementType.Fire: ElementType.Water,
	ElementType.Water: ElementType.Earth,
	ElementType.Earth: ElementType.Plant,
	ElementType.Plant: ElementType.Fire,
}


## Рассчитывает стихийный множитель урона при столкновении двух стихий.
## [param attacker_element]: стихия атакующей стороны.
## [param defender_element]: стихия защищающейся стороны.
## Возвращает [code]1.5[/code] при преимуществе, [code]0.75[/code] при слабости или [code]1.0[/code] для нейтрального взаимодействия.
func check_element_multiplier(attacker_element: ElementType, defender_element: ElementType) -> float:
	if ADVANTAGES.get(attacker_element) == defender_element:
		return BalanceConfig.ELEMENT_STRONG_MULT
	elif DISADVANTAGES.get(attacker_element) == defender_element:
		return BalanceConfig.ELEMENT_WEAK_MULT
	return 1.0


## Проверяет, имеет ли атакующая стихия преимущество над защищающейся (критический урон x1.5).
## [param attacker_element]: стихия атакующей стороны.
## [param defender_element]: стихия защищающейся стороны.
## Возвращает [code]true[/code], если срабатывает стихийное усиление.
func is_critical_elemetal_damage(attacker_element: ElementType, defender_element: ElementType) -> bool:
	return ADVANTAGES.get(attacker_element) == defender_element
