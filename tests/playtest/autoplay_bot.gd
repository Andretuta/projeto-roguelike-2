extends Node
## Robô de playtest: joga as salas de combate mandando eventos de teclado e mouse
## de verdade pelo Input (as mesmas teclas e botões do jogador passam pelo
## InputMap), tira fotos da tela e escreve o resultado no console.
##
## Uso, na raiz do projeto (production/TIME.md, item "Rodar sem aparecer na tela"):
##   sem imagem:  godot --headless --path . -- --autoplay=fight
##   com fotos:   python tools/run_hidden.py -- --windowed --resolution 1280x720 -- --autoplay=fight
## As fotos só saem com render de verdade, por isso o segundo jeito. Nunca abra a
## janela direto com --windowed: o usuário não quer janela do jogo na tela dele.
## Modos:
##   fight   luta até limpar a sala, sobe no elevador, aperta E, faz a cena de
##           subida e segue no andar de cima; no topo aperta E e recomeça
##   idle    chega perto das sentinelas e fica parado: o herói morre, a tentativa
##           recomeça sozinha; confere também a pausa (Esc)
##   tour    anda pela entrada, pelos quatro cantos, pelo centro e pelo elevador,
##           sem lutar, e tira uma foto em cada ponto: confere a câmera
##   gears   vai até o canto do fundo e fotografa os mecanismos de parede: uma
##           foto com a câmera do jogo, seis em close a cada 0,6 s (o giro) e um
##           close de cada outro mecanismo. O close usa uma câmera de teste.
##   still   fica parado na entrada por --seconds=N (padrão 8) e sai: serve para
##           comparar o custo de desenho com um efeito ligado e desligado
##   behind  vai para trás de dois pilares (na tela, o pilar na frente do herói) e
##           fotografa o jogo inteiro: confere o buraco macio do pilar em volta dele
##   lights  vai até embaixo de um lustre, na frente de uma lanterna de parede e junto
##           de um braseiro (as fontes de RoomScenery.light_sources) e fotografa o
##           jogo inteiro em cada um: confere a luz nos personagens
##   fps     vai até o canto dos mecanismos (o pior canto do custo de desenho),
##           para, espera 1 s e mede --frames=N quadros (padrão 600) sem vsync:
##           tempo de quadro médio e pior, tempo de desenho na GPU e chamadas de
##           desenho. Só vale com a placa de vídeo livre (nada pesado aberto).
##           Para o A/B: --no-wall-relief (tira o shader das peças de parede) e
##           --no-screen-grade (desliga o passe de cor da tela).
##   hero    fotografa o herói desenhado, perto da entrada, antes de as
##           sentinelas notarem: parado e correndo com a câmera do jogo, depois em
##           close (câmera de teste) parado, correndo, nos três golpes (no quadro
##           ativo) e na esquiva, espelhado, de costas (ne/no) e correndo e
##           golpeando para cima; escreve que quadro da tira apareceu em cada fase
## Outros argumentos depois de "--":
##   --runs=N         quantas salas jogar no modo fight (padrão 1)
##   --dodge=0.6      chance de reagir a cada golpe anunciado (0 a 1)
##   --floor=N        começa a tentativa no andar N (1 ou 2), para fotografar a sala
##                    de cima sem jogar a de baixo (modos tour, walls, lights, fps)
##   --no-ascent      depois de vencer, recomeça a tentativa direto no andar 1,
##                    sem elevador (para medir só a sala 1 várias vezes)
##   --shots=<pasta>  pasta das fotos (padrão production/qa/evidence/arena-maior)
##   --no-shots       não tira fotos
##
## Não é um teste de diversão: mede se a sala funciona do começo ao fim e dá uma
## primeira ideia de duração e de vida perdida.

const DEFAULT_SHOT_DIR: String = "res://production/qa/evidence/arena-maior"
const ATTACK_RANGE: float = 1.75
const SPECIAL_RANGE: float = 2.2
const DODGE_REACTION: float = 0.25
const KEY_THRESHOLD: float = 0.38
const TIMEOUT_BASE: float = 90.0
const TIMEOUT_PER_ROOM: float = 150.0
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
## Tolerância da regra "herói a no máximo 384 x 216 px do centro", em px.
const HERO_BOX_SLACK: float = 2.0

## Closes dos mecanismos de parede (modo gears): centro no mundo, em px, e zoom.
## O primeiro (par de engrenagens e guincho do canto do fundo) vira a sequência
## do giro; os outros ganham uma foto cada.
const CLOSE_UP_CENTER: Vector2 = Vector2(30.0, -170.0)
const CLOSE_UP_ZOOM: float = 2.0
const CLOSE_UP_EXTRA: Array[Vector2] = [
		Vector2(-963.0, 252.0), Vector2(840.0, 120.0), Vector2(1690.0, 600.0)]
const CLOSE_UP_EXTRA_NAMES: Array[String] = ["trem-de-engrenagens", "painel-e-volante", "guincho"]

