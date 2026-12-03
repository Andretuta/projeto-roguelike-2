extends GutTest
## Badalada Muda (T4, 01/12/2026). Aceite (design/fase-2-mecanicas-e-roguelike.md §3.2):
##   N1: inimigo comum fica Parado (time_factor 0) por 1,5 s; elite por 0,6 s (× 0,4);
##   depois, 2 s de imunidade sem poder ser parado de novo. O aviso pausa, não cancela.
## Números em cards.json. Tempo medido no relógio da simulação. A 60 e a 144 qps.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const HERO_HEALTH: float = 100000.0
const ENEMY_HEALTH: float = 100000.0
const STOP_N1: float = 1.5
const STOP_ELITE_N1: float = 0.6
const IMMUNE: float = 2.0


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
var _step: float = 1.0 / 60.0
var _clock: float = 0.0
var _enemies_cfg: Dictionary = {}


func _room_with(cards: Array, rate: int) -> void:
	_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_room.world.hold_enemies(9999.0)
	_hero = _room.hero
	_hero.max_health = HERO_HEALTH
	_hero.health = HERO_HEALTH
	var deck: CardDeck = CardDeck.new()
	for pair: Array in cards:
		deck.take(StringName(pair[0]), int(pair[1]) - 1)
	deck.bind(_hero)
	_input.next.aim = Vector2.RIGHT
	_step = 1.0 / float(rate)
	_clock = 0.0


func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time


func _spawn(at: Vector2, elite: bool) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": ENEMY_HEALTH})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	if elite:
		enemy.apply_group(1.0, "corda_dupla", {"elite": true, "no_shake": true, "no_knockback": true})
	else:
		enemy.apply_group(1.0, "teste", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


# Um golpe especial de verdade no boneco. Devolve {inicio, fim} do Parado (relógio da simulação),
# ou {} se o Parado não aconteceu.
func _special_freeze(rate: int, cards: Array, elite: bool) -> Dictionary:
	_room_with(cards, rate)
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0), elite)
	_advance()
	_input.next.special_pressed = true
	var start: float = -1.0
	var end: float = -1.0
	var guard: int = 0
	while guard < 1200:
		_advance()
		guard += 1
		if start < 0.0 and dummy.time_factor <= 0.0:
			start = _clock
		elif start >= 0.0 and end < 0.0 and dummy.time_factor > 0.0:
			end = _clock
			break
	if start < 0.0 or end < 0.0:
		return {}
	return {"inicio": start, "fim": end}


func test_muda_n1_para_15s_60qps() -> void:
	var run: Dictionary = _special_freeze(60, [["pausa_especial", 1]], false)
	assert_false(run.is_empty(), "Badalada Muda N1: o inimigo acertado fica Parado (60 qps).")
	if run.is_empty():
		return
	assert_almost_eq(float(run["fim"]) - float(run["inicio"]), STOP_N1, 2.0 * _step + 0.001, "Badalada Muda N1: o Parado dura 1,5 s (60 qps).")


func test_muda_n1_para_15s_144qps() -> void:
	var run: Dictionary = _special_freeze(144, [["pausa_especial", 1]], false)
	assert_false(run.is_empty(), "Badalada Muda N1: o inimigo acertado fica Parado (144 qps).")
	if run.is_empty():
		return
	assert_almost_eq(float(run["fim"]) - float(run["inicio"]), STOP_N1, 2.0 * _step + 0.001, "Badalada Muda N1: o Parado dura 1,5 s (144 qps).")


func test_muda_elite_para_06s_60qps() -> void:
	var run: Dictionary = _special_freeze(60, [["pausa_especial", 1]], true)
	assert_false(run.is_empty(), "Badalada Muda: o elite acertado fica Parado (60 qps).")
	if run.is_empty():
		return
	assert_almost_eq(float(run["fim"]) - float(run["inicio"]), STOP_ELITE_N1, 2.0 * _step + 0.001, "Badalada Muda: o elite fica Parado 1,5 × 0,4 = 0,6 s (60 qps).")


