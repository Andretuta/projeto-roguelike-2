extends GutTest
## VOLTA AO 2D (02/12/2026): as funções _3d_test_* conferiam a arte 3D (atlas do herói, Atirador ou Tique) e estão desligadas (o GUT não roda função que começa com _); para religar com a arte 3D, tire o prefixo _3d_. Lista em tests/unit/antigo/LEIA_ME_volta_ao_2d.md.
## O atlas de 8 direções do golpe vale em TODAS as fases (preparo, ativo e recuperação) quando a vista e o quadro
## existem nele, por golpe (ataque1/2/3; o especial segue o ataque3), e volta ao atlas oficial quadro a quadro
## quando falta um quadro ou uma vista. Usa atlas de mentira (sem depender da arte nova), a 60 e 144 qps.

const MAIN_PNG: String = "res://assets/art/characters/char_heroi_atlas_unico.png"
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const RATES: Array[float] = [60.0, 144.0]
const VIEWS: Array[String] = ["s", "se", "e", "ne", "norte"]
const FULL_COUNTS: Dictionary = {"ataque1": 12, "ataque2": 12, "ataque3": 16}
## 8 direções na tela e a vista esperada (as mesmas de LEIA_ME_G5.md).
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

var _fake_tex: Texture2D = null


func before_all() -> void:
	_fake_tex = ImageTexture.create_from_image(Image.create_empty(128, 128, false, Image.FORMAT_RGBA8))


func after_each() -> void:
	ActorSprite._atlases.erase("heroipreparo")


func _ground(screen_dir: Vector2) -> Vector2:
	return Iso.to_ground(screen_dir * 100.0).normalized()


## Atlas de mentira: counts = {animação: quadros}; cada quadro tem o recorte (2 * índice, 2 * vista, 2, 2),
## então o teste lê de volta qual quadro de qual vista está na tela. skip_views/skip_from tiram vistas e quadros.
func _fake_atlas(counts: Dictionary, skip_views: Array = [], skip_from: Dictionary = {}) -> Dictionary:
	var animations: Dictionary = {}
	for anim: String in counts:
		var sides: Dictionary = {}
		for view_index: int in VIEWS.size():
			var view: String = VIEWS[view_index]
			if skip_views.has(view):
				continue
			var frames: Array = []
			var total: int = int(skip_from.get(anim, counts[anim]))
			for index: int in mini(total, int(counts[anim])):
				frames.append({"region": Rect2(2.0 * index, 2.0 * view_index, 2.0, 2.0), "origin": Vector2(40.0, 30.0)})
			sides[view] = frames
		animations[anim] = sides
	return {"color": _fake_tex, "normal": null, "size": _fake_tex.get_size(), "animations": animations}


func _want_rect(view: String, index: int) -> Rect2:
	return Rect2(2.0 * index, 2.0 * VIEWS.find(view), 2.0, 2.0)


func _sweep(sprite: ActorSprite, anim: String, ground_dir: Vector2) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	var t: float = 0.0
	while t <= 0.40:
		sprite.play_phases(anim, 0.12, 0.10, 0.14, t, ground_dir)
		seen.append({"index": sprite.frame_index(), "tex": sprite.texture, "rect": sprite.region_rect,
				"flip": sprite.flip_h})
		t += 0.004
	return seen


func _3d_test_complete_atlas_is_used_in_every_phase_without_switching_atlas() -> void:
	ActorSprite._atlases["heroipreparo"] = _fake_atlas(FULL_COUNTS)
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	for anim: String in ["ataque1", "ataque2", "ataque3", "especial"]:
		var total: int = int(FULL_COUNTS["ataque3" if anim == "especial" else anim])
		for entry: Dictionary in EIGHT_DIRS:
			var last: int = -1
			var max_index: int = 0
			for shot: Dictionary in _sweep(sprite, anim, _ground(entry["screen"] as Vector2)):
				var index: int = int(shot["index"])
				assert_eq(shot["tex"], _fake_tex, "%s %s q%d: atlas novo, sem troca" % [anim, entry["label"], index])
				assert_eq(shot["rect"], _want_rect(str(entry["side"]), index), "%s %s q%d: vista e quadro" % [anim, entry["label"], index])
				assert_eq(bool(shot["flip"]), bool(entry["flip"]), "%s %s q%d: espelho" % [anim, entry["label"], index])
				assert_true(index >= last, "%s %s: quadros em ordem" % [anim, entry["label"]])
				last = index
				max_index = maxi(max_index, index)
			assert_eq(max_index, total - 1, "%s %s: chegou ao último quadro" % [anim, entry["label"]])


