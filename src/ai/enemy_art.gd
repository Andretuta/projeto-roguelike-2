class_name EnemyArt
extends RefCounted
## Que arte um inimigo usa (Programador de Inimigos e Projéteis, 02/12/2026). Um inimigo de combat_enemies.json pode ter a
## arte 3D nova e, junto, a de reserva:
##   "art": "tique", "art_scale": 1.0, "body_height_px": 40      a arte nova (um ator de actor_sprites.json)
##   "art_3d": true                                              A CHAVE: false = volta direto à reserva
##   "fallback": {"art": "corda_curta", "art_scale": 0.55}   a reserva (a arte de hoje)
## Sem "fallback" nada muda (Corda-Curta, Atirador): vale o "art" e o "art_scale" de sempre. Com "fallback", a reserva
## entra sozinha se a chave estiver desligada OU se a arte nova não tem arte no jogo (atlas ausente ou recusado pela
## conferência do EnemyAtlas), como o Vigia (Vigia.resolve_body). Nenhum número de jogo (vida, alcance, raio, tempos)
## depende disto: só o desenho, a altura do corpo (barra de vida, "!", centro dos efeitos) e a escala dele.


## {"art": ator, "art_scale": float, "body_height_px": float (<= 0: a altura padrão do inimigo), "fallback": bool}.
static func resolve(cfg: Dictionary, enemy_id: String) -> Dictionary:
	var pick: Dictionary = {
		"art": str(cfg.get("art", enemy_id)),
		"art_scale": GameData.num(cfg, "art_scale", 1.0),
		"body_height_px": GameData.num(cfg, "body_height_px", -1.0),
		"fallback": false,
	}
	var reserve: Dictionary = cfg.get("fallback", {})
	if reserve.is_empty():
		return pick
	if bool(cfg.get("art_3d", true)) and ActorSprite.art_available(str(pick["art"])):
		return pick
	return {
		"art": str(reserve.get("art", pick["art"])),
		"art_scale": GameData.num(reserve, "art_scale", 1.0),
		"body_height_px": GameData.num(reserve, "body_height_px", -1.0),
		"fallback": true,
	}
