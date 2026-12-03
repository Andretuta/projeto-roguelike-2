class_name FirstRoomWarmup
extends RefCounted
## Aquecimento da 1ª sala (Programador Líder, 02/12/2026; dados em assets/data/first_room_warmup.json).
##
## A 1ª sala é montada no clique do título e, com os arquivos frios, o quadro do clique levava 0,6 s (sem janela) a
## 1,2 s (opengl3): o custo é ler e decodificar as ~64 texturas da sala na thread principal. Enquanto o título está na
## tela, o TowerRun pede esses arquivos em segundo plano (ResourceLoader.load_threaded_request), um pouco por quadro, e os
## GUARDA até a sala montar; aí a sala os encontra prontos no cache (ResourceLoader.load devolve o recurso já carregado).
##
## Quem clicar antes de o pedido acabar: o que já foi pedido segue carregando numa thread e a sala o espera pelo próprio
## load(); o que ainda não foi pedido a sala lê como sempre (o pior caso é o de antes). Nada espera nada que a sala não use.
## Na web sem threads o pedido carrega na hora; por isso cada quadro pede só até estourar frame_budget_ms (no mínimo 1).
##
## A chave única é "enabled" do JSON: false não cria o aquecimento e tudo volta ao carregamento de antes.
##
## SEM JANELA (--headless) o jogo não aquece sozinho (ver skipped_here): o renderizador "dummy" da Godot guarda as texturas num
## dono de RID sem trava entre threads, e as threads do carregador criam texturas enquanto a principal cria as do título;
## em ~1 de cada 5 arranques sai "Parameter "t" is null ... texture_2d_initialize" (provado fora do jogo com
## tests/playtest/corrida_textura_sem_janela.gd). Os renderizadores de verdade (opengl3, web) têm dono com trava e seguem
## aquecendo. Chave "em_headless" (padrão false) volta a ligar.

const DATA_PATH: String = "res://assets/data/first_room_warmup.json"

var _queue: Array[String] = []
var _requested: Array[String] = []
var _held: Array[Resource] = []
var _budget_ms: float = 4.0
var _max_in_flight: int = 4
var _released: bool = false
var requested_count: int = 0
var collected_count: int = 0
## Arquivos da lista que não existem ou não carregaram: contam como resolvidos no progresso (a sala lê o que faltar).
var skipped_count: int = 0
var _total: int = 0
## O passo mais caro de um quadro até agora (ms) e o arquivo dele: a medida do que o título paga pelo aquecimento.
var worst_step_ms: float = 0.0
var worst_step_path: String = ""


## Sem janela e sem "em_headless" ligado nos dados: o aquecimento do jogo (o da Main, que chama sem lista) não deve subir.
static func skipped_here() -> bool:
	if DisplayServer.get_name() != "headless":
		return false
	return not bool(GameData.load_json(DATA_PATH).get("em_headless", false))


## O aquecimento do jogo (lê DATA_PATH) ou o do dicionário dado (testes); null se "enabled" é falso ou não há arquivos.
static func create(cfg: Dictionary = {}) -> FirstRoomWarmup:
	if cfg.is_empty():
		cfg = GameData.load_json(DATA_PATH)
	if not bool(cfg.get("enabled", false)):
		return null
	var files: Array[String] = []
	for entry: Variant in cfg.get("files", []):
		var path: String = str(entry)
		if not path in files:
			files.append(path)
	if files.is_empty():
		return null
	var warmup: FirstRoomWarmup = FirstRoomWarmup.new()
	warmup._queue = files
	warmup._total = files.size()
	warmup._budget_ms = maxf(0.0, GameData.num(cfg, "frame_budget_ms", 4.0))
	warmup._max_in_flight = maxi(1, int(GameData.num(cfg, "max_in_flight", 4.0)))
	return warmup


## Um quadro de trabalho: pede arquivos até estourar o orçamento (no mínimo 1, para sempre andar) e recolhe o que já
## carregou (também dentro do orçamento, no mínimo 1). Devolve verdadeiro enquanto ainda há o que pedir ou esperar.
func pump() -> bool:
	var started: int = Time.get_ticks_usec()
	while not _queue.is_empty() and not _released and _requested.size() < _max_in_flight:
		var path: String = _queue.pop_front()
		var step: int = Time.get_ticks_usec()
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path) == OK:
			_requested.append(path)
			requested_count += 1
		else:
			skipped_count += 1
		_note_step(step, "pedir " + path)
		if float(Time.get_ticks_usec() - started) / 1000.0 >= _budget_ms:
			break
	# Recolher também custa (o recurso é montado na thread principal, com o envio da textura à placa): entra no orçamento.
	for path: String in _requested.duplicate():
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_requested.erase(path)
		if status != ResourceLoader.THREAD_LOAD_LOADED:
			skipped_count += 1
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var step: int = Time.get_ticks_usec()
			var loaded: Resource = ResourceLoader.load_threaded_get(path)
			_note_step(step, "recolher " + path)
			collected_count += 1
			if not _released and loaded != null:
				_held.append(loaded)
			if float(Time.get_ticks_usec() - started) / 1000.0 >= _budget_ms:
				break
	return not _queue.is_empty() or not _requested.is_empty()


func _note_step(since_usec: int, what: String) -> void:
	var ms: float = float(Time.get_ticks_usec() - since_usec) / 1000.0
	if ms > worst_step_ms:
		worst_step_ms = ms
		worst_step_path = what


## A sala já montou: solta o que guardava (a sala segura o que usa), para de pedir e deixa o que ainda carrega terminar
## sozinho (pump() o recolhe e joga fora).
func release() -> void:
	_released = true
	_queue.clear()
	_held.clear()


func is_released() -> bool:
	return _released


## O progresso REAL, de 0 a 1: arquivos da lista já recolhidos (ou resolvidos sem carregar) sobre o total. 1 depois de
## release() (a sala montou) e para uma lista vazia. É o que a tela de carregamento mostra (src/ui/loading_screen.gd).
func progress() -> float:
	if _total <= 0 or _released:
		return 1.0
	return clampf(float(collected_count + skipped_count) / float(_total), 0.0, 1.0)


## Quantos arquivos a lista tem.
func total() -> int:
	return _total


## Quantos arquivos ainda faltam pedir.
func queued() -> int:
	return _queue.size()


## Quantos pedidos ainda estão carregando numa thread.
func in_flight() -> int:
	return _requested.size()


## Quantos recursos estão guardados à espera da sala.
func held() -> int:
	return _held.size()


## Termina tudo o que foi pedido (espera as threads) e solta. Na saída do jogo: pedido solto vaza na saída.
func drain() -> void:
	_released = true
	_queue.clear()
	for path: String in _requested:
		ResourceLoader.load_threaded_get(path)
	_requested.clear()
	_held.clear()
