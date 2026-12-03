extends GutTest
## VOLTA AO 2D (02/12/2026): as funções _3d_test_* conferiam a arte 3D (atlas do herói, Atirador ou Tique) e estão desligadas (o GUT não roda função que começa com _); para religar com a arte 3D, tire o prefixo _3d_. Lista em tests/unit/antigo/LEIA_ME_volta_ao_2d.md.
## G5: preparo do golpe do herói em 8 direções (5 vistas + 3 espelhos) em ActorSprite.
## Confere a escolha de vista e espelho nas 8 direções, a volta ao atlas oficial no ativo e na
## recuperação, a reserva quando o atlas de preparo não existe, e a passagem preparo -> ativo em
## combate real a 60 e 144 qps (sem janela).

const PREP_JSON: String = "res://assets/art/characters/char_heroipreparo_atlas_unico.json"
const PREP_PNG: String = "res://assets/art/characters/char_heroipreparo_atlas_unico.png"
const PREP_N_PNG: String = "res://assets/art/characters/char_heroipreparo_atlas_unico_n.png"
const MAIN_PNG: String = "res://assets/art/characters/char_heroi_atlas_unico.png"
const MAIN_N_PNG: String = "res://assets/art/characters/char_heroi_atlas_unico_n.png"
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const FRAME: float = 256.0
const PIVOT: Vector2 = Vector2(128.0, 224.0)
const RATES: Array[float] = [60.0, 144.0]
const PREP_COUNTS: Dictionary = {"ataque1": 3, "ataque2": 3, "ataque3": 4}
## As 8 direções na tela (0° = L, +45° = SE, +90° = S ... -45° = NE) e a vista esperada em LEIA_ME_G5.md.
const EIGHT_DIRS: Array[Dictionary] = [
	{"label": "L", "screen": Vector2(1.0, 0.0), "side": "e", "flip": false},
	{"label": "SE", "screen": Vector2(1.0, 1.0), "side": "se", "flip": false},
	{"label": "S", "screen": Vector2(0.0, 1.0), "side": "s", "flip": false},
	{"label": "SO", "screen": Vector2(-1.0, 1.0), "side": "se", "flip": true},
	{"label": "O", "screen": Vector2(-1.0, 0.0), "side": "e", "flip": true},
	{"label": "NO", "screen": Vector2(-1.0, -1.0), "side": "ne", "flip": true},
	{"label": "N", "screen": Vector2(0.0, -1.0), "side": "norte", "flip": false},
	{"label": "NE", "screen": Vector2(1.0, -1.0), "side": "ne", "flip": false},
]

var _prep_data: Dictionary = {}


func before_all() -> void:
	_prep_data = GameData.load_json(PREP_JSON)


func after_each() -> void:
	ActorSprite._atlases.erase("heroipreparo")


func _ground_for_screen(screen_dir: Vector2) -> Vector2:
	return Iso.to_ground(screen_dir * 100.0).normalized()


func _prep_rect(animation: String, side: String, index: int) -> Dictionary:
	var real: String = "ataque3" if animation == "especial" else animation
	var frames: Array = ((_prep_data["animations"] as Dictionary)[real] as Dictionary)[side]
	var rec: Dictionary = frames[index]
	return rec


func _3d_test_the_prep_atlas_file_is_sound_and_has_50_frames() -> void:
	assert_eq(str(_prep_data.get("schema", "")), "trimmed_atlas_v1")
	var size: Vector2 = Vector2(float(_prep_data["size"][0]), float(_prep_data["size"][1]))
	var color: Texture2D = load(PREP_PNG) as Texture2D
	var normal: Texture2D = load(PREP_N_PNG) as Texture2D
	assert_not_null(color)
	assert_not_null(normal)
	assert_eq(color.get_size(), size)
	assert_eq(normal.get_size() * 2.0, size, "relevo em metade da resolução")
	var total: int = 0
	for anim: String in PREP_COUNTS:
		for side: String in ["s", "se", "e", "ne", "norte"]:
			var frames: Array = ((_prep_data["animations"] as Dictionary)[anim] as Dictionary)[side]
			assert_eq(frames.size(), int(PREP_COUNTS[anim]), "%s %s" % [anim, side])
			for raw: Variant in frames:
				var rec: Dictionary = raw
				var area: Rect2 = Rect2(float(rec["x"]), float(rec["y"]), float(rec["w"]), float(rec["h"]))
				assert_true(Rect2(Vector2.ZERO, size).encloses(area), "%s %s dentro da imagem" % [anim, side])
				assert_eq(int(area.position.x) % 2 + int(area.position.y) % 2
						+ int(area.size.x) % 2 + int(area.size.y) % 2, 0, "coordenadas pares")
				assert_true(float(rec["ox"]) >= 0.0 and float(rec["oy"]) >= 0.0
						and float(rec["ox"]) + area.size.x <= FRAME and float(rec["oy"]) + area.size.y <= FRAME,
						"%s %s cabe no quadro de 256 px" % [anim, side])
				total += 1
	assert_eq(total, 50, "50 quadros de preparo")


