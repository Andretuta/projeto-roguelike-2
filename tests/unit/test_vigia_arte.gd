extends GutTest
## (Atualizado em 02/12/2026: o Vigia tem arte própria em tiras 2D, o dado boss_vigia.json já aponta para ela; o ataque tem 6
## quadros e a fase de impacto é o quadro 4 (fases [3,1,2]). O atlas FALSO abaixo segue valendo para os testes de tempo e de nomes.)
## O jogo pronto para as animações do Vigia (production/qa/tripo-inimigos/plano_vigia.md): cada golpe toca o seu
## par aviso_x/ataque_x, B (Pêndulo) e D (Estocada) cobrem a duração inteira do golpe por intervalo, o despertar e a
## virada têm animação própria, a fase 2 põe a cabeça trincada por cima, e sem a animação o desenho cai no
## genérico. Atlas FALSO (sem depender da arte nova); nenhum tempo de combate muda (60 e 144 qps).

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ARENA: Dictionary = {
	"size_u": [36, 36],
	"hero_start": [18, 32],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const BODY_AT: Vector2 = Vector2(18.0, 18.0)
const FRONT_AT: Vector2 = Vector2(18.0, 24.0)
const BEHIND_AT: Vector2 = Vector2(18.0, 12.0)
const RATES: Array[float] = [60.0, 144.0]
## Quadros por animação do atlas falso (a opção enxuta do plano) e a ordem que vira o número da animação.
const COUNTS: Dictionary = {
	"idle": 4, "andar": 6, "despertar": 6, "virada": 6, "aviso": 4, "aviso_a": 4, "aviso_b": 4, "aviso_c": 4,
	"aviso_d": 4, "ataque": 6, "ataque_a": 6, "ataque_b": 6, "ataque_c": 6, "ataque_d": 6, "brecha": 2, "dano": 2,
	"morte": 6,
}
const ANIMS: Array[String] = ["idle", "andar", "despertar", "virada", "aviso", "aviso_a", "aviso_b", "aviso_c",
		"aviso_d", "ataque", "ataque_a", "ataque_b", "ataque_c", "ataque_d", "brecha", "dano", "morte"]

var _tex_body: Texture2D = null
var _tex_head: Texture2D = null
var _room: CombatRoom = null
var _world: CombatWorld = null
var _hero: Hero = null


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		return current


func before_all() -> void:
	_tex_body = ImageTexture.create_from_image(Image.create_empty(256, 256, false, Image.FORMAT_RGBA8))
	_tex_head = ImageTexture.create_from_image(Image.create_empty(256, 256, false, Image.FORMAT_RGBA8))


func before_each() -> void:
	_forget_atlases()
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


func after_each() -> void:
	_forget_atlases()


func _forget_atlases() -> void:
	ActorSprite._atlases.erase("vigia")
	ActorSprite._atlases.erase("vigia_cabeca_f2")


# Atlas de mentira: o recorte de cada quadro diz qual é (anim, número, lado): x = 2 * número (+ x_off),
# y = 2 * número da animação (+ 100 no lado ne). skip tira animações do atlas.
func _fake_atlas(tex: Texture2D, sides: Array, x_off: float, skip: Array = []) -> Dictionary:
	var animations: Dictionary = {}
	for anim: String in COUNTS:
		if skip.has(anim):
			continue
		var by_side: Dictionary = {}
		for side: String in sides:
			var frames: Array = []
			for index: int in int(COUNTS[anim]):
				var y: float = 2.0 * ANIMS.find(anim) + (100.0 if side == "ne" else 0.0)
				frames.append({"region": Rect2(2.0 * index + x_off, y, 2.0, 2.0), "origin": Vector2(100.0, 100.0)})
			by_side[side] = frames
		animations[anim] = by_side
	return {"color": tex, "normal": null, "size": tex.get_size(), "animations": animations}


func _with_art(head: bool = false, skip: Array = []) -> void:
	ActorSprite._atlases["vigia"] = _fake_atlas(_tex_body, ["se", "ne"], 0.0, skip)
	if head:
		ActorSprite._atlases["vigia_cabeca_f2"] = _fake_atlas(_tex_head, ["se"], 100.0, skip)


# {"anim", "index", "side"} do quadro mostrado, lido do recorte do atlas falso.
func _decode(sprite: ActorSprite, x_off: float = 0.0) -> Dictionary:
	var rect: Rect2 = sprite.region_rect
	var behind: bool = rect.position.y >= 100.0
	return {"anim": ANIMS[int((rect.position.y - (100.0 if behind else 0.0)) / 2.0)],
			"index": int((rect.position.x - x_off) / 2.0), "side": "ne" if behind else "se"}


func _spawn_boss(own_art: bool, delay: float = 0.0) -> Vigia:
	var entry: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary).get(
			"vigia", {"scene": "res://scenes/actors/boss_vigia.tscn", "token": "none"}).duplicate(true)
	if own_art:
		entry["body"] = {"art": "vigia", "scale": 1.0}
	else:
		entry["body"] = {"art": "corda_curta", "scale": 1.8}
	var boss: Vigia = (load("res://scenes/actors/boss_vigia.tscn") as PackedScene).instantiate()
	boss.setup(&"vigia", entry, delay)
	_world.add_enemy(boss, BODY_AT)
	return boss


