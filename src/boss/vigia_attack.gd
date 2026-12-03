class_name VigiaAttack
extends RefCounted
## Um golpe do Vigia (A Varredura, B Pêndulo, C Badalada, D Estocada de Ponteiros) como dado:
## os tempos, as áreas e o desenho do aviso no chão. Os números vêm de assets/data/boss_vigia.json
## (cópia de design/versao-jam-dados.md, seção 4); nada é fixo aqui. O vermelho do aviso é da
## engine (regra de perigo): o desenho do corpo nunca mostra onde dói.
##
## A linha do tempo de um golpe, em segundos desde o começo do aviso:
##   [0, telegraph)                         aviso (a direção trava aim_lock antes do fim)
##   [telegraph, telegraph + strike_total)  golpe (os acertos caem dentro dele)
##   [.., + recovery)                       brecha
## Em D o "aviso" é o do primeiro círculo, e o golpe vai até o último círculo bater.

const SWEEP: String = "A"
const PENDULUM: String = "B"
const BELL: String = "C"
const STAB: String = "D"

var letter: String = ""
var attack_name: String = ""
var shape: String = ""
var telegraph: float = 0.0
var aim_lock: float = 0.0
var strike_time: float = 0.0
var recovery: float = 0.0
## Distância máxima do herói ao corpo para o golpe poder ser escolhido; INF = sempre.
var needs_within: float = INF
var damage: float = 0.0
var radius: float = 0.0
var arc_degrees: float = 0.0
## Acertos do setor: cada um {"at": segundos depois do começo do golpe, "damage": dano}.
var hits: Array[Dictionary] = []
var ring_width: float = 1.0
var ring_speed: float = 1.0
var ring_max_radius: float = 1.0
var pulse_radius: float = 0.0
var count: int = 0
var interval: float = 0.0
## D: quantos segundos antes de cada círculo bater a lâmina começa a cair (o sinal circle_stab_falling; 0 = junto com a batida).
var stab_fall_s: float = 0.0


## Lê um golpe do dado (a entrada "A".."D" de "attacks").
static func from_data(attack_letter: String, data: Dictionary) -> VigiaAttack:
	var attack: VigiaAttack = VigiaAttack.new()
	attack.letter = attack_letter
	attack.attack_name = str(data.get("name", attack_letter))
	attack.shape = str(data.get("shape", ""))
	attack.telegraph = GameData.num(data, "telegraph")
	attack.aim_lock = GameData.num(data, "aim_lock")
	attack.strike_time = GameData.num(data, "strike_time")
	attack.recovery = GameData.num(data, "recovery")
	var within: Variant = data.get("needs_hero_within", null)
	attack.needs_within = float(within) if within != null else INF
	attack.damage = GameData.num(data, "damage")
	attack.radius = GameData.num(data, "radius")
	attack.arc_degrees = GameData.num(data, "arc_degrees")
	attack.ring_width = GameData.num(data, "ring_width", 1.0)
	attack.ring_speed = GameData.num(data, "ring_speed", 1.0)
	attack.ring_max_radius = GameData.num(data, "ring_max_radius", 1.0)
	attack.pulse_radius = GameData.num(data, "pulse_radius")
	attack.count = int(GameData.num(data, "count"))
	attack.interval = GameData.num(data, "interval")
	attack.stab_fall_s = GameData.num(data, "stab_fall_s")
	var listed: Array = data.get("hits", [])
	if listed.is_empty() and attack.shape == "sector":
		listed = [{"damage": attack.damage, "at": 0.0}]
	for entry: Variant in listed:
		attack.hits.append({"at": GameData.num(entry, "at"), "damage": GameData.num(entry, "damage")})
	return attack


## Dura o golpe (a fase ativa), em segundos. A: strike_time; B: do primeiro ao último acerto mais
## strike_time; C: o tempo do anel ir até a borda; D: do primeiro ao último círculo mais strike_time.
func strike_total() -> float:
	match shape:
		"ring":
			return ring_max_radius / maxf(ring_speed, 0.001)
		"circles":
			return float(maxi(count - 1, 0)) * interval + strike_time
		_:
			var last: float = 0.0
			for hit: Dictionary in hits:
				last = maxf(last, float(hit["at"]))
			return last + strike_time


## O golpe inteiro: aviso, golpe e brecha.
func total_time() -> float:
	return telegraph + strike_total() + recovery


## O herói a distance do corpo permite escolher este golpe?
func is_eligible(distance: float) -> bool:
	return distance <= needs_within


## O arco (A e B) do acerto hit_index, no chão, saindo do corpo.
func arc_strike(source: Actor, origin: Vector2, direction: Vector2, hit_index: int) -> Strike:
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ENEMY_MELEE
	strike.shape = Strike.Shape.ARC
	strike.source = source
	strike.origin = origin
	strike.direction = direction
	strike.reach = radius
	strike.arc_degrees = arc_degrees
	strike.damage = roundf(float(hits[hit_index]["damage"]))
	return strike


## O anel (C) com o raio de fora radius_now: a faixa de ring_width de largura.
## Quando prev_radius >= 0, estende o raio de dentro até prev_radius se o passo foi maior
## que ring_width, para um quadro lento não atravessar o herói sem acertar.
func ring_strike(source: Actor, origin: Vector2, radius_now: float, prev_radius: float = -1.0) -> Strike:
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ENEMY_MELEE
	strike.shape = Strike.Shape.RING
	strike.source = source
	strike.origin = origin
	strike.reach = radius_now
	var inner: float = maxf(0.0, radius_now - ring_width)
	if prev_radius >= 0.0:
		inner = minf(inner, prev_radius)
	strike.inner_reach = inner
	strike.damage = roundf(damage)
	return strike


