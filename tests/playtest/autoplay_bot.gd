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
##   casa    as 3 fotos da Casa dos Pesos (abra com --room=casa_pesos_1; use
##           --resolution 1920x1080 no run_hidden): 01-sala-vazia (nenhum inimigo na tela),
##           02-parede-vigas-e-riscos (o herói junto da parede dos riscos) e 03-luta
##           (herói e Corda-Curta lutando). Escreve quantos inimigos havia na tela
##   hero    fotografa o herói desenhado, perto da entrada, antes de as
##           sentinelas notarem: parado e correndo com a câmera do jogo, depois em
##           close (câmera de teste) parado, correndo, nos três golpes (no quadro
##           ativo) e na esquiva, espelhado, de costas (ne/no) e correndo e
##           golpeando para cima; escreve que quadro da tira apareceu em cada fase
##   explora  robô explorador (02/12/2026): joga a partida do título até o "Continua." com
##           decisões aleatórias tiradas da semente (--seed=N): anda em direções sorteadas,
##           ataca, esquiva, usa a Badalada, escolhe carta ao acaso, pausa de vez em quando
##           e morre/recomeça. Acusa sozinho (linhas "[explora] ALERTA ..."): sala travada,
##           inimigo preso fora de alcance ou fora do piso, herói fora do piso, elevador que
##           não leva, partida sem fim, quadro acima de 50 e 100 ms. Tira fotos a cada 10 s,
##           na troca de sala, na oferta, na morte e no chefe, e um GIF curto da luta de chefe
##           (640x360). Com --minutos=N não para no "Continua.": joga partidas seguidas até N min.
##           Quem roda e junta o relatório é tools/robo_explorador.py.
## Versão do jam: com a tela de título, o robô espera 1,2 s, fotografa (00-titulo) e
## clica no meio da tela (aperta e solta, como o jogador). Em cada andar, uma foto da
## luta 4 s depois de chegar (20-sala-N; N é o NÚMERO DO ANDAR, a posição na torre, não o
## id da sala: com o sorteio o andar 2 pode ser casa_pesos_3; o log "[bot] sala ... (andar N, id)"
## diz qual sala era). Com --seed=N, a semente aparece no resumo do run_hidden. Na morte, a foto da tela escura com
## "Dia {n}." e a fala (06-derrota-dia). No topo, espera o botão "Jogar de novo",
## fotografa (30-final-continua) e clica nele. Escreve quanto tempo de jogo levou do
## clique no título até o "Continua." (o tempo de uma partida do robô).
## Outros argumentos depois de "--":
##   --runs=N         quantas salas jogar no modo fight (padrão 1)
##   --ate-o-fim      joga até o "Continua.", clica em "Jogar de novo" e para quando a
##                    sala 1 recomeça (--runs passa a valer só para o tempo limite)
##   --dodge=0.6      chance de reagir a cada golpe anunciado (0 a 1)
##   --floor=N        começa a tentativa no andar N (1 ou 2), para fotografar a sala
##                    de cima sem jogar a de baixo (modos tour, walls, lights, fps)
##   --no-ascent      depois de vencer, recomeça a tentativa direto no andar 1,
##                    sem elevador (para medir só a sala 1 várias vezes)
##   --com-oferta     liga e joga a tela de oferta de cartas entre as salas (escolhe
##                    quando can_choose() abre, fotografa 21-oferta-N e segue ao elevador)
##   --carta=N        índice da carta a escolher na oferta (0, 1 ou 2; padrão 0)
##   --shots=<pasta>  pasta das fotos (padrão production/qa/evidence/arena-maior). Use sempre uma
##                    pasta NOVA: o robô recusa gravar numa pasta que já tem fotos (ShotGuard)
##   --sobrescrever   libera gravar numa pasta que já tem fotos (só de propósito)
##   --no-shots       não tira fotos
##   --hd             pede a janela exata de 1920 x 1080, sem borda, para as fotos saírem
##                    no tamanho de tela cheia (com borda o Windows encolhe a janela para
##                    1886 x 1061 na tela de 1920 x 1080). Só vale no run_hidden
##
## Não é um teste de diversão: mede se a sala funciona do começo ao fim e dá uma
## primeira ideia de duração e de vida perdida.

const DEFAULT_SHOT_DIR: String = "res://production/qa/evidence/arena-maior"
const ATTACK_RANGE: float = 1.75
const SPECIAL_RANGE: float = 2.2
const DODGE_REACTION: float = 0.25
# Luta com o Vigia (modo fight; a política do bot_jam_b, com as teclas e botões do jogador). O alcance e o
# corpo vêm dos dados (combat_hero.json, boss_vigia.json); estas são só as folgas de tática do robô.
const VIGIA_DATA: String = "res://assets/data/boss_vigia.json"
const VIGIA_DODGE_LEAD: float = 0.10  # s antes do golpe em que aperta a esquiva (bot_jam_b)
const VIGIA_HOLD_BACK: float = 0.5  # luta a alcance - 0,5 U do centro do Vigia (bot_jam_b: 2,6 com 3,1)
const VIGIA_STOP_FROM: float = 0.5  # liga a Hora Parada e a Badalada a alcance + 0,5 U (bot_jam_b: 3,6)
const VIGIA_STOP_AFTER: float = 2.7  # s com a Hora Parada ligada, depois desliga (bot_jam_b)
var SUBIDA_PARADA_S: float = 40.0  # s com a sala vencida e a subida sem começar: o cão de guarda grava o retrato
var SUBIDA_PLACA_S: float = 5.0  # s em cima da placa, sem bloqueio nem oferta, e a subida sem começar
const VIGIA_RING_MARGIN: float = 1.0  # o anel é esquivado quando chega a 1 U do herói (bot_jam_b: 0,1 + 0,9)
const KEY_THRESHOLD: float = 0.38
const TIMEOUT_BASE: float = 90.0
const TIMEOUT_PER_ROOM: float = 150.0
## Título: quando fotografar e quando clicar, em s depois de a cena abrir.
const TITLE_SHOT_AT: float = 1.2
const TITLE_CLICK_AT: float = 1.6
## Morte: a foto sai com o dia novo e a fala já na tela: o véu espera jam.death_screen_delay, e a fala
## chega RunScreens.LINE_AT depois do começo dele e leva TEXT_FADE para aparecer (mais 0,4 s de folga).
const DEATH_SHOT_MARGIN: float = 0.4
## Foto de cada andar: s depois de chegar (ou de a sala 1 começar).
const ROOM_SHOT_AFTER: float = 4.0
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
## Tolerância da regra "herói a no máximo 384 x 216 px do centro", em px.
const HERO_BOX_SLACK: float = 2.0

## Closes dos mecanismos de parede (modo gears): centro no mundo, em px, e zoom.
## O primeiro (par de engrenagens e guincho do canto do fundo) vira a sequência
## do giro; os outros ganham uma foto cada.
const CLOSE_UP_CENTER: Vector2 = Vector2(30.0, -170.0)
const CLOSE_UP_ZOOM: float = 2.0
## Modo casa: onde o herói para, no chão (U), para fotografar a parede dos riscos.
const CASA_WALL_SPOT: Vector2 = Vector2(21.0, 3.5)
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
var _shots_checked: bool = false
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
var _casa_step: int = 0
var _casa_time: float = 0.0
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
var _sem_morte: bool = false  # --sem-morte: o herói volta à vida cheia a cada quadro (sonda de memória, caso parado)
var _still_mem_at: float = 0.0  # próximo marco de memória no modo still (a cada 30 s)
var _vigia_tuning: Dictionary = {}  # alcance e distâncias do robô, lidos dos dados (uma vez)
var _vigia_plan: Dictionary = {}  # sorteio da esquiva do golpe atual: "react" (reage?) e "done" (já tratado)
var _vigia_attack: VigiaAttack = null
var _vigia_letter: String = ""  # letra do golpe que está no ar (A, B, C, D)
var _vigia_hits: Dictionary = {}  # golpes que acertaram o herói, por letra
var _vigia_stop_at: float = -1.0  # quando a Hora Parada ligou (tempo da sala); -1 = desligada
var _vigia_stop_used: bool = false
var _vigia_awake_at: float = -1.0  # quando o Vigia acordou (-1 = ainda não)
var _vigia_arrival: float = -1.0  # vida do herói quando o robô viu o Vigia
var _vigia_dodges: int = 0
var _vigia_no_charge: int = 0
var _vigia_hp_frac: float = 1.0  # vida do Vigia (fração), atualizada a cada quadro
var _subida_clear_at: float = -1.0  # quando a sala ficou vencida e a subida ainda não começou (-1 = não armado)
var _subida_placa_at: float = -1.0  # quando o herói entrou na placa sem bloqueio (-1 = fora)
var _subida_parada_gravada: bool = false
var _morte_alvo: String = ""  # --morte-alvo: vencida, luta ou subida ("" = desligado)
var _morte_s: float = 0.0  # --morte-s: segundos depois do instante-alvo
var _morte_forcada: bool = false
var _morte_clear_at: float = -1.0
var _morto_sem_fim_at: float = -1.0  # quando o herói caiu (-1 = de pé)
var _morto_gravado: bool = false
var _progresso_at: float = 0.0  # último progresso da partida (sala nova, subida, fim de sala, dano) em s de jogo
var _sem_progresso_gravado: bool = false
var _subida_placa_gravada: bool = false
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
# Modo passos (01/12/2026): o herói corre em linha reta e o robô anota, a cada sinal de passo, o quadro
# da corrida na tela e se a poeira nasceu, e mede quanto o herói anda em um ciclo da corrida.
const STEPS_STRIDE_PX: float = 109.4  # passada visual (2 passos): production/qa/tripo-heroi/rodada5b/medida_pe_5b.json
# Modo morte (01/12/2026): o robô mata o herói duas vezes, de frente e de costas, e fotografa a queda
# antes do véu da tela de morte: começo da queda, meio e no chão (pelo relógio da queda do herói), e o véu fechando.
const DEATH_SHOTS: Array = [["1-inicio", 0.10], ["2-meio", 0.30], ["3-no-chao", 0.46]]
const DEATH_VEIL_SHOT_AT: float = 0.68  # s de relógio real depois da morte: o véu vai pela metade
var _death_round: int = 0  # 0 de frente (arte se), 1 de costas (arte ne)
var _death_room: CombatRoom = null
var _death_stage: int = 0  # 0 espera parado, 1 caindo, 2 acabou esta rodada
var _death_wait: float = 0.0
var _death_real: float = 0.0
var _death_veil_at: float = -1.0
var _death_taken: Array[String] = []
var _death_hooked: bool = false
var _death_day_before: int = 0
var _steps_hooked: bool = false
var _steps_time: float = 0.0
var _step_rows: Array[Dictionary] = []
var _run_samples: Array[Vector3] = []  # (relógio de corrida, x, y) em px de mundo (iso)
# Dano que o herói levou, somado por tipo de golpe (Strike.kind).
var _damage_by_kind: Dictionary = {}
# Versão do jam: título, foto de cada andar, tela final e tempo da partida.
var _until_end: bool = false
var _title_time: float = 0.0
var _title_clicked: bool = false
var _game_started_at: float = -1.0
var _attempt_started_at: float = -1.0
var _floor_shown_at: float = 0.0
var _final_ready_at: float = -1.0
var _final_clicked_at: float = -1.0
var _played_again: bool = false
var _deaths_seen: int = 0
var _died_at: float = -1.0
# Tela de oferta de cartas (--com-oferta, L3).
var _with_offer: bool = false
var _forced_card: int = 0
var _offers_seen: int = 0
var _offer_items: Array = []
var _offer_shot_done: bool = false
var _offer_chosen: bool = false
var _offer_wait: float = 0.0
var _offer_click_wait: float = 0.0
var _room_decks: Array[String] = []