# Tira o chefe do mundo antes de liberar (o mundo guarda a lista de inimigos).
func _drop(boss: Vigia) -> void:
	_world.enemies.erase(boss)
	boss.queue_free()


func _sprite_of(boss: Vigia) -> ActorSprite:
	return boss.get_node("Sprite") as ActorSprite


func _wake(boss: Vigia, step: float) -> void:
	for _i: int in int(ceil(2.05 / step)):
		_world.step(step)
	boss._pause_left = 1000.0


# Anda o golpe inteiro e junta, por estado, o que o desenho mostrou.
func _record_attack(boss: Vigia, letter: String, step: float) -> Dictionary:
	var sprite: ActorSprite = _sprite_of(boss)
	var seen: Dictionary = {"telegraph": [], "striking": [], "recovering": [], "names": {}, "seconds": 0.0}
	boss.begin_attack(letter)
	var guard: int = 0
	while boss.current_attack != null and guard < 40000:
		_world.step(step)
		guard += 1
		seen["seconds"] = float(seen["seconds"]) + step
		var key: String = ""
		match boss.state:
			Enemy.State.TELEGRAPH:
				key = "telegraph"
			Enemy.State.STRIKING:
				key = "striking"
			Enemy.State.RECOVERING:
				key = "recovering"
		if key != "":
			(seen[key] as Array).append(_decode(sprite))
			(seen["names"] as Dictionary)[key] = sprite.animation_name()
	return seen


func _indexes(list: Array, anim: String) -> Array[int]:
	var out: Array[int] = []
	for entry: Variant in list:
		var shot: Dictionary = entry
		if str(shot["anim"]) == anim:
			out.append(int(shot["index"]))
	return out


func _is_sorted(list: Array[int]) -> bool:
	for i: int in range(1, list.size()):
		if list[i] < list[i - 1]:
			return false
	return true


# ------------------------------------------------------------------ dormente e reserva

func test_with_the_provisional_body_asked_the_boss_keeps_it_and_the_generic_names() -> void:
	assert_true(ActorSprite.art_available("vigia"), "a arte própria existe em tiras (desde 02/12/2026)")
	var boss: Vigia = _spawn_boss(false)
	assert_true(boss.has_art(), "corpo provisório (Corda-Curta 1,8x)")
	assert_eq(boss.art_scale, 1.8)
	_wake(boss, 1.0 / 60.0)
	_hero.ground_pos = FRONT_AT
	boss.begin_attack("B")
	assert_eq(boss.anim_suffix, "_b", "o sufixo vai sempre, mas...")
	assert_eq(boss._anim("aviso"), "aviso", "...o provisório não tem aviso_b: cai no genérico")
	for _i: int in 5:
		_world.step(1.0 / 60.0)
	assert_eq(_sprite_of(boss).animation_name(), "aviso")
	assert_null(boss.art_layer(), "sem arte própria, sem camada de cabeça")


