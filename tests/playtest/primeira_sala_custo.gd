extends SceneTree
## SONDA (só medida; não é usada pelo jogo) do Programador Líder, 02/12/2026: quanto custa montar a PRIMEIRA sala (o que
## acontece no clique do título: Main._begin -> TowerRun.start) num processo frio, e quanto cairia se os arquivos que ela lê
## já tivessem sido pedidos em segundo plano (ResourceLoader.load_threaded_request) enquanto o título está na tela.
##
## Sem janela:
##   godot --headless --path . --verbose -s res://tests/playtest/primeira_sala_custo.gd -- --sem-titulo [--torre=vigia]
##       lista os recursos lidos (linhas "Loading resource:") e o custo frio.
##   godot --headless --path . -s res://tests/playtest/primeira_sala_custo.gd -- --sem-titulo --aquecer=C:/caminho/lista.txt
##       pede em segundo plano os caminhos da lista (um por linha), espera acabar (não conta) e mede de novo.
##   --clique [--espera=3.0] [--aquecimento=sim|nao]: o fluxo de verdade, com o título: abre o Main, deixa o título na tela por
##       "espera" segundos (a pessoa lendo), clica (TitleScreen.begin) e mede a chamada do clique + o quadro da montagem da sala (que, com a íris, vem ~0,4 s depois). Com
##       --aquecimento=nao desliga a chave de assets/data/first_room_warmup.json só neste processo. Com desenho de verdade:
##       python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##           -s res://tests/playtest/primeira_sala_custo.gd -- --clique --espera=3 --aquecimento=sim

var _begin_us: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var warm_file: String = ""
	for argument: String in args:
		if argument.begins_with("--aquecer="):
			warm_file = argument.substr("--aquecer=".length())
	if args.has("--clique"):
		await _click_flow(args)
		return
	var warmed: int = 0
	var background_ms: float = 0.0
	if warm_file != "":
		var paths: Array[String] = []
		for line: String in FileAccess.get_file_as_string(warm_file).split("\n"):
			var path: String = line.strip_edges()
			if path.begins_with("res://") and ResourceLoader.exists(path):
				paths.append(path)
		var asked: int = Time.get_ticks_usec()
		for path: String in paths:
			if ResourceLoader.load_threaded_request(path) == OK:
				warmed += 1
		for path: String in paths:
			while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				OS.delay_msec(1)
		background_ms = float(Time.get_ticks_usec() - asked) / 1000.0
	var main: Node = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	print("[primeira-sala] aquecidos em segundo plano: %d arquivos (%.0f ms, fora do quadro)" % [warmed, background_ms])
	# O Main monta a sala no 1º quadro (no _ready, que a árvore só chama depois do _initialize): mede os primeiros quadros.
	var worst_ms: float = 0.0
	var last: int = Time.get_ticks_usec()
	var report: Array[String] = []
	for frame: int in 12:
		await process_frame
		var now: int = Time.get_ticks_usec()
		var ms: float = float(now - last) / 1000.0
		last = now
		worst_ms = maxf(worst_ms, ms)
		report.append("%.1f" % ms)
	print("[primeira-sala] 12 primeiros quadros (ms): %s; o maior: %.1f ms" % [", ".join(report), worst_ms])
	quit()


func _click_flow(args: PackedStringArray) -> void:
	var wait_s: float = 3.0
	var warm_on: bool = true
	for argument: String in args:
		if argument.begins_with("--espera="):
			wait_s = float(argument.substr("--espera=".length()))
		if argument == "--aquecimento=nao":
			warm_on = false
	if not warm_on:
		(GameData._read(FirstRoomWarmup.DATA_PATH) as Dictionary)["enabled"] = false
	else:
		# Sem janela o jogo não aquece sozinho (FirstRoomWarmup.skipped_here); a medida pede o aquecimento de propósito.
		(GameData._read(FirstRoomWarmup.DATA_PATH) as Dictionary)["em_headless"] = true
	var main: Node = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	var t0: int = Time.get_ticks_usec()
	var last: int = t0
	await process_frame
	var boot_ms: float = float(Time.get_ticks_usec() - last) / 1000.0
	last = Time.get_ticks_usec()
	var worst_title_ms: float = 0.0
	var title_frames: int = 0
	while float(Time.get_ticks_usec() - t0) / 1000000.0 < wait_s:
		await process_frame
		var now: int = Time.get_ticks_usec()
		worst_title_ms = maxf(worst_title_ms, float(now - last) / 1000.0)
		last = now
		title_frames += 1
	var run: TowerRun = main.get("run") as TowerRun
	var warm: FirstRoomWarmup = run._warmup
	var state: String = "desligado"
	if warm != null:
		state = "pedidos %d, guardados %d, por pedir %d, no ar %d; passo mais caro do aquecimento: %.1f ms (%s)" % [
				warm.requested_count, warm.held(), warm.queued(), warm.in_flight(), warm.worst_step_ms, warm.worst_step_path.get_file()]
	var title: Node = main.get("title") as Node
	var before_click: int = Time.get_ticks_usec()
	title.call("begin")
	var click_call_ms: float = float(Time.get_ticks_usec() - before_click) / 1000.0
	# Desde a íris (clique -> íris fecha em 0,4 s -> a Main monta a sala atrás dela): o "quadro seguinte" é o da MONTAGEM DA SALA,
	# que vem uns 0,4 s depois do clique. Espera a sala nascer (no máximo 5 s) e mede esse quadro; o clique em si custa pouco.
	var room_frame_ms: float = 0.0
	var frames_to_room: int = 0
	var seconds_to_room: float = 0.0
	var wait_start: int = Time.get_ticks_usec()
	last = wait_start
	while main.get("room") == null and float(Time.get_ticks_usec() - wait_start) / 1000000.0 < 5.0:
		await process_frame
		var stamp: int = Time.get_ticks_usec()
		room_frame_ms = float(stamp - last) / 1000.0
		last = stamp
		frames_to_room += 1
	seconds_to_room = float(Time.get_ticks_usec() - wait_start) / 1000000.0
	var after_frame_ms: float = room_frame_ms
	var worst_after_ms: float = 0.0
	var tail: Array[String] = []
	last = Time.get_ticks_usec()
	for frame: int in 10:
		await process_frame
		var now: int = Time.get_ticks_usec()
		worst_after_ms = maxf(worst_after_ms, float(now - last) / 1000.0)
		tail.append("%.0f" % (float(now - last) / 1000.0))
		last = now
	print("[primeira-sala] driver %s | aquecimento %s | título %.1f s na tela (%d quadros)" % [
			RenderingServer.get_current_rendering_driver_name(), "ligado" if warm_on else "desligado", wait_s, title_frames])
	print("[primeira-sala]   abertura do Main (1º quadro): %.0f ms; pior quadro do título depois dela: %.1f ms; estado no clique: %s" % [boot_ms, worst_title_ms, state])
	print("[primeira-sala]   CLIQUE: begin() %.0f ms; a sala nasceu %.2f s depois (%d quadros, atrás da íris); quadro da montagem %.0f ms; 10 quadros depois: %s ms (pior %.0f)" % [
			click_call_ms, seconds_to_room, frames_to_room, after_frame_ms, ", ".join(tail), worst_after_ms])
	quit()