# --- Modo explora (robô explorador) ---
const EXPLORA_PHOTO_EVERY: float = 10.0
const EXPLORA_PARTIDA_LIMITE: float = 900.0  # 15 min para chegar ao "Continua." (uma partida)
const EXPLORA_DEFEAT_LIMIT: float = 40.0  # s depois da vitória para o elevador levar (ou alerta)
const EXPLORA_STUCK_SALA: float = 30.0  # s sem mudança de inimigos/vida na luta (ou alerta)
const EXPLORA_STUCK_INIMIGO: float = 12.0  # s com inimigo parado e longe do herói (ou alerta)
const EXPLORA_GIF_SECONDS: float = 20.0  # tempo de GIF na luta de chefe
const EXPLORA_GIF_EVERY: float = 0.125  # 8 quadros por segundo
const EXPLORA_GIF_SIZE: Vector2i = Vector2i(640, 360)
var _explora: bool = false
var _explora_longa: bool = false
var _explora_minutos: float = 0.0
var _explora_seed: int = 1
var _explora_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _explora_decision: float = 0.0
var _explora_move: Vector2 = Vector2.ZERO
var _explora_attack: bool = true
var _explora_photo_timer: float = 0.0
var _explora_next_pause: float = 60.0
var _explora_pause_until: float = -1.0
var _explora_pause_sim: float = 0.0
var _explora_pauses: int = 0
var _explora_pause_frozen: int = 0
var _explora_alerts: int = 0
var _explora_alert_last: Dictionary = {}
var _explora_check: float = 0.0
var _explora_progress_sig: String = ""
var _explora_progress_at: float = 0.0
var _explora_enemy_seen: Dictionary = {}
var _explora_empty_since: float = -1.0
var _explora_clear_at: float = -1.0
var _explora_clear_rides: int = 0
var _explora_frames_50: int = 0
var _explora_frames_100: int = 0
var _explora_worst_ms: float = 0.0
var _explora_worst_ctx: String = ""
var _explora_mem_start: float = -1.0
var _explora_mem_last: float = -1.0
var _explora_mem_next: float = 0.0
var _explora_boss: bool = false
var _explora_gif_on: bool = false
var _explora_gif_time: float = 0.0
var _explora_gif_index: int = 0
var _explora_gif_timer: float = 0.0
var _explora_room_key: String = ""
var _offer_pick: int = -1
var _explora_last_shot: String = ""
var _explora_start: float = -1.0
var _explora_pause_start: float = 0.0
var _explora_pause_checked: bool = true
var _explora_estilo: String = "aleatoria"  # carta: primeira, naipe, troca ou aleatoria
var _explora_offers: Array[Dictionary] = []  # cada oferta: opções, escolha, tipo, nível e vaga
var _explora_effects: Dictionary = {}  # "carta|tipo" -> vezes (sinal Hero.card_effect, quando existir)
var _explora_effect_signal: bool = false
var _explora_hp_on: int = 0  # vezes que a Hora Parada ligou (tecla Q com a Corda cheia)