func test_prep_view_picks_the_exact_side_and_flip_for_all_8_directions() -> void:
	for entry: Dictionary in EIGHT_DIRS:
		var ground_dir: Vector2 = _ground_for_screen(entry["screen"] as Vector2)
		var view: Dictionary = ActorSprite.prep_view(ground_dir)
		assert_eq(str(view.get("side", "")), str(entry["side"]), "%s: vista" % entry["label"])
		assert_eq(bool(view.get("flip", false)), bool(entry["flip"]), "%s: espelho" % entry["label"])
	assert_true(ActorSprite.prep_view(Vector2.ZERO).is_empty(), "vetor nulo devolve vazio")


func _3d_test_windup_uses_prep_atlas_with_relief_and_pivot_in_all_8_directions() -> void:
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	var prep_tex: Texture2D = load(PREP_PNG) as Texture2D
	var prep_norm: Texture2D = load(PREP_N_PNG) as Texture2D
	var prep_size: Vector2 = prep_tex.get_size()
	for anim: String in ["ataque1", "ataque2", "ataque3", "especial"]:
		for entry: Dictionary in EIGHT_DIRS:
			var ground_dir: Vector2 = _ground_for_screen(entry["screen"] as Vector2)
			sprite.play_phases(anim, 0.12, 0.10, 0.14, 0.0, ground_dir)
			var rec: Dictionary = _prep_rect(anim, str(entry["side"]), 0)
			var want_rect: Rect2 = Rect2(float(rec["x"]), float(rec["y"]), float(rec["w"]), float(rec["h"]))
			assert_eq(sprite.texture, prep_tex, "%s %s: textura de preparo" % [anim, entry["label"]])
			assert_eq(sprite.region_rect, want_rect, "%s %s: recorte do quadro 0" % [anim, entry["label"]])
			assert_eq(sprite.flip_h, bool(entry["flip"]), "%s %s: espelho" % [anim, entry["label"]])
			assert_eq(sprite.frame_index(), 0)
			assert_eq(sprite._material.get_shader_parameter("normal_tex"), prep_norm, "relevo de preparo")
			assert_eq(float(sprite._material.get_shader_parameter("normal_flip")),
					-1.0 if bool(entry["flip"]) else 1.0, "normal_flip acompanha o espelho")
			var got_uv: Vector4 = sprite._material.get_shader_parameter("frame_uv")
			assert_almost_eq(got_uv.x, want_rect.position.x / prep_size.x, 0.0001)
			assert_almost_eq(got_uv.z, want_rect.end.x / prep_size.x, 0.0001)
			# O pé continua exatamente em (0, 0), com ou sem espelho.
			var ox: float = float(rec["ox"])
			var w: float = float(rec["w"])
			var feet_x: float = sprite.offset.x + ((w - (PIVOT.x - ox)) if sprite.flip_h else (PIVOT.x - ox))
			var feet_y: float = sprite.offset.y + (PIVOT.y - float(rec["oy"]))
			assert_eq(Vector2(feet_x, feet_y), Vector2.ZERO, "%s %s: pé no pivô" % [anim, entry["label"]])


