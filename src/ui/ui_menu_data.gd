class_name UiMenuData
extends RefCounted
## Os números e a arte do menu animado, da tela de carregamento e das telas de fim de run
## (assets/data/ui_menu.json; [2] Programador Líder, 02/12/2026). Nada de número no código das telas: elas leem daqui.
## Cada bloco do arquivo tem a chave "enabled": falso volta ao que havia antes.

const DATA_PATH: String = "res://assets/data/ui_menu.json"
const VIEW: Vector2 = Vector2(1920.0, 1080.0)


## O bloco do arquivo ("titulo", "carga" ou "fim"); {} se não existe.
static func section(section_id: String) -> Dictionary:
	var all: Dictionary = GameData.load_json(DATA_PATH)
	var value: Variant = all.get(section_id, {})
	if value is Dictionary:
		var block: Dictionary = value
		return block
	return {}


## O bloco está ligado (sem a chave "enabled" vale ligado; sem o bloco, desligado).
static func is_on(cfg: Dictionary) -> bool:
	return not cfg.is_empty() and bool(cfg.get("enabled", true))


## Subdicionário (ou {} se não é um).
static func sub(cfg: Dictionary, key: String) -> Dictionary:
	var value: Variant = cfg.get(key, {})
	if value is Dictionary:
		var block: Dictionary = value
		return block
	return {}


## Lista de dicionários (ou [] se não é uma lista).
static func entries(cfg: Dictionary, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var value: Variant = cfg.get(key, [])
	if value is Array:
		var items: Array = value
		for item: Variant in items:
			if item is Dictionary:
				var entry: Dictionary = item
				out.append(entry)
	return out


## Cor em hexadecimal sem "#" (ou o valor padrão se a chave falta ou não é cor).
static func color(cfg: Dictionary, key: String, fallback: Color) -> Color:
	var raw: String = str(cfg.get(key, ""))
	if raw == "":
		return fallback
	return Color.from_string(raw, fallback)


## A primeira textura que existe: a arte do Ilustrador ou a reserva. null se nenhuma existe.
static func texture(primary: String, reserve: String = "") -> Texture2D:
	for path: String in [primary, reserve]:
		if path != "" and ResourceLoader.exists(path):
			var loaded: Texture2D = load(path) as Texture2D
			if loaded != null:
				return loaded
	return null


## Verdadeiro se a arte do Ilustrador (e não a reserva) já está no jogo.
static func has_art(path: String) -> bool:
	return path != "" and ResourceLoader.exists(path)


## Uma bolinha macia (branco com borda transparente), para faíscas e brilhos.
static func soft_dot(size_px: int = 16) -> Texture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture_2d: GradientTexture2D = GradientTexture2D.new()
	texture_2d.gradient = gradient
	texture_2d.fill = GradientTexture2D.FILL_RADIAL
	texture_2d.fill_from = Vector2(0.5, 0.5)
	texture_2d.fill_to = Vector2(1.0, 0.5)
	texture_2d.width = size_px
	texture_2d.height = size_px
	return texture_2d


## Salto com no máximo ~10% de mola (o "easeOutBack" suave): x de 0 a 1.
static func ease_out_spring(x: float) -> float:
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	var u: float = clampf(x, 0.0, 1.0) - 1.0
	return 1.0 + c3 * u * u * u + c1 * u * u