## Liga o robô. main é a cena inicial; mode é "fight", "idle" ou "tour".
func begin(main: Node, mode: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
		elif argument == "--hd":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_size(Vector2i(1920, 1080))
		elif argument.begins_with("--seconds="):
			_still_seconds = maxf(1.0, float(argument.trim_prefix("--seconds=")))
		elif argument == "--sem-morte":
			_sem_morte = true
		elif argument == "--no-ascent":
			_use_ascent = false
		elif argument == "--ate-o-fim":
			_until_end = true
		elif argument == "--com-oferta":
			_with_offer = true
		elif argument.begins_with("--carta="):
			_forced_card = maxi(0, int(argument.trim_prefix("--carta=")))
		elif argument.begins_with("--floor="):
			_start_floor = maxi(1, int(argument.trim_prefix("--floor=")))
		elif argument.begins_with("--frames="):
			_fps_frames = maxi(60, int(argument.trim_prefix("--frames=")))
		elif argument == "--no-wall-relief":
			_no_relief = true
		elif argument == "--no-screen-grade":
			_no_grade = true
		elif argument.begins_with("--morte-alvo="):
			# Teste do travamento da web: uma pancada mortal num instante (vencida, luta ou subida).
			_morte_alvo = argument.trim_prefix("--morte-alvo=")
		elif argument.begins_with("--morte-s="):
			_morte_s = maxf(0.0, float(argument.trim_prefix("--morte-s=")))
		elif argument.begins_with("--subida-limite="):
			# Teste do cão de guarda: limite em segundos (padrão 40 s parado; a placa usa o mesmo número).
			SUBIDA_PARADA_S = maxf(0.01, float(argument.trim_prefix("--subida-limite=")))
			SUBIDA_PLACA_S = SUBIDA_PARADA_S
		elif argument.begins_with("--seed="):
			_explora_seed = int(argument.trim_prefix("--seed="))
		elif argument.begins_with("--minutos="):
			_explora_minutos = maxf(1.0, float(argument.trim_prefix("--minutos=")))
		elif argument.begins_with("--estilo-carta="):
			_explora_estilo = argument.trim_prefix("--estilo-carta=")
	_explora = _mode == "explora"
	_explora_rng.seed = _explora_seed * 7919 + 17
	if _explora and _explora_minutos > 0.0:
		_explora_longa = true
	if _explora:
		_until_end = not _explora_longa
	if DisplayServer.get_name() == "headless":
		_shots_on = false
	main.connect(&"room_started", _on_room_started)
	print("[bot] modo=%s salas=%d esquiva=%.2f elevador=%s fotos=%s até_o_fim=%s oferta=%s" % [_mode, _runs_wanted,
			_dodge_chance, _use_ascent, _shots_on, _until_end, _with_offer])


func _process(delta: float) -> void:
	if _closing:
		return
	if _room == null:
		_wait_for_title(delta)
		return
	_total_time += delta
	_subida_watch()
	if _explora:
		_explora_frame(delta)
	if not _explora and _total_time > TIMEOUT_BASE + TIMEOUT_PER_ROOM * float(_runs_wanted):
		_close("TEMPO ESGOTADO")
		return
	if _explora:
		if _explora_start < 0.0:
			_explora_start = _total_time
		if _explora_watch_limit():
			return
	if _handle_offer(delta):
		return
	_room_time += delta
	_take_timed_shots()
	_track_frame_rate()
	_check_camera()
	if _ride_on:
		_ride()
		return
	if _wrapping_up:
		return
	if _mode == "morte":
		# Anda sozinho, também depois da derrota (a queda e o véu são o que ele observa).
		_death_poses()
		return
	if _mode == "idle":
		_check_pause()
	if _finished_at >= 0.0:
		_after_finish()
		return
	if _mode == "fight":
		_play()
	elif _mode == "explora":
		_explore(delta)
	elif _mode == "idle":
		_provoke()
	elif _mode == "tour" or _mode == "gears" or _mode == "walls" or _mode == "lights" or _mode == "behind":
		_tour()
	elif _mode == "casa":
		_casa()
	elif _mode == "hero":
		_hero_poses()
	elif _mode == "passos":
		_steps_check()
	elif _mode == "fps":
		_measure_fps()
	elif _mode == "still":
		# Só mede: o herói fica parado na entrada e a sala roda sozinha.
		_still_time += get_process_delta_time()
		# --sem-morte (sonda de memória, caso parado): o herói não cai, então a luta dura sem recomeço.
		if _sem_morte and _room != null and _room.hero != null:
			_room.hero.health = _room.hero.max_health
		if _still_time >= _still_mem_at:
			_still_mem_at += 30.0
			_explora_memory("parada t=%.0f s" % _still_time)
		if _still_time >= _still_seconds:
			_close("OK")


func _on_room_started(room: CombatRoom) -> void:
	_progresso_at = _total_time
	_sem_progresso_gravado = false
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
	_vigia_reset()
	_morte_clear_at = -1.0
	_morto_sem_fim_at = -1.0
	_morto_gravado = false
	_floor_shown_at = _total_time
	_final_ready_at = -1.0
	_final_clicked_at = -1.0
	if not _ride_on:
		_attempt_started_at = _total_time
	if _died_at >= 0.0:
		# A sala nova aparece quando a cortina começa a abrir (fade_in): somado, o herói
		# está de pé e visível no tempo do recomeço (jam.restart_after_death_seconds).
		var fade_in: float = GameData.num(GameData.tower(_run().tower_name if _run() != null else "").get("restart", {}), "fade_in", 0.3)
		print("[bot] recomeço: sala nova %.2f s depois da morte, herói visível em %.2f s" % [
				_total_time - _died_at, _total_time - _died_at + fade_in])
		_died_at = -1.0
	_bind_run()
	room.room_cleared.connect(_on_finished.bind("VITORIA"))
	room.hero_defeated.connect(_on_finished.bind("DERROTA"))
	if not room.hero.damaged.is_connected(_on_hero_damaged):
		room.hero.damaged.connect(_on_hero_damaged)
	print("[bot] sala %d começou (andar %d, %s)" % [_rooms_started, room.floor_number, room.room_id])
	if _explora:
		_explora_room_started(room)
		_explora_connect_effects(room)
	var enough: bool = _played_again if _until_end else _rooms_started > _runs_wanted
	if (_mode == "fight" or _mode == "idle") and enough:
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
	run.run_finished.connect(_on_run_finished)
	run.offer_opened.connect(_on_offer_opened)
	run.card_taken.connect(_on_card_taken)


func _on_offer_opened(offer: Array, _on_time: bool) -> void:
	_offers_seen += 1
	_offer_items = offer.duplicate(true)
	_offer_shot_done = false
	_offer_chosen = false
	_offer_pick = -1
	_offer_wait = 0.0
	_offer_click_wait = 0.0


func _on_card_taken(taken: Dictionary) -> void:
	var ids: Array[String] = []
	for item: Variant in _offer_items:
		if item is Dictionary:
			ids.append(str(item.get("id", "")))
	print("[bot] oferta %d: %s -> escolheu %s (nivel %d, %s)" % [
			_offers_seen, ", ".join(ids), str(taken.get("id", "")),
			int(taken.get("level", 1)), str(taken.get("kind", ""))])
	if _explora:
		_explora_record_offer(taken)
	if not _room_decks.is_empty():
		var run: TowerRun = _run()
		if run != null:
			_room_decks[_room_decks.size() - 1] += " -> apos_oferta [%s]" % _deck_summary(run.deck)


func _handle_offer(delta: float) -> bool:
	var screen: CardOfferScreen = _main.get(&"offer_screen") as CardOfferScreen
	if screen == null or not screen.is_open():
		return false
	_release_all()
	if not screen.can_choose():
		return true
	if not _offer_shot_done:
		_offer_shot_done = true
		_shoot("21-oferta-%d" % _offers_seen, 0.0)
		_offer_wait = 0.0
		return true
	_offer_wait += delta
	# Espera dois quadros depois do pedido da foto para não clicar antes do frame_post_draw.
	if _offer_wait < 0.12:
		return true
	if not _offer_chosen:
		_offer_chosen = true
		_offer_click_wait = 0.0
		var idx: int = _offer_index(screen)
		_click_at(get_viewport().get_final_transform() * screen.card_point(idx))
		return true
	_offer_click_wait += delta
	if _offer_click_wait > 0.4:
		var idx: int = _offer_index(screen)
		screen.choose(idx)
	return true


func _deck_summary(deck: CardDeck) -> String:
	if deck == null:
		return "vazio"
	var parts: Array[String] = []
	for slot: StringName in CardDeck.SLOTS:
		var id: StringName = deck.card_in(slot)
		if id != &"":
			parts.append("%s=%s(N%d)" % [str(slot), str(id), deck.level_of(id)])
	return ", ".join(parts) if not parts.is_empty() else "vazio"


# Título (versão do jam): espera a tela assentar, fotografa e clica no meio da tela,
# apertando e soltando como o jogador. Sem título (sondas, --sem-titulo), só espera
# a primeira sala.
func _wait_for_title(delta: float) -> void:
	_title_time += delta
	_total_time += delta
	if _title_time > TIMEOUT_BASE:
		_close("TEMPO ESGOTADO NO TÍTULO")
		return
	var title: TitleScreen = _main.get(&"title") as TitleScreen
	if title == null or title.has_begun():
		return
	if not title.started.is_connected(_on_title_started):
		title.started.connect(_on_title_started)
	if _title_time > TITLE_SHOT_AT:
		_shoot("00-titulo", 0.0)
	if _title_time > TITLE_CLICK_AT and not _title_clicked:
		_title_clicked = true
		_click_at(get_viewport().get_final_transform() * (TitleScreen.VIEW * Vector2(0.5, 0.6)))
	elif _title_clicked and _title_time > TITLE_CLICK_AT + 1.5:
		print("[bot] AVISO: o clique no título não começou a partida; começando direto")
		title.begin()


func _on_title_started() -> void:
	_game_started_at = _total_time
	print("[bot] título: clique aceito em %.1f s, partida começando" % _title_time)


func _on_run_finished(_stats: Dictionary) -> void:
	var from_title: float = _total_time - (_game_started_at if _game_started_at >= 0.0 else 0.0)
	print("[bot] CONTINUA: a torre acabou. Do clique no título até aqui: %.1f s de jogo, com %d morte(s); a última tentativa (do andar 1 ao fim) levou %.1f s" % [
			from_title, _deaths_seen, _total_time - _attempt_started_at])


# Clique de verdade num ponto da janela: leva o cursor até lá, aperta e solta.
func _click_at(point: Vector2) -> void:
	_last_mouse = point
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	Input.parse_input_event(motion)
	_tap_button(MOUSE_BUTTON_LEFT)


func _run() -> TowerRun:
	return _main.get(&"run") as TowerRun


func _on_hero_damaged(_actor: Actor, strike: Strike) -> void:
	_progresso_at = _total_time
	var kind: String = str(strike.kind)
	_damage_by_kind[kind] = float(_damage_by_kind.get(kind, 0.0)) + strike.damage
	if _vigia_awake_at >= 0.0 and _vigia_letter != "":
		_vigia_hits[_vigia_letter] = int(_vigia_hits.get(_vigia_letter, 0)) + 1


func _on_finished(stats: Dictionary, outcome: String) -> void:
	_progresso_at = _total_time
	_release_all()
	_finished_at = _room_time
	var result: Dictionary = stats.duplicate()
	result["outcome"] = outcome
	_results.append(result)
	print("[bot] sala %d (andar %d): %s  tempo=%.1f s  vida_perdida=%d  onda=%d  t_jogo=%.1f s" % [_rooms_started,
			int(stats.get("floor", 1)), outcome, float(stats["time"]), int(stats["health_lost"]),
			int(stats.get("wave", 0)), _total_time - (_game_started_at if _game_started_at >= 0.0 else 0.0)])
	if _vigia_awake_at >= 0.0:
		_vigia_report(outcome)
	var run: TowerRun = _run()
	_room_decks.append("sala %d (andar %d): [%s]" % [
			_rooms_started, int(stats.get("floor", 1)),
			_deck_summary(run.deck) if run != null else "vazio"])
	if outcome == "VITORIA":
		_shoot("06-vitoria", 0.5)
		if _explora:
			_explora_clear_at = _total_time
			_explora_clear_rides = _ride_count
			_explora_empty_since = -1.0
	else:
		# A tela de morte: escura, "Dia {n}." já com o dia novo e a fala embaixo.
		_deaths_seen += 1
		_died_at = _total_time
		if _explora:
			print("[explora] morte %d: sala %d (andar %d, %s), tempo na sala %.1f s, vida perdida %d" % [
					_deaths_seen, _rooms_started, int(stats.get("floor", 1)), _room.room_id,
					float(stats["time"]), int(stats["health_lost"])])
		if _mode != "morte":
			var death_shot: String = "morte-%02d" % _deaths_seen if _explora else "06-derrota-dia"
			_shoot(death_shot, GameData.num(GameData.jam(), "death_screen_delay") + RunScreens.LINE_AT
					+ RunScreens.TEXT_FADE + DEATH_SHOT_MARGIN)


# Depois da vitória: com um andar acima, vai até o elevador e aperta E (ação
# interact); no topo, com tela final, clica em "Jogar de novo"; sem ela, aperta E
# para recomeçar. Depois da derrota, só espera.
func _after_finish() -> void:
	if _results.is_empty() or _restart_pressed:
		return
	var run_check: TowerRun = _run()
	if run_check != null and run_check.is_offer_active():
		return
	var last: Dictionary = _results[-1]
	if last["outcome"] != "VITORIA" or _room_time - _finished_at < 1.0:
		return
	if not _room.has_next_floor:
		var screens: RunScreens = _main.get(&"screens") as RunScreens
		var run: TowerRun = _run()
		if screens != null and run != null and run.final_screen:
			_play_again(screens)
			return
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


# Tela final: espera o botão "Jogar de novo" aparecer, fotografa e clica nele
# (aperta e solta em cima do botão). Se o clique não pegar, aperta pelo código e avisa.
func _play_again(screens: RunScreens) -> void:
	if not screens.can_play_again():
		return
	if _final_ready_at < 0.0:
		_final_ready_at = _room_time
		_shoot("30-final-continua", 0.0)
		if _explora and not _explora_longa:
			# Partida do explorador: chegou ao "Continua.", a foto saiu, encerra.
			print("[explora] CONTINUA alcançado: a partida chegou ao fim em %.1f s de jogo" % [_total_time - _explora_start])
			get_tree().create_timer(1.0).timeout.connect(_close.bind("OK"))
		return
	if _final_clicked_at < 0.0:
		if _room_time - _final_ready_at > 0.6:
			_final_clicked_at = _room_time
			_played_again = true
			_click_at(get_viewport().get_final_transform() * screens.play_again_point())
		return
	if _room_time - _final_clicked_at > 1.5:
		print("[bot] AVISO: o clique em Jogar de novo não pegou; apertando pelo código")
		_restart_pressed = true
		screens.press_play_again()


func _on_ascent_started(from_floor: int, to_floor: int) -> void:
	_progresso_at = _total_time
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
	_floor_shown_at = _total_time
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
	var boss: Vigia = _vigia_in(world) if hero.is_alive() else null
	if boss != null:
		_vigia_play(boss, hero, world)
		return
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
	# Os contadores recarregando, com os segundos na tela (design/hud-letras.md): a Esquiva sem
	# carga e a Badalada depois do golpe.
	if hero.dodge_charges() == 0 and hero.dodge_recharge_left() > 0.3:
		_shoot("04b-esquiva-recarregando", 0.0)
	if hero.state != Hero.State.SPECIAL and hero.special_cooldown_left() > 1.0:
		_shoot("04c-badalada-recarregando", 0.0)
	if not world.spawn_marks.is_empty():
		_shoot("05a-aviso-de-surgimento", 0.0)
	if _room.wave_index == 1:
		_shoot("05b-onda2", 1.6)
	if _room.wave_index == 2:
		_shoot("05c-onda3", 1.6)


# Luta com o Vigia (a política do bot_jam_b): fica a uma distância do corpo dele, ataca quando o golpe
# alcança, usa a Badalada quando pronta e liga a Hora Parada uma vez, quando a Corda enche e ele chega
# perto. Esquiva conforme o sorteio do --dodge, em cada acerto anunciado.
func _vigia_in(world: CombatWorld) -> Vigia:
	for enemy: Enemy in world.enemies:
		if enemy is Vigia and enemy.is_alive():
			return enemy as Vigia
	return null


func _vigia_read_tuning() -> Dictionary:
	var steps: Array = GameData.load_json(GameData.HERO_PATH).get("attack", {}).get("steps", [])
	var first: Dictionary = steps[0] if not steps.is_empty() else {}
	var body: float = float(GameData.load_json(VIGIA_DATA).get("vigia", {}).get("body_radius", 0.0))
	var reach: float = float(first.get("reach", 0.0)) + body
	return {"reach": reach, "hold": reach - VIGIA_HOLD_BACK, "stop": reach + VIGIA_STOP_FROM}


func _vigia_play(boss: Vigia, hero: Hero, world: CombatWorld) -> void:
	if _vigia_tuning.is_empty():
		_vigia_tuning = _vigia_read_tuning()
	if _vigia_arrival < 0.0:
		_vigia_arrival = hero.health
	_vigia_hp_frac = boss.health / maxf(boss.max_health, 0.001)
	var reach: float = float(_vigia_tuning["reach"])
	var hold: float = float(_vigia_tuning["hold"])
	var stop_from: float = float(_vigia_tuning["stop"])
	var awake: bool = boss.state != Enemy.State.SPAWNING
	var offset: Vector2 = boss.ground_pos - hero.ground_pos
	var distance: float = offset.length()
	var toward: Vector2 = offset / distance if distance > 0.001 else Vector2.RIGHT
	_aim_at(boss)
	var stop: HoraParada = world.time_stop
	if awake:
		if _vigia_awake_at < 0.0:
			_vigia_awake_at = _room_time
		_vigia_letter = boss.current_attack.letter if boss.current_attack != null else ""
		if boss.current_attack != _vigia_attack:
			_vigia_attack = boss.current_attack
			_vigia_plan = _vigia_make_plan(boss) if _vigia_attack != null else {}
	# Esquiva (um acerto anunciado de cada vez); sem carga, o robô erra, como o jogador.
	var dodging: bool = false
	var press: Vector2 = _vigia_dodge(boss, hero, toward) if awake else Vector2.ZERO
	if press != Vector2.ZERO:
		if hero.dodge_charges() > 0:
			_hold_direction(press)
			_tap_key(KEY_SPACE)
			_vigia_dodges += 1
			dodging = true
		else:
			_vigia_no_charge += 1
	if not dodging:
		if distance > hold + 0.2:
			_walk_towards(boss.ground_pos - toward * hold)
		elif distance < hold - 0.4:
			_hold_direction(-toward)
		else:
			_hold_direction(Vector2.ZERO)
	_set_button(MOUSE_BUTTON_LEFT, distance <= reach)
	if hero.special_cooldown_left() <= 0.0 and distance <= stop_from:
		_tap_button(MOUSE_BUTTON_RIGHT)
	# Hora Parada: uma vez, com a Corda cheia e o Vigia perto; desliga depois de VIGIA_STOP_AFTER s.
	if awake and not _vigia_stop_used and distance <= stop_from and stop.corda >= stop.corda_max() - 0.0001:
		_tap_key(KEY_Q)
		_vigia_stop_used = true
		_vigia_stop_at = _room_time
	elif _vigia_stop_at >= 0.0 and not stop.is_stopped():
		_vigia_stop_at = -1.0
	elif _vigia_stop_at >= 0.0 and _room_time - _vigia_stop_at >= VIGIA_STOP_AFTER:
		_tap_key(KEY_Q)
		_vigia_stop_at = -1.0


# Sorteia, uma vez por golpe que vem, se o robô reage a cada acerto dele (como o bot_jam_b).
func _vigia_make_plan(boss: Vigia) -> Dictionary:
	var attack: VigiaAttack = boss.current_attack
	var count: int = 1
	match attack.shape:
		"sector":
			count = attack.hits.size()
		"circles":
			count = attack.count
	var react: Array = []
	var done: Array = []
	for _i: int in count:
		react.append(_explora_rng.randf() < _dodge_chance)
		done.append(false)
	return {"react": react, "done": done}


# Direção da esquiva agora (ZERO se não é a hora). Cada acerto é tratado uma vez.
func _vigia_dodge(boss: Vigia, hero: Hero, toward: Vector2) -> Vector2:
	var attack: VigiaAttack = boss.current_attack
	if attack == null or _vigia_plan.is_empty():
		return Vector2.ZERO
	var clock: float = boss.attack_clock()
	var react: Array = _vigia_plan["react"]
	var done: Array = _vigia_plan["done"]
	match attack.shape:
		"sector":
			for k: int in attack.hits.size():
				var hit_at: float = attack.telegraph + float(attack.hits[k]["at"])
				if not done[k] and clock >= hit_at - VIGIA_DODGE_LEAD:
					done[k] = true
					if bool(react[k]):
						return (-toward).orthogonal().normalized()
		"ring":
			if not done[0] and clock >= attack.telegraph:
				var distance: float = hero.ground_pos.distance_to(boss.ground_pos)
				var radius_now: float = attack.ring_radius_at(clock - attack.telegraph)
				if radius_now >= distance - VIGIA_RING_MARGIN:
					done[0] = true
					if bool(react[0]):
						return toward
		"circles":
			for i: int in boss._circles.size():
				var circle: Dictionary = boss._circles[i]
				if done[i] or not bool(circle["locked"]) or bool(circle["hit"]):
					continue
				done[i] = true
				var from_circle: Vector2 = hero.ground_pos - (circle["pos"] as Vector2)
				if bool(react[i]) and from_circle.length() <= attack.radius + 0.5:
					return from_circle.normalized() if from_circle.length() > 0.01 else -toward
	return Vector2.ZERO


func _vigia_reset() -> void:
	_vigia_attack = null
	_vigia_plan = {}
	_vigia_letter = ""
	_vigia_hits = {}
	_vigia_stop_at = -1.0
	_vigia_stop_used = false
	_vigia_awake_at = -1.0
	_vigia_arrival = -1.0
	_vigia_dodges = 0
	_vigia_no_charge = 0


# Uma linha por luta com o Vigia: quanto durou, com que vida chegou, o último golpe e a vida dele.
func _vigia_report(outcome: String) -> void:
	print("[vigia] %s: luta %.1f s; chegou com %d de vida; vida do Vigia no fim %.0f%%; último golpe %s; golpes que acertaram %s; esquivas %d (sem carga %d); Hora Parada %s" % [
			outcome, _room_time - _vigia_awake_at, int(_vigia_arrival), _vigia_hp_frac * 100.0,
			_vigia_letter if _vigia_letter != "" else "nenhum", str(_vigia_hits), _vigia_dodges, _vigia_no_charge,
			"usada" if _vigia_stop_used else "não usada"])


# Cão de guarda da subida (o travamento raro: sala vencida, oferta fechada e a subida não começa). Quando a
# sala está vencida e o TowerRun parado (stage NONE) por SUBIDA_PARADA_S, ou o herói fica em cima da placa sem
# bloqueio e sem oferta por SUBIDA_PLACA_S e a subida não parte, grava um retrato completo, uma vez por episódio.
func _subida_watch() -> void:
	var run: TowerRun = _run()
	if run == null or _room == null or not is_instance_valid(_room) or _room.hero == null or _room.world == null:
		_subida_clear_at = -1.0
		_subida_placa_at = -1.0
		_subida_parada_gravada = false
		_subida_placa_gravada = false
		return
	# Herói caído sem a derrota ter chegado ao bot (_on_finished) por 10 s: o caso do travamento da web.
	if not _room.hero.is_alive():
		if _morto_sem_fim_at < 0.0:
			_morto_sem_fim_at = _total_time
		elif _finished_at < 0.0 and _total_time - _morto_sem_fim_at >= 10.0 and not _morto_gravado:
			_morto_gravado = true
			_subida_retrato("herói morto e a derrota não chegou em 10 s")
	else:
		_morto_sem_fim_at = -1.0
	# --morte-alvo=vencida|luta|subida e --morte-s=S: uma pancada mortal S s depois de o instante-alvo (uma vez por sala).
	# vencida = a sala acabou de vencer; luta = a sala está em luta; subida = o elevador já partiu (TowerRun fora de NONE).
	if _morte_alvo != "" and not _morte_forcada and _room.hero.is_alive():
		var no_alvo: bool = false
		match _morte_alvo:
			"vencida":
				no_alvo = _room.phase == CombatRoom.Phase.CLEARED
			"luta":
				no_alvo = _room.phase == CombatRoom.Phase.FIGHT
			"subida":
				no_alvo = run.stage != TowerRun.Stage.NONE
		if no_alvo:
			if _morte_clear_at < 0.0:
				_morte_clear_at = _total_time
			elif _total_time - _morte_clear_at >= _morte_s:
				_morte_forcada = true
				var golpe: Strike = Strike.new()
				golpe.damage = _room.hero.health + 1.0
				print("[bot] MORTE FORÇADA (%s, %.2f s depois do instante): herói com %d de vida" % [
						_morte_alvo, _total_time - _morte_clear_at, int(_room.hero.health)])
				_room.hero.take_hit(golpe)
		else:
			_morte_clear_at = -1.0
	# Sem progresso (nenhuma sala nova, subida, fim de sala ou dano) por 60 s de jogo, com o herói de pé.
	if _room.hero.is_alive() and not _sem_progresso_gravado and _total_time - _progresso_at >= 60.0:
		_sem_progresso_gravado = true
		_subida_retrato("sem progresso há %.0f s de jogo" % (_total_time - _progresso_at))
		_close("TRAVADO: sem progresso")
	var armed: bool = _room.phase == CombatRoom.Phase.CLEARED and _room.has_next_floor and run.stage == TowerRun.Stage.NONE
	if not armed:
		_subida_clear_at = -1.0
		_subida_placa_at = -1.0
		_subida_parada_gravada = false
		_subida_placa_gravada = false
		return
	if _subida_clear_at < 0.0:
		_subida_clear_at = _total_time
	var parado: float = _total_time - _subida_clear_at
	if parado >= SUBIDA_PARADA_S and not _subida_parada_gravada:
		_subida_parada_gravada = true
		_subida_retrato("sala vencida e subida parada %.1f s" % parado)
	var na_placa: bool = _room.is_hero_on_elevator() and not _room.ascent_blocked and not run.is_offer_active()
	if na_placa:
		if _subida_placa_at < 0.0:
			_subida_placa_at = _total_time
		elif _total_time - _subida_placa_at >= SUBIDA_PLACA_S and not _subida_placa_gravada:
			_subida_placa_gravada = true
			_subida_retrato("na placa sem bloqueio e sem oferta %.1f s, subida não partiu" % (_total_time - _subida_placa_at))
	else:
		_subida_placa_at = -1.0


# Uma linha "[subida] TRAVOU {json}" com o estado de tudo que a subida lê: o TowerRun, a sala, o herói, a placa,
# a tela de oferta (inclusive tweens vivos e a luz da escolha) e a árvore (pausa, escala do tempo, hitstop).
func _subida_retrato(motivo: String) -> void:
	var run: TowerRun = _run()
	var room: CombatRoom = _room
	var hero: Hero = room.hero
	var world: CombatWorld = room.world
	var pad: ElevatorPad = world.elevator
	var screen: CardOfferScreen = _main.get(&"offer_screen") as CardOfferScreen
	var inimigos: Array = []
	for enemy: Enemy in world.enemies:
		inimigos.append({"estado": int(enemy.state), "vivo": enemy.is_alive(),
				"dist_heroi": snappedf(enemy.ground_pos.distance_to(hero.ground_pos), 0.1)})
	var tweens_vivos: int = 0
	var lista_tweens: Array = screen.get(&"_tweens") if screen != null else []
	for item: Variant in lista_tweens:
		if item is Tween and (item as Tween).is_valid():
			tweens_vivos += 1
	var centro: Vector2 = pad.center() if pad != null else Vector2.ZERO
	var dados: Dictionary = {
		"motivo": motivo,
		"semente": _explora_seed,
		"tempo_jogo_s": snappedf(_total_time, 0.1),
		"sala_n": _rooms_started,
		"andar": int(run.get(&"floor_index")),
		"tower_run": {
			"stage": int(run.stage),
			"offer_count": run.offer.size(),
			"offer_wait": run.get(&"_offer_wait"),
			"door_pending": run.get(&"_door_pending"),
			"door_open": run.get(&"_door_open"),
			"door_wait": run.get(&"_door_wait"),
			"offers_opened": run.get(&"_offers_opened"),
			"restart_step": run.get(&"_restart_step"),
			"is_offer_active": run.is_offer_active(),
			"offer_hour": str(run.offer_hour()),
		},
		"sala": {
			"phase": int(room.phase),
			"ascent_blocked": room.ascent_blocked,
			"has_next_floor": room.has_next_floor,
			"wave_index": room.wave_index,
			"heroi_na_placa": room.is_hero_on_elevator(),
			"inimigos": inimigos,
		},
		"heroi": {
			"state": int(hero.state),
			"vivo": hero.is_alive(),
			"vida": hero.health,
			"pos": [snappedf(hero.ground_pos.x, 0.1), snappedf(hero.ground_pos.y, 0.1)],
			"dist_placa": snappedf(hero.ground_pos.distance_to(centro), 0.1),
			"input_source": str(hero.input_source),
		},
		"placa": {"centro": [snappedf(centro.x, 0.1), snappedf(centro.y, 0.1)]},
		"oferta_tela": {
			"aberta": screen.is_open() if screen != null else false,
			"pode_escolher": screen.can_choose() if screen != null else false,
			"fase": screen.get(&"_phase") if screen != null else -1,
			"lock_left": screen.get(&"_lock_left") if screen != null else -1.0,
			"luz_chegou": screen.get(&"_pick_arrived") if screen != null else false,
			"tweens_vivos": tweens_vivos,
			"cartas": screen.card_count() if screen != null else 0,
		},
		"arvore": {
			"paused": get_tree().paused,
			"time_scale": Engine.time_scale,
			"fx_time_scale": world.fx.time_scale() if world.fx != null else -1.0,
			"hitstop_left": world._hitstop_left,
			"segurados": world.enemies_held(),
			"parada": world.time_stop.is_stopped(),
		},
	}
	print("[subida] TRAVOU " + JSON.stringify(dados))


# Modo casa: as 3 fotos da Casa dos Pesos. Etapa 0: a sala vazia (espera a câmera
# assentar e confere quantos inimigos estão na tela); 1: vai até a parede com vigas e
# riscos; 2: luta até haver inimigos perto e na tela, e fotografa; 3: deixa a luta
# correr um instante e encerra.
func _casa() -> void:
	var hero: Hero = _room.hero
	var world: CombatWorld = _room.world
	if not hero.is_alive():
		_release_all()
		return
	_casa_time += get_process_delta_time()
	match _casa_step:
		0:
			if _casa_time > 1.2:
				var shown: int = _enemies_on_screen(world)
				print("[bot] casa: sala vazia com %d inimigo(s) na tela" % shown)
				_shoot("01-sala-vazia" if shown == 0 else "01-sala-com-%d-na-tela" % shown, 0.0)
				_casa_step = 1
				_casa_time = 0.0
		1:
			var arrived: bool = hero.ground_pos.distance_to(CASA_WALL_SPOT) <= 0.5
			if not arrived and _casa_time < 14.0:
				_walk_towards(CASA_WALL_SPOT)
				return
			_hold_direction(Vector2.ZERO)
			if _casa_time > 15.0 or (arrived and _casa_time > 1.5):
				print("[bot] casa: junto da parede em %s, câmera em %s" % [
						hero.ground_pos.snapped(Vector2(0.1, 0.1)), world.camera.center.snapped(Vector2.ONE)])
				_shoot("02-parede-vigas-e-riscos", 0.0)
				_casa_step = 2
				_casa_time = 0.0
		2:
			if world.enemies.is_empty():
				_release_all()
				_close("OK")
				return
			_play()
			var near: int = _count_within(hero, world, 5.0)
			if (near >= 2 and _enemies_on_screen(world) >= 3 and _casa_time > 3.0) or _casa_time > 40.0:
				print("[bot] casa: luta com %d inimigo(s) a 5 U e %d na tela" % [near, _enemies_on_screen(world)])
				_shoot("03-luta", 0.0)
				_casa_step = 3
				_casa_time = 0.0
		3:
			_play()
			if _casa_time > 1.5 or world.enemies.is_empty():
				_release_all()
				_close("OK")


# Quantos inimigos vivos estão dentro da tela agora.
func _enemies_on_screen(world: CombatWorld) -> int:
	var count: int = 0
	for enemy: Enemy in world.enemies:
		if world.is_on_screen(enemy.ground_pos, 0.0):
			count += 1
	return count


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


# Modo passos: 0,5 s parado, 2,4 s correndo para a direita e para baixo na tela (a direção da medida da
# RESERVA, de frente), 0,4 s parado e 1,6 s correndo para a esquerda e para cima (arte de costas, espelhada).
func _steps_check() -> void:
	var hero: Hero = _room.hero
	_steps_time += get_process_delta_time()
	if not _steps_hooked:
		_steps_hooked = true
		hero.stepped.connect(_on_step_seen.bind(hero))
	if _steps_time < 0.5 or (_steps_time > 2.9 and _steps_time < 3.3):
		_hold_direction(Vector2.ZERO)
	elif _steps_time < 2.9:
		_hold_direction(Iso.screen_dir_to_ground(Vector2(1.0, 0.5)))
		_aim_beside(hero, Vector2(240.0, 120.0))
		var clock: float = hero.get(&"_run_clock")
		var at: Vector2 = Iso.to_screen(hero.ground_pos)
		if clock > 0.0:
			_run_samples.append(Vector3(clock, at.x, at.y))
	elif _steps_time < 4.9:
		_hold_direction(Iso.screen_dir_to_ground(Vector2(-1.0, -0.5)))
		_aim_beside(hero, Vector2(-240.0, -120.0))
	else:
		_hold_direction(Vector2.ZERO)
		_report_steps()
		_close("OK")


# Modo morte: cada rodada espera o herói parado olhando para o lado da arte, mata-o com um golpe grande e
# fotografa a queda pelo relógio dela (hero._dead_time). A rodada 2 começa na sala nova do recomeço.
func _death_poses() -> void:
	if _room != _death_room:
		_death_room = _room
		_death_stage = 0
		_death_wait = 0.0
	var hero: Hero = _room.hero
	var screens: RunScreens = _main.get(&"screens") as RunScreens
	var side: String = "frente" if _death_round == 0 else "costas"
	if _death_stage == 0:
		_hold_direction(Vector2.ZERO)
		_aim_beside(hero, Vector2(240.0, 60.0) if _death_round == 0 else Vector2(220.0, -260.0))
		if not _follow_hero:
			_follow_hero = true
			_close_center = hero.position + Vector2(0.0, -90.0)
			RenderingServer.frame_pre_draw.connect(_hold_close_up)
		if not _death_hooked and screens != null:
			_death_hooked = true
			screens.death_shown.connect(func() -> void: _death_veil_at = _death_real)
		_death_wait += get_process_delta_time()
		if _death_wait < 0.8:
			return
		_death_day_before = JamSave.day()
		var blow: Strike = Strike.new()
		blow.shape = Strike.Shape.CIRCLE
		blow.origin = hero.ground_pos
		blow.reach = 1.0
		blow.damage = 9999.0
		if hero.take_hit(blow):
			_death_stage = 1
			_death_real = 0.0
			_death_veil_at = -1.0
			_death_taken.clear()
			print("[bot] morte %s: herói caiu; dia salvo %d -> %d" % [side, _death_day_before, JamSave.day()])
		return
	if _death_stage != 1:
		return
	_death_real += get_process_delta_time()
	var clock: float = hero.get(&"_dead_time")
	var sprite: ActorSprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	var veil: float = 0.0
	if screens != null:
		var veil_rect: ColorRect = screens.get(&"_veil") as ColorRect
		veil = veil_rect.color.a if veil_rect.visible else 0.0
	for shot: Array in DEATH_SHOTS:
		var shot_name: String = "morte-%s-%s" % [side, str(shot[0])]
		if clock >= float(shot[1]) and not _death_taken.has(shot_name):
			_death_taken.append(shot_name)
			_shoot(shot_name, 0.0)
			print("[bot] morte %s: foto %s com a queda em %.3f s (tempo real %.3f s), quadro %d de 20, véu %.2f" % [
					side, shot_name, clock, _death_real, sprite.frame_index() + 1 if sprite != null else 0, veil])
	var veil_name: String = "morte-%s-4-veu" % side
	if _death_real >= DEATH_VEIL_SHOT_AT and not _death_taken.has(veil_name):
		_death_taken.append(veil_name)
		_shoot(veil_name, 0.0)
		var announcing: int = 0
		for enemy: Enemy in _room.world.enemies:
			announcing += 1 if enemy.state == Enemy.State.TELEGRAPH else 0
		print("[bot] morte %s: foto %s, véu %.2f; começou aos %.3f s depois da morte; inimigos anunciando golpe: %d; dia salvo %d" % [
				side, veil_name, veil, _death_veil_at, announcing, JamSave.day()])
	if _death_taken.size() == DEATH_SHOTS.size() + 1 and _death_real >= DEATH_VEIL_SHOT_AT + 0.3:
		_death_stage = 2
		if _death_round == 0:
			_death_round = 1
		else:
			_release_all()
			_close("OK")


# O sinal de passo do herói: anota o relógio, se a poeira nasceu no mesmo instante e (adiado até o
# fim do quadro, depois de o herói atualizar o desenho) o quadro da corrida que está na tela.
func _on_step_seen(origin: Vector2, _direction: Vector2, hero: Hero) -> void:
	var dust: bool = false
	var fx: CombatFx = _room.world.fx if _room != null and _room.world != null else null
	if fx != null:
		var items: Array = fx.get(&"_items")
		if not items.is_empty():
			var last: Dictionary = items[items.size() - 1]
			dust = last["kind"] == CombatFx.Kind.DUST and float(last["age"]) == 0.0 and last["origin"] == origin
	_step_rows.append({"t": _steps_time, "clock": float(hero.get(&"_run_clock")), "dust": dust, "frame": -1})
	_note_step_frame.call_deferred(_step_rows.size() - 1, hero)


func _note_step_frame(row: int, hero: Hero) -> void:
	var sprite: ActorSprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	if sprite != null and row < _step_rows.size():
		_step_rows[row]["frame"] = sprite.frame_index()


func _report_steps() -> void:
	var run: Dictionary = GameData.actor_sprite("heroi")["animations"]["corrida"]
	var hero: Hero = _room.hero
	var sprite: ActorSprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	var frames: int = sprite.frame_count("corrida") if sprite != null else 0
	var contact: int = int(GameData.num(run, "contact_frame"))
	var wanted: Array[int] = [contact, contact + frames / 2]
	var on_contact: int = 0
	var with_dust: int = 0
	var gaps: Array[float] = []
	for i: int in _step_rows.size():
		var row: Dictionary = _step_rows[i]
		var good: bool = wanted.has(int(row["frame"]))
		on_contact += 1 if good else 0
		with_dust += 1 if row["dust"] else 0
		if i > 0 and absf(float(row["clock"]) - float(_step_rows[i - 1]["clock"])) < 1.0:
			gaps.append(float(row["clock"]) - float(_step_rows[i - 1]["clock"]))
		print("[bot] passo %d: relógio %.3f s, quadro %d (contato em %s) %s, poeira %s" % [i + 1,
				float(row["clock"]), int(row["frame"]), str(wanted), "OK" if good else "FORA", "sim" if row["dust"] else "NÃO"])
	var mean_gap: float = 0.0
	for gap: float in gaps:
		mean_gap += gap / float(gaps.size())
	print("[bot] passos: %d, no quadro de contato: %d, com poeira: %d, intervalo médio %.3f s" % [
			_step_rows.size(), on_contact, with_dust, mean_gap])
	# Quanto o herói anda em exatamente um ciclo da corrida (do relógio 0,5 s ao 0,5 s + ciclo).
	var cycle: float = sprite.cycle_seconds("corrida") if sprite != null else 0.0
	var from: Vector2 = _sample_at(0.5)
	var to: Vector2 = _sample_at(0.5 + cycle)
	if cycle > 0.0 and from.x > -1e8 and to.x > -1e8:
		var advance: float = from.distance_to(to)
		print("[bot] corrida: ciclo %.3f s (%d quadros a %.0f qps), anda %.1f px por ciclo (%.1f px/s); passada visual %.1f px; razão %.2f" % [
				cycle, frames, GameData.num(run, "fps"), advance, advance / cycle, STEPS_STRIDE_PX, advance / STEPS_STRIDE_PX])
	else:
		print("[bot] AVISO: faltou amostra de corrida para medir o ciclo")


# Posição (px de mundo) no relógio de corrida pedido, por interpolação entre as amostras.
func _sample_at(clock: float) -> Vector2:
	for i: int in range(1, _run_samples.size()):
		var a: Vector3 = _run_samples[i - 1]
		var b: Vector3 = _run_samples[i]
		if a.x <= clock and clock <= b.x and b.x > a.x:
			var k: float = (clock - a.x) / (b.x - a.x)
			return Vector2(lerpf(a.y, b.y, k), lerpf(a.z, b.z, k))
	return Vector2(-1e9, -1e9)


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
	var sprite: ActorSprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	if sprite == null or not (hero.state == Hero.State.ATTACK or hero.state == Hero.State.DODGE):
		return
	var anim_name: String = "esquiva"
	if hero.state == Hero.State.ATTACK:
		anim_name = "ataque%d" % (int(GameData.num(hero.get(&"_action"), "combo_index")) + 1)
	var key: String = "%s %s" % [anim_name, _hero_phase(hero)]
	var seen: Array = _frames_seen.get(key, [])
	# O quadro vem do ActorSprite (a conta pela posição da região só servia à tira, não ao atlas).
	var index: int = sprite.frame_index() + 1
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
	if _mode == "hero" or _mode == "casa" or _mode == "passos" or _mode == "morte":
		return
	if _rooms_started == 1 and _room_time > 0.6:
		_shoot("01-inicio", 0.0)
	if _mode == "fight" and _rooms_started == 1 and _room_time > 6.0:
		_shoot("03-combate", 0.0)
	# Uma foto de cada andar da torre, com a luta andando, 4 s depois de chegar.
	var settled: bool = _total_time - _floor_shown_at > ROOM_SHOT_AFTER
	if _mode == "fight" and not _ride_on and _room.phase == CombatRoom.Phase.FIGHT and settled:
		_shoot("20-sala-%d" % _room.floor_number, 0.0)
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
	# No modo casa só as 3 fotos do pedido (as da luta do modo fight ficam de fora).
	if _mode == "casa" and not (shot_name.begins_with("01-") or shot_name.begins_with("02-parede")
			or shot_name == "03-luta"):
		return
	# Trava: antes da primeira foto, confere se a pasta já tem fotos (tests/playtest/shot_guard.gd).
	if not _shots_checked:
		_shots_checked = true
		if ShotGuard.refuses(_shot_dir):
			_shots_on = false
			_closing = true
			_release_all()
			print("[bot] RODADA PARADA: pasta de fotos com fotos, sem --sobrescrever")
			get_tree().quit(2)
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


# ---------------------------------------------------------------------------
# Modo explora (02/12/2026): robô explorador. Joga com decisões tiradas da semente
# (--seed=N), acusa sozinho o que está errado e tira as fotos e o GIF para olho humano.
# Acusações: "[explora] ALERTA <tipo>: ...". Números: "[explora] RESUMO ...".
# ---------------------------------------------------------------------------


# Escolhe a carta da oferta: no explorador, ao acaso pela semente; nos outros modos, --carta=N.
# O índice fica guardado para o clique e o choose de reserva usarem a mesma carta.
func _offer_index(screen: CardOfferScreen) -> int:
	if _offer_pick < 0:
		var count: int = maxi(1, screen.card_count())
		if _explora:
			_offer_pick = _explora_pick_card(count)
		else:
			_offer_pick = clampi(_forced_card, 0, count - 1)
	return _offer_pick


# Estilos da carta no explorador (--estilo-carta=): primeira (sempre a 1ª), naipe (a que repete um
# naipe já equipado), troca (a que troca uma carta equipada, se houver), aleatoria (pela semente).
func _explora_pick_card(count: int) -> int:
	var run: TowerRun = _run()
	var owned: Array[StringName] = []
	if run != null and run.deck != null:
		for slot: StringName in CardDeck.SLOTS:
			var id: StringName = run.deck.card_in(slot)
			if id != &"":
				owned.append(CardFactory.suit_of(id))
	var shown: int = mini(count, _offer_items.size())
	if _explora_estilo == "primeira":
		return 0
	if _explora_estilo == "naipe":
		for i: int in range(shown):
			var item: Dictionary = _offer_items[i]
			if CardFactory.suit_of(StringName(str(item.get("id", "")))) in owned:
				return i
		return 0
	if _explora_estilo == "troca":
		for i: int in range(shown):
			var item: Dictionary = _offer_items[i]
			if str(item.get("kind", "")) == "troca":
				return i
		return 0
	return _explora_rng.randi_range(0, count - 1)


# Guarda cada escolha para a tabela das cartas (CARTAS no resumo).
func _explora_record_offer(taken: Dictionary) -> void:
	var options: Array[String] = []
	var kinds: Array[String] = []
	for item: Variant in _offer_items:
		if item is Dictionary:
			options.append(str(item.get("id", "")))
			kinds.append(str(item.get("kind", "")))
	_explora_offers.append({
		"opcoes": options, "tipos": kinds, "escolheu": str(taken.get("id", "")),
		"tipo": str(taken.get("kind", "")), "nivel": int(taken.get("level", 1)),
		"vaga": str(taken.get("slot", "")),
	})


# Sinal Hero.card_effect(card_id, kind, at, data): ainda não existe no código (contrato em 03 a 05/12).
# Quando existir, o robô conta sozinho; enquanto isso a tabela diz "não medido".
func _explora_card_effect(card_id: StringName, kind: StringName, _at: Vector2, _data: Dictionary) -> void:
	var key: String = "%s|%s" % [str(card_id), str(kind)]
	_explora_effects[key] = int(_explora_effects.get(key, 0)) + 1


func _explora_connect_effects(room: CombatRoom) -> void:
	if room.hero == null or not room.hero.has_signal(&"card_effect"):
		return
	_explora_effect_signal = true
	if not room.hero.is_connected(&"card_effect", _explora_card_effect):
		room.hero.connect(&"card_effect", _explora_card_effect)


func _explora_offer_open() -> bool:
	var screen: CardOfferScreen = _main.get(&"offer_screen") as CardOfferScreen
	return screen != null and screen.is_open()


func _explora_state_names(hero: Hero) -> String:
	return Hero.State.keys()[hero.state]


func _explora_context() -> String:
	var hero: Hero = _room.hero
	var offer: String = "aberta" if _explora_offer_open() else "fechada"
	var pause: String = "sim" if _explora_pause_until >= 0.0 else "não"
	var world: CombatWorld = _room.world
	var inside: String = "árvore_pausada %s, hitstop %.2f, escala %.2f, segurados %s, parada %s, passo_do_mundo %s" % [
			str(get_tree().paused), world._hitstop_left, world.fx.time_scale(), str(world.enemies_held()),
			str(world.time_stop.is_stopped()) if world.time_stop != null else "-", str(world.is_processing())]
	return "%s, inimigos %d, herói %s, fase %s, oferta %s, pausa %s, subida %s, %s" % [
			_explora_room_key, _room.world.enemies.size(), _explora_state_names(hero),
			CombatRoom.Phase.keys()[_room.phase], offer, pause, "sim" if _ride_on else "não", inside]


func _explora_alert(kind: String, detail: String) -> void:
	_explora_alerts += 1
	print("[explora] ALERTA %s: %s (t=%.1f s; %s)" % [kind, detail, _total_time, _explora_context()])


# Acusa no máximo uma vez a cada `every` segundos para cada chave (não encher o log).
func _explora_alert_once(key: String, every: float, kind: String, detail: String) -> void:
	var last: float = float(_explora_alert_last.get(key, -1000.0))
	if _total_time - last >= every:
		_explora_alert_last[key] = _total_time
		_explora_alert(kind, detail)


## Quantos nós há de cada classe na árvore (o GDScript não lista recursos; só nós). Linha: "[explora] classes <marco>: Classe n, ...".
func _contagem_por_classe(tag: String) -> void:
	var counts: Dictionary = {}
	var pilha: Array[Node] = [get_tree().root]
	while not pilha.is_empty():
		var node: Node = pilha.pop_back()
		var classe: String = node.get_class()
		counts[classe] = int(counts.get(classe, 0)) + 1
		for child: Node in node.get_children():
			pilha.append(child)
	var pares: Array = []
	for classe: String in counts:
		pares.append([int(counts[classe]), classe])
	pares.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var partes: PackedStringArray = []
	for i: int in mini(15, pares.size()):
		partes.append("%s %d" % [pares[i][1], pares[i][0]])
	print("[explora] classes %s: %s" % [tag, ", ".join(partes)])


func _explora_memory(tag: String) -> void:
	var texture: float = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	var stat: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var objects: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	if _explora_mem_start < 0.0:
		_explora_mem_start = texture
	_explora_mem_last = texture
	print("[explora] memoria %s: textura %.1f MB, estatica %.1f MB, objetos %d" % [tag, texture, stat, objects])
	# Sonda de vazamento (tools/sonda_memoria.py): as contagens por tipo, numa linha à parte.
	print("[explora] contagem %s: objetos %d, nos %d, orfaos %d, recursos %d, estatica %.1f MB" % [tag, objects,
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), stat])
	_contagem_por_classe(tag)