func test_resolve_body_falls_back_to_the_provisional_body_when_the_atlas_is_missing() -> void:
	# Arte que não existe no jogo + fallback: vale o corpo provisório.
	var missing: Dictionary = {"art": "vigia_inexistente", "scale": 1.0,
			"fallback": {"art": "corda_curta", "scale": 1.8}}
	var chosen: Dictionary = Vigia.resolve_body(missing)
	assert_eq(chosen["art"], "corda_curta")
	assert_eq(chosen["scale"], 1.8)
	assert_eq(chosen["height_px"], 112.0)
	# Com a arte do Vigia no jogo (as tiras), vale a arte própria.
	var body: Dictionary = {"art": "vigia", "scale": 1.0, "fallback": {"art": "corda_curta", "scale": 1.8}}
	var final_body: Dictionary = Vigia.resolve_body(body)
	assert_eq(final_body["art"], "vigia", "com a arte, vale a arte própria")
	assert_eq(final_body["scale"], 1.0)
	assert_eq(final_body["height_px"], 300.0)
	# Sem fallback no dado, vale o pedido (o Enemy cai no placeholder se não há arte).
	assert_eq(Vigia.resolve_body({"art": "vigia_inexistente", "scale": 1.0})["art"], "vigia_inexistente")
	# O dado de hoje: a arte própria, escala 1,0, 300 px.
	var file: Dictionary = GameData.load_json("res://assets/data/boss_vigia.json")
	var today: Dictionary = Vigia.resolve_body(file["body"])
	assert_eq(today["art"], "vigia", "o dado aponta para a arte própria")
	assert_eq(today["scale"], 1.0)
	assert_eq(today["height_px"], 300.0)


func test_other_enemies_do_not_change() -> void:
	var enemies: Dictionary = GameData.load_json("res://assets/data/combat_enemies.json")["enemies"]
	var melee: MeleeEnemy = (load(str((enemies["corda_curta"] as Dictionary)["scene"])) as PackedScene).instantiate()
	melee.setup(&"corda_curta", enemies["corda_curta"], 0.0)
	_world.add_enemy(melee, Vector2(14.0, 6.0))
	assert_eq(melee.anim_suffix, "")
	assert_eq(melee._anim("aviso"), "aviso")
	assert_eq(melee._anim("ataque"), "ataque")
	assert_eq(melee.state_span, 0.0)
	assert_null(melee.art_layer())
	var sprite: ActorSprite = melee.get_node("Sprite") as ActorSprite
	assert_false(sprite.spec_flag("ataque", "span"), "o golpe do Corda-Curta segue em fases")


# ------------------------------------------------------------------ cada golpe, o seu par

