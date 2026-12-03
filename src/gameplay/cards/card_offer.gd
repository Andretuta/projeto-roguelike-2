class_name CardOffer
extends RefCounted
## Sorteio da oferta de cartas, depois de cada sala (design/versao-jam-dados.md §6, "Oferta").
##
## Sem estado global: só usa o RandomNumberGenerator recebido. Mesma semente e mesmo
## baralho dão a mesma oferta. Todos os números vêm de cards.json (bloco "offer").
##
## Combos (4ª vaga, design/cartas-pacote-2.md §2; 05/12/2026): quando o herói tem os 2 naipes de um combo, a oferta
## pode trazer 1 combo como a 3ª carta: "combo_chance" de chance e, depois de "combo_pity_after" ofertas elegíveis
## seguidas sem combo, garantido (quem conta as ofertas seguidas é o TowerRun: combo_dry). Nunca na 1ª oferta nem na
## da Porta. Um combo que já está equipado não volta; outro combo elegível entra como Troca (conta no max_troca).
## Sem combo elegível (ou sem combo nos dados) o sorteio é o de sempre: nenhum sorteio a mais do rng.
##
## Hora da Sala (design/roguelike-variedade-jam.md, item 1; 02/12/2026): com "hour" a oferta depois de uma sala com Hora
## GARANTE 1 carta comum do naipe dela (se não saiu uma, uma das cartas sorteadas dá lugar a uma do naipe, a que o
## fluxo "rng" da Hora escolher, sempre dentro das regras da oferta) e as cartas do naipe da Hora ganham +N níveis
## (item "hour_bonus"; soma com o "Na hora"). O combo cede o lugar se for a única saída. O sorteio de sempre não muda:
## o fluxo das ofertas gasta o mesmo com e sem Hora.

## Tentativas de sorteio até achar uma oferta que cumpra as regras (com a primeira oferta).
const ATTEMPTS: int = 200


## Sorteia a oferta. Cada item: {id, slot, kind, level_after}; kind é &"nova", &"melhoria" ou
## &"troca"; level_after é o nível que a carta teria sem o bônus "Na hora" (o combo é sempre 1: não recebe o bônus).
## refused: cartas mostradas e recusadas na oferta anterior (peso × refused_scale).
## first_offer: primeira oferta da partida (3 naipes diferentes e pelo menos 1 de Ataque).
## door: a Oferta da Porta (regra 7): só entram cartas Novas, mesmo que o baralho não esteja vazio.
## combo_dry: quantas ofertas elegíveis a combo vieram seguidas sem combo (a garantia).
## hour: a Hora da sala vencida ({} = sem Hora; a Porta e a 1ª oferta nunca têm): "suit" (o naipe), "rng" (o fluxo da
## carta garantida; sem ele vale o de rng), "guaranteed" (se garante a carta; padrão sim) e "bonus_levels" (níveis a
## mais das cartas do naipe; padrão 1). Os itens do naipe levam "hour_bonus" (os níveis que de fato ganham, até o teto)
## e o level_after já com ele.
static func roll(deck: CardDeck, rng: RandomNumberGenerator, refused: Array[StringName] = [], first_offer: bool = false, door: bool = false, combo_dry: int = 0, hour: Dictionary = {}) -> Array[Dictionary]:
	var cfg: Dictionary = CardFactory.offer_cfg()
	var pool: Array[Dictionary] = _pool(deck, refused, cfg, door)
	if pool.is_empty():
		return []
	var picks: Array[Dictionary] = _roll_picks(deck, rng, cfg, pool, first_offer, door, combo_dry)
	if picks.is_empty():
		return []
	var suit: StringName = StringName(str(hour.get("suit", ""))) if not door and not first_offer else &""
	if suit == &"":
		return _clean(picks)
	if bool(hour.get("guaranteed", true)):
		var hour_rng: RandomNumberGenerator = hour.get("rng", rng)
		picks = _guarantee_suit(picks, pool, cfg, suit, hour_rng if hour_rng != null else rng)
	return _clean(picks, suit, int(hour.get("bonus_levels", 1)))