# Quadro lento: conta acima de 50 ms e acusa acima de 100 ms. O quadro da foto (_quiet_frames)
# não entra: é o robô lendo a tela, não o jogo.
func _explora_frame(delta: float) -> void:
	if _quiet_frames > 0 or delta < 0.05 or _room == null:
		return
	var ms: float = delta * 1000.0
	_explora_frames_50 += 1
	if ms > _explora_worst_ms:
		_explora_worst_ms = ms
		_explora_worst_ctx = _explora_context()
	if ms >= 100.0:
		_explora_frames_100 += 1
		_explora_alert("quadro acima de 100 ms", "quadro de %.0f ms" % ms)
	else:
		print("[explora] quadro lento %.0f ms (t=%.1f s; %s)" % [ms, _total_time, _explora_context()])


func _explora_room_started(room: CombatRoom) -> void:
	_explora_room_key = "sala %d, andar %d, %s" % [_rooms_started, room.floor_number, room.room_id]
	_explora_progress_sig = ""
	_explora_progress_at = _total_time
	_explora_empty_since = -1.0
	_explora_enemy_seen.clear()
	var cfg: Dictionary = room.get(&"_room_cfg")
	_explora_boss = str(cfg.get("kind", "")) == "mostrador"
	_explora_gif_on = _explora_boss and _shots_on
	_explora_gif_time = 0.0
	_explora_gif_timer = 0.0
	_explora_gif_index = 0
	_explora_memory("ao começar a sala %d" % _rooms_started)
	_shoot("sala-%02d-andar%d-%s" % [_rooms_started, room.floor_number, room.room_id], 0.6)
	if _explora_boss:
		_shoot("chefe-%02d-inicio" % _rooms_started, 0.9)
	print("[explora] sala %d: %s, chefe %s" % [_rooms_started, _explora_room_key, "sim" if _explora_boss else "não"])


