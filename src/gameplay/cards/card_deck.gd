class_name CardDeck
extends RefCounted
## As cartas que o herói tem na partida: uma carta por vaga (ataque, especial, esquiva) e, a partir de 05/12/2026,
## a 4ª vaga dos combos (COMBO_SLOT).
##
## take(id, bônus) aplica a carta escolhida na oferta:
##   - carta que o herói já tem: melhoria, sobe 1 nível;
##   - vaga vazia: nova, entra no nível 1;
##   - vaga ocupada por outra carta: troca, a antiga sai e a nova entra no nível da que saiu.
## Depois soma o bônus ("Na hora") e limita ao nível máximo.
## Combo (design/cartas-pacote-2.md §2): nível único (sempre 1), sem bônus "Na hora" e sem melhoria; outro combo
## na vaga ocupada é uma troca. Ele só vale (combo_active) com os 2 naipes dele nas 3 vagas comuns; sem um deles ele
## fica na vaga, apagado e sem efeito, até o naipe voltar.
## bind(hero) entrega as cartas ao herói (clear_modifiers + equip_modifier; o combo só se está ativo). Morrer: clear().

signal changed

## As 3 vagas comuns (o combo fica de fora: COMBO_SLOT).
const SLOTS: Array[StringName] = [&"attack", &"special", &"dodge"]
## A 4ª vaga, dos combos.
const COMBO_SLOT: StringName = &"combo"

# vaga -> {id: StringName, level: int}
var _cards: Dictionary = {}


## Carta equipada na vaga (&"" se vazia). Vale para COMBO_SLOT também.
func card_in(slot: StringName) -> StringName:
	var entry: Dictionary = _cards.get(slot, {})
	return entry.get("id", &"")


## Nível da carta no baralho (0 se não tem).
func level_of(id: StringName) -> int:
	if id == &"":
		return 0
	for slot: Variant in _cards:
		var entry: Dictionary = _cards[slot]
		if entry["id"] == id:
			return int(entry["level"])
	return 0


## Verdadeiro se alguma das 3 vagas comuns tem uma carta deste naipe.
func has_suit(suit: StringName) -> bool:
	for slot: StringName in SLOTS:
		var id: StringName = card_in(slot)
		if id != &"" and CardFactory.suit_of(id) == suit:
			return true
	return false


## O combo na 4ª vaga (&"" se vazia), ativo ou não.
func combo_id() -> StringName:
	return card_in(COMBO_SLOT)


## Verdadeiro se há um combo na 4ª vaga E os 2 naipes dele estão nas vagas comuns. Falso apaga o combo (a tela
## escurece a vaga e o herói não recebe o efeito).
func combo_active() -> bool:
	var id: StringName = combo_id()
	if id == &"":
		return false
	var suits: Array[StringName] = CardFactory.suits_of(id)
	if suits.is_empty():
		return false
	for suit: StringName in suits:
		if not has_suit(suit):
			return false
	return true


## Aplica a carta escolhida. Devolve {id, slot, level, kind}; kind é &"nova", &"melhoria" ou &"troca".
func take(id: StringName, bonus_levels: int = 0) -> Dictionary:
	var slot: StringName = CardFactory.slot_of(id)
	if slot == &"":
		push_error("CardDeck.take: carta desconhecida '%s'." % id)
		return {}
	if slot == COMBO_SLOT:
		return _take_combo(id)
	var owned: int = level_of(id)
	var level: int = 1
	var kind: StringName = &"nova"
	if owned > 0:
		kind = &"melhoria"
		level = owned + 1
	elif _cards.has(slot):
		kind = &"troca"
		level = int(_cards[slot]["level"])
	level = clampi(level + bonus_levels, 1, CardFactory.max_level())
	_cards[slot] = {"id": id, "level": level}
	changed.emit()
	return {"id": id, "slot": slot, "level": level, "kind": kind}


# O combo entra no nível único, sem o bônus "Na hora". O mesmo combo de novo não muda nada (a oferta não o repete).
func _take_combo(id: StringName) -> Dictionary:
	var kind: StringName = &"nova"
	if card_in(COMBO_SLOT) == id:
		return {"id": id, "slot": COMBO_SLOT, "level": 1, "kind": &"melhoria"}
	if _cards.has(COMBO_SLOT):
		kind = &"troca"
	_cards[COMBO_SLOT] = {"id": id, "level": 1}
	changed.emit()
	return {"id": id, "slot": COMBO_SLOT, "level": 1, "kind": kind}


## Esvazia o baralho (morrer zera as cartas, o combo também).
func clear() -> void:
	_cards.clear()
	changed.emit()


## Entrega as cartas ao herói: tira as antigas e equipa as atuais, no nível de cada uma. O combo só entra se está
## ativo; o herói roda o combo por último (Hero.modifiers).
func bind(hero: Hero) -> void:
	hero.clear_modifiers()
	for slot: StringName in SLOTS:
		if not _cards.has(slot):
			continue
		var entry: Dictionary = _cards[slot]
		var modifier: CombatModifier = CardFactory.make(entry["id"], int(entry["level"]))
		if modifier != null:
			hero.equip_modifier(slot, modifier)
	if combo_active():
		var combo: CombatModifier = CardFactory.make(combo_id(), 1)
		if combo != null:
			hero.equip_modifier(CombatModifier.SLOT_COMBO, combo)
