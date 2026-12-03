extends SceneTree
## Medida (não é teste): quanto os golpes e a esquiva do herói duram quando a simulação anda a 30, 60, 120 e 144
## passos por segundo. O jogo anda com o passo da tela (CombatWorld._process, no máximo 1/30 s); o
## combat_sim_check anda a 120 por segundo, que divide bem os tempos dos dados e esconde a diferença.
## Criado pelo Programador Líder em 01/12/2026 para conferir o achado 2 da revisão de hero.gd
## (production/qa/revisao-codigo/hero-golpes-2026-12-01.md). Sem janela. Rodar, na raiz do projeto:
##   godot --headless --path . -s res://tests/playtest/medida_golpes_por_qps.gd -- --sem-salvar
## Imprime uma tabela; sai com 0.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const RATES: Array[int] = [30, 60, 120, 144]


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.move = current.move
		next.aim = current.aim
		next.attack_held = current.attack_held
		return current


var _room: CombatRoom = null
var _input: FakeInput = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var hero_cfg: Dictionary = GameData.load_json(GameData.HERO_PATH)
	var attack: Dictionary = hero_cfg["attack"]
	var step1: Dictionary = (attack["steps"] as Array)[0]
	var windup: float = GameData.num(step1, "windup")
	var active: float = GameData.num(step1, "active")
	print("Dados: golpe 1 = %.3f s (preparo %.2f, ativo %.2f, recuperação %.2f); combo de 3 = %.3f s; esquiva %.2f s, invencível %.2f s" % [
			windup + active + GameData.num(step1, "recovery"), windup, active, GameData.num(step1, "recovery"),
			_combo_seconds(attack), GameData.num(hero_cfg["dodge"], "duration"), GameData.num(hero_cfg["dodge"], "invulnerable_time")])
	print("qps | combo de 3 golpes | golpe 1 | janela ativa do golpe 1 | esquiva | invencível na esquiva")
	for rate: int in RATES:
		var step: float = 1.0 / float(rate)
		var swings: Dictionary = _measure_swings(step, windup, active)
		var dodge: Dictionary = _measure_dodge(step)
		print("%3d | %.4f s | %.4f s | %.4f s (%d passos) | %.4f s | %.4f s (%d passos)" % [
				rate, swings["combo"], swings["swing1"], swings["active_time"], swings["active_ticks"],
				dodge["duration"], dodge["invulnerable"], dodge["invulnerable_ticks"]])
	quit(0)


func _combo_seconds(attack: Dictionary) -> float:
	var total: float = 0.0
	for step_cfg: Variant in attack["steps"]:
		var cfg: Dictionary = step_cfg
		total += GameData.num(cfg, "windup") + GameData.num(cfg, "active") + GameData.num(cfg, "recovery")
	return total


func _new_room() -> Hero:
	if _room != null and is_instance_valid(_room):
		_room.free()
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(TEST_ROOM, {})
	root.add_child(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	var hero: Hero = _room.hero
	hero.max_health = 100000.0
	hero.health = 100000.0
	return hero


# Botão de ataque segurado: o passo em que cada golpe começa dá a duração do golpe e do combo.
func _measure_swings(step: float, _windup: float, _active: float) -> Dictionary:
	var hero: Hero = _new_room()
	var starts: Array[int] = []
	var tick: Array[int] = [0]
	hero.attack_started.connect(func(_index: int) -> void: starts.append(tick[0]))
	_input.next.aim = Vector2.RIGHT
	_input.next.attack_held = true
	var active_ticks: int = 0
	while starts.size() < 4 and tick[0] < 4000:
		var swing: int = starts.size()
		_room.world.step(step)
		# is_strike_active(): o golpe checou alvos neste passo (a conta direta no hero.gd, com a folga de 1e-6;
		# comparar windup + active na mão erra por 1 passo: 0,07 + 0,08 dá 0,15000000000000002 em float).
		if swing == 1 and starts.size() == 1 and hero.is_strike_active():
			active_ticks += 1
		tick[0] += 1
	return {
		"combo": float(starts[3] - starts[0]) * step if starts.size() >= 4 else -1.0,
		"swing1": float(starts[1] - starts[0]) * step if starts.size() >= 2 else -1.0,
		"active_ticks": active_ticks,
		"active_time": float(active_ticks) * step,
	}


# Esquiva dada parado: quantos passos até o herói voltar a ser livre e quantos ele fica invulnerável.
func _measure_dodge(step: float) -> Dictionary:
	var hero: Hero = _new_room()
	_input.next.aim = Vector2.RIGHT
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	var ticks: int = 0
	var invulnerable: int = 0
	var dodging: bool = false
	while ticks < 4000:
		_room.world.step(step)
		ticks += 1
		if hero.state == Hero.State.DODGE:
			dodging = true
			if hero.is_invulnerable():
				invulnerable += 1
		elif dodging:
			break
	return {"duration": float(ticks) * step, "invulnerable": float(invulnerable) * step, "invulnerable_ticks": invulnerable}