# Quadro do GIF do chefe: 640x360, a cada EXPLORA_GIF_EVERY s, nos primeiros
# EXPLORA_GIF_SECONDS s da luta. Os quadros vão para uma pasta; o GIF sai do
# tools/robo_explorador.py.
func _explora_gif_frame(index: int) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.resize(EXPLORA_GIF_SIZE.x, EXPLORA_GIF_SIZE.y, Image.INTERPOLATE_BILINEAR)
	_quiet_frames = 1
	var folder: String = ProjectSettings.globalize_path(_shot_dir).path_join("chefe-gif-%02d" % _rooms_started)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("%03d.png" % index)
	_save_tasks.append(WorkerThreadPool.add_task(_save_image.bind(image, path), false, "quadro do GIF"))


func _explora_enemies(world: CombatWorld, hero: Hero) -> String:
	var parts: Array[String] = []
	for enemy: Enemy in world.enemies:
		if parts.size() >= 4:
			break
		parts.append("%s %s em (%.1f, %.1f) a %.1f" % [str(enemy.enemy_id), Enemy.State.keys()[enemy.state],
				enemy.ground_pos.x, enemy.ground_pos.y, enemy.ground_pos.distance_to(hero.ground_pos)])
	return "; ".join(parts) if not parts.is_empty() else "nenhum"