func test_muda_elite_para_06s_144qps() -> void:
	var run: Dictionary = _special_freeze(144, [["pausa_especial", 1]], true)
	assert_false(run.is_empty(), "Badalada Muda: o elite acertado fica Parado (144 qps).")
	if run.is_empty():
		return
	assert_almost_eq(float(run["fim"]) - float(run["inicio"]), STOP_ELITE_N1, 2.0 * _step + 0.001, "Badalada Muda: o elite fica Parado 1,5 × 0,4 = 0,6 s (144 qps).")


func test_muda_n2_e_n3_duracao_60qps() -> void:
	var n2: Dictionary = _special_freeze(60, [["pausa_especial", 2]], false)
	assert_false(n2.is_empty(), "Badalada Muda N2: o inimigo acertado fica Parado (60 qps).")
	if not n2.is_empty():
		assert_almost_eq(float(n2["fim"]) - float(n2["inicio"]), 2.0, 2.0 * _step + 0.001, "Badalada Muda N2: o Parado dura 2,0 s (60 qps).")
	var n3: Dictionary = _special_freeze(60, [["pausa_especial", 3]], false)
	assert_false(n3.is_empty(), "Badalada Muda N3: o inimigo acertado fica Parado (60 qps).")
	if not n3.is_empty():
		assert_almost_eq(float(n3["fim"]) - float(n3["inicio"]), 2.5, 2.0 * _step + 0.001, "Badalada Muda N3: o Parado dura 2,5 s (60 qps).")


func test_muda_imunidade_2s_depois_de_descongelar_60qps() -> void:
	_check_imunidade(60)


func test_muda_imunidade_2s_depois_de_descongelar_144qps() -> void:
	_check_imunidade(144)


func _check_imunidade(rate: int) -> void:
	_room_with([["pausa_especial", 1]], rate)
	var mod: CombatModifier = _hero.modifiers()[0]
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0), false)
	var victims: Array[Actor] = [dummy]
	var strike: Strike = Strike.new()
	strike.source = _hero
	strike.kind = Strike.KIND_SPECIAL
	mod.on_strike_hit(_hero, strike, victims)
	assert_almost_eq(dummy.time_factor, 0.0, 0.001, "Pré-condição: o inimigo ficou Parado.")
	var guard: int = 0
	while dummy.time_factor <= 0.0 and guard < 1200:
		_advance()
		guard += 1
	var unfrozen_at: float = _clock
	while _clock < unfrozen_at + 0.5:
		_advance()
	mod.on_strike_hit(_hero, strike, victims)
	assert_almost_eq(dummy.time_factor, 1.0, 0.001, "Regra: dentro das 2 s de imunidade, a Badalada Muda não para o mesmo inimigo de novo (%d qps)." % rate)
	while _clock < unfrozen_at + IMMUNE + 0.3:
		_advance()
	mod.on_strike_hit(_hero, strike, victims)
	assert_almost_eq(dummy.time_factor, 0.0, 0.001, "Regra: depois das 2 s de imunidade, a Badalada Muda para de novo (%d qps)." % rate)


func test_muda_ataque_nao_para() -> void:
	_room_with([["pausa_especial", 1]], 60)
	var mod: CombatModifier = _hero.modifiers()[0]
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0), false)
	var victims: Array[Actor] = [dummy]
	var strike: Strike = Strike.new()
	strike.source = _hero
	strike.kind = Strike.KIND_ATTACK
	mod.on_strike_hit(_hero, strike, victims)
	assert_almost_eq(dummy.time_factor, 1.0, 0.001, "Regra: o golpe de ataque não é a Badalada e não para o inimigo (60 qps).")


func test_muda_eco_nao_para() -> void:
	_room_with([["pausa_especial", 1]], 60)
	var mod: CombatModifier = _hero.modifiers()[0]
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0), false)
	var victims: Array[Actor] = [dummy]
	var echo: Strike = Strike.new()
	echo.source = _hero
	echo.kind = Strike.KIND_SPECIAL
	echo.is_echo = true
	mod.on_strike_hit(_hero, echo, victims)
	assert_almost_eq(dummy.time_factor, 1.0, 0.001, "Regra: o eco da Badalada Dupla não para ninguém (60 qps).")
