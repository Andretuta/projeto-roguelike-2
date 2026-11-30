class_name ScreenGrade
extends CanvasLayer
## Acabamento final da imagem: vinheta e ajuste leve de cor sobre o mundo, numa
## camada acima do cenário e das correntes da frente e abaixo do HUD (o HUD não
## é afetado). Um passe de tela inteira com src/shaders/screen_grade.gdshader.
##
## Os valores estão em assets/data/scenery_kits.json, chave "screen". Com
## "enabled" falso o nó não desenha nada: é a opção para máquina fraca
## (production/TIME.md: efeito que estoura o orçamento vira opção).

const LAYER_INDEX: int = 8
const SHADER: Shader = preload("res://src/shaders/screen_grade.gdshader")


func _init() -> void:
	layer = LAYER_INDEX


## cfg é a chave "screen" de scenery_kits.json.
func setup(cfg: Dictionary) -> void:
	if not bool(cfg.get("enabled", true)):
		return
	var pass_material: ShaderMaterial = ShaderMaterial.new()
	pass_material.shader = SHADER
	pass_material.set_shader_parameter("contrast", GameData.num(cfg, "contrast", 1.05))
	pass_material.set_shader_parameter("saturation", GameData.num(cfg, "saturation", 1.08))
	pass_material.set_shader_parameter("shadow_tint", GameData.num(cfg, "shadow_tint", 0.1))
	pass_material.set_shader_parameter("vignette", GameData.num(cfg, "vignette", 0.3))
	var pass_rect: ColorRect = ColorRect.new()
	pass_rect.name = "Pass"
	pass_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	pass_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass_rect.material = pass_material
	add_child(pass_rect)