# Chamado a cada quadro do jogo (antes da decisão): fim de tempo da partida, memória,
# fotos a cada 10 s, GIF do chefe e os vigias (a cada 0,5 s). Devolve verdadeiro se fechou.
func _explora_watch_limit() -> bool:
	var dt: float = get_process_delta_time()
	var elapsed: float = _total_time - _explora_start
	if _explora_longa:
		if elapsed >= _explora_minutos * 60.0:
			print("[explora] tempo da partida longa cumprido: %.1f min" % (elapsed / 60.0))
			_close("OK")
			return true
	elif elapsed > EXPLORA_PARTIDA_LIMITE:
		_explora_alert("partida sem fim", "a partida não chegou ao 'Continua.' em %.0f min" % (EXPLORA_PARTIDA_LIMITE / 60.0))
		_close("TEMPO ESGOTADO")
		return true
	if _total_time >= _explora_mem_next:
		_explora_mem_next = _total_time + 30.0
		_explora_memory("a cada 30 s (t=%.0f s)" % _total_time)
	_explora_photo_timer += dt
	if _explora_photo_timer >= EXPLORA_PHOTO_EVERY:
		_explora_photo_timer = 0.0
		_shoot("t%05d-s%02d" % [int(_total_time), _rooms_started], 0.0)
	if _explora_gif_on:
		if _finished_at >= 0.0:
			_explora_gif_on = false
			_shoot("chefe-%02d-fim" % _rooms_started, 0.3)
		else:
			_explora_gif_time += dt
			_explora_gif_timer += dt
			if _explora_gif_time >= EXPLORA_GIF_SECONDS:
				_explora_gif_on = false
			elif _explora_gif_timer >= EXPLORA_GIF_EVERY:
				_explora_gif_timer = 0.0
				_explora_gif_frame(_explora_gif_index)
				_explora_gif_index += 1
	_explora_check -= dt
	if _explora_check > 0.0:
		return false
	_explora_check = 0.5
	_explora_watch()
	return false


