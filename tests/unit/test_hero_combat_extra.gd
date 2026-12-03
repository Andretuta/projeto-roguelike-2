extends GutTest
## Rede de testes de regressão do combate do herói (01/12/2026):
## emenda ataque <-> especial, mira entre golpes encadeados, cancelamento do especial
## pela esquiva (preparo e ativo), limite de borda no impulso do especial, combo a
## 144 qps e 60 qps sem acerto duplo, e mira pelo movimento quando o analógico está zerado.

const STEP: float = 1.0 / 120.0
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ENEMY_DUMMY_HEALTH: float = 100000.0
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}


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
var _hero: Hero = null
var _sprite: ActorSprite = null
var _enemies_cfg: Dictionary = {}
var _clock: float = 0.0
var _names: Array[String] = []
var _started: Array[int] = []


func before_each() -> void:
	_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_hero = _room.hero
	_hero.max_health = ENEMY_DUMMY_HEALTH
	_hero.health = ENEMY_DUMMY_HEALTH
	_sprite = _hero.get_node_or_null(^"Sprite") as ActorSprite
	_clock = 0.0
	_names.clear()
	_started.clear()
	_hero.attack_started.connect(func(index: int) -> void: _started.append(index))
	_input.next.aim = Vector2.RIGHT


func _play(seconds: float, events: Array = [], step_dt: float = STEP) -> void:
	var pending: Array = events.duplicate()
	var end: float = _clock + seconds
	while _clock < end - 0.0001:
		while not pending.is_empty() and _clock >= float(pending[0][0]) - 0.0001:
			(pending[0][1] as Callable).call()
			pending.pop_front()
		_room.world.step(step_dt)
		_clock += step_dt
		if _sprite != null:
			_names.append(_sprite.animation_name())


func _dedupe(names: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for item: String in names:
		if result.is_empty() or result[-1] != item:
			result.append(item)
	return result


func _spawn(id: String, at: Vector2, health: float = -1.0, spawn_delay: float = 0.0,
		overrides: Dictionary = {}) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all[id], overrides)
	if health > 0.0:
		cfg["max_health"] = health
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(id), cfg, spawn_delay)
	_room.world.add_enemy(enemy, at)
	return enemy


# ------------------------------------------------------------------ 1) Emenda ataque <-> especial

func test_buffered_special_chains_after_attack_without_idle() -> void:
	if _sprite == null:
		pending("o herói não tem ActorSprite carregado")
		return
	_input.next.attack_pressed = true
	_play(0.95, [[0.22, func() -> void: _input.next.special_pressed = true]])
	assert_eq(_dedupe(_names), ["ataque1", "especial", "idle"] as Array[String],
			"clicar especial nos últimos 0,10 s do ataque1 emenda ataque1 -> especial sem idle (%s)" % str(_dedupe(_names)))


func test_buffered_attack_chains_after_special_without_idle() -> void:
	if _sprite == null:
		pending("o herói não tem ActorSprite carregado")
		return
	_input.next.special_pressed = true
	_play(0.95, [[0.47, func() -> void: _input.next.attack_pressed = true]])
	assert_eq(_dedupe(_names), ["especial", "ataque1", "idle"] as Array[String],
			"clicar ataque nos últimos 0,10 s do especial emenda especial -> ataque1 sem idle (%s)" % str(_dedupe(_names)))


# ------------------------------------------------------------------ 2) Mira entre golpes encadeados

func test_aim_updates_hero_facing_at_start_of_chained_attack_two() -> void:
	var facing_on_start: Dictionary = {}
	_hero.attack_started.connect(func(index: int) -> void: facing_on_start[index] = _hero.facing)
	_input.next.aim = Vector2.RIGHT
	_input.next.attack_held = true
	_play(0.42, [[0.15, func() -> void: _input.next.aim = Vector2.LEFT]])
	_input.next.attack_held = false
	assert_true(facing_on_start.has(0) and facing_on_start.has(1),
			"o combo segurado disparou golpe 1 e golpe 2 (%s)" % str(_started))
	assert_true((facing_on_start[0] as Vector2).is_equal_approx(Vector2.RIGHT),
			"golpe 1 começou olhando para a direita (%s)" % str(facing_on_start.get(0)))
	assert_true((facing_on_start[1] as Vector2).is_equal_approx(Vector2.LEFT),
			"no começo do golpe 2 hero.facing segue a mira nova LEFT (%s)" % str(facing_on_start.get(1)))


# ------------------------------------------------------------------ 3) Esquiva cancela especial

