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