# Vigias: herói e inimigos fora do piso, elevador que não leva, sala travada, sala sem
# inimigos e sem fim, inimigo parado longe do herói e pausa que não congela.
func _explora_watch() -> void:
	var world: CombatWorld = _room.world
	var hero: Hero = _room.hero
	var offer_open: bool = _explora_offer_open()
	var riding: bool = _ride_on
	var paused: bool = _explora_pause_until >= 0.0
	var fighting: bool = _room.phase == CombatRoom.Phase.FIGHT and not riding and not offer_open and not paused
	if hero.is_alive() and not riding and not world.walk_rect.grow(1.0).has_point(hero.ground_pos):
		_explora_alert_once("heroi-fora", 3.0, "herói fora do piso",
				"herói em (%.1f, %.1f), piso %s" % [hero.ground_pos.x, hero.ground_pos.y, str(world.walk_rect)])
	if _explora_clear_at >= 0.0:
		if _ride_count > _explora_clear_rides:
			_explora_clear_at = -1.0
		elif _room.has_next_floor and not riding and not offer_open and _total_time - _explora_clear_at > EXPLORA_DEFEAT_LIMIT:
			_explora_alert("elevador não levou", "a sala foi vencida há %.0f s e a subida não começou" % (_total_time - _explora_clear_at))
			_explora_clear_at = -1.0
	if fighting and world.enemies.is_empty() and world.spawn_marks.is_empty():
		if _explora_empty_since < 0.0:
			_explora_empty_since = _total_time
		elif _total_time - _explora_empty_since > 10.0:
			_explora_alert("sala sem inimigos", "nenhum inimigo vivo há 10 s e a sala não foi dada como vencida")
			_explora_empty_since = _total_time
	else:
		_explora_empty_since = -1.0
	if fighting and not world.enemies.is_empty():
		var hp_sum: float = 0.0
		for enemy: Enemy in world.enemies:
			hp_sum += enemy.health
		var sig: String = "%d|%.2f|%d" % [world.enemies.size(), hp_sum, _room.wave_index]
		if sig != _explora_progress_sig:
			_explora_progress_sig = sig
			_explora_progress_at = _total_time
		elif _total_time - _explora_progress_at > EXPLORA_STUCK_SALA:
			_explora_alert("sala travada", "%.0f s sem mudança nos inimigos nem na vida: %s" % [
					EXPLORA_STUCK_SALA, _explora_enemies(world, hero)])
			_explora_progress_at = _total_time
	else:
		_explora_progress_at = _total_time
	for enemy: Enemy in world.enemies:
		if not enemy.is_alive():
			continue
		var iid: int = enemy.get_instance_id()
		if not world.walk_rect.grow(2.5).has_point(enemy.ground_pos):
			_explora_alert_once("fora-%d" % iid, 5.0, "inimigo fora do piso",
					"%s em (%.1f, %.1f)" % [str(enemy.enemy_id), enemy.ground_pos.x, enemy.ground_pos.y])
		var seen: Dictionary = _explora_enemy_seen.get(iid, {})
		var pos: Vector2 = seen.get("pos", Vector2.INF)
		var since: float = float(seen.get("since", _total_time))
		if pos == Vector2.INF or enemy.ground_pos.distance_to(pos) > 0.05 or enemy.state == Enemy.State.SENTINEL:
			_explora_enemy_seen[iid] = {"pos": enemy.ground_pos, "since": _total_time}
		elif _total_time - since > EXPLORA_STUCK_INIMIGO:
			_explora_alert_once("parado-%d" % iid, EXPLORA_STUCK_INIMIGO, "inimigo parado",
					"%s sem sair de (%.1f, %.1f) há %.0f s, estado %s, herói a %.1f" % [str(enemy.enemy_id),
					enemy.ground_pos.x, enemy.ground_pos.y, _total_time - since, Enemy.State.keys()[enemy.state],
					enemy.ground_pos.distance_to(hero.ground_pos)])
			_explora_enemy_seen[iid] = {"pos": enemy.ground_pos, "since": _total_time}


