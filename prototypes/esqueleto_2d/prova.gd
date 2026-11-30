extends Node2D
## PROVA (descartável) do esqueleto 2D, feita pelo [2] Diretor Técnico em
## 30/11/2026. Não é usada pelo jogo. Compara o Corda-Curta em quadros (as tiras
## de assets/art/characters, nos tempos de hoje) com o Corda-Curta em esqueleto
## (ProvaCordaCurtaRig).
##
## Sempre por tools/run_hidden.py, nunca com janela na tela:
##   Lado a lado (em cima quadros, embaixo esqueleto; 4 instantes de uma animação):
##     python tools/run_hidden.py --shot <png> --frames 20 --scene res://prototypes/esqueleto_2d/prova.tscn -- -- --anim=aviso
##     (--anim = parado, andar, aviso, ataque, dano, morte; --left espelha para SO)
##   Medição (8 Corda-Curtas andando; imprime chamadas de desenho e tempos):
##     python tools/run_hidden.py -- --windowed --resolution 1280x720 res://prototypes/esqueleto_2d/prova.tscn -- --bench=quadros
##     (--bench = quadros, quadros_shader, esqueleto, esqueleto_texturas, esqueleto_shader; --count=N)

const ART: String = "res://assets/art/characters/char_cordacurta_%s_se_256.png"
const PIVOT: Vector2 = Vector2(128, 224)
const ACTOR_SHADER: String = "res://src/shaders/actor_sprite.gdshader"
## Animação do esqueleto -> tira de quadros e como os quadros andam no tempo.
const FRAMES: Dictionary = {
	"parado": {"strip": "idle", "fps": 6.0, "loop": true},
	"andar": {"strip": "andar", "fps": 8.0, "loop": true},
	"aviso": {"strip": "aviso", "span": 0.6},
	"ataque": {"strip": "ataque", "phases": [0, 1, 3], "times": [0.0, 0.12, 0.9]},
	"dano": {"strip": "dano", "fps": 12.0},
	"morte": {"strip": "morte", "span": 0.28},
}
const BENCH_WARMUP: int = 120
const BENCH_FRAMES: int = 300

var _args: Dictionary = {}
var _bench: String = ""
var _count: int = 8
var _frame: int = 0
var _sum: Dictionary = {"draw": 0.0, "objects": 0.0, "process": 0.0, "cpu": 0.0, "gpu": 0.0, "frame": 0.0}
var _strip_sprites: Array[Sprite2D] = []
var _rigs: Array[ProvaCordaCurtaRig] = []
var _clock: float = 0.0
var _last_ticks: int = 0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("1a1c2a"))
	for arg: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		_args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	_bench = str(_args.get("bench", ""))
	_count = int(_args.get("count", "8"))
	if _bench != "":
		_build_bench()
	else:
		_build_compare(str(_args.get("anim", "aviso")), _args.has("left"))


# Grade: 4 instantes da animação; em cima a tira de quadros, embaixo o esqueleto.
func _build_compare(animation: String, left: bool) -> void:
	var length: float = _length(animation)
	var times: Array[float] = []
	for i: int in 4:
		times.append(length * float(i) / 3.0 * 0.999)
	if animation == "aviso":
		times = [0.0, 0.3, 0.45, 0.599]
	var title: Label = _label("%s  %s  (em cima: quadros de hoje; embaixo: esqueleto 2D%s)" % [
			animation, "SO, espelhado" if left else "SE",
			"" if _rig_uses_art() else ", partes provisórias"], Vector2(40, 30), 30)
	add_child(title)
	for i: int in times.size():
		var x: float = 330.0 + 420.0 * float(i)
		var strip: Sprite2D = _make_strip()
		strip.position = Vector2(x, 470)
		strip.flip_h = left
		_show_frame(strip, animation, times[i])
		add_child(strip)
		var rig: ProvaCordaCurtaRig = ProvaCordaCurtaRig.new()
		rig.position = Vector2(x, 820)
		add_child(rig)
		rig.build()
		rig.face_left(left)
		rig.pose(StringName(animation), times[i])
		add_child(_label("t = %.2f s" % times[i], Vector2(x - 60, 500), 24))