func test_each_attack_plays_its_own_pair_and_returns_to_walking() -> void:
	_with_art()
	for rate: float in RATES:
		var step: float = 1.0 / rate
		for letter: String in ["A", "B", "C", "D"]:
			var boss: Vigia = _spawn_boss(true)
			_wake(boss, step)
			_hero.ground_pos = FRONT_AT
			var seen: Dictionary = _record_attack(boss, letter, step)
			var low: String = letter.to_lower()
			var tag: String = "%d qps golpe %s" % [int(rate), letter]
			var names: Dictionary = seen["names"]
			assert_eq(names["telegraph"], "aviso_" + low, tag + ": aviso do par")
			assert_eq(names["striking"], "ataque_" + low, tag + ": ataque do par")
			for shot: Variant in seen["telegraph"]:
				assert_eq(str((shot as Dictionary)["anim"]), "aviso_" + low, tag + ": quadro do aviso certo")
			for shot: Variant in seen["striking"]:
				assert_eq(str((shot as Dictionary)["anim"]), "ataque_" + low, tag + ": quadro do ataque certo")
			# A brecha é de todos os golpes (não há brecha_x).
			assert_eq(names["recovering"], "brecha", tag + ": recuperação")
			for shot: Variant in seen["recovering"]:
				var anim: String = str((shot as Dictionary)["anim"])
				assert_true(anim == "brecha" or anim == "ataque_" + low, tag + ": brecha (ou a cauda do ataque): " + anim)
			assert_eq(boss.anim_suffix, "", tag + ": o sufixo some ao voltar a andar")
			_drop(boss)
			await get_tree().process_frame


func test_the_pendulum_and_the_thrust_play_the_whole_animation_over_the_whole_strike() -> void:
	_with_art()
	for rate: float in RATES:
		var step: float = 1.0 / rate
		for letter: String in ["B", "D"]:
			var boss: Vigia = _spawn_boss(true)
			_wake(boss, step)
			_hero.ground_pos = FRONT_AT
			var seen: Dictionary = _record_attack(boss, letter, step)
			var anim: String = "ataque_" + letter.to_lower()
			var shown: Array[int] = _indexes(seen["striking"], anim)
			var tag: String = "%d qps %s" % [int(rate), letter]
			assert_true(shown.size() > 0, tag + ": tocou durante o golpe")
			assert_eq(shown[0], 0, tag + ": começa no primeiro quadro")
			assert_eq(shown[shown.size() - 1], int(COUNTS[anim]) - 1, tag + ": termina no último quadro")
			assert_true(_is_sorted(shown), tag + ": quadros em ordem")
			# Passa por todos os quadros (nenhum pulado, nenhum parado demais): cada um dura ~strike/6.
			var counts: Dictionary = {}
			for index: int in shown:
				counts[index] = int(counts.get(index, 0)) + 1
			assert_eq(counts.size(), int(COUNTS[anim]), tag + ": todos os quadros aparecem")
			# O golpe inteiro vem dos dados (D: 3 círculos desde o corte do jam v2, antes 5): vale para qualquer balanceamento.
			var attack_data: Dictionary = ((GameData.load_json(Vigia.DATA_PATH)["vigia"] as Dictionary)["attacks"] as Dictionary)[letter]
			var strike: float = VigiaAttack.from_data(letter, attack_data).strike_total()
			var per_frame: float = strike / float(COUNTS[anim])
			for index: int in counts:
				var shown_for: float = float(counts[index]) * step
				assert_almost_eq(shown_for, per_frame, step * 2.5, tag + ": quadro %d dura o mesmo" % index)
			# A recuperação é a brecha, sem a cauda do ataque (o golpe já cobriu o tempo todo).
			for shot: Variant in seen["recovering"]:
				assert_eq(str((shot as Dictionary)["anim"]), "brecha", tag + ": depois do golpe, brecha")
			_drop(boss)
			await get_tree().process_frame