func _3d_test_missing_frames_fall_back_to_the_official_atlas_frame_by_frame() -> void:
	# ataque1 só tem 8 dos 12 quadros: os quadros 8 a 11 saem do oficial; os outros, do atlas novo.
	ActorSprite._atlases["heroipreparo"] = _fake_atlas(FULL_COUNTS, [], {"ataque1": 8})
	var main_tex: Texture2D = load(MAIN_PNG) as Texture2D
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	for entry: Dictionary in EIGHT_DIRS:
		var saw_new: bool = false
		var saw_official: bool = false
		for shot: Dictionary in _sweep(sprite, "ataque1", _ground(entry["screen"] as Vector2)):
			var index: int = int(shot["index"])
			if index < 8:
				assert_eq(shot["tex"], _fake_tex, "%s q%d: atlas novo" % [entry["label"], index])
				saw_new = true
			else:
				assert_eq(shot["tex"], main_tex, "%s q%d: volta ao oficial" % [entry["label"], index])
				saw_official = true
		assert_true(saw_new and saw_official, "%s: passou pelos dois atlas" % entry["label"])


func _3d_test_a_missing_view_or_a_missing_strike_falls_back_to_the_official_atlas() -> void:
	# Sem a vista "norte" e sem o golpe ataque2: N cai no oficial; ataque2 inteiro cai no oficial.
	var counts: Dictionary = {"ataque1": 12, "ataque3": 16}
	ActorSprite._atlases["heroipreparo"] = _fake_atlas(counts, ["norte"])
	var main_tex: Texture2D = load(MAIN_PNG) as Texture2D
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	for shot: Dictionary in _sweep(sprite, "ataque1", _ground(Vector2(0.0, -1.0))):
		assert_eq(shot["tex"], main_tex, "N sem a vista norte: oficial")
	for shot: Dictionary in _sweep(sprite, "ataque1", _ground(Vector2(1.0, 0.0))):
		assert_eq(shot["tex"], _fake_tex, "L tem a vista e: atlas novo")
	for shot: Dictionary in _sweep(sprite, "ataque2", _ground(Vector2(1.0, 0.0))):
		assert_eq(shot["tex"], main_tex, "ataque2 não está no atlas novo: oficial")


func _3d_test_without_the_atlas_everything_is_official_like_today() -> void:
	ActorSprite._atlases["heroipreparo"] = {}
	var main_tex: Texture2D = load(MAIN_PNG) as Texture2D
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	for entry: Dictionary in EIGHT_DIRS:
		for shot: Dictionary in _sweep(sprite, "ataque1", _ground(entry["screen"] as Vector2)):
			assert_eq(shot["tex"], main_tex, "%s: reserva no atlas oficial" % entry["label"])


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.aim = current.aim
		return current


func _3d_test_combat_strike_keeps_one_atlas_from_windup_to_recovery_at_60_and_144_fps() -> void:
	for rate: float in RATES:
		ActorSprite._atlases["heroipreparo"] = _fake_atlas({"ataque1": 12})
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
			input.next.aim = _ground(entry["screen"] as Vector2)
			input.next.attack_pressed = true
			var seen: Dictionary = {}
			for _i: int in int(ceil(0.9 * rate)):
				room.world.step(step)
				if hero.state == Hero.State.ATTACK and sprite.animation_name() == "ataque1":
					assert_eq(sprite.texture, _fake_tex, "%d qps %s q%d: um atlas só" % [int(rate), entry["label"], sprite.frame_index()])
					assert_eq(sprite.flip_h, bool(entry["flip"]), "%d qps %s: espelho" % [int(rate), entry["label"]])
					seen[sprite.frame_index()] = true
			assert_true(seen.has(0) and seen.has(11), "%d qps %s: golpe inteiro, do q0 ao q11 (viu %s)" % [int(rate), entry["label"], str(seen.keys())])
			for _j: int in int(ceil(0.6 * rate)):
				room.world.step(step)
		room.queue_free()
		await get_tree().process_frame
		ActorSprite._atlases.erase("heroipreparo")
