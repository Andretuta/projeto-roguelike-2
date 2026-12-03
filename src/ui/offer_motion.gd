class_name OfferMotion
extends RefCounted
## As contas do movimento da tela de oferta de cartas (assets/data/ui_oferta_cartas.json): curvas de suavização, a queda em
## leque com mola, a virada (escala em x), o voo da luz e a duração de cada fase. Só contas: quem põe nos nós é a
## CardOfferScreen. O dono é o [2] Programador de UI e HUD.

const CFG_PATH: String = "res://assets/data/ui_oferta_cartas.json"

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = GameData.load_json(CFG_PATH)
	return _cfg


static func clear_cache() -> void:
	_cfg = {}


static func block(name: String) -> Dictionary:
	var found: Variant = cfg().get(name, {})
	return found if found is Dictionary else {}


static func num(block_name: String, key: String, fallback: float) -> float:
	return GameData.num(block(block_name), key, fallback)


## O bloco está ligado (a chave "ligado")? Sem a chave, ligado.
static func enabled(block_name: String) -> bool:
	return bool(block(block_name).get("ligado", true))


static func ease_out(t: float) -> float:
	var k: float = 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - k * k * k


static func ease_in(t: float) -> float:
	var k: float = clampf(t, 0.0, 1.0)
	return k * k * k


## Entrada suave mais curta (quadrática): o voo da luz acelera sem se arrastar no começo.
static func ease_in_quad(t: float) -> float:
	var k: float = clampf(t, 0.0, 1.0)
	return k * k


static func smooth(t: float) -> float:
	var k: float = clampf(t, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## Saída suave com uma mola: passa um pouco de 1 e volta (overshoot de 'spring' = 0,10 vira cerca de 10%).
static func ease_out_spring(t: float, spring: float) -> float:
	var k: float = clampf(t, 0.0, 1.0)
	if spring <= 0.0:
		return ease_out(k)
	var s: float = spring * 17.0158
	return 1.0 + (s + 1.0) * pow(k - 1.0, 3.0) + s * pow(k - 1.0, 2.0)


## A escala em x da carta durante a virada: 1 (de frente) > 0 (de lado) > 1, com u de 0 a 1. A face troca em u = 0,5.
static func flip_scale(u: float) -> float:
	return absf(cos(PI * smooth(u)))


## Verdadeiro quando a face (e não o verso) está virada para o jogador.
static func face_up(u: float) -> bool:
	return u >= 0.5


## Ponto da curva de Bézier de 2º grau de a a b, com o ponto de controle c, em t (0 a 1).
static func curve(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	var k: float = clampf(t, 0.0, 1.0)
	return a * pow(1.0 - k, 2.0) + c * (2.0 * (1.0 - k) * k) + b * (k * k)


## Quando a virada da carta de índice index acaba (segundos depois de abrir), com a entrada ligada ou não.
static func flip_end(index: int) -> float:
	return num("virada", "comeca_s", 0.3) + float(index) * num("virada", "intervalo_s", 0.15) + num("virada", "duracao_s", 0.28)


## Quando a última carta (de count) termina de aparecer, em segundos: 0 com a entrada e a virada desligadas.
static func intro_seconds(count: int) -> float:
	var total: float = 0.0
	if enabled("entrada"):
		total = maxf(total, num("entrada", "cai_s", 0.35) + float(maxi(0, count - 1)) * num("entrada", "escalona_s", 0.09))
	if enabled("virada") and count > 0:
		total = maxf(total, flip_end(count - 1))
	return total


## Da escolha até a luz chegar no herói, em segundos.
static func pick_seconds() -> float:
	return num("escolha", "encolhe_s", 0.2) + num("escolha", "voo_s", 0.45)
