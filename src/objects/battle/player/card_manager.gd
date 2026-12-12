extends Control

class_name CardManager

@onready var card_scene: PackedScene = preload(FilePath.CARD_SCENE)

var hand: Array[Card] = []
var deck: Array[Card] = []
var discard_pile: Array[Card] = []

var player: Player

var card_width: float

var current_is_attack_phase: bool = true
var current_debuff: float = 0.0

func _ready() -> void:
	CardGlobalTools.card_is_used.connect(_on_card_used)
	player=get_parent()
	
	var template_card = card_scene.instantiate()
	card_width = template_card.size.x
	template_card.queue_free()
	
	deck.clear()
	
	
	# Загружаем карты из DataManager для боя
	print("Загружаем колоду для битвы. Карт: ", DataManager.active_deck_data.size())
	for data in DataManager.active_deck_data:
		var new_card = card_scene.instantiate()
		new_card.element = data["element"]
		if new_card.element == GlobalTools.ElementType.Life:
			new_card.power = data["power"]
		else:
			new_card.power = roundi(data["power"] * player.attack_multiplyer)
		add_child(new_card)
		new_card.hide()
		deck.append(new_card)
		
	
	for art in DataManager.player_artifacts:
		art.on_battle_start(self)
		
	move_random_cards_from_deck()

func update_hand_ui():
	var card_count = hand.size()
	
	if card_count == 0:
		return
		
	# Получаем текущую ширину экрана
	var screen_width = get_viewport_rect().size.x
	
	# Суммарная ширина всех карт на экране
	var total_cards_width = card_count * card_width
	
	# Свободное пространство, которое нужно разделить на отступы
	var remaining_space = screen_width - total_cards_width
	
	# Количество промежутков (отступов). 
	# По условию: отступ слева + промежутки между картами + отступ справа = card_count + 1
	var gap = remaining_space / (card_count + 1)
	
	# Раскладываем карты по местам
	for i in range(card_count):
		if hand[i].card_tween and hand[i].card_tween.is_running():
			hand[i].card_tween.kill()
		hand[i].show()
		hand[i].scale=Vector2.ONE
		hand[i].card_tween=create_tween()
		
		var card_x = gap + i * (card_width + gap)
		var card_y = get_viewport_rect().size.y - hand[i].get_rect().size.y*1.5
		
		hand[i].card_tween.tween_property(hand[i],"position",Vector2(card_x,card_y),0.2)
		hand[i].start_y=card_y
		#hand[i].position = Vector2(card_x, card_y)
	refresh_hand_cards(current_is_attack_phase)

## Обновляет отображаемые числа и бонусы на всех картах в руке под текущую фазу (Атака / Защита).
func refresh_hand_cards(is_attack_phase: bool = current_is_attack_phase, debuff: float = current_debuff) -> void:
	current_is_attack_phase = is_attack_phase
	current_debuff = debuff
	for card in hand:
		if is_instance_valid(card):
			card.update_modified_power(current_is_attack_phase, current_debuff)


func move_random_cards_from_deck() -> void:
	check_deck()
	var cards_to_draw = min(4-hand.size(), deck.size())
	for i in range(cards_to_draw):
		var _picked_card: Card = deck[randi_range(0, deck.size() - 1)]
		hand.append(_picked_card)
		_picked_card.position=Vector2(get_viewport_rect().size.x+100,get_viewport_rect().size.y - hand[i].get_rect().size.y*1.3)
		deck.erase(_picked_card)
		
	update_hand_ui()

func create_array_of_random_cards(amount: int) -> Array[Card]:
	var array: Array[Card] = []
	for i in range(amount):
		array.append(pick_random_card(20, 30))
	return array

func pick_random_card(min_power: int, max_power: int) -> Card:
	var _power: int = randi_range(min_power, max_power)
	var _element: GlobalTools.ElementType
	match randi_range(0, 5):
		0: _element = GlobalTools.ElementType.Water
		1: _element = GlobalTools.ElementType.Fire
		2: _element = GlobalTools.ElementType.Plant
		3: _element = GlobalTools.ElementType.Earth
		4: _element=GlobalTools.ElementType.Life
		
	var _created_card: Card = card_scene.instantiate()
	_created_card.power = _power
	_created_card.element = _element
	
	add_child(_created_card)
	_created_card.hide()
	return _created_card

func _on_card_used(_card: Card):
	if _card in hand:
		hand.erase(_card)
	
	if not _card in discard_pile:
		_card.hide()
		_card.position.y = get_viewport_rect().size.y + 100
		discard_pile.append(_card)
		move_random_cards_from_deck()
		
func check_deck():
	if deck.size() == 0:
		if discard_pile.size() == 0:
			return
			
		deck = discard_pile.duplicate()
		discard_pile.clear()
		deck.shuffle()
		
		# Эта функция перезаписывает DataManager текущими картами из колоды
func sync_with_data_manager():
	DataManager.active_deck_data.clear()
	
	# Берем все карты, которые сейчас есть в игре (и в руке, и в колоде)
	var all_current_cards = hand + deck
	
	for card in all_current_cards:
		DataManager.active_deck_data.append({
			"element": card.element,
			"power": card.power
		})
	print("DataManager синхронизирован. Карт в колоде: ", DataManager.active_deck_data.size())

## Создает временную боевую карту (стихии 0..3) и замешивает её в боевую колоду на текущий бой.
func add_temporary_combat_card(card_power: int) -> void:
	var new_card: Card = card_scene.instantiate()
	new_card.element = randi_range(0, 3) as GlobalTools.ElementType
	
	# Если у игрока есть Осколок Пустоты — усиливаем временную карту на +3
	var void_bonus: int = 0
	for art in DataManager.player_artifacts:
		if art is ArtifactVoidShard:
			void_bonus += roundi(art.TEMP_CARD_BONUS)
			
	new_card.power = card_power + void_bonus
	add_child(new_card)
	new_card.mark_as_temporary()
	new_card.hide()
	deck.append(new_card)
	deck.shuffle()
