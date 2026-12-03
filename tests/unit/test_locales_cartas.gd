extends GutTest
## Cada carta de assets/data/cards.json tem nome (name_key) e uma descrição por nível
## (name_key + ".desc.N", N até max_level), em pt e en, nas tabelas de locales/. Sem isso a
## tela mostra o código da chave no lugar do texto. Lê os CSV direto (a tradução importada
## não lista as chaves). Também confere os textos de oferta e vagas e os combos.

const CARDS_PATH: String = "res://assets/data/cards.json"
const LOCALES: Array[String] = ["res://locales/ui.csv", "res://locales/narrativa.csv", "res://locales/combate.csv"]
## Chaves de tela da oferta, das vagas e dos combos (nome fixo, sem nível).
const FIXED_KEYS: Array[String] = [
	"oferta.titulo", "oferta.dica", "oferta.tipo.nova", "oferta.tipo.melhoria", "oferta.tipo.troca",
	"oferta.nivel", "oferta.troca_de", "oferta.na_hora", "oferta.porta.titulo",
	"vaga.ataque", "vaga.especial", "vaga.esquiva", "vaga.vazia", "vaga.nivel", "vaga.combo", "vaga.combo_inativo",
	"naipe.pressa", "naipe.ferrugem", "naipe.eco", "naipe.pausa",
	"hud.relogio",
]
## Combos da 4ª vaga: nome e um texto (sem níveis).
const COMBO_KEYS: Array[String] = ["combo.estilhaco", "combo.tempo_guardado", "combo.pos_imagem", "combo.friccao"]


func test_every_card_in_cards_json_has_a_name_and_a_line_per_level() -> void:
	var cards: Dictionary = _read_cards()
	var table: Dictionary = _read_tables()
	var max_level: int = int(cards.get("max_level", 3))
	var missing: Array[String] = []
	for card_id: String in cards.get("cards", {}):
		var card: Dictionary = cards["cards"][card_id]
		var name_key: String = str(card.get("name_key", ""))
		if not _has_both(table, name_key):
			missing.append(name_key)
		# Combo: nível único, só a linha .desc.1.
		var top_level: int = 1 if str(card.get("slot", "")) == "combo" else max_level
		for level: int in range(1, top_level + 1):
			var desc_key: String = "%s.desc.%d" % [name_key, level]
			if not _has_both(table, desc_key):
				missing.append(desc_key)
	assert_eq(missing, [] as Array[String], "toda carta de cards.json tem nome e descrição por nível em pt e en")


func test_fixed_offer_vacancy_and_naipe_keys_exist_in_pt_and_en() -> void:
	var table: Dictionary = _read_tables()
	var missing: Array[String] = []
	for key: String in FIXED_KEYS + COMBO_KEYS:
		if not _has_both(table, key):
			missing.append(key)
	assert_eq(missing, [] as Array[String], "oferta, vagas, naipes e combos têm pt e en")


func test_each_combo_has_a_line() -> void:
	var table: Dictionary = _read_tables()
	var missing: Array[String] = []
	for combo: String in COMBO_KEYS:
		if not _has_both(table, combo + ".desc.1"):
			missing.append(combo + ".desc.1")
	assert_eq(missing, [] as Array[String], "cada combo tem a linha de efeito em pt e en")


func _has_both(table: Dictionary, key: String) -> bool:
	var row: Array = table.get(key, [])
	return row.size() >= 2 and str(row[0]).strip_edges() != "" and str(row[1]).strip_edges() != ""


func _read_cards() -> Dictionary:
	var file: FileAccess = FileAccess.open(CARDS_PATH, FileAccess.READ)
	assert_not_null(file, CARDS_PATH)
	if file == null:
		return {}
	var data: Variant = JSON.parse_string(file.get_as_text())
	assert_true(data is Dictionary, "cards.json lê como objeto")
	return data as Dictionary if data is Dictionary else {}


# chave -> [pt, en], lido direto dos CSV.
func _read_tables() -> Dictionary:
	var table: Dictionary = {}
	for path: String in LOCALES:
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		assert_not_null(file, path)
		if file == null:
			continue
		var header: PackedStringArray = file.get_csv_line()
		var pt_at: int = header.find("pt")
		var en_at: int = header.find("en")
		while not file.eof_reached():
			var row: PackedStringArray = file.get_csv_line()
			if row.size() <= maxi(pt_at, en_at) or row[0] == "":
				continue
			table[row[0]] = [row[pt_at], row[en_at]]
	return table