# O sorteio de sempre (combo na última posição, sorteios aleatórios e, se não bastarem, a enumeração). Devolve as
# cartas com os campos internos (peso, naipe), sem limpar.
static func _roll_picks(deck: CardDeck, rng: RandomNumberGenerator, cfg: Dictionary, pool: Array[Dictionary], first_offer: bool, door: bool, combo_dry: int) -> Array[Dictionary]:
	var count: int = int(cfg.get("count", 3))
	# O combo, se sair, fica fixo na última posição e as outras cartas saem do sorteio de sempre.
	var fixed: Array[Dictionary] = []
	if not first_offer and not door:
		var combo: Dictionary = _pick_combo(deck, rng, cfg, combo_dry)
		if not combo.is_empty():
			fixed.append(combo)
	var want: int = count - fixed.size()
	# Só aceita oferta cheia (count cartas) que cumpra as regras; sorteio curto não basta.
	for attempt: int in ATTEMPTS:
		var picks: Array[Dictionary] = _draw(pool, rng, want, cfg, fixed)
		if picks.size() == want and _valid(_joined(picks, fixed), cfg, first_offer):
			return _joined(picks, fixed)
	# Os sorteios aleatórios não acharam oferta cheia: enumera todas as ofertas válidas, do maior
	# tamanho para o menor, e sorteia uma com o mesmo rng (mesma semente, mesma oferta).
	for size: int in range(mini(want, pool.size()), 0, -1):
		var found: Array = []
		_valid_combos(pool, size, 0, [], cfg, first_offer, found, fixed)
		if not found.is_empty():
			var chosen: Array[Dictionary] = found[rng.randi() % found.size()]
			return _joined(chosen, fixed)
	return []


## Os combos que o baralho pode receber agora: os 2 naipes do combo estão nas vagas comuns e ele não é o combo
## que já está equipado. Em ordem alfabética (estável para o sorteio). Vazio sem combos nos dados.
static func eligible_combos(deck: CardDeck) -> Array[StringName]:
	var list: Array[StringName] = []
	for id: StringName in CardFactory.combo_ids():
		if deck.card_in(CardDeck.COMBO_SLOT) == id:
			continue
		var suits: Array[StringName] = CardFactory.suits_of(id)
		if suits.is_empty():
			continue
		var ok: bool = true
		for suit: StringName in suits:
			if not deck.has_suit(suit):
				ok = false
		if ok:
			list.append(id)
	return list


## Todas as combinações de size cartas da pool (na ordem da pool) que cumprem as regras, junto das fixas.
static func _valid_combos(pool: Array[Dictionary], size: int, start: int, current: Array[Dictionary], cfg: Dictionary, first_offer: bool, out: Array, fixed: Array[Dictionary] = []) -> void:
	if current.size() == size:
		if _valid(_joined(current, fixed), cfg, first_offer):
			out.append(current.duplicate())
		return
	for i: int in range(start, pool.size()):
		current.append(pool[i])
		_valid_combos(pool, size, i + 1, current, cfg, first_offer, out, fixed)
		current.pop_back()


## Candidatas: cada carta comum que ainda não está no nível máximo, com o tipo da oferta e o peso.
static func _pool(deck: CardDeck, refused: Array[StringName], cfg: Dictionary, door: bool = false) -> Array[Dictionary]:
	var weights: Dictionary = cfg.get("weights", {})
	var owned_scale: float = float(cfg.get("owned_suit_scale", 1.5))
	var refused_scale: float = float(cfg.get("refused_scale", 0.5))
	var owned_suits: Dictionary = {}
	for slot: StringName in CardDeck.SLOTS:
		var id: StringName = deck.card_in(slot)
		if id != &"":
			owned_suits[CardFactory.suit_of(id)] = true
	var max_level: int = CardFactory.max_level()
	var pool: Array[Dictionary] = []
	for id: StringName in CardFactory.ids():
		var level: int = deck.level_of(id)
		if level >= max_level:
			continue
		var slot: StringName = CardFactory.slot_of(id)
		var kind: StringName = &"melhoria"
		var level_after: int = level + 1
		if level == 0:
			var occupant: StringName = deck.card_in(slot)
			if occupant == &"":
				kind = &"nova"
				level_after = 1
			else:
				kind = &"troca"
				level_after = deck.level_of(occupant)
		if door and kind != &"nova":
			continue
		var suit: StringName = CardFactory.suit_of(id)
		var weight: float = float(weights.get(String(kind), 0.0))
		if owned_suits.has(suit):
			weight *= owned_scale
		if refused.has(id):
			weight *= refused_scale
		pool.append({"id": id, "slot": slot, "kind": kind, "level_after": level_after, "weight": weight, "suit": suit})
	return pool