func _3d_test_active_and_recovery_return_to_the_official_atlas() -> void:
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	var prep_tex: Texture2D = load(PREP_PNG) as Texture2D
	var main_tex: Texture2D = load(MAIN_PNG) as Texture2D
	var main_norm: Texture2D = load(MAIN_N_PNG) as Texture2D
	for anim: String in ["ataque1", "ataque2", "ataque3", "especial"]:
		var ground_dir: Vector2 = _ground_for_screen(Vector2(1.0, 0.0)) # Leste (vista "e" só no preparo)
		sprite.play_phases(anim, 0.12, 0.10, 0.14, 0.02, ground_dir)
		assert_eq(sprite.texture, prep_tex, "%s: preparo usa atlas de preparo" % anim)
		sprite.play_phases(anim, 0.12, 0.10, 0.14, 0.125, ground_dir)
		assert_eq(sprite.texture, main_tex, "%s: ativo volta ao atlas oficial" % anim)
		assert_eq(sprite._material.get_shader_parameter("normal_tex"), main_norm, "%s: relevo oficial no ativo" % anim)
		sprite.play_phases(anim, 0.12, 0.10, 0.14, 0.25, ground_dir)
		assert_eq(sprite.texture, main_tex, "%s: recuperação segue no atlas oficial" % anim)


func _3d_test_without_the_prep_atlas_the_hero_falls_back_to_the_official_atlas() -> void:
	ActorSprite._atlases["heroipreparo"] = {}
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	var main_tex: Texture2D = load(MAIN_PNG) as Texture2D
	assert_true(sprite._prep_atlas.is_empty(), "sem atlas de preparo")
	for entry: Dictionary in EIGHT_DIRS:
		var ground_dir: Vector2 = _ground_for_screen(entry["screen"] as Vector2)
		sprite.play_phases("ataque1", 0.12, 0.10, 0.14, 0.0, ground_dir)
		assert_eq(sprite.texture, main_tex, "%s: reserva no atlas oficial" % entry["label"])
		assert_eq(sprite.frame_index(), 0)


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.aim = current.aim
		return current


func _3d_test_combat_windup_to_active_transition_works_at_60_and_144_fps() -> void:
	var prep_tex: Texture2D = load(PREP_PNG) as Texture2D
	var main_tex: Texture2D = load(MAIN_PNG) as Texture2D
	for rate: float in RATES:
		HoraParada.forget_run()
		var input: FakeInput = FakeInput.new()
		var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
		room.hero_input_source = input
		room.room_override = {
			"size_u": [20, 12],
			"hero_start": [10, 6],
			"attack_tokens": {"melee": 1, "ranged": 1},
			"token_rest": 0.0,
			"waves": [],
		}
		add_child_autofree(room)
		room.set_process(false)
		room.world.set_process(false)
		var hero: Hero = room.hero
		var sprite: ActorSprite = hero.get_node_or_null(^"Sprite") as ActorSprite
		assert_not_null(sprite)
		var step: float = 1.0 / rate
		for entry: Dictionary in EIGHT_DIRS:
			var aim_ground: Vector2 = _ground_for_screen(entry["screen"] as Vector2)
			input.next.aim = aim_ground
			input.next.attack_pressed = true
			var saw_prep: bool = false
			var saw_active: bool = false
			var saw_prep_before_active: bool = false
			var prep_frames: int = 3
			for _i: int in int(ceil(0.8 * rate)):
				room.world.step(step)
				if hero.state == Hero.State.ATTACK:
					var anim: String = sprite.animation_name()
					prep_frames = int(PREP_COUNTS.get(anim, 3))
					var idx: int = sprite.frame_index()
					if idx < prep_frames:
						assert_eq(sprite.texture, prep_tex,
								"%d qps %s: preparo usa atlas de preparo" % [int(rate), entry["label"]])
						assert_eq(sprite.flip_h, bool(entry["flip"]),
								"%d qps %s: espelho no preparo" % [int(rate), entry["label"]])
						saw_prep = true
					else:
						assert_eq(sprite.texture, main_tex,
								"%d qps %s: ativo/recuperação usa atlas oficial" % [int(rate), entry["label"]])
						if saw_prep:
							saw_prep_before_active = true
						saw_active = true
				elif saw_active:
					break
			assert_true(saw_prep, "%d qps %s: passou pelo preparo" % [int(rate), entry["label"]])
			assert_true(saw_active, "%d qps %s: passou pelo ativo" % [int(rate), entry["label"]])
			assert_true(saw_prep_before_active, "%d qps %s: preparo veio antes do ativo" % [int(rate), entry["label"]])
			# Espera o combo expirar para o golpe seguinte voltar ao idle.
			for _j: int in int(ceil(0.6 * rate)):
				room.world.step(step)
		room.queue_free()
		await get_tree().process_frame
