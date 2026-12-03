extends SceneTree

const ROOM: PackedScene = preload("res://scenes/rooms/combat_room.tscn")
const STEP: float = 1.0 / 60.0
const DIRECTIONS: Array[Vector2] = [
	Vector2.RIGHT, Vector2(1, 1), Vector2.DOWN, Vector2(-1, 1),
	Vector2.LEFT, Vector2(-1, -1), Vector2.UP, Vector2(1, -1),
]
const CROP: Vector2i = Vector2i(640, 410)
const POINTER: Vector2 = Vector2(-286, -164)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1 or not DirAccess.dir_exists_absolute(args[0]):
		quit(2)
		return
	var room: CombatRoom = ROOM.instantiate() as CombatRoom
	var arena: Dictionary = GameData.room("mostrador_iv").duplicate(true)
	(arena["camera"] as Dictionary)["zoom"] = 1.0
	arena["waves"] = []
	arena["hero_start"] = [18, 18]
	room.room_override = arena
	root.add_child(room)
	room.set_process(false)
	room.world.set_process(false)
	var hero: Hero = room.hero
	var sprite: ActorSprite = hero._sprite
	var start: Vector2 = hero.ground_pos
	var screen_start: Vector2 = Iso.to_screen(start)
	var pointer: Vector2 = screen_start + POINTER
	var wheel: Dictionary = sprite._wheel
	var run_spec: Dictionary = sprite._animations["corrida"].duplicate(true)
	await RenderingServer.frame_post_draw
	var origin: Vector2i = Vector2i(hero.get_global_transform_with_canvas().origin) - CROP / 2
	var camera_center: Vector2 = room.world.camera.center
	var result: Dictionary = {}
	for mode: String in ["antes", "depois"]:
		var before: bool = mode == "antes"
		hero._body_follows_move = not before
		hero._run_by_distance = not before
		sprite._wheel = {} if before else wheel
		(sprite._animations["corrida"] as Dictionary)["fps"] = 12 if before else run_spec["fps"]
		var runs: Array = []
		for i: int in DIRECTIONS.size():
			hero.ground_pos = start
			hero.position = screen_start
			hero._is_moving = false
			hero._advance_run_clock(0.0)
			var command: HeroInput = HeroInput.new()
			command.move = Iso.input_to_ground(DIRECTIONS[i].normalized())
			var samples: Array = []
			for tick: int in 42:
				command.aim = Iso.screen_dir_to_ground(pointer - Iso.to_screen(hero.ground_pos))
				hero._tick_free(command, STEP)
				hero._advance_run_clock(STEP)
				hero.position = Iso.to_screen(hero.ground_pos)
				hero._update_sprite()
				samples.append([hero.position.x, hero.position.y, sprite.shown_side(),
						sprite.frame_index(), sprite.flip_h, sprite.offset.x + 128.0,
						sprite.offset.y + 224.0])
				if tick % 3 == 0:
					await RenderingServer.frame_post_draw
					var image: Image = root.get_texture().get_image()
					var frame: Image = image.get_region(Rect2i(origin, CROP))
					if frame.save_png(args[0].path_join("%s-%d-%02d.png" % [mode, i, tick / 3])) != OK:
						quit(3)
						return
			runs.append(samples)
		result[mode] = runs
	assert(room.world.camera.center == camera_center)
	var report: FileAccess = FileAccess.open(args[0].path_join("sonda.json"), FileAccess.WRITE)
	report.store_string(JSON.stringify(result))
	report.close()
	print("mira fixa no canto, camera fixa, 8 direcoes, 2 modos, 14 quadros por trecho")
	quit(0)
