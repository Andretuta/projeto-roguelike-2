extends CombatModifier
## Passo em Eco (eco_esquiva, Eco · Esquiva): ao começar a esquiva, agenda um golpe circular no
## ponto de partida (origin), delay segundos depois, com raio, dano (por nível) e empurrão leve.
## O eco é is_echo: não dispara cartas, não cancela o aviso do inimigo nem aplica estado. Na Hora
## Parada não agenda eco. Números em cards.json.

var _delay: float = 0.0
var _radius: float = 0.0
var _damage: float = 0.0
var _knockback: float = 0.0
var _cancels_telegraph: bool = false


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var damages: Array = cfg.get("damage", [0.0])
	_delay = float(cfg.get("delay", 0.0))
	_radius = float(cfg.get("radius", 0.0))
	_damage = float(damages[mini(index, damages.size() - 1)])
	_knockback = float(cfg.get("knockback", 0.0))
	_cancels_telegraph = bool(cfg.get("cancels_telegraph", false))


func on_dodge_started(hero: Hero, origin: Vector2, direction: Vector2) -> void:
	if hero.world == null:
		return
	if hero.world.time_stop != null and hero.world.time_stop.is_stopped():
		return
	var echo: Strike = Strike.new()
	echo.kind = Strike.KIND_DODGE
	echo.shape = Strike.Shape.CIRCLE
	echo.origin = origin
	echo.direction = direction
	echo.reach = _radius
	echo.damage = _damage
	echo.knockback = _knockback
	echo.cancels_telegraph = _cancels_telegraph
	echo.is_echo = true
	echo.source = hero
	echo.card_id = card_id
	hero.world.schedule_strike(_delay, echo, true)
