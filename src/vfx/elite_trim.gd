class_name EliteTrim
extends RefCounted
## Friso dourado do elite (versão do jam, design/versao-jam.md item 5; [2] Artista
## Técnico, 01/12/2026). Sem desenho novo: liga os parâmetros "trim_*" do
## src/shaders/actor_sprite.gdshader no ActorSprite do inimigo. Convive com a
## luz da sala, o piscar do dano e o brilho de aviso, que continuam por cima.
##
## Como ligar: quem cria o elite chama EliteTrim.apply(enemy) depois do
## enemy.setup(). Os números estão em assets/data/vfx_jam.json, "elite_trim";
## "enabled": false desliga sem mexer no código.

const DATA_PATH: String = "res://assets/data/vfx_jam.json"


## Liga o friso no inimigo (ou em qualquer nó com um ActorSprite filho chamado
## "Sprite", ou no próprio ActorSprite). Devolve falso se não há arte ou se o
## friso está desligado nos dados.
static func apply(target: Node) -> bool:
	var material: ShaderMaterial = _material_of(target)
	if material == null:
		return false
	var cfg: Dictionary = GameData.load_json(DATA_PATH).get("elite_trim", {})
	if not bool(cfg.get("enabled", true)):
		return false
	var color: Color = Color(str(cfg.get("color", "b8862f")))
	color.a = GameData.num(cfg, "alpha", 0.95)
	material.set_shader_parameter("trim_color", color)
	material.set_shader_parameter("trim_glint_color", Color(str(cfg.get("glint_color", "f2c94c"))))
	material.set_shader_parameter("trim_dark", Color(str(cfg.get("dark_color", "6b4a1e"))))
	material.set_shader_parameter("trim_px", GameData.num(cfg, "width_px", 3.0))
	material.set_shader_parameter("trim_inner", GameData.num(cfg, "inner", 0.85))
	material.set_shader_parameter("trim_glint", Vector3(GameData.num(cfg, "glint_period_s", 2.4),
			GameData.num(cfg, "glint_width_px", 26.0), GameData.num(cfg, "glint_strength", 1.0)))
	return true


## Desliga o friso.
static func remove(target: Node) -> void:
	var material: ShaderMaterial = _material_of(target)
	if material != null:
		material.set_shader_parameter("trim_color", Color(0.0, 0.0, 0.0, 0.0))
		material.set_shader_parameter("trim_inner", 0.0)


static func _material_of(target: Node) -> ShaderMaterial:
	var sprite: ActorSprite = target as ActorSprite
	if sprite == null and target != null:
		sprite = target.get_node_or_null("Sprite") as ActorSprite
	if sprite == null:
		return null
	return sprite.material as ShaderMaterial
