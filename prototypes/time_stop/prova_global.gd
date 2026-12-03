extends SceneTree
## PROVA (descartável) do [2] Diretor Técnico, 30/11/2026: o uniforme global de
## shader `time_stop` funciona no Compatibility (GL3 e ANGLE)? Não é usada pelo jogo.
## Desenha 3 quadrados: um "cenário" (lê time_stop e perde a cor), um "aviso"
## vermelho (não lê) e um "ator" com uniforme próprio `frozen`. Liga time_stop = 1
## e lê as cores da tela. O global é criado em código, sem mexer no project.godot.
##   python tools/run_hidden.py --timeout 60 -- --rendering-driver opengl3 \
##       -s res://prototypes/time_stop/prova_global.gd

const SCENERY: String = """
shader_type canvas_item;
global uniform float time_stop;
void fragment() {
	vec3 col = vec3(0.2, 0.6, 0.3);
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 cold = mix(vec3(luma), col, 0.45);
	cold = mix(cold, vec3(0.231, 0.290, 0.478), 0.2);
	COLOR = vec4(mix(col, cold, time_stop), 1.0);
}
"""
const DANGER: String = """
shader_type canvas_item;
void fragment() { COLOR = vec4(0.9, 0.1, 0.1, 1.0); }
"""
const ACTOR: String = """
shader_type canvas_item;
global uniform float time_stop;
uniform float frozen = 0.0;
void fragment() {
	vec3 col = vec3(0.65, 0.33, 0.18);
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(col, vec3(luma), frozen * time_stop), 1.0);
}
"""

var _frame: int = 0


var _no_global: bool = false
var _no_read: bool = false


func _initialize() -> void:
	# Para achar a causa do travamento ao sair no ANGLE: --sem-global troca o
	# uniforme global por um comum; --sem-leitura não lê a tela.
	_no_global = OS.get_cmdline_user_args().has("--sem-global")
	_no_read = OS.get_cmdline_user_args().has("--sem-leitura")
	if not _no_global:
		RenderingServer.global_shader_parameter_add(&"time_stop", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	var codes: Array[String] = [SCENERY, DANGER, ACTOR]
	if _no_global:
		for i: int in codes.size():
			codes[i] = codes[i].replace("global uniform float time_stop;", "uniform float time_stop = 1.0;")
	for i: int in codes.size():
		var rect: ColorRect = ColorRect.new()
		rect.position = Vector2(40.0 + 200.0 * float(i), 40.0)
		rect.size = Vector2(160.0, 160.0)
		var shader: Shader = Shader.new()
		shader.code = codes[i]
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		if i == 2:
			material.set_shader_parameter(&"frozen", 1.0)
		rect.material = material
		root.add_child(rect)
	process_frame.connect(_tick)


func _tick() -> void:
	_frame += 1
	if _frame == 5:
		_print_colors("time_stop=0")
		if not _no_global:
			RenderingServer.global_shader_parameter_set(&"time_stop", 1.0)
	elif _frame == 10:
		_print_colors("time_stop=1")
		for child: Node in root.get_children():
			if child is ColorRect:
				child.queue_free()
	elif _frame == 13:
		if not _no_global:
			RenderingServer.global_shader_parameter_remove(&"time_stop")
		quit(0)


func _print_colors(label: String) -> void:
	if _no_read:
		print("[time_stop] %s: sem leitura" % label)
		return
	var image: Image = root.get_texture().get_image()
	var scale: float = float(image.get_width()) / root.get_visible_rect().size.x
	var names: Array[String] = ["cenario", "aviso", "ator"]
	var parts: Array[String] = []
	for i: int in 3:
		parts.append("%s %s" % [names[i], image.get_pixel(int((120.0 + 200.0 * float(i)) * scale), int(120.0 * scale)).to_html(false)])
	print("[time_stop] %s (%s): %s" % [label, RenderingServer.get_current_rendering_driver_name(), ", ".join(parts)])
