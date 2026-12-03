class_name EnemyStatusLayer
extends Node2D
## Os ícones de estado de TODOS os inimigos da sala, desenhados por um nó só (aceite de custo do Diretor Técnico):
## um canvas item, uma textura (StatusIconAtlas) e os números por último. Fica filho do CombatWorld, com z_index
## alto, e acompanha cada inimigo pela posição dele. Só mostra: lê enemy.status e nunca muda o jogo.
## Sem status no inimigo (antes do EnemyStatus do Líder) o inimigo simplesmente não entra.
## Liga com watch(enemy); o inimigo que sai (morre) é esquecido sozinho. O dono é o [2] Programador de UI e HUD.

const Z: int = 5
const SECTION: String = "inimigo"

var _items: Array[Dictionary] = []
var _clock: float = 0.0


func _init() -> void:
	z_index = Z
	name = "StatusLayer"


## Cria a camada como filha de world e já liga os inimigos que estão nele e os que entrarem.
static func create(world: Node, enemies: Array) -> EnemyStatusLayer:
	var layer: EnemyStatusLayer = EnemyStatusLayer.new()
	world.add_child(layer)
	for enemy: Variant in enemies:
		layer.watch(enemy)
	if world.has_signal(&"enemy_added"):
		world.connect(&"enemy_added", layer.watch)
	return layer


## Passa a mostrar os estados deste inimigo. Quem não é o Vigia (a barra dele mostra) e tem status entra.
func watch(enemy: Node2D) -> void:
	if enemy is Vigia or not is_instance_valid(enemy) or has_enemy(enemy):
		return
	var status: Variant = enemy.get(&"status")
	if status == null or not (status is Object):
		return
	watch_with(enemy, status)


## Como watch(), mas com o status dado (as sondas de foto ligam um dublê a um inimigo de verdade).
func watch_with(enemy: Node2D, status: Object) -> void:
	if has_enemy(enemy):
		return
	var item: Dictionary = {"enemy": enemy, "status": status, "pulse": 0.0, "active": EnemyStatusIcons.active_of(status)}
	(status as Object).connect(&"changed", _on_changed.bind(item))
	(status as Object).connect(&"pulsed", _on_pulsed.bind(item))
	_items.append(item)
	_update_process()


func has_enemy(enemy: Node2D) -> bool:
	for item: Dictionary in _items:
		if is_instance_valid(item["enemy"]) and item["enemy"] == enemy:
			return true
	return false


## Quantos inimigos estão ligados.
func watched_count() -> int:
	return _items.size()


## Quantos ícones estão visíveis agora, somando todos os inimigos.
func icon_count() -> int:
	var total: int = 0
	for item: Dictionary in _items:
		total += (item["active"] as Array).size()
	return total


func _process(delta: float) -> void:
	_clock += delta
	for item: Dictionary in _items:
		item["pulse"] = maxf(0.0, float(item["pulse"]) - delta)
	queue_redraw()


## Microssegundos gastos no último _draw (a sonda de custo lê).
var last_draw_usec: int = 0


func _draw() -> void:
	var started: int = Time.get_ticks_usec()
	var entries: PackedFloat32Array = PackedFloat32Array()
	var gone: Array[Dictionary] = []
	for item: Dictionary in _items:
		var enemy: Variant = item["enemy"]
		if not is_instance_valid(enemy):
			gone.append(item)
			continue
		var active: Array[StringName] = item["active"]
		if active.is_empty():
			continue
		var origin: Vector2 = (enemy as Node2D).position + EnemyStatusIcons.enemy_origin(enemy)
		EnemyStatusIcons.append_entries(entries, item["status"], origin, SECTION, active, _clock, float(item["pulse"]))
	for item: Dictionary in gone:
		_items.erase(item)
	if not entries.is_empty():
		EnemyStatusIcons.paint(self, entries, SECTION)
	last_draw_usec = Time.get_ticks_usec() - started


func _on_changed(_kind: StringName, _stacks: int, _seconds_left: float, item: Dictionary) -> void:
	item["active"] = EnemyStatusIcons.active_of(item["status"])
	_update_process()


func _on_pulsed(_stacks: int, _damage: float, item: Dictionary) -> void:
	item["pulse"] = EnemyStatusIcons.num(SECTION, "pulso_s", 0.14)


# Só gasta quadro enquanto algum inimigo tem algum estado.
func _update_process() -> void:
	set_process(icon_count() > 0)
	queue_redraw()
