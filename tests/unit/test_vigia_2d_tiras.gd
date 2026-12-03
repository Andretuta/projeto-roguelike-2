extends GutTest
## O Vigia com a arte 2D própria no jogo (02/12/2026): 6 tiras de 512 px (idle 4, andar 6, aviso 4, ataque 6, dano 2, morte 6)
## e os relevos, só a vista se + espelho, sem atlas falso. O dado boss_vigia.json aponta para ela (art vigia, escala 1,0).
## Confere: os arquivos e os quadros, as fases do ataque (3 de preparo, impacto no 4º quadro, 2 de volta) a 60 e 144 qps,
## o Pêndulo e a Estocada tocando os 6 quadros sobre o golpe, e que nenhum tempo de combate mudou. Sem janela.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ART_DIR: String = "res://assets/art/characters/"
const ARENA: Dictionary = {
	"size_u": [36, 36],
	"hero_start": [18, 32],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const BODY_AT: Vector2 = Vector2(18.0, 18.0)
const FRONT_AT: Vector2 = Vector2(18.0, 24.0)
const RATES: Array[float] = [60.0, 144.0]
const FRAMES: Dictionary = {"idle": 4, "andar": 6, "aviso": 4, "ataque": 6, "dano": 2, "morte": 6}
const IMPACT: int = 3

var _room: CombatRoom = null
var _world: CombatWorld = null
var _hero: Hero = null


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		return current


func before_each() -> void:
	HoraParada.forget_run()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = FakeInput.new()
	_room.room_override = GameData.merged(ARENA, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_world = _room.world
	_hero = _room.hero
	_hero.max_health = 100000.0
	_hero.health = 100000.0
	_world.feel["hitstop_hero_hurt"] = 0.0


func _spawn_boss() -> Vigia:
	var entry: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary).get(
			"vigia", {"scene": "res://scenes/actors/boss_vigia.tscn", "token": "none"}).duplicate(true)
	var boss: Vigia = (load("res://scenes/actors/boss_vigia.tscn") as PackedScene).instantiate()
	boss.setup(&"vigia", entry, 0.0)
	_world.add_enemy(boss, BODY_AT)
	return boss


func _drop(boss: Vigia) -> void:
	_world.enemies.erase(boss)
	boss.queue_free()


func _wake(boss: Vigia, step: float) -> void:
	for _i: int in int(ceil(2.05 / step)):
		_world.step(step)
	boss._pause_left = 1000.0


func _sprite_of(boss: Vigia) -> ActorSprite:
	return boss.get_node("Sprite") as ActorSprite


# Anda o golpe inteiro e junta, por estado, (animação mostrada, quadro) de cada passo.
func _record_attack(boss: Vigia, letter: String, step: float) -> Dictionary:
	var sprite: ActorSprite = _sprite_of(boss)
	var seen: Dictionary = {"telegraph": [], "striking": [], "recovering": []}
	boss.begin_attack(letter)
	var guard: int = 0
	while boss.current_attack != null and guard < 40000:
		_world.step(step)
		guard += 1
		var key: String = ""
		match boss.state:
			Enemy.State.TELEGRAPH:
				key = "telegraph"
			Enemy.State.STRIKING:
				key = "striking"
			Enemy.State.RECOVERING:
				key = "recovering"
		if key != "":
			(seen[key] as Array).append({"anim": sprite.shown_animation(), "index": sprite.frame_index()})
	return seen


func _indexes(list: Array, anim: String) -> Array[int]:
	var out: Array[int] = []
	for entry: Variant in list:
		var shot: Dictionary = entry
		if str(shot["anim"]) == anim:
			out.append(int(shot["index"]))
	return out


# ------------------------------------------------------------------ os arquivos e os dados

func test_the_strips_and_the_normals_exist_with_the_right_frame_counts() -> void:
	for animation: String in FRAMES:
		for suffix: String in ["", "_n"]:
			var path: String = "%schar_vigia_%s_se%s_512.png" % [ART_DIR, animation, suffix]
			assert_true(ResourceLoader.exists(path), "existe %s" % path)
			var texture: Texture2D = load(path) as Texture2D
			assert_not_null(texture, "carrega %s" % path)
			if texture != null:
				assert_eq(texture.get_width(), 512 * int(FRAMES[animation]), "%s: %d quadros de 512 px" % [path.get_file(), int(FRAMES[animation])])
				assert_eq(texture.get_height(), 512, "%s: 512 px de altura" % path.get_file())


func test_the_imports_have_no_mipmaps() -> void:
	for animation: String in FRAMES:
		for suffix: String in ["", "_n"]:
			var path: String = "%schar_vigia_%s_se%s_512.png.import" % [ART_DIR, animation, suffix]
			var file: FileAccess = FileAccess.open(path, FileAccess.READ)
			assert_not_null(file, "abre %s" % path)
			if file == null:
				continue
			var text: String = file.get_as_text()
			assert_true(text.contains("mipmaps/generate=false"), "%s: sem mipmaps" % path.get_file())


func test_the_data_points_to_the_own_art_and_the_phases_match_the_strip() -> void:
	var file: Dictionary = GameData.load_json("res://assets/data/boss_vigia.json")
	var body: Dictionary = file["body"]
	assert_eq(str(body["art"]), "vigia")
	assert_eq(float(body["scale"]), 1.0)
	assert_true(ActorSprite.art_available("vigia"), "a arte própria está no jogo")
	var cfg: Dictionary = GameData.actor_sprite("vigia")
	assert_eq(int(cfg["frame_px"]), 512)
	var animations: Dictionary = cfg["animations"]
	for label: String in ["ataque", "ataque_a", "ataque_c"]:
		assert_eq(EnemyAtlas.expected_frames(animations[label]), 6, "%s: as fases somam os 6 quadros do ataque" % label)
		assert_eq((animations[label]["phases"] as Array)[0], 3, "%s: 3 quadros de preparo" % label)
		assert_eq((animations[label]["phases"] as Array)[1], 1, "%s: 1 quadro de impacto (o 4º)" % label)
	assert_true(bool(animations["ataque_b"]["span"]) and bool(animations["ataque_d"]["span"]), "Pêndulo e Estocada tocam sobre o golpe")


func test_the_boss_draws_the_own_art_at_scale_one() -> void:
	var boss: Vigia = _spawn_boss()
	assert_true(boss.has_art(), "tem desenho")
	assert_eq(boss.art_scale, 1.0)
	var sprite: ActorSprite = _sprite_of(boss)
	for animation: String in FRAMES:
		assert_eq(sprite.frame_count(animation), int(FRAMES[animation]), "%s: %d quadros" % [animation, int(FRAMES[animation])])
	assert_false(sprite.has_own("aviso_b"), "sem aviso_b próprio: cai no aviso")
	assert_true(sprite.has("aviso_b"), "mas o aviso_b tem arte pela reserva")
	assert_eq(sprite.frame_count("brecha"), 4, "a brecha usa o idle (4 quadros)")
	assert_eq(sprite.frame_count("despertar"), 4, "o despertar usa o idle")
	assert_null(boss.art_layer(), "sem a cabeça trincada: nenhuma camada")


# ------------------------------------------------------------------ cada golpe

func test_every_attack_holds_the_impact_frame_then_plays_the_two_return_frames() -> void:
	# O Pêndulo (B) e a Estocada (D) têm "span" nos dados, mas só vale com ataque_b / ataque_d próprios (Enemy._anim): com a
	# tira única de ataque eles caem no ataque genérico e fazem o mesmo que A e C: o impacto segura enquanto o golpe dura.
	for rate: float in RATES:
		var step: float = 1.0 / rate
		for letter: String in ["A", "B", "C", "D"]:
			var boss: Vigia = _spawn_boss()
			_wake(boss, step)
			_hero.ground_pos = FRONT_AT
			var seen: Dictionary = _record_attack(boss, letter, step)
			var tag: String = "%d qps golpe %s" % [int(rate), letter]
			var warn: Array[int] = _indexes(seen["telegraph"], "aviso")
			assert_true(warn.size() > 0, tag + ": o aviso usa a tira de aviso")
			assert_eq(warn[0], 0, tag + ": aviso começa no 1º quadro")
			assert_eq(warn[warn.size() - 1], 3, tag + ": aviso termina no 4º quadro")
			var strike: Array[int] = _indexes(seen["striking"], "ataque")
			assert_true(strike.size() > 0, tag + ": o golpe usa a tira de ataque")
			assert_eq(strike[0], IMPACT, tag + ": o golpe abre no quadro do impacto (4º de 6)")
			assert_true(strike.count(IMPACT) >= strike.size() - 2, tag + ": e o segura enquanto dura")
			var tail: Array[int] = _indexes(seen["recovering"], "ataque")
			assert_true(tail.size() > 0, tag + ": a cauda volta pelos quadros seguintes")
			assert_true(tail[0] >= 4 and tail[tail.size() - 1] <= 5, tag + ": a cauda usa só os 2 últimos quadros (%s)" % str(tail.slice(0, 3)))
			var rest: Array[int] = _indexes(seen["recovering"], "idle")
			assert_true(rest.size() > 0, tag + ": depois da cauda, a brecha toca o idle")
			_drop(boss)
			await get_tree().process_frame


func test_the_pendulum_and_the_thrust_use_the_generic_attack_strip() -> void:
	var boss: Vigia = _spawn_boss()
	var sprite: ActorSprite = _sprite_of(boss)
	_wake(boss, 1.0 / 60.0)
	_hero.ground_pos = FRONT_AT
	for letter: String in ["B", "D"]:
		boss.begin_attack(letter)
		assert_eq(boss._anim("ataque"), "ataque", "golpe %s: sem ataque_%s próprio, usa a tira genérica" % [letter, letter.to_lower()])
		assert_eq(boss._anim("aviso"), "aviso", "golpe %s: e o aviso genérico" % letter)
		assert_false(sprite.has_own("ataque_" + letter.to_lower()))
		boss.current_attack = null
		boss._enter_moving(0.0)


func test_the_art_does_not_change_any_combat_time_at_60_and_144_fps() -> void:
	# Mesmos tempos com o corpo provisório pedido pelo dado e com a arte própria: a arte não mexe em nenhum número.
	for rate: float in RATES:
		var step: float = 1.0 / rate
		for letter: String in ["A", "B", "C", "D"]:
			var totals: Array[float] = []
			var counts: Array[int] = []
			for provisional: bool in [true, false]:
				var entry: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary).get(
						"vigia", {"scene": "res://scenes/actors/boss_vigia.tscn", "token": "none"}).duplicate(true)
				if provisional:
					entry["body"] = {"art": "corda_curta", "scale": 1.8}
				var boss: Vigia = (load("res://scenes/actors/boss_vigia.tscn") as PackedScene).instantiate()
				boss.setup(&"vigia", entry, 0.0)
				_world.add_enemy(boss, BODY_AT)
				_wake(boss, step)
				_hero.ground_pos = FRONT_AT
				var seconds: float = 0.0
				var steps: int = 0
				boss.begin_attack(letter)
				var guard: int = 0
				while boss.current_attack != null and guard < 40000:
					_world.step(step)
					guard += 1
					seconds += step
					steps += 1
				totals.append(seconds)
				counts.append(steps)
				_drop(boss)
				await get_tree().process_frame
			assert_eq(totals[0], totals[1], "%d qps %s: o golpe dura o mesmo com a arte própria" % [int(rate), letter])
			assert_eq(counts[0], counts[1], "%d qps %s: os mesmos passos" % [int(rate), letter])


