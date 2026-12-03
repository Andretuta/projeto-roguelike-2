class_name RunPlan
extends RefCounted
## O sorteio de uma tentativa na torre: ordem dos andares e variante de ondas de cada
## sala, mais os fluxos de acaso que o resto da tentativa usa (ofertas de carta e
## pontos de surgimento). Tudo sai de UMA semente: a mesma semente dá a mesma partida.
##
## Regras (design/fase-2-mecanicas-e-roguelike.md, seção 3.5):
##   - "tower.shuffle" (combat_rooms.json) lista grupos de índices de "floors" (a partir
##     de 0) que podem trocar de lugar entre si: [[1, 2]] = as salas 2 e 3, 50% de chance.
##     Quem não está em nenhum grupo fica onde está (a sala 1 abre, a última fecha).
##   - Cada sala pode ter "wave_variants" (a composição B): uma lista de composições
##     INTEIRAS, cada uma a lista das ondas (a onda 1, as sentinelas, é cópia exata da
##     da A). A variante 0 é a A, a de "waves". Cada sala sorteia entre a A e as suas B
##     com a mesma chance cada uma. A variante é da SALA, e não da posição: se a sala 3
##     troca de lugar com a 2, ela leva a sua variante.
##
## Horas da Sala (design/roguelike-variedade-jam.md, item 1; "tower.hours" em combat_rooms.json): nas posições 2 a 4
## a semente sorteia 1 Hora por sala, sem repetir na tentativa (hours). Fluxo próprio ("horas"): ligar ou desligar as
## Horas não mexe na ordem, nas variantes nem no fluxo das ofertas.
##
## Fluxos independentes (cada um nasce da semente e de um nome, por hash): o plano, as Horas, as
## ofertas, a Oferta da Porta e cada andar. Assim, quanto o jogador gasta de acaso numa sala não mexe nas
## ofertas nem no plano das outras. O plano em si não tem estado global: com os mesmos
## argumentos, o mesmo resultado, em qualquer taxa de quadros. O acaso do combate fora
## disso (lado do desvio dos inimigos, faíscas) não sai da semente.

## A semente da tentativa.
var seed_value: int = 0
## Os andares na ordem do jogo (ids de sala), já com a troca.
var floors: Array[String] = []
## A variante de cada andar, por posição (0 = A).
var variants: Array[int] = []
## Verdadeiro se o sorteio rodou; falso no plano "liso" (ordem dos dados, tudo A).
var drawn: bool = false
## Fluxo de acaso das ofertas de carta da tentativa (CardOffer.roll recebe este).
var offers_rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Fluxo de acaso da Oferta da Porta (a oferta antes da sala 1, só com cartas Novas). Separado do das ofertas:
## ter ou não a Porta não muda o sorteio das ofertas de depois.
var door_rng: RandomNumberGenerator = RandomNumberGenerator.new()
## A Hora de cada andar, por posição (0 = a sala 1): o id em "tower.hours.list" ou &"" (sem Hora). Só o plano sorteado
## tem Horas, e só nas posições de "tower.hours.positions".
var hours: Array[StringName] = []
## Fluxo de acaso da carta garantida da Hora na oferta (CardOffer.roll recebe este, em "hour"). Separado do das ofertas.
var hour_rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Índice (nos andares dos dados) de quem está em cada posição.
var _origin: Array[int] = []


## Plano sem sorteio: os andares na ordem dos dados, todas as salas na composição A.
## É o que um TowerRun sem sorteio usa (testes e sondas).
static func plain(floor_ids: Array) -> RunPlan:
	var plan: RunPlan = RunPlan.new()
	for index: int in floor_ids.size():
		plan.floors.append(str(floor_ids[index]))
		plan.variants.append(0)
		plan._origin.append(index)
		plan.hours.append(&"")
	return plan