## O combo desta oferta, ou {} se não sai nenhum. Sem combo elegível não gasta sorteio nenhum; com elegível gasta
## sempre 2 (a chance e qual combo), com ou sem a garantia, para o fluxo do rng não depender dela.
static func _pick_combo(deck: CardDeck, rng: RandomNumberGenerator, cfg: Dictionary, combo_dry: int) -> Dictionary:
	var eligible: Array[StringName] = eligible_combos(deck)
	if eligible.is_empty():
		return {}
	var chance_roll: float = rng.randf()
	var which: int = rng.randi() % eligible.size()
	var pity: int = int(cfg.get("combo_pity_after", 1))
	var guaranteed: bool = pity > 0 and combo_dry >= pity
	if not guaranteed and chance_roll >= float(cfg.get("combo_chance", 0.45)):
		return {}
	var id: StringName = eligible[which]
	var occupied: bool = deck.card_in(CardDeck.COMBO_SLOT) != &""
	return {"id": id, "slot": CardDeck.COMBO_SLOT, "kind": &"troca" if occupied else &"nova", "level_after": 1, "weight": 0.0, "suit": &""}


## Um sorteio sem repetir carta, com o limite de trocas e de naipe. Cada passo escolhe por peso.
## fixed: cartas já decididas da oferta (o combo): contam no limite de trocas.
static func _draw(pool: Array[Dictionary], rng: RandomNumberGenerator, count: int, cfg: Dictionary, fixed: Array[Dictionary] = []) -> Array[Dictionary]:
	var max_troca: int = int(cfg.get("max_troca", 1))
	var max_suit: int = int(cfg.get("max_same_suit", 2))
	var remaining: Array[Dictionary] = pool.duplicate()
	var picks: Array[Dictionary] = []
	var troca_n: int = 0
	for item: Dictionary in fixed:
		if item["kind"] == &"troca":
			troca_n += 1
	var suit_n: Dictionary = {}
	while picks.size() < count:
		var eligible: Array[int] = []
		var total: float = 0.0
		for i: int in remaining.size():
			var item: Dictionary = remaining[i]
			if item["kind"] == &"troca" and troca_n >= max_troca:
				continue
			if int(suit_n.get(item["suit"], 0)) >= max_suit:
				continue
			eligible.append(i)
			total += float(item["weight"])
		if eligible.is_empty() or total <= 0.0:
			break
		var roll_value: float = rng.randf() * total
		var chosen: int = eligible[eligible.size() - 1]
		for i: int in eligible:
			roll_value -= float(remaining[i]["weight"])
			if roll_value < 0.0:
				chosen = i
				break
		var item: Dictionary = remaining[chosen]
		remaining.remove_at(chosen)
		picks.append(item)
		if item["kind"] == &"troca":
			troca_n += 1
		suit_n[item["suit"]] = int(suit_n.get(item["suit"], 0)) + 1
	return picks


