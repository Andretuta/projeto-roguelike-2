extends GutTest
## A tira "dano" do herói (lote 12 do Programador de Animação 2D, o trecho foi aplicado pelo Programador Líder
## em 02/12/2026): toca nos primeiros quadros da invulnerabilidade do acerto (3 quadros a 12 qps = 0,25 s dos 0,4 s),
## sem mexer em regra nenhuma. Golpe e esquiva têm prioridade; a morte também. Sem janela; o mundo anda à mão.

const STEP: float = 1.0 / 120.0
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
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
var _total: float = 0.4


func before_each() -> void:
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_hero = _room.hero
	_hero.max_health = 100000.0
	_hero.health = 100000.0
	_sprite = _hero.get_node_or_null(^"Sprite") as ActorSprite
	_input.next.aim = Vector2.RIGHT
	_total = GameData.num(_hero._hero_cfg, "hurt_invulnerability", 0.4)


func _has_strip() -> bool:
	return _sprite != null and _sprite.has_own("dano")


func _blow() -> Strike:
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = _hero.ground_pos
	blow.reach = 1.0
	blow.damage = 5.0
	return blow


# Põe o herói a "elapsed" segundos de ter sido atingido (sem passar pelo mundo) e desenha.
func _at(elapsed: float) -> void:
	_hero._hurt_invulnerable_left = maxf(_total - elapsed, 0.0)
	_hero._update_sprite()


func test_the_hurt_strip_plays_at_the_start_of_the_invulnerability() -> void:
	if not _has_strip():
		pending("o herói não tem a tira de dano")
		return
	_at(0.0)
	assert_eq(_sprite.shown_animation(), "dano")
	assert_eq(_sprite.frame_index(), 0, "o 1º quadro no instante do acerto")
	_at(0.2)
	assert_eq(_sprite.shown_animation(), "dano")
	# 02/12 17:50 (chefe): tira nova de 4 quadros a 16 qps, os mesmos 0,25 s; aos 0,2 s está no 4º e último.
	assert_eq(_sprite.frame_index(), 3, "aos 0,2 s está no 4º e último quadro (16 qps)")


func test_the_strip_ends_with_its_cycle_while_the_hero_is_still_invulnerable() -> void:
	if not _has_strip():
		pending("o herói não tem a tira de dano")
		return
	var cycle: float = _sprite.cycle_seconds("dano")
	assert_almost_eq(cycle, 0.25, 0.0001, "3 quadros a 12 qps")
	_at(cycle - 0.01)
	assert_eq(_sprite.shown_animation(), "dano", "ainda dentro do ciclo")
	_at(cycle + 0.01)
	assert_gt(_hero._hurt_invulnerable_left, 0.0, "a invulnerabilidade segue: a regra não mudou")
	assert_eq(_sprite.shown_animation(), "idle", "o ciclo acabou: volta ao idle")
	_hero._is_moving = true
	_hero._update_sprite()
	assert_eq(_sprite.shown_animation(), "corrida", "e à corrida, se está andando")


func test_without_a_hit_there_is_no_hurt_frame() -> void:
	if not _has_strip():
		pending("o herói não tem a tira de dano")
		return
	_hero._hurt_invulnerable_left = 0.0
	_hero._update_sprite()
	assert_eq(_sprite.shown_animation(), "idle")
	_hero._is_moving = true
	_hero._update_sprite()
	assert_eq(_sprite.shown_animation(), "corrida")


func test_without_the_strip_the_hero_keeps_idle_and_run() -> void:
	# Sem a tira (cycle_seconds = 0) a condição falha: o herói segue como era antes do lote 12.
	if _sprite == null:
		pending("o herói não tem ActorSprite carregado")
		return
	_sprite._animations = _sprite._animations.duplicate(true)
	_sprite._animations.erase("dano")
	assert_eq(_sprite.cycle_seconds("dano"), 0.0)
	_at(0.0)
	assert_eq(_sprite.animation_name(), "idle", "sem tira de dano o acerto não pede a animação")
	_hero._is_moving = true
	_hero._update_sprite()
	assert_eq(_sprite.animation_name(), "corrida")


func test_a_real_hit_plays_the_strip_once_and_then_returns_to_idle() -> void:
	if not _has_strip():
		pending("o herói não tem a tira de dano")
		return
	for _i: int in range(6):
		_room.world.step(STEP)
	assert_true(_hero.take_hit(_blow()), "o golpe fraco acerta")
	assert_almost_eq(_hero._hurt_invulnerable_left, _total, 0.0001)
	var names: Array[String] = []
	var first_left: float = -1.0
	for _i: int in range(int(0.7 / STEP)):
		_room.world.step(STEP)
		var shown: String = _sprite.shown_animation()
		if names.is_empty() or names[-1] != shown:
			names.append(shown)
		if shown == "dano" and first_left < 0.0:
			first_left = _hero._hurt_invulnerable_left
	# O 1º "idle" é a pausa do acerto (o herói não anda durante ela); depois vêm o dano, uma vez, e o idle.
	assert_eq(names, ["idle", "dano", "idle"] as Array[String], "dano uma vez, depois idle")
	assert_gt(first_left, _total - 0.02, "o dano começa junto com a invulnerabilidade")
	assert_eq(_hero._hurt_invulnerable_left, 0.0, "a invulnerabilidade acabou depois")


func test_an_attack_during_the_hurt_window_keeps_the_attack_art() -> void:
	if not _has_strip():
		pending("o herói não tem a tira de dano")
		return
	for _i: int in range(6):
		_room.world.step(STEP)
	assert_true(_hero.take_hit(_blow()))
	_input.next.attack_pressed = true
	var attack_seen: bool = false
	var dano_on_attack: bool = false
	for _i: int in range(int(0.30 / STEP)):
		_room.world.step(STEP)
		if _hero.state == Hero.State.ATTACK:
			attack_seen = true
			if _sprite.shown_animation() == "dano" or not _sprite.animation_name().begins_with("ataque"):
				dano_on_attack = true
	assert_true(attack_seen, "o herói golpeou durante a invulnerabilidade")
	assert_false(dano_on_attack, "o golpe manda na arte: a tira de dano não toma o lugar dele")


func test_death_keeps_priority_over_the_hurt_strip() -> void:
	if not _has_strip() or not _sprite.has("morte"):
		pending("o herói não tem as tiras de dano e morte")
		return
	_hero.state = Hero.State.DEAD
	_hero._dead_time = 0.0
	_hero._hurt_invulnerable_left = _total
	_hero._update_sprite()
	assert_eq(_sprite.shown_animation(), "morte")
