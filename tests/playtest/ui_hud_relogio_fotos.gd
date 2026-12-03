extends Node
## Fotos do HUD em relógio de bolso ([2] Programador de UI e HUD; design/hud-relogio-espec.md): o jogo de verdade
## (--start-floor=2, a semente 3), o tempo do HUD andando na mão (passo fixo de 1/60 s). Vida 100/50/20, apanhando, a Badalada
## a 25/50/75%, pronta e usada, a Esquiva com 3 cargas (gastando e enchendo), a Hora Parada (enchendo e parada) e as vagas
## de carta embaixo. Corta o canto de cima à esquerda na resolução da janela (1920x1080 ou 1280x720). Sempre sem janela:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/ui_hud_relogio_fotos.tscn -- --sem-titulo --seed=3 --start-floor=2 ##       --shots=res://production/qa/evidence/hud-relogio/rodada-1

const MAIN_SCENE: String = "res://scenes/main.tscn"
const STEP: float = 1.0 / 60.0

var _shots: String = "res://production/qa/evidence/hud-relogio/sonda"
var _main: Node = null
var _hud: CombatHud = null
var _hero: Hero = null
var _stop: HoraParada = null
var _count: int = 0
var _calls_max: int = 0
var _calls_idle: int = 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(100.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var room: CombatRoom = _main.get(&"room")
	_hud = _main.get(&"hud")
	_hero = room.hero
	_stop = room.world.time_stop
	await _wait(1.0)
	room.world.hold_enemies(9999.0)
	_hero.set_physics_process(false)
	_hero.set_process(false)
	_hud.set_process(false)
	_hud.card_slots().set_process(false)
	if "--sem-relogio" in OS.get_cmdline_user_args():
		(HudMotion.cfg()["relogio"] as Dictionary)["ligado"] = false
		_hud.refresh_layout()
	_set_life(1.0)
	_set_special(1.0)
	_hero._dodge_charges = _hero.max_dodge_charges()
	_hud.motion().reset_life(1.0)
	await _advance(1.0)
	await _snap("a0-tudo-pronto")
	_calls_idle = _calls_max
	if "--so-uma" in OS.get_cmdline_user_args():
		_finish("uma foto", 0)
		return

	# 1. vida 100, 75, 50, 25 e 20 (no pico e no vale do pulso)
	for ratio: float in [1.0, 0.75, 0.5, 0.25]:
		_set_life(ratio)
		_hud.motion().reset_life(ratio)
		await _advance(0.05)
		await _snap("a1-vida-%03d" % roundi(ratio * 100.0))
	_set_life(0.2)
	_hud.motion().reset_life(0.2)
	for i: int in 4:
		await _advance(0.3)
		await _snap("a2-vida-020-pulso-%d" % i)

	# 2. apanhar: 100% -> 60%
	_set_life(1.0)
	_hud.motion().reset_life(1.0)
	await _advance(0.1)
	_set_life(0.6)
	var elapsed: float = 0.0
	for at: float in [0.0, 0.017, 0.05, 0.083, 0.117, 0.15, 0.2, 0.3, 0.45, 0.55, 0.7, 0.9]:
		var wait: float = maxf(at - elapsed, STEP)
		await _advance(wait)
		elapsed += wait
		await _snap("b-atingido-%03d-ms" % roundi(at * 1000.0))

	# 3. Badalada: 25, 50, 75, pronta, usada
	_set_life(1.0)
	_hud.motion().reset_life(1.0)
	for charge: float in [0.25, 0.5, 0.75]:
		_set_special(charge)
		await _advance(0.5)
		await _snap("c1-badalada-%03d" % roundi(charge * 100.0))
	_set_special(1.0)
	for at: float in [0.03, 0.09, 0.15, 0.3, 0.45, 0.8, 1.4]:
		await _advance(0.03 if at < 0.05 else 0.07 if at < 0.4 else 0.35)
		await _snap("c2-badalada-pronta-%03d-ms" % roundi(at * 1000.0))
	_set_special(0.0)
	for at: float in [0.05, 0.1, 0.15, 0.2, 0.3]:
		await _advance(0.05)
		await _snap("c3-badalada-usada-%03d-ms" % roundi(at * 1000.0))

	# 4. Esquiva com 3 cargas
	(_hero._dodge_cfg as Dictionary)["charges"] = 3
	_set_special(1.0)
	_hero._dodge_charges = 3
	_hero._dodge_recharge_left = 0.0
	await _advance(1.0)
	await _snap("d1-esquiva-3-cheias")
	_hero._dodge_charges = 1
	for left: float in [4.0, 3.0, 2.0, 1.0, 0.3]:
		_hero._dodge_recharge_left = left
		await _advance(0.3)
		await _snap("d2-esquiva-1-de-3-enchendo-%02d" % roundi(left * 10.0))
	_hero._dodge_charges = 2
	for at: float in [0.03, 0.1, 0.2, 0.4]:
		await _advance(0.03 if at < 0.05 else 0.1)
		await _snap("d3-esquiva-voltou-%03d-ms" % roundi(at * 1000.0))
	_hero._dodge_charges = 0
	_hero._dodge_recharge_left = 5.0
	await _advance(1.0)
	await _snap("d4-esquiva-0-de-3")
	_hero._dodge_charges = 3
	_hero._dodge_recharge_left = 0.0
	await _advance(1.0)

	# 5. Hora Parada: enchendo, cheia (clarão) e parada
	_stop.set_corda(30.0)
	await _advance(0.1)
	await _snap("e1-hora-parada-corda-30")
	_stop.set_corda(70.0)
	await _advance(0.1)
	await _snap("e1-hora-parada-corda-70")
	_stop.set_corda(_stop.corda_max())
	await _advance(0.05)
	await _snap("e2-hora-parada-cheia-clarao")
	await _advance(0.6)
	await _snap("e2-hora-parada-cheia")
	_stop._stopped = true
	for e: float in [0.0, 1.0, 2.0]:
		_stop._elapsed = e
		await _advance(0.1)
		await _snap("e3-hora-parada-parada-%d" % roundi(e))
	_stop._stopped = false
	_stop.set_corda(60.0)

	# 6. Tudo junto (apanhando com a Esquiva gasta e a Badalada a meio) e as vagas por baixo
	_set_life(0.3)
	_hud.motion().reset_life(0.3)
	_set_special(0.5)
	_hero._dodge_charges = 1
	await _advance(0.5)
	await _snap("f-tudo-junto-vida-baixa", 1.0, 0.6)
	_hud.card_slots().play_entry()
	for at: float in [0.0, 0.1, 0.2, 0.5]:
		await _advance_slots(0.1 if at > 0.0 else 0.0)
		await _snap("g-vagas-%03d-ms" % roundi(at * 1000.0), 1.0, 0.6)

	# 7. quadros em tempo real (20 por segundo) para os GIFs
	_set_life(1.0)
	_hud.motion().reset_life(1.0)
	_set_special(1.0)
	await _advance(0.7)
	_set_life(0.55)
	await _record("h1-atingido", 1.0)
	_set_life(0.2)
	_hud.motion().reset_life(0.2)
	await _record("h2-vida-baixa-pulso", 2.4)
	_set_life(1.0)
	_hud.motion().reset_life(1.0)
	_set_special(0.0)
	await _advance(0.5)
	for i: int in 40:
		_set_special(float(i) / 40.0)
		await _advance(0.1)
		if i % 2 == 0:
			await _snap("h3-badalada-carregando-%02d" % (i / 2))
	_set_special(1.0)
	await _record("h4-badalada-pronta", 1.4)
	print("[sonda] pico de chamadas de desenho=%d (parado=%d)" % [_calls_max, _calls_idle])
	_finish("fotos: %d" % _count, 0)


func _set_life(ratio: float) -> void:
	_hero.health = _hero.max_health * ratio


func _set_special(charge: float) -> void:
	_hero._special_cd_total = 10.0
	_hero._special_cd_left = 10.0 * (1.0 - charge)


func _advance(seconds: float) -> void:
	var steps: int = maxi(1, roundi(seconds / STEP))
	for i: int in steps:
		_hud._process(STEP)


func _advance_slots(seconds: float) -> void:
	var steps: int = roundi(seconds / STEP)
	for i: int in steps:
		_hud.card_slots()._process(STEP)
		_hud._process(STEP)


func _record(prefix: String, seconds: float) -> void:
	var frames: int = roundi(seconds * 20.0)
	for i: int in frames:
		await _advance(0.05)
		await _snap("%s-%02d" % [prefix, i])


# Foto do canto de cima à esquerda: 700 x 300 px da tela de 1920 x 1080 (mais embaixo com height_scale), na resolução da janela.
func _snap(label: String, _unused: float = 1.0, height_scale: float = 0.2778) -> void:
	await RenderingServer.frame_post_draw
	var full: Image = get_viewport().get_texture().get_image()
	var scale: float = float(full.get_width()) / 1920.0
	var crop: Rect2i = Rect2i(0, 0, roundi(700.0 * scale), roundi(1080.0 * height_scale * scale))
	full.get_region(crop).save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	_calls_max = maxi(_calls_max, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().paused = false
	get_tree().quit(code)
