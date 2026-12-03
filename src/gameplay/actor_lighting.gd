class_name ActorLighting
extends RefCounted
## Luz da sala nos personagens: junta as fontes de luz do cenário e as passa ao
## ActorSprite (mapa de normais no actor_sprite.gdshader; ADR-0002 item 11, sem
## luz 2D da engine).
##
## Do [2] Artista Técnico (30/11/2026). Combinado com o [2] Programador Líder: a
## coleta mora aqui e só chama o que o RoomScenery já tem de público. Sem
## light_sources() no cenário, valem só os lustres (chandelier_spots); com ela,
## entram também lanternas e braseiros.
##
## Cada fonte: {"at" (chão, U), "height_px" (altura da chama acima do chão),
## "radius_u", "power", "color"}.

## Altura padrão da luz do lustre acima do pé do herói, somada à altura em que
## ele fica pendurado (bloco interior.chandeliers do kit).
const _LAMP_HEIGHT_PX: float = 300.0
const _LAMP_ABOVE_FOOT_PX: float = 140.0


## As fontes de luz da sala, lidas uma vez por sala.
static func collect(scenery: RoomScenery) -> Array[Dictionary]:
	var sources: Array[Dictionary] = []
	if scenery == null or not scenery.is_interior():
		return sources
	if scenery.has_method(&"light_sources"):
		var listed: Array = scenery.call(&"light_sources")
		for value: Variant in listed:
			if value is Dictionary:
				sources.append(value)
		return sources
	var interior: Dictionary = scenery.interior_cfg()
	var map_cfg: Dictionary = interior.get("light_map", {})
	var warm: Color = Color(str(map_cfg.get("warm_color", "ffcf87")))
	var lamps: Dictionary = interior.get("chandeliers", {})
	var height: float = GameData.num(lamps, "hang_px", _LAMP_HEIGHT_PX) \
			+ GameData.num(lamps, "light_above_foot_px", _LAMP_ABOVE_FOOT_PX)
	for spot: Vector2 in scenery.chandelier_spots():
		sources.append({"at": spot, "height_px": height,
				"radius_u": GameData.num(map_cfg, "chandelier_radius_u", 5.5),
				"power": GameData.num(map_cfg, "chandelier_power", 0.5), "color": warm})
	return sources


## Quanto da luz do mapa ainda tinge o corpo (modulate) de quem já é iluminado
## pelo shader: "map_tint" no bloco "lighting" do actor_sprites.json. -1 quando o
## personagem não tem esse dado (vale o actor_strength do kit).
static func map_tint(sprite_id: String) -> float:
	var block: Dictionary = GameData.actor_sprite(sprite_id).get("lighting", {})
	if not bool(block.get("enabled", false)) or not block.has("map_tint"):
		return -1.0
	return clampf(float(block["map_tint"]), 0.0, 1.0)


# Fontes da sala guardadas para os inimigos: a lista é juntada uma vez por sala
# (id da instância do cenário), não uma vez por inimigo a cada quadro.
static var _shared_room_id: int = -1
static var _shared_sources: Array[Dictionary] = []


## Luz da sala no desenho de um inimigo com bloco "lighting" ligado (01/12/2026,
## Tique 3D): a mesma conta do herói (ActorSprite.set_lights), com a lista de
## fontes da sala lida uma vez por sala e dividida entre todos. Sem o bloco, nada.
static func light(sprite: ActorSprite, scenery: RoomScenery, ground: Vector2) -> void:
	if sprite == null or not sprite.is_lit():
		return
	var room_id: int = scenery.get_instance_id() if scenery != null else 0
	if room_id != _shared_room_id:
		_shared_room_id = room_id
		_shared_sources = collect(scenery)
	sprite.set_lights(_shared_sources, ground)


## O "map_tint" do bloco "lighting" de um desenho já montado (o mesmo de
## map_tint(), pelo ActorSprite): -1 sem desenho, sem o bloco ou sem a chave.
static func map_tint_of(sprite: ActorSprite) -> float:
	if sprite == null or not sprite.is_lit():
		return -1.0
	var block: Dictionary = sprite._lighting
	if not block.has("map_tint"):
		return -1.0
	return clampf(float(block["map_tint"]), 0.0, 1.0)