# Decisão do explorador: a cada 0,25 a 0,9 s sorteia direção, ataque, esquiva, Badalada
# e pausa. Entre uma decisão e outra, mantém o que foi sorteado e mira no inimigo mais próximo.
func _explore(delta: float) -> void:
	var world: CombatWorld = _room.world
	var hero: Hero = _room.hero
	if _explora_pause_until >= 0.0:
		_release_all()
		# A checagem começa quando o Esc já pausou (o relógio do combate para): 0,5 s depois,
		# o combate tem de estar parado e o jogo, pausado.
		if not _explora_pause_checked:
			if _explora_pause_sim < 0.0 and get_tree().paused:
				_explora_pause_sim = world.sim_time
				_explora_pause_start = _total_time
			elif _explora_pause_sim < 0.0 and _total_time >= _explora_pause_start + 2.0:
				_explora_pause_checked = true
				_explora_alert("pausa", "o Esc não pausou o jogo em 2 s")
			elif _explora_pause_sim >= 0.0 and _total_time >= _explora_pause_start + 0.5:
				_explora_pause_checked = true
				if get_tree().paused and is_equal_approx(world.sim_time, _explora_pause_sim):
					_explora_pause_frozen += 1
				else:
					_explora_alert("pausa", "a pausa (Esc) não congelou o combate")
		if _total_time >= _explora_pause_until:
			_explora_pause_until = -1.0
			# O Esc de fechar só vale se o jogo está pausado: se o primeiro Esc foi ignorado (oferta aberta no mesmo instante), o
			# segundo PAUSARIA o jogo e a paridade ficaria invertida para sempre (a sala parecia presa em SPAWNING, 02/12/2026).
			if get_tree().paused:
				_tap_key(KEY_ESCAPE)
			else:
				print("[explora] Esc ignorado (oferta aberta?): sem o segundo Esc (t=%.1f s)" % _total_time)
				if not _explora_pause_checked and not _explora_offer_open():
					_explora_pause_checked = true
					_explora_alert("pausa", "o Esc não pausou o jogo")
		return
	if not hero.is_alive() or world.enemies.is_empty():
		_release_all()
		return
	# Com a oferta aberta o jogo ignora o Esc (main.gd): a pausa espera a oferta fechar.
	if _total_time >= _explora_next_pause and not _explora_offer_open():
		_explora_next_pause = _total_time + _explora_rng.randf_range(60.0, 150.0)
		_explora_pauses += 1
		_explora_pause_sim = -1.0
		_explora_pause_start = _total_time
		_explora_pause_checked = false
		_explora_pause_until = _total_time + _explora_rng.randf_range(1.0, 3.0)
		_release_all()
		_tap_key(KEY_ESCAPE)
		return
	var target: Enemy = _nearest_enemy(hero, world)
	_explora_decision -= delta
	if _explora_decision <= 0.0:
		_explora_decision = _explora_rng.randf_range(0.25, 0.9)
		var roll: float = _explora_rng.randf()
		if roll < 0.5:
			var offset: Vector2 = target.ground_pos - hero.ground_pos
			_explora_move = offset.normalized() if offset.length() > 0.01 else Vector2.ZERO
		elif roll < 0.85:
			_explora_move = Vector2.from_angle(_explora_rng.randf() * TAU)
		else:
			_explora_move = Vector2.ZERO
		_explora_attack = _explora_rng.randf() < 0.8
		var threat: Vector2 = _threat_direction(hero, world)
		var dodge_now: bool = (threat != Vector2.ZERO and _explora_rng.randf() < 0.45) or _explora_rng.randf() < 0.03
		if dodge_now and hero.dodge_charges() > 0:
			_hold_direction(threat.orthogonal() if threat != Vector2.ZERO else _explora_move)
			_tap_key(KEY_SPACE)
			return
		if hero.special_cooldown_left() <= 0.0 and _count_within(hero, world, SPECIAL_RANGE) >= 1 and _explora_rng.randf() < 0.35:
			_tap_button(MOUSE_BUTTON_RIGHT)
		# Hora Parada (Q, a mesma tecla do jogador) com a Corda cheia: o HoraParada só liga com ela cheia.
		var stop: HoraParada = world.time_stop
		if stop != null and not stop.is_stopped() and not stop.is_estalo_running() \
				and stop.corda >= stop.corda_max() - 0.001 and _explora_rng.randf() < 0.8:
			_explora_hp_on += 1
			print("[explora] Hora Parada ligada com a Corda cheia (t=%.1f s; %s)" % [_total_time, _explora_room_key])
			_tap_key(KEY_Q)
			return
	_aim_at(target)
	_hold_direction(_explora_move)
	var distance: float = (target.ground_pos - hero.ground_pos).length()
	_set_button(MOUSE_BUTTON_LEFT, _explora_attack and distance <= ATTACK_RANGE)


func _explora_summary(reason: String) -> void:
	var wins: int = 0
	for result: Dictionary in _results:
		if result["outcome"] == "VITORIA":
			wins += 1
	var texture: float = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	var stat: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	print("[explora] RESUMO seed=%d fim=%s tempo_s=%.1f salas=%d vitorias=%d mortes=%d subidas=%d ofertas=%d pausas=%d pausas_congeladas=%d alertas=%d quadros_50ms=%d quadros_100ms=%d pior_quadro_ms=%.1f pior_quadro_onde=[%s] textura_inicio_MB=%.1f textura_fim_MB=%.1f estatica_fim_MB=%.1f" % [
			_explora_seed, reason, _total_time - _explora_start, _rooms_started, wins, _deaths_seen, _ride_count,
			_offers_seen, _explora_pauses, _explora_pause_frozen, _explora_alerts, _explora_frames_50,
			_explora_frames_100, _explora_worst_ms, _explora_worst_ctx, maxf(0.0, _explora_mem_start),
			texture, stat])
	# Para a tabela das cartas (tools/robo_explorador.py): escolhas, baralho no fim, níveis e efeitos.
	var run: TowerRun = _run()
	var baralho: Dictionary = {}
	var niveis: Dictionary = {}
	if run != null and run.deck != null:
		for slot: StringName in CardDeck.SLOTS:
			baralho[str(slot)] = str(run.deck.card_in(slot))
		for id: StringName in CardFactory.ids():
			niveis[str(id)] = run.deck.level_of(id)
	var cartas: Dictionary = {"estilo": _explora_estilo, "ofertas": _explora_offers, "baralho_fim": baralho,
			"niveis_fim": niveis, "efeitos": _explora_effects, "efeito_sinal": _explora_effect_signal,
			"hora_parada_ligadas": _explora_hp_on}
	print("[explora] CARTAS %s" % JSON.stringify(cartas))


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
	print("[bot] FIM: %s  salas=%d  vitorias=%d  subidas=%d  mira_ok=%s  ofertas=%d" % [reason,
			_results.size(), wins, _ride_count, _mouse_ok, _offers_seen])
	if _with_offer or _offers_seen > 0:
		print("[bot] ofertas vistas: %d" % _offers_seen)
		print("[bot] baralho no fim de cada sala: %s" % (" | ".join(_room_decks) if not _room_decks.is_empty() else "nenhuma"))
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
	if _explora:
		_explora_summary(reason)
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(0 if reason == "OK" else 1)