var _main: Node = null
var _mode: String = "fight"
var _room: CombatRoom = null
var _runs_wanted: int = 1
var _dodge_chance: float = 0.6
var _use_ascent: bool = true
var _start_floor: int = 1
var _floor_jumped: bool = false
var _shot_dir: String = DEFAULT_SHOT_DIR
var _shots_on: bool = true
var _shots_taken: Dictionary = {}
var _held_keys: Dictionary = {}
var _held_buttons: Dictionary = {}
var _decisions: Dictionary = {}
var _rooms_started: int = 0
var _results: Array[Dictionary] = []
var _room_time: float = 0.0
var _total_time: float = 0.0
var _finished_at: float = -1.0
var _restart_pressed: bool = false
var _closing: bool = false
var _wrapping_up: bool = false
var _mouse_ok: bool = false
var _last_mouse: Vector2 = Vector2.ZERO
var _pause_step: int = 0
var _camera_frames: int = 0
var _camera_lost: int = 0
var _camera_out_of_box: int = 0
var _camera_travel: float = 0.0
var _camera_start: Vector2 = Vector2.ZERO
var _tour_points: Array[Vector2] = []
var _tour_names: Array[String] = []
var _wall_fight_done: bool = false
var _wall_fight_time: float = 0.0
var _tour_index: int = 0
var _tour_wait: float = 0.0
var _tour_walk: float = 0.0
var _gear_shots: int = 0
var _close_up: bool = false
var _close_center: Vector2 = CLOSE_UP_CENTER
var _still_seconds: float = 8.0
var _fps_frames: int = 600
var _fps_wait: float = 0.0
var _fps_stopped: bool = false
var _fps_samples: Array[float] = []
var _fps_gpu: Array[float] = []
var _fps_calls: float = 0.0
var _fps_last: int = 0
var _no_relief: bool = false
var _no_grade: bool = false
var _still_time: float = 0.0
var _extra_shots: int = 0
var _pause_sim_time: float = 0.0
var _pause_ok: bool = false
var _last_tick: int = 0
var _frame_ms_max: float = 0.0
var _frame_ms_sum: float = 0.0
var _frames: int = 0
var _slow_frames: int = 0
# Quadros do próprio robô (leitura da tela para a foto, relatório final): ficam fora
# da conta de quadros lentos, para a medição ser do jogo e não da ferramenta.
var _quiet_frames: int = 0
var _robot_frames: int = 0
# Gravações de foto em andamento (WorkerThreadPool): o robô espera todas antes de sair.
var _save_tasks: Array[int] = []
# Tempo de desenho medido pela engine (independe de a máquina estar ocupada com
# outros programas): CPU do render e GPU, em ms, e o tempo de script do quadro.
var _render_cpu_sum: float = 0.0
var _render_gpu_sum: float = 0.0
var _render_gpu_max: float = 0.0
var _measuring: bool = false
var _draw_calls_max: float = 0.0
var _ride_on: bool = false
var _ride_started_at: float = 0.0
var _ride_health: float = 0.0
var _ride_count: int = 0
var _ride_off_pad: int = 0
var _ride_jump_max: float = 0.0
var _last_hero_view: Vector2 = Vector2.INF
var _swap_frame: bool = false
var _run_bound: bool = false
# Modo hero: etapa, tempo nela, a câmera de close que segue o herói e o registro
# de que quadro da tira apareceu em cada fase de cada golpe.
var _pose_step: int = 0
var _pose_time: float = 0.0
var _follow_hero: bool = false
var _frames_seen: Dictionary = {}
# Dano que o herói levou, somado por tipo de golpe (Strike.kind).
var _damage_by_kind: Dictionary = {}


## Liga o robô. main é a cena inicial; mode é "fight", "idle" ou "tour".
func begin(main: Node, mode: String) -> void:
	_main = main
	_mode = mode if mode != "" else "fight"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--runs="):
			_runs_wanted = maxi(1, int(argument.trim_prefix("--runs=")))
		elif argument.begins_with("--dodge="):
			_dodge_chance = clampf(float(argument.trim_prefix("--dodge=")), 0.0, 1.0)
		elif argument.begins_with("--shots="):
			_shot_dir = argument.trim_prefix("--shots=")
		elif argument == "--no-shots":
			_shots_on = false
		elif argument.begins_with("--seconds="):
			_still_seconds = maxf(1.0, float(argument.trim_prefix("--seconds=")))
		elif argument == "--no-ascent":
			_use_ascent = false
		elif argument.begins_with("--floor="):
			_start_floor = maxi(1, int(argument.trim_prefix("--floor=")))
		elif argument.begins_with("--frames="):
			_fps_frames = maxi(60, int(argument.trim_prefix("--frames=")))
		elif argument == "--no-wall-relief":
			_no_relief = true
		elif argument == "--no-screen-grade":
			_no_grade = true
	if DisplayServer.get_name() == "headless":
		_shots_on = false
	main.connect(&"room_started", _on_room_started)
	print("[bot] modo=%s salas=%d esquiva=%.2f elevador=%s fotos=%s" % [_mode, _runs_wanted,
			_dodge_chance, _use_ascent, _shots_on])


func _process(delta: float) -> void:
	if _room == null or _closing:
		return
	_room_time += delta
	_total_time += delta
	if _total_time > TIMEOUT_BASE + TIMEOUT_PER_ROOM * float(_runs_wanted):
		_close("TEMPO ESGOTADO")
		return
	_take_timed_shots()
	_track_frame_rate()
	_check_camera()
	if _ride_on:
		_ride()
		return
	if _wrapping_up:
		return
	if _mode == "idle":
		_check_pause()
	if _finished_at >= 0.0:
		_after_finish()
		return
	if _mode == "fight":
		_play()
	elif _mode == "idle":
		_provoke()
	elif _mode == "tour" or _mode == "gears" or _mode == "walls" or _mode == "lights" or _mode == "behind":
		_tour()
	elif _mode == "hero":
		_hero_poses()
	elif _mode == "fps":
		_measure_fps()
	elif _mode == "still":
		# Só mede: o herói fica parado na entrada e a sala roda sozinha.
		_still_time += get_process_delta_time()
		if _still_time >= _still_seconds:
			_close("OK")


func _on_room_started(room: CombatRoom) -> void:
	_release_all()
	_room = room
	if _start_floor > 1 and not _floor_jumped and _run() != null:
		# Pula direto para o andar pedido: a sala de baixo nem chega a contar.
		_floor_jumped = true
		_run().start.call_deferred(_start_floor - 1)
		return
	if _no_relief or _no_grade:
		_strip_effects.call_deferred()
	_rooms_started += 1
	_room_time = 0.0
	_finished_at = -1.0
	_restart_pressed = false
	_swap_frame = true
	_decisions.clear()
	_bind_run()
	room.room_cleared.connect(_on_finished.bind("VITORIA"))
	room.hero_defeated.connect(_on_finished.bind("DERROTA"))
	if not room.hero.damaged.is_connected(_on_hero_damaged):
		room.hero.damaged.connect(_on_hero_damaged)
	print("[bot] sala %d começou (andar %d)" % [_rooms_started, room.floor_number])
	if (_mode == "fight" or _mode == "idle") and _rooms_started > _runs_wanted:
		_wrapping_up = true
		if not _ride_on:
			_shoot("07-recomeco", 0.7)
			get_tree().create_timer(1.5).timeout.connect(_close.bind("OK"))


func _bind_run() -> void:
	var run: TowerRun = _run()
	if run == null or _run_bound:
		return
	_run_bound = true
	run.ascent_started.connect(_on_ascent_started)
	run.ascent_finished.connect(_on_ascent_finished)


func _run() -> TowerRun:
	return _main.get(&"run") as TowerRun


func _on_hero_damaged(_actor: Actor, strike: Strike) -> void:
	var kind: String = str(strike.kind)
	_damage_by_kind[kind] = float(_damage_by_kind.get(kind, 0.0)) + strike.damage


func _on_finished(stats: Dictionary, outcome: String) -> void:
	_release_all()
	_finished_at = _room_time
	var result: Dictionary = stats.duplicate()
	result["outcome"] = outcome
	_results.append(result)
	print("[bot] sala %d (andar %d): %s  tempo=%.1f s  vida_perdida=%d  onda=%d" % [_rooms_started,
			int(stats.get("floor", 1)), outcome, float(stats["time"]), int(stats["health_lost"]),
			int(stats.get("wave", 0))])
	_shoot("06-vitoria" if outcome == "VITORIA" else "06-derrota", 0.5)