## A oferta cumpre as regras? (sem repetir, no máximo 1 troca, no máximo 2 do mesmo naipe;
## na primeira oferta, naipes diferentes e pelo menos 1 de Ataque). O combo conta nas trocas, não nos naipes.
static func _valid(picks: Array[Dictionary], cfg: Dictionary, first_offer: bool) -> bool:
	var max_troca: int = int(cfg.get("max_troca", 1))
	var max_suit: int = int(cfg.get("max_same_suit", 2))
	var seen: Dictionary = {}
	var suits: Dictionary = {}
	var troca_n: int = 0
	var attack_n: int = 0
	var combo_n: int = 0
	for item: Dictionary in picks:
		if seen.has(item["id"]):
			return false
		seen[item["id"]] = true
		if item["kind"] == &"troca":
			troca_n += 1
		if item["slot"] == CardDeck.COMBO_SLOT:
			combo_n += 1
			continue
		if item["slot"] == CombatModifier.SLOT_ATTACK:
			attack_n += 1
		suits[item["suit"]] = int(suits.get(item["suit"], 0)) + 1
	if troca_n > max_troca or combo_n > 1:
		return false
	for suit: Variant in suits:
		if int(suits[suit]) > max_suit:
			return false
	if first_offer:
		var first_cfg: Dictionary = cfg.get("first_offer", {})
		var need_suits: int = mini(int(first_cfg.get("distinct_suits", 3)), picks.size())
		var need_attack: int = mini(int(first_cfg.get("min_attack", 1)), picks.size())
		if suits.size() < need_suits or attack_n < need_attack:
			return false
	return true


# A garantia da Hora: se nenhuma carta comum da oferta é do naipe, uma delas dá lugar a uma carta do naipe que ainda
# está no pool (a escolha é por peso, no fluxo da Hora). O combo só dá o lugar se nenhuma carta comum puder. A troca só
# vale se a oferta continua dentro das regras (sem repetir, 1 Troca, 2 do mesmo naipe). Sem candidata, fica como está.
static func _guarantee_suit(picks: Array[Dictionary], pool: Array[Dictionary], cfg: Dictionary, suit: StringName, rng: RandomNumberGenerator) -> Array[Dictionary]:
	for item: Dictionary in picks:
		if item["slot"] != CardDeck.COMBO_SLOT and item["suit"] == suit:
			return picks
	var candidates: Array[Dictionary] = []
	for item: Dictionary in pool:
		if item["suit"] == suit:
			candidates.append(item)
	for give_way: bool in [false, true]:
		var options: Array[Dictionary] = []
		for c: int in candidates.size():
			var spots: Array[int] = []
			for i: int in picks.size():
				if (picks[i]["slot"] == CardDeck.COMBO_SLOT) != give_way:
					continue
				var trial: Array[Dictionary] = picks.duplicate()
				trial[i] = candidates[c]
				if _valid(trial, cfg, false):
					spots.append(i)
			if not spots.is_empty():
				options.append({"card": c, "spots": spots})
		if options.is_empty():
			continue
		var total: float = 0.0
		for option: Dictionary in options:
			total += float(candidates[int(option["card"])]["weight"])
		var chosen: Dictionary = options[options.size() - 1]
		var roll_value: float = rng.randf() * total
		for option: Dictionary in options:
			roll_value -= float(candidates[int(option["card"])]["weight"])
			if roll_value < 0.0:
				chosen = option
				break
		var chosen_spots: Array = chosen["spots"]
		var spot: int = int(chosen_spots[rng.randi() % chosen_spots.size()])
		var out: Array[Dictionary] = picks.duplicate()
		out[spot] = candidates[int(chosen["card"])]
		return out
	return picks


static func _joined(first: Array[Dictionary], second: Array[Dictionary]) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	all.append_array(first)
	all.append_array(second)
	return all


static func _clean(picks: Array[Dictionary], hour_suit: StringName = &"", bonus_levels: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var max_level: int = CardFactory.max_level()
	for item: Dictionary in picks:
		var entry: Dictionary = {"id": item["id"], "slot": item["slot"], "kind": item["kind"], "level_after": item["level_after"]}
		# A Hora da Sala: a carta comum do naipe dela ganha níveis (até o teto) e o item diz quantos.
		if hour_suit != &"" and bonus_levels > 0 and item["slot"] != CardDeck.COMBO_SLOT and item["suit"] == hour_suit:
			var gain: int = mini(bonus_levels, max_level - int(item["level_after"]))
			if gain > 0:
				entry["level_after"] = int(item["level_after"]) + gain
				entry["hour_bonus"] = gain
		out.append(entry)
	return out