func test_the_sweep_and_the_toll_keep_the_phases_with_the_tail() -> void:
	_with_art()
	for letter: String in ["A", "C"]:
		var boss: Vigia = _spawn_boss(true)
		_wake(boss, 1.0 / 60.0)
		_hero.ground_pos = FRONT_AT
		var seen: Dictionary = _record_attack(boss, letter, 1.0 / 60.0)
		var anim: String = "ataque_" + letter.to_lower()
		var in_strike: Array[int] = _indexes(seen["striking"], anim)
		# O relógio do desenho do Enemy (_strike_clock) corre um passo à frente do estado: o último passo do golpe
		# já pode mostrar o quadro seguinte. Fora isso, o acerto é o quadro do impacto (o 4º de 6, índice 3: fases [3,1,2])
		# enquanto dura; os 3 de preparo ficam para o aviso.
		assert_true(in_strike.size() > 0 and in_strike[0] == 3 and in_strike.count(3) >= in_strike.size() - 2,
				"%s: o acerto é o quadro do impacto (3) enquanto dura (viu %s)" % [letter, str(in_strike.slice(0, 3)) + "..." + str(in_strike.slice(maxi(in_strike.size() - 3, 0)))])
		var in_tail: Array[int] = _indexes(seen["recovering"], anim)
		assert_true(in_tail.size() > 0, "%s: a cauda volta pelos quadros seguintes" % letter)
		assert_true(_is_sorted(in_tail) and in_tail[0] >= 4, "%s: cauda em ordem, nos 2 quadros depois do impacto" % letter)
		_drop(boss)
		await get_tree().process_frame


func test_a_missing_pair_falls_back_to_the_generic_animation() -> void:
	# Atlas sem aviso_c/ataque_c: o golpe C usa aviso/ataque; os outros seguem no par.
	_with_art(false, ["aviso_c", "ataque_c"])
	var boss: Vigia = _spawn_boss(true)
	_wake(boss, 1.0 / 60.0)
	_hero.ground_pos = FRONT_AT
	var seen_c: Dictionary = _record_attack(boss, "C", 1.0 / 60.0)
	assert_eq((seen_c["names"] as Dictionary)["telegraph"], "aviso", "C sem par: aviso genérico")
	assert_eq((seen_c["names"] as Dictionary)["striking"], "ataque", "C sem par: ataque genérico")
	_hero.ground_pos = FRONT_AT
	var seen_a: Dictionary = _record_attack(boss, "A", 1.0 / 60.0)
	assert_eq((seen_a["names"] as Dictionary)["telegraph"], "aviso_a", "A tem par")


# ------------------------------------------------------------------ nenhum tempo muda

func test_the_art_does_not_change_any_combat_time_at_60_and_144_fps() -> void:
	for rate: float in RATES:
		var step: float = 1.0 / rate
		for letter: String in ["A", "B", "C", "D"]:
			_forget_atlases()
			var plain: Vigia = _spawn_boss(false)
			_wake(plain, step)
			_hero.ground_pos = FRONT_AT
			var without_art: Dictionary = _record_attack(plain, letter, step)
			_drop(plain)
			await get_tree().process_frame
			_with_art()
			var own: Vigia = _spawn_boss(true)
			_wake(own, step)
			_hero.ground_pos = FRONT_AT
			var with_art: Dictionary = _record_attack(own, letter, step)
			assert_eq(float(with_art["seconds"]), float(without_art["seconds"]),
					"%d qps %s: o golpe dura o mesmo com e sem a arte" % [int(rate), letter])
			assert_eq((with_art["telegraph"] as Array).size(), (without_art["telegraph"] as Array).size(), "aviso igual")
			assert_eq((with_art["striking"] as Array).size(), (without_art["striking"] as Array).size(), "golpe igual")
			_drop(own)
			await get_tree().process_frame


# ------------------------------------------------------------------ despertar e virada

