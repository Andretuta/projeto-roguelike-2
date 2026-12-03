extends Node
## Comandos de teste da Torre das Horas no LimboConsole (addons/limbo_console).
## Instalado pelo [2] Diretor Técnico em 30/11/2026 (production/FERRAMENTAS.md).
## Só em build de teste: no .exe de lançamento o console fica desligado
## (disable_in_release_build em addons/limbo_console.cfg) e este nó se apaga.
## Não mexe em src/: só chama o que o jogo já oferece (TowerRun, CombatRoom,
## CombatWorld.add_enemy, Actor.heal, Hero.reduce_special_cooldown).
##
## No jogo, a tecla ` (crase, à esquerda do 1) abre o console. Comandos:
##   inimigo [id] [quantos]   cria inimigos a 3 U do herói (padrão corda_curta 1)
##   andar <n>                recomeça a tentativa no andar n (1 = primeiro)
##   sala [nome]              abre só essa sala (casa_pesos_1); sem nome, volta à torre de agora
##   torre [nome]             troca de torre e recomeça: sem nome, a do jogo (jam); salao, a do salão
##   subir                    começa a subida para o andar seguinte
##   curar [vida]             cura o herói (sem número: vida cheia)
##   badalada                 deixa a Badalada (especial) pronta
##
## Desde 01/12/2026, no pacote da web (e em qualquer lançamento) este nó também
## desliga e apaga o próprio LimboConsole, porque sem o arquivo
## addons/limbo_console.cfg no pacote o console ficaria ligado (DevToolsGate, em
## src/core/dev_tools_gate.gd). Para conferir sem exportar: -- --simular-pacote.

## Features que decidem se o console existe; os testes trocam antes de pôr na árvore.
var features: PackedStringArray = DevToolsGate.current_features()
## Onde está o console; os testes apontam para um console falso.
var console_path: NodePath = DevToolsGate.CONSOLE_PATH


func _ready() -> void:
	var console: Node = get_node_or_null(console_path)
	if not DevToolsGate.allowed_for(features):
		DevToolsGate.shut_down_console(console)
		queue_free()
		return
	if console == null:
		queue_free()
		return
	console.register_command(_inimigo, "inimigo", "cria inimigos perto do herói: inimigo [id] [quantos]")
	console.register_command(_andar, "andar", "recomeça a tentativa no andar n (1 = primeiro)")
	console.register_command(_sala, "sala", "abre só uma sala: sala casa_pesos_1; sem nome, volta à torre de agora")
	console.register_command(_torre, "torre", "troca de torre: torre salao; sem nome, a do jogo (jam)")
	console.register_command(_subir, "subir", "começa a subida para o andar seguinte")
	console.register_command(_curar, "curar", "cura o herói: curar [vida]; sem número, vida cheia")
	console.register_command(_badalada, "badalada", "deixa a Badalada (especial) pronta")


func _inimigo(id: String = "corda_curta", quantos: int = 1) -> void:
	var room: CombatRoom = _room()
	if room == null or room.hero == null:
		_say_error("nenhuma sala de combate aberta")
		return
	var all: Dictionary = GameData.load_json(GameData.ENEMIES_PATH).get("enemies", {})
	if not all.has(id):
		_say_error("inimigo desconhecido: %s (há: %s)" % [id, ", ".join(all.keys())])
		return
	var cfg: Dictionary = all[id]
	for i: int in clampi(quantos, 1, 8):
		var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
		enemy.setup(StringName(id), cfg.duplicate(true), 1.0)
		var angle: float = TAU * float(i) / float(maxi(quantos, 1))
		room.world.add_enemy(enemy, room.hero.ground_pos + Vector2.from_angle(angle) * 3.0)
	_say("%d × %s criado(s)" % [clampi(quantos, 1, 8), id])


func _andar(numero: int) -> void:
	var run: TowerRun = _run()
	if run == null:
		_say_error("a torre não está rodando (cena sem TowerRun)")
		return
	run.start(clampi(numero - 1, 0, run.floor_count() - 1))
	_say("tentativa recomeçada no andar %d" % (run.floor_index + 1))


func _sala(id: String = "") -> void:
	var run: TowerRun = _run()
	if run == null:
		_say_error("a torre não está rodando (cena sem TowerRun)")
		return
	if id != "" and not GameData.has_room(id):
		_say_error("sala desconhecida: %s (há: %s)" % [id, ", ".join(GameData.room_ids())])
		return
	run.start_room(id)
	_say("sala aberta: %s" % (id if id != "" else "a torre, andar 1"))


func _torre(nome: String = "") -> void:
	var run: TowerRun = _run()
	if run == null:
		_say_error("a torre não está rodando (cena sem TowerRun)")
		return
	if nome != "" and not nome in GameData.tower_variants():
		_say_error("torre desconhecida: %s (há: %s)" % [nome, ", ".join(GameData.tower_variants())])
		return
	run.use_tower(nome)
	_say("torre: %s, %d andares" % [nome if nome != "" else "a do jogo", run.floor_count()])


func _subir() -> void:
	var run: TowerRun = _run()
	if run == null:
		_say_error("a torre não está rodando (cena sem TowerRun)")
		return
	run.begin_ascent()
	_say("subida pedida")


func _curar(vida: float = -1.0) -> void:
	var room: CombatRoom = _room()
	if room == null or room.hero == null:
		_say_error("nenhum herói em jogo")
		return
	room.hero.heal(room.hero.max_health if vida <= 0.0 else vida)
	_say("vida: %.0f / %.0f" % [room.hero.health, room.hero.max_health])


func _badalada() -> void:
	var room: CombatRoom = _room()
	if room == null or room.hero == null:
		_say_error("nenhum herói em jogo")
		return
	room.hero.reduce_special_cooldown(9999.0)
	_say("Badalada pronta")


func _run() -> TowerRun:
	var found: Array[Node] = get_tree().root.find_children("*", "TowerRun", true, false)
	return found[0] as TowerRun if not found.is_empty() else null


func _room() -> CombatRoom:
	var run: TowerRun = _run()
	if run != null and run.room != null:
		return run.room
	var found: Array[Node] = get_tree().root.find_children("*", "CombatRoom", true, false)
	return found[0] as CombatRoom if not found.is_empty() else null


func _say(text: String) -> void:
	get_node(console_path).info(text)


func _say_error(text: String) -> void:
	get_node(console_path).error(text)
