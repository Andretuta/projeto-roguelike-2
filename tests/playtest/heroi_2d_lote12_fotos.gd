extends SceneTree
## Sonda do lote 12. Usa a sala do Vigia e simula a Badalada e dois acertos.
## Passar --shots=res://... e --frames-dir=... depois do separador de argumentos.

const ROOM: PackedScene = preload("res://scenes/rooms/combat_room.tscn")
const STEP: float = 1.0 / 120.0

class ProbeInput extends HeroInputSource:
	var command: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = command
		command = HeroInput.new()
		command.aim = current.aim
		return current

var _special_se_only: bool = false
var _shots: String
var _frames_dir: String
var _preview_damage: bool = false
var _room: CombatRoom
var _sprite: ActorSprite


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--frames-dir="):
			_frames_dir = argument.trim_prefix("--frames-dir=")
		elif argument == "--badalada-se":
			_special_se_only = true
		elif argument == "--preview-dano":
			_preview_damage = true
	if _shots.is_empty() or _frames_dir.is_empty() or ShotGuard.refuses(_shots) or ShotGuard.refuses(_frames_dir):
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_frames_dir))
	_run.call_deferred()


func _run() -> void:
	var input: ProbeInput = ProbeInput.new()
	input.command.aim = Iso.input_to_ground((Vector2(1, 1) if _special_se_only else Vector2(1, -1)).normalized())
	var arena: Dictionary = GameData.room("mostrador_iv").duplicate(true)
	(arena["camera"] as Dictionary)["zoom"] = 1.0
	arena["waves"] = []
	arena["hero_start"] = [18, 18]
	_room = ROOM.instantiate() as CombatRoom
	_room.room_override = arena
	_room.hero_input_source = input
	root.add_child(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_sprite = _room.hero.get_node_or_null(^"Sprite") as ActorSprite
	if _sprite == null:
		quit(3)
		return
	for i: int in 5:
		await RenderingServer.frame_post_draw
	print("[lote12] arena mostrador_iv, zoom=%.2f, viewport=%s" % [_room.world.camera.zoom_level(), str(root.size)])
	_room.world.step(STEP)
	input.command.special_pressed = true
	var special_photo: String = "badalada-se-impacto" if _special_se_only else "01-badalada-ne-impacto"
	if not await _capture("especial", 6, 2, special_photo):
		quit(4)
		return
	if _special_se_only:
		quit(0)
		return
	for i: int in 36:
		_room.world.step(STEP)
	if not _hit(1.0) or not await _capture("dano", 3, 1, "02-dano-ne"):
		quit(5)
		return
	for i: int in 60:
		_room.world.step(STEP)
	if not _hit(_room.hero.max_health) or not await _capture("morte", 10, 9, "03-morte-ne-ultimo-quadro"):
		quit(6)
		return
	quit(0)


func _hit(damage: float) -> bool:
	var strike: Strike = Strike.new()
	strike.damage = damage
	return _room.hero.take_hit(strike)


func _capture(animation: String, count: int, pick: int, photo: String) -> bool:
	var next: int = 0
	var pose_seconds: Array[float] = []
	var drawn_at: float = 0.0
	var preview_clock: float = 0.0
	for tick: int in 240:
		_room.world.step(STEP)
		if animation == "dano" and _preview_damage:
			# Prova da tira no jogo enquanto o gancho oficial espera a edição do Líder.
			_sprite.play_clock(animation, preview_clock, _room.hero.facing)
			preview_clock += STEP
		if _sprite.shown_animation() != animation:
			if next == count:
				pose_seconds.append(float(tick) * STEP - drawn_at)
				break
			continue
		var index: int = _sprite.frame_index()
		if index != next:
			if animation == "morte" and next == count:
				pose_seconds.append(0.16)
				break
			continue
		var side: String = "se" if _special_se_only else "ne"
		if _sprite.shown_side() != side or _sprite.flip_h:
			push_error("Esperava a vista %s sem espelho (%s)" % [side, animation])
			return false
		if animation == "especial" and index == pick and not _room.hero.is_strike_active():
			push_error("O quadro da Badalada ainda não está ativo")
			return false
		if next > 0:
			pose_seconds.append(float(tick) * STEP - drawn_at)
		drawn_at = float(tick) * STEP
		var normal: Texture2D = _sprite._material.get_shader_parameter("normal_tex") as Texture2D
		print("[lote12] %s q%d, textura=%s relevo=%s" % [
			animation, index + 1, _sprite.texture.resource_path.get_file(),
			normal.resource_path.get_file() if normal != null else "ausente"])
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var feet: Vector2i = Vector2i(_sprite.get_global_transform_with_canvas().origin)
		var crop_origin: Vector2i = feet - Vector2i(320, 260)
		crop_origin = crop_origin.clamp(Vector2i.ZERO, image.get_size() - Vector2i(640, 400))
		var crop: Image = image.get_region(Rect2i(crop_origin, Vector2i(640, 400)))
		if crop.save_png("%s/%s-%02d.png" % [_frames_dir, animation, index]) != OK:
			return false
		if index == pick and image.save_png("%s/%s.png" % [_shots, photo]) != OK:
			return false
		next += 1
	if next != count or (pose_seconds.size() != count and not (animation == "dano" and _preview_damage)):
		push_error("%s: %d de %d quadros" % [animation, next, count])
		return false
	if animation == "dano" and _preview_damage:
		print("[lote12] dano prévia comandada após acerto real. Gancho oficial não usado.")
		pose_seconds.assign([1.0 / 12.0, 1.0 / 12.0, 1.0 / 12.0])
	var timing: FileAccess = FileAccess.open("%s/%s.json" % [_frames_dir, animation], FileAccess.WRITE)
	if timing == null:
		return false
	timing.store_string(JSON.stringify(pose_seconds))
	return true
