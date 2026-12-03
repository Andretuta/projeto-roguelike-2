class_name SceneryProp
extends Sprite2D
## Objeto em pé do cenário (braseiro, caixote, engrenagem caída): arte em
## isométrico, ordenada por Y junto com os personagens (design/direcao-de-arte.md,
## seção 5). Com "solid_radius_u" no kit, tem corpo: ninguém o atravessa. O pivô fica no centro da base, alguns px
## acima do fim da imagem. Quem cria é o RoomScenery, a partir da receita da sala.

## Posição no chão, em U.
var ground_pos: Vector2 = Vector2.ZERO
## Raio do corpo no chão, em U; 0 = sem corpo.
var solid_radius: float = 0.0
## Sombra projetada no chão, em U, para o lado oposto ao da luz mais próxima.
var cast: Vector2 = Vector2(0.18, 0.18)
## Força da sombra projetada conforme o mapa de luz da sala.
var shadow_strength: float = 1.0


## Sombra de contato e sombra projetada no chão (mesma linguagem dos pilares e
## personagens, para objetos em pé assentarem no piso da sala fechada).
func draw_ground(canvas: CanvasItem) -> void:
	var radius: float = maxf(solid_radius, 0.42)
	GroundDraw.contact_shadow(canvas, ground_pos + cast * 0.12, radius * 1.12, 0.38)
	GroundDraw.cast_shadow(canvas, ground_pos, radius * 0.98, cast, 0.24 * shadow_strength)


## art é a imagem; at a posição no chão (U); pivot_up_px quantos px o pivô fica
## acima do fim da imagem.
func setup(art: Texture2D, at: Vector2, pivot_up_px: float) -> void:
	texture = art
	centered = false
	offset = Vector2(-float(art.get_width()) * 0.5, -(float(art.get_height()) - pivot_up_px))
	ground_pos = at
	position = Iso.to_screen(at)


## Acende o objeto (braseiro): brilho aditivo e faíscas na altura dada, em px
## acima do pivô.
func add_fire(height_px: float, glow_texture: Texture2D, additive: Material, color: Color,
		sparks: int) -> void:
	var glow: Sprite2D = Sprite2D.new()
	glow.name = "Glow"
	glow.texture = glow_texture
	glow.material = additive
	glow.position = Vector2(0.0, -height_px)
	glow.scale = Vector2(0.8, 0.8)
	glow.modulate = Color(color.r, color.g, color.b, 0.4)
	add_child(glow)
	if sparks <= 0:
		return
	# Faíscas: traços curtos de ouro que sobem e somem.
	var fire: CPUParticles2D = CPUParticles2D.new()
	fire.name = "Sparks"
	fire.position = Vector2(0.0, -height_px)
	fire.amount = sparks
	fire.lifetime = 1.1
	fire.preprocess = 1.1
	fire.randomness = 0.6
	fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fire.emission_rect_extents = Vector2(14.0, 3.0)
	fire.direction = Vector2(0.0, -1.0)
	fire.spread = 22.0
	fire.gravity = Vector2(0.0, -30.0)
	fire.initial_velocity_min = 24.0
	fire.initial_velocity_max = 64.0
	fire.scale_amount_min = 2.0
	fire.scale_amount_max = 3.0
	fire.color = Palette.GOLD
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	ramp.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	fire.color_ramp = ramp
	add_child(fire)