## Um círculo (D) onde o herói estava.
func circle_strike(source: Actor, center: Vector2) -> Strike:
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ENEMY_MELEE
	strike.shape = Strike.Shape.CIRCLE
	strike.source = source
	strike.origin = center
	strike.reach = radius
	strike.damage = roundf(damage)
	return strike


## Quando o círculo i de D começa a ser avisado, desde o começo do golpe.
func circle_start(index: int) -> float:
	return float(index) * interval


## Quando o círculo i trava no chão (aim_lock antes de bater).
func circle_lock(index: int) -> float:
	return circle_start(index) + telegraph - aim_lock


## Quando o círculo i bate.
func circle_hit(index: int) -> float:
	return circle_start(index) + telegraph


## Quando a lâmina do círculo i começa a cair: stab_fall_s antes da batida (nunca antes do começo do aviso do círculo).
func circle_fall(index: int) -> float:
	return maxf(circle_hit(index) - stab_fall_s, circle_start(index))


## O raio de fora do anel, depois de seconds de golpe.
func ring_radius_at(seconds: float) -> float:
	return minf(maxf(seconds, 0.0) * ring_speed, ring_max_radius)


## Pontos na tela da área do aviso, para as paredes da frente abrirem buraco (A, B e C).
func warning_points(origin: Vector2, direction: Vector2) -> PackedVector2Array:
	match shape:
		"sector":
			return Iso.sector_points(origin, direction, radius, arc_degrees, 0.0, 8)
		"ring":
			return Iso.circle_points(origin, pulse_radius, 16)
		_:
			return PackedVector2Array()


## Desenha o aviso no chão. clock = segundos desde o começo do aviso; progress de 0 a 1 do aviso;
## circles = os círculos de D (cada um {"pos": Vector2, "locked": bool, "hit": bool}).
func draw_warning(canvas: CanvasItem, origin: Vector2, direction: Vector2, clock: float,
		locked: bool, blink_white: bool, circles: Array[Dictionary]) -> void:
	var progress: float = clampf(clock / maxf(telegraph, 0.001), 0.0, 1.0)
	var edge: Color = Palette.WHITE if locked and blink_white else Palette.DANGER
	match shape:
		"sector":
			GroundDraw.fill_sector(canvas, origin, direction, radius, arc_degrees,
					Palette.alpha(Palette.DANGER, 0.16))
			GroundDraw.fill_sector(canvas, origin, direction, radius * progress, arc_degrees,
					Palette.alpha(Palette.DANGER, 0.5))
			GroundDraw.outline_sector(canvas, origin, direction, radius, arc_degrees, edge,
					4.0 if locked else 3.0)
		"ring":
			# O círculo de pulse_radius pulsa no chão: é de onde o anel sai.
			var pulse: float = 0.5 + 0.5 * sin(clock * TAU * 3.0)
			GroundDraw.fill_circle(canvas, origin, pulse_radius * progress,
					Palette.alpha(Palette.DANGER, 0.25 + 0.3 * pulse))
			GroundDraw.outline_circle(canvas, origin, pulse_radius, edge, 3.0)
		"circles":
			draw_circles(canvas, circles, clock)


## Os círculos de D que já começaram e ainda não bateram (o que já bateu fica pelo clarão).
func draw_circles(canvas: CanvasItem, circles: Array[Dictionary], clock: float) -> void:
	for i: int in circles.size():
		var circle: Dictionary = circles[i]
		if bool(circle["hit"]) or clock < circle_start(i):
			continue
		var fill: float = clampf((clock - circle_start(i)) / maxf(telegraph, 0.001), 0.0, 1.0)
		var locked: bool = bool(circle["locked"])
		var at: Vector2 = circle["pos"]
		GroundDraw.fill_circle(canvas, at, radius, Palette.alpha(Palette.DANGER, 0.16))
		GroundDraw.fill_circle(canvas, at, radius * fill, Palette.alpha(Palette.DANGER, 0.5))
		GroundDraw.outline_circle(canvas, at, radius, Palette.WHITE if locked else Palette.DANGER,
				4.0 if locked else 3.0)


## Desenha o golpe saindo: o clarão do setor (A, B), o anel que cresce (C) e os círculos de D.
## fade de 1 (recém-saído) a 0.
func draw_strike(canvas: CanvasItem, origin: Vector2, direction: Vector2, clock: float,
		fade: float, circles: Array[Dictionary]) -> void:
	match shape:
		"sector":
			GroundDraw.fill_sector(canvas, origin, direction, radius, arc_degrees,
					Palette.alpha(Palette.DANGER, 0.85 * fade))
		"ring":
			var now: float = ring_radius_at(clock - telegraph)
			GroundDraw.fill_sector(canvas, origin, Vector2.RIGHT, now, 359.0,
					Palette.alpha(Palette.DANGER, 0.7), maxf(0.0, now - ring_width))
		"circles":
			draw_circles(canvas, circles, clock)
			for circle: Dictionary in circles:
				if bool(circle["hit"]) and float(circle.get("flash", 0.0)) > 0.0:
					GroundDraw.fill_circle(canvas, circle["pos"], radius,
							Palette.alpha(Palette.DANGER, 0.85 * clampf(float(circle["flash"]) / maxf(strike_time, 0.001), 0.0, 1.0)))