# ------------------------------------------------------------------ andar, dano e morte

func test_walking_hurt_and_death_use_their_own_strips() -> void:
	var boss: Vigia = _spawn_boss()
	var sprite: ActorSprite = _sprite_of(boss)
	_wake(boss, 1.0 / 60.0)
	boss.health = boss.max_health * 0.9
	_world.step(1.0 / 60.0)
	boss._pause_left = 4.0
	_hero.ground_pos = FRONT_AT + Vector2(0.0, 6.0)
	var walked: bool = false
	for _i: int in 240:
		_world.step(1.0 / 60.0)
		if sprite.shown_animation() == "andar":
			walked = true
			break
	assert_true(walked, "o Vigia anda rumo ao herói com a tira de andar")
	sprite.play_clock("dano", 0.0, Vector2.RIGHT)
	assert_eq(sprite.shown_animation(), "dano", "o dano usa a tira de dano")
	sprite.play_span("morte", 0.99, Vector2.RIGHT)
	assert_eq(sprite.shown_animation(), "morte")
	assert_eq(sprite.frame_index(), 5, "a morte termina no 6º quadro")


## [Chefe 02/12 16:00, pedido do Diretor de Arte] Fase 2: a rachadura do mostrador é uma camada em TIRAS
## (char_vigia_cabeca_f2_<animação>_se_512.png, tools/vigia_fase2_rachadura.py) por cima do corpo, no mesmo quadro.
func test_phase_two_shows_the_cracked_glass_layer_from_strips() -> void:
	for animation: String in FRAMES:
		var strip: Texture2D = load(ART_DIR + "char_vigia_cabeca_f2_%s_se_512.png" % animation) as Texture2D
		assert_not_null(strip, "tira da rachadura: %s" % animation)
		if strip != null:
			assert_eq(int(strip.get_width()), int(FRAMES[animation]) * 512, "mesmos quadros do corpo: %s" % animation)
	var boss: Vigia = _spawn_boss()
	_wake(boss, 1.0 / 60.0)
	assert_null(boss.art_layer(), "fase 1: sem camada")
	boss.enter_phase(1)
	boss._update_sprite(0.0)
	var layer: ActorSprite = boss.art_layer()
	assert_not_null(layer, "fase 2: a camada existe")
	if layer == null:
		return
	var body: ActorSprite = _sprite_of(boss)
	assert_true(layer.visible, "a rachadura aparece")
	assert_true(layer._atlas.is_empty(), "em tiras, sem atlas")
	assert_eq(layer.frame_index(), body.frame_index(), "o mesmo quadro do corpo")
	assert_eq(layer.texture.resource_path, ART_DIR + "char_vigia_cabeca_f2_%s_se_512.png" % body.shown_animation())
	assert_eq(layer.flip_h, body.flip_h, "o mesmo espelho")
	assert_eq(layer.position, body.position)
	boss.enter_phase(0)
	boss._update_sprite(0.0)
	assert_false(layer.visible, "de volta à fase 1 a rachadura some")