# Depois da vitória: com um andar acima, vai até o elevador e aperta E (ação
# interact); no topo, aperta E para recomeçar. Depois da derrota, só espera.
func _after_finish() -> void:
	if _results.is_empty() or _restart_pressed:
		return
	var last: Dictionary = _results[-1]
	if last["outcome"] != "VITORIA" or _room_time - _finished_at < 1.0:
		return
	if not _room.has_next_floor:
		_restart_pressed = true
		_tap_key(KEY_E)
		return
	if not _use_ascent:
		# Atalho de medição, sem tecla: a sala pede o recomeço, o mesmo caminho do jogo
		# (cortina, sala nova montada atrás dela) e a tentativa volta ao andar 1.
		_restart_pressed = true
		_room.call_deferred(&"_request_restart")
		return
	var pad: ElevatorPad = _room.world.elevator
	var hero: Hero = _room.hero
	_shoot("08-elevador-aceso", 0.0)
	if hero.ground_pos.distance_to(pad.center()) > 1.5:
		_walk_towards(pad.center())
		return
	_hold_direction(Vector2.ZERO)
	_restart_pressed = true
	_tap_key(KEY_E)


func _on_ascent_started(from_floor: int, to_floor: int) -> void:
	_ride_on = true
	_ride_count += 1
	_ride_started_at = _total_time
	_ride_health = _room.hero.health
	_ride_off_pad = 0
	print("[bot] subida %d: do andar %d para o %d, vida %d" % [_ride_count, from_floor, to_floor,
			int(_ride_health)])


func _on_ascent_finished(floor_number: int) -> void:
	_ride_on = false
	_release_all()
	var run: TowerRun = _run()
	print("[bot] chegada ao andar %d: a subida durou %.2f s, vida %d -> %d, herói fora do piso em %d quadros, maior salto do herói na tela %.1f px, montar a sala custou %.2f ms" % [
			floor_number, _total_time - _ride_started_at, int(_ride_health), int(_room.hero.health),
			_ride_off_pad, _ride_jump_max, run.last_mount_ms])
	_shoot("12-andar-de-cima", 1.2)
	if _wrapping_up:
		get_tree().create_timer(3.0).timeout.connect(_close.bind("OK"))


# Durante a subida o robô anda em círculo no piso e dá um golpe, para conferir
# que o herói joga no elevador e não sai dele.
func _ride() -> void:
	var run: TowerRun = _run()
	var world: CombatWorld = _room.world
	var hero: Hero = _room.hero
	var elapsed: float = _total_time - _ride_started_at
	var pad: ElevatorPad = world.arrival_pad if run.stage == TowerRun.Stage.ARRIVING else world.elevator
	if pad != null and not pad.rect.grow(0.01).has_point(hero.ground_pos):
		_ride_off_pad += 1
	_hold_direction(Vector2.from_angle(elapsed * 2.2))
	_set_button(MOUSE_BUTTON_LEFT, elapsed > 2.0 and elapsed < 2.3)
	if elapsed > 0.6:
		_shoot("09-subida-sala-descendo", 0.0)
	if elapsed > 2.2:
		_shoot("10-subida-poco", 0.0)
	if run.stage == TowerRun.Stage.ARRIVING and elapsed > 4.2:
		_shoot("11-subida-chegando", 0.0)


func _play() -> void:
	var hero: Hero = _room.hero
	var world: CombatWorld = _room.world
	if not hero.is_alive() or world.enemies.is_empty():
		_release_all()
		return
	var target: Enemy = _nearest_enemy(hero, world)
	var offset: Vector2 = target.ground_pos - hero.ground_pos
	var distance: float = offset.length()
	_aim_at(target)
	if not _mouse_ok and (world.mouse_screen() - target.position).length() < 24.0:
		_mouse_ok = true
		print("[bot] mira do mouse conferida: o cursor do jogo chegou ao alvo")
	var threat: Vector2 = _threat_direction(hero, world)
	if threat != Vector2.ZERO and hero.dodge_charges() > 0:
		_hold_direction(threat.orthogonal())
		_tap_key(KEY_SPACE)
		return
	if distance > ATTACK_RANGE - 0.4:
		_walk_towards(target.ground_pos)
	else:
		_hold_direction(Vector2.ZERO)
	_set_button(MOUSE_BUTTON_LEFT, distance <= ATTACK_RANGE)
	if hero.special_cooldown_left() <= 0.0 and _count_within(hero, world, SPECIAL_RANGE) >= 2:
		_tap_button(MOUSE_BUTTON_RIGHT)
	if hero.state == Hero.State.SPECIAL:
		_shoot("04-badalada", 0.0)
	if not world.spawn_marks.is_empty():
		_shoot("05a-aviso-de-surgimento", 0.0)
	if _room.wave_index == 1:
		_shoot("05b-onda2", 1.6)
	if _room.wave_index == 2:
		_shoot("05c-onda3", 1.6)


# Modo idle: anda até perto das sentinelas e para; elas notam o herói e atacam.
func _provoke() -> void:
	var hero: Hero = _room.hero
	var world: CombatWorld = _room.world
	if not hero.is_alive() or world.enemies.is_empty():
		_release_all()
		return
	var target: Enemy = _nearest_enemy(hero, world)
	if target.ground_pos.distance_to(hero.ground_pos) > 9.0 and not target.alerted:
		_walk_towards(target.ground_pos)
	else:
		_hold_direction(Vector2.ZERO)


# No modo idle: aperta Esc (ação pause), confere que o combate parou e solta.
func _check_pause() -> void:
	if _rooms_started != 1:
		return
	if _pause_step == 0 and _room_time > 1.5:
		_pause_step = 1
		_tap_key(KEY_ESCAPE)
	elif _pause_step == 1 and _room_time > 1.8:
		_pause_step = 2
		_pause_sim_time = _room.world.sim_time
	elif _pause_step == 2 and _room_time > 2.6:
		_pause_step = 3
		var frozen: bool = get_tree().paused and is_equal_approx(_room.world.sim_time, _pause_sim_time)
		print("[bot] pausa (Esc): %s" % ("ok, o combate parou" if frozen else "FALHOU"))
		_shoot("13-pausa", 0.0)
		_pause_ok = frozen
	elif _pause_step == 3 and _room_time > 3.0:
		_pause_step = 4
		_tap_key(KEY_ESCAPE)
	elif _pause_step == 4 and _room_time > 3.6:
		_pause_step = 5
		_pause_ok = _pause_ok and not get_tree().paused and _room.world.sim_time > _pause_sim_time
		print("[bot] volta da pausa: %s" % ("ok" if _pause_ok else "FALHOU"))


