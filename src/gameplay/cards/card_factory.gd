class_name CardFactory
extends RefCounted
## Dados e fábrica das cartas de poder (assets/data/cards.json). Nenhum número de carta
## fica no código: quem precisa de um número pede aqui e lê o JSON.
##
## make(id, nível) devolve a subclasse da carta (mods/card_<nome>.gd) já com os números
## do nível. Id desconhecido, ou carta sem script, dá push_error e null.

const DATA_PATH: String = "res://assets/data/cards.json"
const MODS_DIR: String = "res://src/gameplay/cards/mods/"
## O nome da 4ª vaga nos dados ("slot" de um combo em cards.json); em "slot_names" ele vira CombatModifier.SLOT_COMBO.
const COMBO_SLOT_NAME: String = "combo"

static var _data: Dictionary = {}


## Dados completos de cards.json (lidos uma vez).
static func data() -> Dictionary:
	if _data.is_empty():
		_data = GameData.load_json(DATA_PATH)
	return _data


## Esquece o cache (testes que trocam o arquivo).
static func reload() -> void:
	_data = {}


static func max_level() -> int:
	return int(data().get("max_level", 3))


static func offer_cfg() -> Dictionary:
	return data().get("offer", {})


## Ids das cartas comuns (as 12: 4 naipes x 3 vagas), em ordem alfabética (ordem estável para o sorteio). Os
## combos da 4ª vaga NÃO entram aqui: ver combo_ids() e all_ids(). Assim, trazer combos para os dados não muda
## nada de quem sorteia ou lista as cartas comuns.
## Ordena pelo texto: StringName.sort() ordena pelo endereço na memória, que muda de uma
## execução para a outra, e quebraria a semente (mesma semente, mesma oferta).
static func ids() -> Array[StringName]:
	return _sorted_ids(false)


## Ids dos combos (cartas da 4ª vaga: "slot": "combo" em cards.json), em ordem alfabética.
static func combo_ids() -> Array[StringName]:
	return _sorted_ids(true)


## Todas as cartas: as comuns e os combos.
static func all_ids() -> Array[StringName]:
	var list: Array[StringName] = ids()
	list.append_array(combo_ids())
	return list


# Os ids em ordem alfabética: só os combos (combos = true) ou só as comuns.
static func _sorted_ids(combos: bool) -> Array[StringName]:
	var names: Array[String] = []
	var cards: Dictionary = data().get("cards", {})
	for key: Variant in cards.keys():
		var cfg: Dictionary = cards[key]
		if (str(cfg.get("slot", "")) == COMBO_SLOT_NAME) == combos:
			names.append(str(key))
	names.sort()
	var list: Array[StringName] = []
	for name: String in names:
		list.append(StringName(name))
	return list


## Verdadeiro se a carta é um combo (vai na 4ª vaga).
static func is_combo(id: StringName) -> bool:
	return str(card_cfg(id).get("slot", "")) == COMBO_SLOT_NAME


## Dados de uma carta (dicionário vazio se o id não existe).
static func card_cfg(id: StringName) -> Dictionary:
	var cards: Dictionary = data().get("cards", {})
	return cards.get(String(id), {})


static func has_card(id: StringName) -> bool:
	return not card_cfg(id).is_empty()


## Vaga da engine da carta: CombatModifier.SLOT_ATTACK, SLOT_SPECIAL ou SLOT_DODGE.
## Vaga desconhecida ou carta inexistente: &"".
static func slot_of(id: StringName) -> StringName:
	var cfg: Dictionary = card_cfg(id)
	if cfg.is_empty():
		return &""
	var names: Dictionary = data().get("slot_names", {})
	return StringName(names.get(str(cfg.get("slot", "")), ""))


## Naipe da carta (pressa, ferrugem, eco, pausa), &"" se não existe.
static func suit_of(id: StringName) -> StringName:
	return StringName(card_cfg(id).get("suit", ""))


## Os naipes da carta: o naipe dela (comuns) ou os 2 naipes do combo ("suits" em cards.json). Vazio se não existe.
static func suits_of(id: StringName) -> Array[StringName]:
	var cfg: Dictionary = card_cfg(id)
	var list: Array[StringName] = []
	var listed: Variant = cfg.get("suits", [])
	if listed is Array:
		for suit: Variant in (listed as Array):
			list.append(StringName(str(suit)))
	if list.is_empty() and str(cfg.get("suit", "")) != "":
		list.append(StringName(str(cfg["suit"])))
	return list


## Monta a carta no nível dado (1 a max_level). Ver a classe no topo.
static func make(id: StringName, level: int) -> CombatModifier:
	var cfg: Dictionary = card_cfg(id)
	if cfg.is_empty():
		push_error("CardFactory: carta desconhecida '%s'." % id)
		return null
	var mod_name: String = str(cfg.get("mod", ""))
	# "mod" é o nome do script em MODS_DIR; um caminho res:// inteiro também vale (cartas de teste).
	var path: String = mod_name if mod_name.begins_with("res://") else MODS_DIR + mod_name + ".gd"
	if mod_name == "" or not ResourceLoader.exists(path):
		push_error("CardFactory: a carta '%s' ainda não tem script (%s)." % [id, path])
		return null
	var script: GDScript = load(path)
	var modifier: Variant = script.new()  # subclasse, com setup(nível, cfg)
	modifier.setup(clampi(level, 1, max_level()), cfg)
	modifier.card_id = id
	return modifier as CombatModifier
