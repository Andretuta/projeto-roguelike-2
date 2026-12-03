class_name VigiaArena
extends RefCounted
## A memória e a pré-carga da arena do Vigia (production/orcamento-cenario-3d.md, 3.1, decisão A + M do Diretor Técnico).
## O atlas do Vigia 3D pesa até 80 MB na conta do robô; para a sala caber em 230 MB, ao montar a arena sai da memória a
## arte do que ela não usa (Corda-Curta, Atirador, Tique, o ponteiro), e o atlas do Vigia é pedido em segundo plano
## durante a subida, para não pesar no primeiro quadro da arena. O herói nunca sai. Sem o atlas do Vigia, o corpo
## provisório (Corda-Curta 1,8x) fica, e a arte dele fica na memória também.
##
## Quem chama (TowerRun, do Programador Líder): is_arena(cfg da sala) em _request_next -> pede preload_paths() com
## ResourceLoader.load_threaded_request; em _make_room, antes de montar a sala da arena -> release().

const ROOM_KIND: String = "mostrador"


## Verdadeiro se a sala (a entrada dela em combat_rooms.json) é a arena do Vigia.
static func is_arena(room_cfg: Dictionary) -> bool:
	return str(room_cfg.get("kind", "")) == ROOM_KIND


## Os ids de ator (actor_sprites.json) que a arena usa além do herói: o corpo do Vigia (a arte própria, ou o provisório
## se o atlas faltar) e, com a arte própria, a camada da cabeça trincada.
## body_data é o bloco "body" de boss_vigia.json (vazio = lê do arquivo; os testes passam o dele).
static func actors(body_data: Dictionary = {}) -> Array[String]:
	if body_data.is_empty():
		body_data = GameData.load_json(Vigia.DATA_PATH).get("body", {})
	var body: Dictionary = Vigia.resolve_body(body_data)
	var list: Array[String] = [str(body["art"])]
	if str(body["art"]) == Vigia.FINAL_ART:
		list.append(Vigia.HEAD_LAYER)
	return list


## Os arquivos de imagem do Vigia (e da cabeça trincada) para pedir em segundo plano na subida; vazio sem o atlas.
static func preload_paths() -> Array[String]:
	var found: Array[String] = []
	for actor_id: String in [Vigia.FINAL_ART, Vigia.HEAD_LAYER]:
		found.append_array(ActorSprite.art_paths(actor_id))
	return found


## Libera o que a arena não usa: atlas e tiras dos inimigos comuns e o desenho 3D do tiro. Devolve o que saiu
## ({"atlases", "strips", "kept", "models"}).
static func release(body_data: Dictionary = {}) -> Dictionary:
	var freed: Dictionary = ActorSprite.release_unused(actors(body_data))
	freed["models"] = Projectile.release_models()
	return freed