# A/B do custo de desenho: tira o shader wall_relief das peças de parede e/ou
# esconde o passe screen_grade, na árvore inteira.
func _strip_effects() -> void:
	var stripped: Dictionary = {"wall_relief": 0, "screen_grade": 0}
	var pending: Array[Node] = [get_tree().root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		pending.append_array(node.get_children())
		if not node is CanvasItem:
			continue
		var item: CanvasItem = node
		var shader_material: ShaderMaterial = item.material as ShaderMaterial
		if shader_material == null or shader_material.shader == null:
			continue
		var path: String = shader_material.shader.resource_path
		if _no_relief and path.ends_with("wall_relief.gdshader"):
			item.material = null
			stripped["wall_relief"] = int(stripped["wall_relief"]) + 1
		elif _no_grade and path.ends_with("screen_grade.gdshader"):
			item.visible = false
			stripped["screen_grade"] = int(stripped["screen_grade"]) + 1
	print("[bot] A/B: tirados %s" % str(stripped))


# Modo fps: anda até o canto dos mecanismos, espera 1 s parado e mede.
func _measure_fps() -> void:
	var hero: Hero = _room.hero
	var spot: Vector2 = Vector2(6.5, 4.5)
	if not _fps_stopped:
		_fps_wait += get_process_delta_time()
		if hero.ground_pos.distance_to(spot) > 0.4 and _fps_wait < 8.0:
			_walk_towards(spot)
			return
		_hold_direction(Vector2.ZERO)
		_fps_stopped = true
		_fps_wait = 0.0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		return
	_fps_wait += get_process_delta_time()
	if _fps_wait < 1.0:
		return
	var now: int = Time.get_ticks_usec()
	var view: RID = get_viewport().get_viewport_rid()
	if _fps_last > 0:
		_fps_samples.append(float(now - _fps_last) / 1000.0)
		_fps_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		_fps_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_fps_last = now
	if _fps_samples.size() < _fps_frames:
		return
	var total: float = 0.0
	var worst: float = 0.0
	var gpu_total: float = 0.0
	var gpu_worst: float = 0.0
	for i: int in _fps_samples.size():
		total += _fps_samples[i]
		worst = maxf(worst, _fps_samples[i])
		gpu_total += _fps_gpu[i]
		gpu_worst = maxf(gpu_worst, _fps_gpu[i])
	var count: float = float(_fps_samples.size())
	print("[bot] fps no canto dos mecanismos (%d quadros, sem vsync; relevo %s, cor da tela %s): quadro médio %.2f ms (%.0f fps), pior %.2f ms; GPU média %.2f ms, pior %.2f ms; chamadas de desenho média %.0f; herói em %s" % [
			_fps_samples.size(), "não" if _no_relief else "sim", "não" if _no_grade else "sim",
			total / count, 1000.0 / maxf(total / count, 0.001), worst, gpu_total / count, gpu_worst,
			_fps_calls / count, hero.ground_pos.snapped(Vector2(0.1, 0.1))])
	_close("OK")


func _track_frame_rate() -> void:
	if _total_time < 1.0:
		return
	var now: int = Time.get_ticks_usec()
	var view: RID = get_viewport().get_viewport_rid()
	if not _measuring:
		_measuring = true
		RenderingServer.viewport_set_measure_render_time(view, true)
	if _last_tick > 0:
		if _quiet_frames > 0:
			# Quadro da foto: não é do jogo.
			_quiet_frames -= 1
			_robot_frames += 1
		else:
			var frame_ms: float = float(now - _last_tick) / 1000.0
			_frame_ms_max = maxf(_frame_ms_max, frame_ms)
			_frame_ms_sum += frame_ms
			_frames += 1
			var gpu_ms: float = RenderingServer.viewport_get_measured_render_time_gpu(view)
			_render_cpu_sum += RenderingServer.viewport_get_measured_render_time_cpu(view) 				+ RenderingServer.get_frame_setup_time_cpu()
			_render_gpu_sum += gpu_ms
			_render_gpu_max = maxf(_render_gpu_max, gpu_ms)
			if frame_ms > 20.0:
				_slow_frames += 1
	_last_tick = now
	_draw_calls_max = maxf(_draw_calls_max, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


## Verdadeiro no quadro em que o robô leu a tela para uma foto ou está fazendo o
## relatório final: um medidor de fora (prototypes/perf_picos) não deve contá-lo
## como quadro lento do jogo.
func is_housekeeping() -> bool:
	return _quiet_frames > 0 or _closing


# O herói tem de estar sempre dentro da tela e a no máximo 384 x 216 px do centro
# (regra "herói primeiro"). Na troca de sala da subida ele não pode pular.
func _check_camera() -> void:
	var hero: Hero = _room.hero
	var world: CombatWorld = _room.world
	if hero == null or world.camera == null:
		return
	var on_view: Vector2 = world.camera.to_view(hero.position)
	var body: Vector2 = world.camera.to_view(hero.position - Vector2(0.0, 72.0))
	_camera_frames += 1
	if not Rect2(Vector2.ZERO, VIEW).grow(-40.0).has_point(on_view):
		_camera_lost += 1
	var from_middle: Vector2 = (body - VIEW * 0.5).abs()
	if from_middle.x > 384.0 + HERO_BOX_SLACK or from_middle.y > 216.0 + HERO_BOX_SLACK:
		_camera_out_of_box += 1
	_camera_travel = maxf(_camera_travel, world.camera.center.distance_to(_camera_start))
	if _camera_frames == 1:
		_camera_start = world.camera.center
	if _swap_frame and _ride_on and _last_hero_view.is_finite():
		_ride_jump_max = maxf(_ride_jump_max, on_view.distance_to(_last_hero_view))
	_swap_frame = false
	_last_hero_view = on_view


# Modo tour: vai a cada ponto, espera a câmera assentar e tira a foto.
func _tour() -> void:
	var hero: Hero = _room.hero
	var world: CombatWorld = _room.world
	if not hero.is_alive():
		_release_all()
		return
	if _tour_points.is_empty():
		var inset: float = 2.0
		_tour_points = [
			hero.ground_pos, Vector2(world.size.x - inset, inset), world.size * 0.5,
			Vector2(inset, world.size.y - inset), Vector2(world.size.x - inset, world.size.y - inset),
			Vector2(inset + 1.5, inset + 1.5)]
		_tour_names = ["entrada", "direita", "centro", "esquerda", "baixo", "canto-do-fundo"]
		if world.elevator != null:
			_tour_points.append(world.elevator.center() + Vector2(0.0, 1.5))
			_tour_names.append("elevador")
		if _mode == "gears":
			# Só o close das engrenagens de parede, perto do canto do fundo.
			_tour_points = [Vector2(6.5, 4.5)]
			_tour_names = ["engrenagem"]
		if _mode == "lights":
			_light_points(world)
		if _mode == "behind":
			_tour_points = []
			_tour_names = []
			var by_distance: Array[Pillar] = world.pillars.duplicate()
			by_distance.sort_custom(func(a: Pillar, b: Pillar) -> bool:
					return a.ground_pos.distance_to(hero.ground_pos) < b.ground_pos.distance_to(hero.ground_pos))
			for index: int in mini(2, by_distance.size()):
				# Um U e meio para trás na diagonal: mesma coluna da tela, mais alto.
				_tour_points.append(by_distance[index].ground_pos - Vector2(1.5, 1.5))
				_tour_names.append("pilar-%d" % (index + 1))
		if _mode == "walls":
			# Sala fechada: a câmera nos 4 cantos e nas 4 bordas, mostrando parede.
			var far: Vector2 = world.size
			_tour_points = [Vector2(2.5, 2.5), Vector2(30.0, 2.5), Vector2(far.x - 2.0, 2.0),
					Vector2(far.x - 1.5, far.y * 0.5), Vector2(far.x - 2.0, far.y - 1.5),
					Vector2(far.x * 0.5 - 4.0, far.y - 1.2), Vector2(2.0, far.y - 2.0), Vector2(2.0, far.y * 0.5)]
			_tour_names = ["canto-fundo", "borda-fundo-direita", "canto-direita", "borda-frente-direita",
					"canto-frente", "borda-frente-esquerda", "canto-esquerda", "borda-fundo-esquerda"]
	if _tour_index >= _tour_points.size():
		if _mode == "walls" and not _wall_fight_done:
			_wall_fight(hero, world)
			return
		_release_all()
		_close("OK")
		return
	var goal: Vector2 = _tour_points[_tour_index]
	_tour_walk += get_process_delta_time()
	# Ponto dentro de um objeto em pé (tem corpo): fica onde parou depois de 6 s.
	if goal.distance_to(hero.ground_pos) > 0.5 and _tour_walk < (16.0 if _mode == "lights" or _mode == "behind" else 6.0):
		_walk_towards(goal)
		_tour_wait = 0.0
		return
	_hold_direction(Vector2.ZERO)
	_tour_wait += get_process_delta_time()
	if _mode == "gears":
		# Uma foto com a câmera do jogo e depois a sequência do giro em close, uma
		# foto a cada 0,6 s. O close usa uma câmera de teste (zoom 2), só para a foto.
		if _tour_wait > 0.8 and _gear_shots == 0:
			_gear_shots = 1
			_shoot("engrenagem-camera-do-jogo", 0.0)
		if _tour_wait > 1.2 and not _close_up:
			_close_up = true
			RenderingServer.frame_pre_draw.connect(_hold_close_up)
		var wanted: int = int((_tour_wait - 1.6) / 0.6) + 2
		if _tour_wait > 1.6 and _gear_shots < mini(wanted, 7):
			_gear_shots += 1
			_shoot("engrenagem-close-%d" % (_gear_shots - 1), 0.0)
		# Depois, uma foto em close de cada um dos outros mecanismos da sala.
		var extra: int = int((_tour_wait - 5.4) / 0.8)
		if _tour_wait > 5.4 and extra < CLOSE_UP_EXTRA.size():
			_close_center = CLOSE_UP_EXTRA[extra]
			if _extra_shots <= extra and _tour_wait > 5.4 + 0.8 * float(extra) + 0.5:
				_extra_shots = extra + 1
				_shoot("mecanismo-close-%s" % CLOSE_UP_EXTRA_NAMES[extra], 0.0)
		if _tour_wait > 5.4 + 0.8 * float(CLOSE_UP_EXTRA.size()) + 0.3:
			_tour_index += 1
		return
	if _tour_wait > 0.8:
		print("[bot] ponto %d (%s): herói no chão %s, na tela %s, câmera em %s, vida %d, chamadas de desenho %d" % [
				_tour_index + 1, _tour_names[_tour_index], hero.ground_pos.snapped(Vector2(0.1, 0.1)),
				world.camera.to_view(hero.position).snapped(Vector2.ONE),
				world.camera.center.snapped(Vector2.ONE), int(hero.health),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
		_shoot("camera-%d-%s" % [_tour_index + 1, _tour_names[_tour_index]], 0.0)
		_tour_index += 1
		_tour_wait = 0.0
		_tour_walk = 0.0


# Modo lights: um ponto por tipo de fonte de luz do cenário (lustre, lanterna de
# parede, braseiro), o mais perto do centro da sala, e o herói parado perto dela.
func _light_points(world: CombatWorld) -> void:
	_tour_points = []
	_tour_names = []
	var scenery: RoomScenery = world.kit_scenery()
	if scenery == null:
		return
	var center: Vector2 = world.size * 0.5
	var kinds: Array[Dictionary] = [
		{"name": "lustre", "min": 400.0, "max": 10000.0},
		{"name": "lanterna", "min": 100.0, "max": 400.0},
		{"name": "braseiro", "min": 0.0, "max": 100.0}]
	var sources: Array[Dictionary] = scenery.light_sources()
	for kind: Dictionary in kinds:
		var best: Dictionary = {}
		for source: Dictionary in sources:
			var height: float = float(source["height_px"])
			if height < float(kind["min"]) or height >= float(kind["max"]):
				continue
			if best.is_empty() or Vector2(source["at"]).distance_to(center) < Vector2(best["at"]).distance_to(center):
				best = source
		if best.is_empty():
			continue
		var at: Vector2 = best["at"]
		var stand: Vector2 = at
		if kind["name"] == "lanterna":
			# Na frente da parede: a lanterna do fundo (gy perto de 0) ou a da esquerda (gx perto de 0).
			stand = at + (Vector2(0.0, 1.6) if at.y < at.x else Vector2(1.6, 0.0))
		elif kind["name"] == "braseiro":
			stand = at + (center - at).normalized() * 1.4
		_tour_points.append(stand)
		_tour_names.append(str(kind["name"]))
		print("[bot] luz %s: fonte em %s (altura %d px), herói vai para %s" % [
				kind["name"], at.snapped(Vector2(0.1, 0.1)), int(best["height_px"]), stand.snapped(Vector2(0.1, 0.1))])


# Modo walls, no fim: o herói luta encostado na parede da frente, para a foto do
# recorte (herói e inimigos atrás da parede, meio transparente).
func _wall_fight(hero: Hero, world: CombatWorld) -> void:
	_wall_fight_time += get_process_delta_time()
	var spot: Vector2 = Vector2(world.size.x * 0.5 - 6.0, world.size.y - 0.9)
	if hero.ground_pos.distance_to(spot) > 0.6 and _wall_fight_time < 6.0:
		_walk_towards(spot)
		return
	_hold_direction(Vector2.ZERO)
	var target: Enemy = null if world.enemies.is_empty() else _nearest_enemy(hero, world)
	if target != null:
		_aim_at(target)
		_set_button(MOUSE_BUTTON_LEFT, target.ground_pos.distance_to(hero.ground_pos) <= ATTACK_RANGE)
	var holes: int = world.front_walls.hole_count() if world.front_walls != null else 0
	var close: bool = target != null and target.ground_pos.distance_to(hero.ground_pos) < 3.5
	if (holes >= 2 and close) or _wall_fight_time > 20.0:
		print("[bot] luta atrás da parede: %d buracos abertos, inimigo a %.1f U, chamadas de desenho %d" % [
				holes, target.ground_pos.distance_to(hero.ground_pos) if target != null else -1.0,
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
		_shoot("luta-atras-da-parede", 0.0)
		_wall_fight_done = true


# Modo hero: uma etapa por pose. Cada etapa dura até a foto sair.
func _hero_poses() -> void:
	var hero: Hero = _room.hero
	_pose_time += get_process_delta_time()
	_record_hero_frame(hero)
	var right: Vector2 = Iso.screen_dir_to_ground(Vector2(1.0, 0.25))
	var left: Vector2 = Iso.screen_dir_to_ground(Vector2(-1.0, 0.25))
	match _pose_step:
		0:
			_aim_beside(hero, Vector2(240.0, 60.0))
			if _pose_time > 1.0:
				_shoot("heroi-1-parado", 0.0)
				_next_pose()
		1:
			_hold_direction(left)
			_aim_beside(hero, Vector2(-240.0, 60.0))
			if _pose_time > 0.55:
				_shoot("heroi-2-correndo", 0.0)
				_next_pose()
		2:
			_hold_direction(Vector2.ZERO)
			_aim_beside(hero, Vector2(240.0, 60.0))
			if _pose_time > 0.2 and not _follow_hero:
				_follow_hero = true
				_close_center = hero.position + Vector2(0.0, -90.0)
				RenderingServer.frame_pre_draw.connect(_hold_close_up)
			if _pose_time > 0.9:
				_shoot("heroi-close-1-parado", 0.0)
				_next_pose()
		3:
			_hold_direction(right)
			_aim_beside(hero, Vector2(240.0, 60.0))
			if _pose_time > 0.45:
				_shoot("heroi-close-2-correndo", 0.0)
			if _pose_time > 0.6:
				_hold_direction(Vector2.ZERO)
				_next_pose()
		4, 5, 6:
			# Segura o ataque: o combo corre sozinho. A foto sai no quadro em que o
			# golpe está ativo (acertando).
			_hold_direction(Vector2.ZERO)
			_aim_beside(hero, Vector2(240.0, 60.0))
			if _pose_time > 0.3:
				_set_button(MOUSE_BUTTON_LEFT, true)
			var combo: int = _pose_step - 4
			if hero.state == Hero.State.ATTACK and _hero_phase(hero) == "ativo" 					and int(GameData.num(hero.get(&"_action"), "combo_index")) == combo:
				_shoot("heroi-close-%d-ataque%d" % [3 + combo, combo + 1], 0.0)
				_next_pose()
			elif _pose_time > 3.0:
				print("[bot] AVISO: o golpe %d não apareceu" % (combo + 1))
				_next_pose()
		7:
			_set_button(MOUSE_BUTTON_LEFT, false)
			if hero.state == Hero.State.FREE and _pose_time > 0.6:
				_hold_direction(left)
				_tap_key(KEY_SPACE)
				_next_pose()
		8:
			if hero.state == Hero.State.DODGE and _hero_phase(hero) == "meio":
				_shoot("heroi-close-6-esquiva", 0.0)
			if _pose_time > 0.6:
				_hold_direction(Vector2.ZERO)
				_next_pose()
		9:
			_aim_beside(hero, Vector2(-240.0, 60.0))
			if _pose_time > 0.5:
				_shoot("heroi-close-7-parado-espelhado", 0.0)
				_next_pose()
		10:
			# Olhando para cima: a arte de costas (ne), e a no espelhada.
			_aim_beside(hero, Vector2(220.0, -260.0))
			if _pose_time > 0.5:
				_shoot("heroi-close-8-costas-ne", 0.0)
				_next_pose()
		11:
			_aim_beside(hero, Vector2(-220.0, -260.0))
			_hold_direction(Iso.screen_dir_to_ground(Vector2(-0.6, -1.0)))
			if _pose_time > 0.45:
				_shoot("heroi-close-9-correndo-no", 0.0)
				_hold_direction(Vector2.ZERO)
				_next_pose()
		12:
			_aim_beside(hero, Vector2(-220.0, -260.0))
			if _pose_time > 0.4:
				_set_button(MOUSE_BUTTON_LEFT, true)
			if hero.state == Hero.State.ATTACK and _hero_phase(hero) == "ativo":
				_shoot("heroi-close-10-golpe-no", 0.0)
				_set_button(MOUSE_BUTTON_LEFT, false)
				_next_pose()
			elif _pose_time > 3.0:
				print("[bot] AVISO: o golpe para cima não apareceu")
				_next_pose()
		_:
			_release_all()
			_print_frames_seen()
			_close("OK")


func _next_pose() -> void:
	_pose_step += 1
	_pose_time = 0.0


# Põe o cursor ao lado do herói, em px da tela: o herói olha para lá.
func _aim_beside(hero: Hero, offset: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	var on_screen: Vector2 = hero.get_global_transform_with_canvas().origin + offset
	_last_mouse = get_viewport().get_final_transform() * on_screen
	event.position = _last_mouse
	event.global_position = _last_mouse
	Input.parse_input_event(event)


# Fase do golpe ou da esquiva, pelos tempos dos dados.
func _hero_phase(hero: Hero) -> String:
	var action: Dictionary = hero.get(&"_action")
	var time: float = hero.get(&"_action_time")
	if hero.state == Hero.State.DODGE:
		var ratio: float = time / maxf(GameData.num(action, "duration"), 0.001)
		return "meio" if ratio > 0.3 and ratio < 0.7 else "ponta"
	var windup: float = GameData.num(action, "windup")
	var active: float = GameData.num(action, "active")
	if time < windup:
		return "preparo"
	if time < windup + active:
		return "ativo"
	return "recuperação"


# Anota que quadro da tira o herói mostrou em cada fase de cada golpe.
func _record_hero_frame(hero: Hero) -> void:
	var sprite: Sprite2D = hero.get_node_or_null(^"Sprite") as Sprite2D
	if sprite == null or not (hero.state == Hero.State.ATTACK or hero.state == Hero.State.DODGE):
		return
	var anim_name: String = "esquiva"
	if hero.state == Hero.State.ATTACK:
		anim_name = "ataque%d" % (int(GameData.num(hero.get(&"_action"), "combo_index")) + 1)
	var key: String = "%s %s" % [anim_name, _hero_phase(hero)]
	var seen: Array = _frames_seen.get(key, [])
	var index: int = int(sprite.region_rect.position.x / sprite.region_rect.size.x) + 1
	if not seen.has(index):
		seen.append(index)
	_frames_seen[key] = seen


func _print_frames_seen() -> void:
	var keys: Array = _frames_seen.keys()
	keys.sort()
	for key: Variant in keys:
		print("[bot] quadros da tira em %s: %s" % [key, str(_frames_seen[key])])


# Câmera de teste do close: parada no canto do fundo (ou seguindo o herói, no
# modo hero), com zoom, só para a foto.
func _hold_close_up() -> void:
	if _room == null or _room.world == null or _room.world.camera == null:
		return
	var camera: RoomCamera = _room.world.camera
	if _follow_hero:
		_close_center = _room.hero.position + Vector2(0.0, -90.0)
	camera.zoom = Vector2(CLOSE_UP_ZOOM, CLOSE_UP_ZOOM)
	camera.position = _close_center
	camera.force_update_scroll()


func _nearest_enemy(hero: Hero, world: CombatWorld) -> Enemy:
	var best: Enemy = world.enemies[0]
	for enemy: Enemy in world.enemies:
		if enemy.ground_pos.distance_to(hero.ground_pos) < best.ground_pos.distance_to(hero.ground_pos):
			best = enemy
	return best


func _count_within(hero: Hero, world: CombatWorld, radius: float) -> int:
	var count: int = 0
	for enemy: Enemy in world.enemies:
		if enemy.ground_pos.distance_to(hero.ground_pos) <= radius:
			count += 1
	return count


# Direção de onde vem um golpe prestes a acertar; ZERO se não há perigo ou se o
# robô "não reagiu" a este golpe (sorteio único por golpe anunciado).
func _threat_direction(hero: Hero, world: CombatWorld) -> Vector2:
	for enemy: Enemy in world.enemies:
		if enemy.state != Enemy.State.TELEGRAPH:
			_decisions.erase(enemy.get_instance_id())
			continue
		_shoot("02-anuncio", 0.0)
		if not enemy is MeleeEnemy or enemy.telegraph_left() > DODGE_REACTION:
			continue
		var offset: Vector2 = hero.ground_pos - enemy.ground_pos
		if offset.length() > GameData.num(enemy.config, "reach") + 0.2:
			continue
		if _reacts_to(enemy.get_instance_id()):
			return offset.normalized() if offset.length() > 0.01 else Vector2.RIGHT
	for projectile: Projectile in world.projectiles:
		var velocity: Vector2 = projectile.get(&"_velocity")
		var offset: Vector2 = hero.ground_pos - projectile.ground_pos
		var ahead: float = offset.dot(velocity.normalized())
		var aside: float = absf(offset.dot(velocity.normalized().orthogonal()))
		if ahead < 0.0 or ahead > velocity.length() * DODGE_REACTION or aside > 0.7:
			continue
		if _reacts_to(projectile.get_instance_id()):
			return velocity.normalized()
	return Vector2.ZERO


func _reacts_to(id: int) -> bool:
	if not _decisions.has(id):
		_decisions[id] = randf() < _dodge_chance
	return bool(_decisions[id])


# Anda até um ponto do chão contornando os pilares, como um jogador faria.
func _walk_towards(goal: Vector2) -> void:
	var hero: Hero = _room.hero
	var offset: Vector2 = goal - hero.ground_pos
	if offset.length() < 0.05:
		_hold_direction(Vector2.ZERO)
		return
	_hold_direction(_room.world.steer(hero.ground_pos, offset.normalized(), hero.body_radius + 0.3))


# Segura as teclas WASD que levam o herói na direção dada (no chão).
func _hold_direction(ground: Vector2) -> void:
	var view: Vector2 = Iso.ground_to_input(ground)
	if view.length() > 0.01:
		view = view.normalized()
	_set_key(KEY_D, view.x > KEY_THRESHOLD)
	_set_key(KEY_A, view.x < -KEY_THRESHOLD)
	_set_key(KEY_S, view.y > KEY_THRESHOLD)
	_set_key(KEY_W, view.y < -KEY_THRESHOLD)


# Leva o cursor até um nó da sala: posição na tela (já com a câmera) e depois
# na janela, que é onde os eventos de mouse de verdade chegam.
func _aim_at(node: Node2D) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	var on_screen: Vector2 = node.get_global_transform_with_canvas().origin
	_last_mouse = get_viewport().get_final_transform() * on_screen
	event.position = _last_mouse
	event.global_position = _last_mouse
	Input.parse_input_event(event)


func _set_key(key: Key, pressed: bool) -> void:
	if bool(_held_keys.get(key, false)) == pressed:
		return
	_held_keys[key] = pressed
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func _tap_key(key: Key) -> void:
	_set_key(key, true)
	get_tree().create_timer(0.06).timeout.connect(_set_key.bind(key, false))


func _set_button(button: MouseButton, pressed: bool) -> void:
	if bool(_held_buttons.get(button, false)) == pressed:
		return
	_held_buttons[button] = pressed
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = _last_mouse
	event.global_position = _last_mouse
	Input.parse_input_event(event)


func _tap_button(button: MouseButton) -> void:
	_set_button(button, true)
	get_tree().create_timer(0.06).timeout.connect(_set_button.bind(button, false))


func _release_all() -> void:
	for key: Variant in _held_keys.keys():
		var code: Key = key
		_set_key(code, false)
	for button: Variant in _held_buttons.keys():
		var index: MouseButton = button
		_set_button(index, false)


func _take_timed_shots() -> void:
	if _mode == "hero":
		return
	if _rooms_started == 1 and _room_time > 0.6:
		_shoot("01-inicio", 0.0)
	if _mode == "fight" and _rooms_started == 1 and _room_time > 6.0:
		_shoot("03-combate", 0.0)
	if _mode == "fight" and _room != null and _room.world != null:
		_shoot_enemy_art(_room.world)


# Uma foto de cada estado desenhado de cada tipo de inimigo (arte nova), na
# câmera do jogo: aviso perto do fim, golpe, brecha, dano e morte.
func _shoot_enemy_art(world: CombatWorld) -> void:
	var dying: Array = world.get(&"_dying")
	for enemy: Enemy in world.enemies + dying:
		if not enemy.has_art() or not world.is_on_screen(enemy.ground_pos, 1.5):
			continue
		var kind: String = String(enemy.enemy_id)
		match enemy.state:
			Enemy.State.TELEGRAPH:
				if enemy.telegraph_progress() > 0.7:
					_shoot("inimigo-%s-1-aviso" % kind, 0.0)
			Enemy.State.STRIKING:
				_shoot("inimigo-%s-2-ataque" % kind, 0.0)
			Enemy.State.RECOVERING, Enemy.State.STUNNED:
				if not enemy.is_flashing():
					_shoot("inimigo-%s-3-brecha" % kind, 0.0)
			Enemy.State.DYING:
				_shoot("inimigo-%s-5-morte" % kind, 0.15)
			Enemy.State.MOVING:
				if enemy.is_flashing():
					_shoot("inimigo-%s-4-dano" % kind, 0.0)


# Memória de vídeo das texturas carregadas, por grupo do orçamento (TIME.md,
# "Texturas"): kit do andar (cenário torre01), subida (fundo, poço, pêndulo,
# engrenagem grande), personagens, interface e o resto.
func _print_texture_groups() -> void:
	# Só o que está carregado (no cache de recursos). Conta: largura x altura x
	# bytes por pixel (1 no BPTC, 4 sem perda) x 4/3 com mipmaps.
	var groups: Dictionary = {"kit": 0, "subida": 0, "personagens": 0, "interface": 0, "resto": 0}
	for path: String in _art_files("res://assets/art"):
		if not ResourceLoader.has_cached(path):
			continue
		var texture: Texture2D = load(path) as Texture2D
		if texture == null:
			continue
		var settings: String = FileAccess.get_file_as_string(path + ".import")
		var per_px: float = 1.0 if settings.contains("compress/mode=2") else 4.0
		if settings.contains("mipmaps/generate=true"):
			per_px *= 4.0 / 3.0
		var bytes: int = int(float(texture.get_width() * texture.get_height()) * per_px)
		var group: String = "resto"
		if path.contains("/characters/"):
			group = "personagens"
		elif path.contains("/ui/"):
			group = "interface"
		elif path.contains("env_fundo_") or path.contains("env_poco_") or path.contains("env_engrenagem_grande"):
			group = "subida"
		elif path.contains("/environment/") and path.contains("torre01"):
			group = "kit"
		groups[group] = int(groups[group]) + bytes
	var parts: Array[String] = []
	for key: String in groups:
		parts.append("%s %.1f MB" % [key, float(groups[key]) / 1048576.0])
	print("[bot] texturas carregadas por grupo (conta pelo tamanho e formato): " + ", ".join(parts))


func _art_files(folder: String) -> Array[String]:
	var found: Array[String] = []
	for sub: String in DirAccess.get_directories_at(folder):
		if FileAccess.file_exists(folder + "/" + sub + "/.gdignore"):
			continue
		found.append_array(_art_files(folder + "/" + sub))
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".png"):
			found.append(folder + "/" + file)
	return found


# Tira uma foto da tela, uma vez só por nome.
func _shoot(shot_name: String, delay: float) -> void:
	if not _shots_on or _shots_taken.has(shot_name):
		return
	_shots_taken[shot_name] = true
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_shot_dir)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join(shot_name + ".png")
	# A leitura da tela é aqui (só a linha principal pode); o PNG, que levava uns 350
	# ms por foto, é gravado por outra linha de execução e não trava o jogo.
	var image: Image = get_viewport().get_texture().get_image()
	_quiet_frames = 1
	_save_tasks.append(WorkerThreadPool.add_task(_save_image.bind(image, path), false, "foto do robô"))


func _save_image(image: Image, path: String) -> void:
	var error: Error = image.save_png(path)
	print("[bot] foto %s: %s" % [path, "ok" if error == OK else "falhou (%d)" % error])


func _close(reason: String) -> void:
	if _closing:
		return
	_closing = true
	_release_all()
	for task: int in _save_tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_save_tasks.clear()
	var wins: int = 0
	var by_floor: Dictionary = {}
	for result: Dictionary in _results:
		if result["outcome"] != "VITORIA":
			continue
		wins += 1
		var key: int = int(result.get("floor", 1))
		var sums: Dictionary = by_floor.get(key, {"count": 0, "time": 0.0, "lost": 0.0})
		sums["count"] = int(sums["count"]) + 1
		sums["time"] = float(sums["time"]) + float(result["time"])
		sums["lost"] = float(sums["lost"]) + float(result["health_lost"])
		by_floor[key] = sums
	print("[bot] FIM: %s  salas=%d  vitorias=%d  subidas=%d  mira_ok=%s" % [reason,
			_results.size(), wins, _ride_count, _mouse_ok])
	print("[bot] quadro: média %.2f ms, pior %.1f ms, %d de %d acima de 20 ms  chamadas de desenho (máximo): %.0f  (%d quadros do robô, das fotos, fora da conta)" % [
			_frame_ms_sum / maxf(1.0, float(_frames)), _frame_ms_max, _slow_frames, _frames, _draw_calls_max, _robot_frames])
	var measured: float = maxf(1.0, float(_frames))
	print("[bot] custo medido pela engine: desenho na GPU média %.2f ms (pior %.2f), desenho na CPU média %.2f ms" % [
			_render_gpu_sum / measured, _render_gpu_max, _render_cpu_sum / measured])
	print("[bot] memória de textura na GPU no fim: %.1f MB" % [
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	_print_texture_groups()
	print("[bot] câmera: herói fora da tela em %d e fora da caixa central em %d de %d quadros; a câmera andou até %.0f px do começo" % [
			_camera_lost, _camera_out_of_box, _camera_frames, _camera_travel])
	var kinds: Array[String] = []
	for kind: Variant in _damage_by_kind.keys():
		kinds.append("%s %.0f" % [kind, float(_damage_by_kind[kind])])
	print("[bot] dano recebido por tipo de golpe (todas as salas): %s" % (", ".join(kinds) if not kinds.is_empty() else "nenhum"))
	var floors: Array = by_floor.keys()
	floors.sort()
	for key: Variant in floors:
		var sums: Dictionary = by_floor[key]
		var count: float = float(sums["count"])
		print("[bot] média das vitórias no andar %d (%d salas): tempo=%.1f s  vida_perdida=%.0f" % [
				int(key), int(count), float(sums["time"]) / count, float(sums["lost"]) / count])
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(0 if reason == "OK" else 1)