## O sorteio. floor_ids: os andares da torre na ordem dos dados. shuffle_groups: os
## grupos de índices que trocam de lugar ("tower.shuffle"). variant_counts: quantas
## variantes B cada andar dos dados tem (0 = só a A). hours_cfg: "tower.hours" (sem ele, nenhuma Hora). Puro: só a
## semente decide.
static func draw(floor_ids: Array, shuffle_groups: Array, variant_counts: Array, seed_value: int, hours_cfg: Dictionary = {}) -> RunPlan:
	var plan: RunPlan = plain(floor_ids)
	plan.seed_value = seed_value
	plan.drawn = true
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = stream_seed(seed_value, "plano")
	# 1) A ordem: Fisher-Yates dentro de cada grupo.
	for group_value: Variant in shuffle_groups:
		var group: Array[int] = _valid_group(group_value, floor_ids.size())
		for i: int in range(group.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var held: int = plan._origin[group[i]]
			plan._origin[group[i]] = plan._origin[group[j]]
			plan._origin[group[j]] = held
	# 2) A variante de cada sala, na ordem dos dados (um sorteio por sala, mesmo as
	# que não têm B: o fluxo não muda se uma sala ganhar uma variante).
	var variant_of_room: Array[int] = []
	for index: int in floor_ids.size():
		var count: int = int(variant_counts[index]) if index < variant_counts.size() else 0
		variant_of_room.append(rng.randi_range(0, maxi(count, 0)))
	for position: int in floor_ids.size():
		plan.floors[position] = str(floor_ids[plan._origin[position]])
		plan.variants[position] = variant_of_room[plan._origin[position]]
	plan.offers_rng.seed = stream_seed(seed_value, "ofertas")
	plan.door_rng.seed = stream_seed(seed_value, "porta")
	plan.hour_rng.seed = stream_seed(seed_value, "hora_oferta")
	plan.hours = _draw_hours(plan.floors, hours_cfg, seed_value)
	return plan


## O sorteio de uma torre de combat_rooms.json (o dicionário de GameData.tower):
## lê os andares, "shuffle" e quantas variantes cada sala tem.
static func for_tower(tower: Dictionary, seed_value: int) -> RunPlan:
	var floor_ids: Array = tower.get("floors", [])
	var counts: Array[int] = []
	for id: Variant in floor_ids:
		counts.append(variant_count(GameData.room(str(id))))
	return draw(floor_ids, tower.get("shuffle", []), counts, seed_value, tower.get("hours", {}))


## Quantas variantes B a sala tem (a lista "wave_variants").
static func variant_count(room_cfg: Dictionary) -> int:
	var list: Variant = room_cfg.get("wave_variants", [])
	return (list as Array).size() if list is Array else 0


## As ondas da sala na variante dada (0 = A: "waves"; 1 = a primeira de "wave_variants").
## Variante que não existe, ou uma que não é uma lista de ondas, cai na A.
static func waves_for(room_cfg: Dictionary, variant: int) -> Array:
	var base: Array = room_cfg.get("waves", [])
	var list: Variant = room_cfg.get("wave_variants", [])
	if variant <= 0 or not list is Array or variant > (list as Array).size():
		return base
	var entry: Variant = (list as Array)[variant - 1]
	return entry if entry is Array else base


## O fluxo de acaso que um andar usa (pontos de surgimento): um novo a cada chamada,
## sempre começando do mesmo ponto para o mesmo andar.
func spawn_rng(position: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = stream_seed(seed_value, "andar%d" % position)
	return rng


## A variante do andar na posição dada (0 = A). Fora da torre, 0.
func variant_at(position: int) -> int:
	return variants[position] if position >= 0 and position < variants.size() else 0


## A Hora do andar na posição dada (a partir de 0): o id, ou &"" sem Hora (ou fora da torre).
func hour_at(position: int) -> StringName:
	return hours[position] if position >= 0 and position < hours.size() else &""


## Os dados de uma Hora: a entrada dela em "list" de "tower.hours" (vazio se não existe). Uma cópia.
static func hour_cfg(hours_cfg: Dictionary, id: StringName) -> Dictionary:
	var list: Variant = hours_cfg.get("list", {})
	if id == &"" or not list is Dictionary:
		return {}
	var entry: Variant = (list as Dictionary).get(String(id), {})
	return (entry as Dictionary).duplicate(true) if entry is Dictionary else {}


## Verdadeiro se a ordem dos andares saiu diferente da dos dados.
func order_changed() -> bool:
	for position: int in _origin.size():
		if _origin[position] != position:
			return true
	return false


## Uma linha para o log: semente, ordem e variantes ("sala:variante" por andar).
func describe() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for position: int in floors.size():
		parts.append("%s:%s" % [floors[position], "A" if variants[position] <= 0 else char(65 + variants[position])])
	var line: String = "semente=%d andares=[%s]" % [seed_value, ", ".join(parts)]
	var shown: PackedStringArray = PackedStringArray()
	var any_hour: bool = false
	for id: StringName in hours:
		shown.append(String(id) if id != &"" else "-")
		any_hour = any_hour or id != &""
	if any_hour:
		line += " horas=[%s]" % ", ".join(shown)
	return line


## A semente de um fluxo: mistura (hash) a semente da tentativa com o nome do fluxo,
## para que sementes vizinhas (1, 2, 3) não deem fluxos parecidos.
static func stream_seed(seed_value: int, label: String) -> int:
	return hash([seed_value, label])


# As Horas do plano: uma por posição de "positions" (a partir de 1) que existe na torre e não é a arena do Vigia. Sem
# repetir (no_repeat): as Horas da lista, em ordem alfabética, são embaralhadas (Fisher-Yates) pelo fluxo "horas" e
# entregues às posições na ordem; com mais posições que Horas, as últimas ficam sem. Desligado ou sem dados: nenhuma.
static func _draw_hours(floors: Array[String], hours_cfg: Dictionary, seed_value: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for i: int in floors.size():
		result.append(&"")
	var list: Variant = hours_cfg.get("list", {})
	var positions: Variant = hours_cfg.get("positions", [])
	if not bool(hours_cfg.get("enabled", true)) or not list is Dictionary or not positions is Array:
		return result
	var ids: Array[String] = []
	for key: Variant in (list as Dictionary).keys():
		ids.append(str(key))
	ids.sort()
	if ids.is_empty() or (positions as Array).is_empty():
		return result
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = stream_seed(seed_value, "horas")
	var bag: Array[String] = ids.duplicate()
	for i: int in range(bag.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var held: String = bag[i]
		bag[i] = bag[j]
		bag[j] = held
	var no_repeat: bool = bool(hours_cfg.get("no_repeat", true))
	var next: int = 0
	for value: Variant in (positions as Array):
		var index: int = int(value) - 1
		if index < 0 or index >= floors.size() or _is_boss_floor(floors[index]):
			continue
		if no_repeat:
			if next >= bag.size():
				break
			result[index] = StringName(bag[next])
			next += 1
		else:
			result[index] = StringName(ids[rng.randi_range(0, ids.size() - 1)])
	return result


# A arena do Vigia (kind "mostrador") nunca tem Hora.
static func _is_boss_floor(room_id: String) -> bool:
	return str(GameData.room(room_id).get("kind", "")) == "mostrador"


# Os índices do grupo que existem na torre, sem repetir (a torre do salão tem 2 andares;
# "tower.shuffle" pode citar índices que ela não tem).
static func _valid_group(value: Variant, floor_count: int) -> Array[int]:
	var result: Array[int] = []
	if not value is Array:
		return result
	for item: Variant in (value as Array):
		var index: int = int(item)
		if index >= 0 and index < floor_count and not index in result:
			result.append(index)
	return result
