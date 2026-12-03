class_name CardArt
extends RefCounted
## Os arquivos de arte das cartas (design/direcao-de-arte.md, "Moldura das cartas"; design/cartas-arte.md):
## moldura 480x720, faixa, ícones de naipe (96) e de vaga (64), pino de nível (24) e a ilustração
## ui_carta_arte_<id>_392x256.png. Quem desenha a carta (a tela de oferta e as vagas do HUD) pede aqui.
## A ilustração é opcional: sem arquivo, illustration() devolve null e a tela mostra a placa com o ícone do naipe.
## O dono é o [2] Programador de UI e HUD.

const DIR: String = "res://assets/art/ui/"
const CARD_SIZE: Vector2 = Vector2(480.0, 720.0)
## Onde a ilustração fica atrás da base e quanto mede a janela visível (zonas medidas na moldura).
const ART_AT: Vector2 = Vector2(44.0, 83.0)
const ART_SIZE: Vector2 = Vector2(392.0, 256.0)
const WINDOW_AT: Vector2 = Vector2(52.0, 91.0)
const WINDOW_SIZE: Vector2 = Vector2(376.0, 240.0)
const SUIT_CENTER: Vector2 = Vector2(80.0, 110.0)
const SUIT_SIZE: float = 72.0
const SLOT_CENTER: Vector2 = Vector2(407.0, 110.0)
const SLOT_SIZE: float = 46.0
const TITLE_RECT: Rect2 = Rect2(70.0, 356.0, 340.0, 46.0)
const PIP_CENTERS: Array[Vector2] = [Vector2(173.0, 433.0), Vector2(239.0, 433.0), Vector2(304.0, 433.0)]
const PIP_SIZE: float = 32.0
const DESC_RECT: Rect2 = Rect2(52.0, 470.0, 375.0, 153.0)

## Pasta extra (caminho absoluto de disco, não res://) onde procurar ilustração que ainda não foi aprovada
## para assets/art/ui/ (a pasta prova-cartas tem .gdignore e a Godot não importa). Só as fotos de prova usam;
## no jogo fica vazia.
static var extra_dir: String = ""

static var _cache: Dictionary = {}
static var _hud_cfg: Dictionary = {}
## Padrões do bloco "cartas" > "hud" de assets/data/vfx_jam.json (do Artista Técnico); o arquivo manda se tiver o bloco.
const HUD_DEFAULTS: Dictionary = {"vaga_acende_s": 0.35, "vaga_alfa": 0.55, "carta_brilho_s": 0.45, "carta_brilho_px": 14.0}


## O ícone do naipe (96x96, branco; a engine pinta). Null se o naipe não for um dos 4.
static func suit_icon(suit_id: String) -> Texture2D:
	if not Palette.SUIT_IDS.has(suit_id):
		return null
	return _load("%sui_carta_naipe_%s_96.png" % [DIR, suit_id])


## O ícone da vaga (64x64, branco): slot_pt é "ataque", "especial" ou "esquiva" (o do cards.json).
static func slot_icon(slot_pt: String) -> Texture2D:
	return _load("%sui_carta_vaga_%s_64.png" % [DIR, slot_pt])


static func frame_base() -> Texture2D:
	return _load(DIR + "ui_carta_moldura_base_480x720.png")


static func frame_band() -> Texture2D:
	return _load(DIR + "ui_carta_moldura_faixa_480x720.png")


static func pip() -> Texture2D:
	return _load(DIR + "ui_carta_nivel_pino_24.png")


## A ilustração 392x256 da carta com esse id (ex.: "eco_especial"), ou null se o arquivo não existir.
static func illustration(card_id: String) -> Texture2D:
	var name: String = "ui_carta_arte_%s_392x256.png" % card_id
	var texture: Texture2D = _load(DIR + name, false)
	if texture == null and extra_dir != "":
		texture = _load_disk(extra_dir.path_join(name))
	return texture


## Os naipes de uma carta: o "suits" do cards.json (combo, 2 naipes) ou o "suit" (1 naipe).
static func suits_of_cfg(cfg: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var list: Variant = cfg.get("suits", null)
	if list is Array:
		for entry: Variant in list:
			found.append(str(entry))
	if found.is_empty() and str(cfg.get("suit", "")) != "":
		found.append(str(cfg.get("suit", "")))
	return found


static func clear_cache() -> void:
	_cache.clear()
	_hud_cfg = {}


## Tempo e força da vaga que acende e do brilho da carta escolhida (vfx_jam.json, "cartas" > "hud"; sem o bloco, os padrões).
static func hud_cfg() -> Dictionary:
	if _hud_cfg.is_empty():
		var found: Dictionary = {}
		var vfx: Dictionary = GameData.load_json("res://assets/data/vfx_jam.json")
		var cards: Variant = vfx.get("cartas", {})
		if cards is Dictionary and (cards as Dictionary).get("hud", null) is Dictionary:
			found = (cards as Dictionary)["hud"]
		_hud_cfg = HUD_DEFAULTS.duplicate()
		_hud_cfg.merge(found, true)
	return _hud_cfg


static func _load(path: String, warn: bool = true) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var texture: Texture2D = null
	if ResourceLoader.exists(path):
		texture = load(path) as Texture2D
	elif warn:
		push_warning("CardArt: arte de carta ausente: %s" % path)
	if texture != null:
		_cache[path] = texture
	return texture


static func _load_disk(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var texture: Texture2D = null
	if FileAccess.file_exists(path):
		var image: Image = Image.load_from_file(path)
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	if texture != null:
		_cache[path] = texture
	return texture