func test_waking_up_and_the_phase_turn_play_their_own_animations_over_2_seconds() -> void:
	_with_art()
	for rate: float in RATES:
		var step: float = 1.0 / rate
		var boss: Vigia = _spawn_boss(true)
		var sprite: ActorSprite = _sprite_of(boss)
		var woke: Array[int] = []
		for _i: int in int(ceil(2.0 / step)) - 1:
			_world.step(step)
			if boss.state == Enemy.State.SPAWNING:
				assert_eq(sprite.animation_name(), "despertar", "%d qps: acordando" % int(rate))
				woke.append(int(_decode(sprite)["index"]))
		assert_eq(woke[0], 0)
		assert_eq(woke[woke.size() - 1], int(COUNTS["despertar"]) - 1, "%d qps: o despertar chega ao último quadro" % int(rate))
		assert_true(_is_sorted(woke), "%d qps: em ordem" % int(rate))
		assert_almost_eq(float(woke.size()) * step, 2.0, step * 2.0, "dura os 2,0 s do wake_delay")
		boss._pause_left = 1000.0
		_hero.ground_pos = FRONT_AT
		boss.health = boss.max_health * 0.4
		boss._on_damaged(null)
		assert_true(boss._turn_pending)
		var turned: Array[int] = []
		var guard: int = 0
		while guard < int(ceil(2.6 / step)):
			_world.step(step)
			guard += 1
			if boss.state == Enemy.State.STUNNED:
				assert_eq(sprite.animation_name(), "virada", "%d qps: virando" % int(rate))
				turned.append(int(_decode(sprite)["index"]))
			elif not turned.is_empty():
				break
		assert_eq(turned[0], 0)
		assert_eq(turned[turned.size() - 1], int(COUNTS["virada"]) - 1, "%d qps: a virada chega ao último quadro" % int(rate))
		assert_true(_is_sorted(turned))
		assert_almost_eq(float(turned.size()) * step, 2.0, step * 2.5, "a virada dura os 2,0 s")
		_drop(boss)
		await get_tree().process_frame


# ------------------------------------------------------------------ cabeça trincada na fase 2

func test_phase_two_draws_the_cracked_head_over_the_same_body_frame() -> void:
	_with_art(true)
	var boss: Vigia = _spawn_boss(true)
	var sprite: ActorSprite = _sprite_of(boss)
	_wake(boss, 1.0 / 60.0)
	_hero.ground_pos = FRONT_AT
	_world.step(1.0 / 60.0)
	assert_true(boss.art_layer() == null or not boss.art_layer().visible, "fase 1: sem a cabeça trincada")
	boss.enter_phase(1)
	var layer: ActorSprite = boss.art_layer()
	assert_not_null(layer, "fase 2: a camada existe")
	boss.begin_attack("B")
	for _i: int in 40:
		_world.step(1.0 / 60.0)
		var body: Dictionary = _decode(sprite)
		assert_true(layer.visible, "a cabeça aparece no lado se")
		var head: Dictionary = _decode(layer, 100.0)
		assert_eq(head["anim"], body["anim"], "mesma animação")
		assert_eq(head["index"], body["index"], "mesmo quadro")
		assert_eq(layer.texture, _tex_head, "é o atlas da cabeça")
		assert_eq(layer.flip_h, sprite.flip_h, "mesmo espelho")
	# Vista de costas (ne): a cabeça só existe no lado se, então some.
	boss.current_attack = null
	boss._enter_moving(0.0)
	_hero.ground_pos = BEHIND_AT
	for _i: int in 5:
		_world.step(1.0 / 60.0)
	assert_eq(_decode(sprite)["side"], "ne", "o corpo mostra as costas")
	assert_false(layer.visible, "de costas a cabeça trincada não aparece")


# [Chefe 02/12 16:00] Antes: sem o atlas da cabeça não havia camada. Agora a rachadura da fase 2 existe em TIRAS
# (char_vigia_cabeca_f2_*_se_512.png): sem atlas, a camada vem delas (teste dela em test_vigia_2d_tiras.gd).
func test_without_the_head_atlas_the_layer_comes_from_the_strips() -> void:
	_with_art(false)
	var boss: Vigia = _spawn_boss(true)
	_wake(boss, 1.0 / 60.0)
	boss.enter_phase(1)
	_world.step(1.0 / 60.0)
	assert_not_null(boss.art_layer(), "sem o atlas da cabeça, a camada vem das tiras")
	if boss.art_layer() != null:
		assert_true(boss.art_layer()._atlas.is_empty(), "em tiras")
	assert_eq(boss.phase_index, 1)