func test_dodge_cancels_special_during_windup_consumes_cooldown_and_deals_no_damage() -> void:
	var dummy: Enemy = _spawn("corda_curta", _hero.ground_pos + Vector2(1.2, 0.0), ENEMY_DUMMY_HEALTH, 9999.0)
	_input.next.special_pressed = true
	_play(0.10)
	assert_eq(_hero.state, Hero.State.SPECIAL, "aos 0,10 s o herói ainda está no preparo do especial")
	_input.next.dodge_pressed = true
	_play(0.02)
	assert_eq(_hero.state, Hero.State.DODGE, "esquiva no preparo (0,10 s) cancela o especial e entra em State.DODGE")
	assert_gt(_hero.special_cooldown_left(), 3.5, "a recarga de 4 s do especial fica gasta ao cancelar no preparo")
	_play(0.30)
	assert_almost_eq(dummy.health, ENEMY_DUMMY_HEALTH, 0.01,
			"inimigo a 1,2 U não leva dano do especial cancelado no preparo")


func test_dodge_cancels_special_during_active_and_consumes_cooldown() -> void:
	_input.next.special_pressed = true
	_play(0.22)
	assert_eq(_hero.state, Hero.State.SPECIAL, "aos 0,22 s o herói está na janela ativa do especial")
	_input.next.dodge_pressed = true
	_play(0.02)
	assert_eq(_hero.state, Hero.State.DODGE, "esquiva no ativo (0,22 s) cancela o especial e entra em State.DODGE")
	assert_gt(_hero.special_cooldown_left(), 3.5, "a recarga de 4 s do especial fica gasta ao cancelar no ativo")


# ------------------------------------------------------------------ 4) Impulso do especial na borda

func test_special_lunge_near_right_wall_does_not_cross_floor_border() -> void:
	_hero.ground_pos = Vector2(20.0 - 0.5, 6.0)
	_input.next.aim = Vector2.RIGHT
	_input.next.special_pressed = true
	_play(0.65)
	assert_lte(_hero.ground_pos.x, 20.0 - _hero.body_radius + 0.0001,
			"impulso do especial perto da borda direita respeita ground_pos.x <= 20 - body_radius (%.4f)" % _hero.ground_pos.x)


# ------------------------------------------------------------------ 5) Combo a 144 qps e 60 qps (sem acerto duplo)

func _run_combo_damage_at_rate(step_dt: float) -> Dictionary:
	var dummy: Enemy = _spawn("corda_curta", _hero.ground_pos + Vector2(1.2, 0.0), ENEMY_DUMMY_HEALTH, 9999.0)
	var hits: Array[float] = []
	dummy.damaged.connect(func(_actor: Actor, strike: Strike) -> void: hits.append(strike.damage))
	_input.next.aim = Vector2.RIGHT
	_input.next.attack_held = true
	var ended: int = 0
	var was_attacking: bool = false
	var guard: int = 0
	while ended < 3 and guard < 2000:
		guard += 1
		var started_before: int = _started.size()
		_room.world.step(step_dt)
		var attacking: bool = _hero.state == Hero.State.ATTACK
		if was_attacking and (not attacking or _started.size() > started_before):
			ended += 1
		was_attacking = attacking
	_input.next.attack_held = false
	return {"dealt": ENEMY_DUMMY_HEALTH - dummy.health, "hits": hits}


func test_three_hit_combo_deals_exact_75_damage_at_144_fps() -> void:
	var r144: Dictionary = _run_combo_damage_at_rate(1.0 / 144.0)
	assert_almost_eq(float(r144["dealt"]), 75.0, 0.01,
			"a 144 qps o combo causa exatamente 75 de dano (%s)" % str(r144["hits"]))
	assert_eq(r144["hits"] as Array[float], [20.0, 20.0, 35.0] as Array[float],
			"a 144 qps cada golpe acerta exatamente 1 vez (20+20+35: %s)" % str(r144["hits"]))


func test_three_hit_combo_deals_exact_75_damage_at_60_fps() -> void:
	var r60: Dictionary = _run_combo_damage_at_rate(1.0 / 60.0)
	assert_almost_eq(float(r60["dealt"]), 75.0, 0.01,
			"a 60 qps o combo causa exatamente 75 de dano (%s)" % str(r60["hits"]))
	assert_eq(r60["hits"] as Array[float], [20.0, 20.0, 35.0] as Array[float],
			"a 60 qps cada golpe acerta exatamente 1 vez (20+20+35: %s)" % str(r60["hits"]))


# ------------------------------------------------------------------ 6) Direção sem mouse (controle)

func test_zero_aim_follows_move_direction_for_hero_facing() -> void:
	_input.next.aim = Vector2.ZERO
	_input.next.move = Vector2.RIGHT
	_play(0.05)
	assert_true(_hero.facing.is_equal_approx(Vector2.RIGHT),
			"com aim zerado e move RIGHT, hero.facing segue o movimento (%s)" % str(_hero.facing))