func _build_bench() -> void:
	# Sem vsync, para o tempo de quadro não ficar preso em 16,7 ms.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var shader: Shader = load(ACTOR_SHADER) if _bench.ends_with("shader") else null
	for i: int in _count:
		var at: Vector2 = Vector2(200.0 + 220.0 * float(i % 8), 420.0 + 380.0 * float(i / 8))
		if _bench.begins_with("quadros"):
			var strip: Sprite2D = _make_strip()
			strip.position = at
			if shader != null:
				var material_now: ShaderMaterial = ShaderMaterial.new()
				material_now.shader = shader
				strip.material = material_now
			add_child(strip)
			_strip_sprites.append(strip)
		else:
			var rig: ProvaCordaCurtaRig = ProvaCordaCurtaRig.new()
			rig.use_atlas = _bench != "esqueleto_texturas"
			rig.position = at
			add_child(rig)
			rig.build()
			if shader != null:
				for part: Sprite2D in rig.parts:
					var material_now: ShaderMaterial = ShaderMaterial.new()
					material_now.shader = shader
					part.material = material_now
			rig.player.play(&"andar")
			rig.player.seek(0.07 * float(i), true)
			_rigs.append(rig)
	_last_ticks = Time.get_ticks_usec()


func _process(delta: float) -> void:
	if _bench == "":
		return
	_clock += delta
	for i: int in _strip_sprites.size():
		_show_frame(_strip_sprites[i], "andar", _clock + 0.07 * float(i))
	_frame += 1
	var now: int = Time.get_ticks_usec()
	var frame_ms: float = float(now - _last_ticks) / 1000.0
	_last_ticks = now
	if _frame > BENCH_WARMUP:
		var rid: RID = get_viewport().get_viewport_rid()
		_sum["draw"] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_sum["objects"] += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		_sum["process"] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_sum["cpu"] += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
		_sum["gpu"] += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		_sum["frame"] += frame_ms
	if _frame == BENCH_WARMUP + BENCH_FRAMES:
		var n: float = float(BENCH_FRAMES)
		print("bench=%s count=%d draw_calls=%.1f objetos=%.1f processo_ms=%.3f render_cpu_ms=%.3f render_gpu_ms=%.3f quadro_ms=%.2f driver=%s" % [
				_bench, _count, _sum["draw"] / n, _sum["objects"] / n, _sum["process"] / n, _sum["cpu"] / n,
				_sum["gpu"] / n, _sum["frame"] / n, RenderingServer.get_current_rendering_driver_name()])
		get_tree().quit()


func _make_strip() -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.centered = false
	sprite.offset = -PIVOT
	sprite.region_enabled = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return sprite


# Mesma conta do ActorSprite do jogo: fps em laço, intervalo esticado ou fases.
func _show_frame(sprite: Sprite2D, animation: String, time: float) -> void:
	var spec: Dictionary = FRAMES[animation]
	var strip: Texture2D = load(ART % spec["strip"])
	var count: int = maxi(1, strip.get_width() / 256)
	var index: int = 0
	if spec.has("fps"):
		index = int(floor(time * float(spec["fps"])))
		index = index % count if spec.get("loop", false) else mini(index, count - 1)
	elif spec.has("span"):
		index = clampi(int(floor(clampf(time / float(spec["span"]), 0.0, 0.999) * float(count))), 0, count - 1)
	else:
		var phases: Array = spec["phases"]
		var spans: Array = spec["times"]
		var first: int = 0
		var left: float = time
		index = count - 1
		for phase: int in 3:
			var frames: int = int(phases[phase])
			var span: float = float(spans[phase])
			if frames > 0 and (left < span or phase == 2):
				index = first + int(floor(clampf(left / maxf(span, 0.001), 0.0, 0.999) * float(frames)))
				break
			left = maxf(left - span, 0.0)
			first += frames
	sprite.texture = strip
	sprite.region_rect = Rect2(float(index * 256), 0.0, 256.0, 256.0)


func _length(animation: String) -> float:
	match animation:
		"parado": return ProvaCordaCurtaRig.IDLE_TIME
		"andar": return ProvaCordaCurtaRig.WALK_TIME
		"aviso": return ProvaCordaCurtaRig.TELEGRAPH
		"ataque": return ProvaCordaCurtaRig.STRIKE + ProvaCordaCurtaRig.RECOVERY
		"dano": return ProvaCordaCurtaRig.HURT_TIME
		_: return ProvaCordaCurtaRig.DEATH_TIME


func _rig_uses_art() -> bool:
	return ResourceLoader.exists(ProvaCordaCurtaRig.RIG_DIR + "corpo.png")


func _label(text: String, at: Vector2, size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("e8e2cf"))
	return label
