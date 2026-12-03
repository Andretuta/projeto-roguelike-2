extends Node
## Fotos do HUD em movimento ([2] Programador de UI e HUD): o jogo de verdade (--start-floor=2, a semente 3). O tempo do HUD
## e das vagas anda na mão (passo fixo de 1/60 s) para fotografar cada instante: vida a 100%, 50% e 20% (o pulso), ser
## atingido (tranco, clarão, rastro marfim que espera e escorre), a Badalada usada e pronta (varredura), a Esquiva gasta,
## enchendo e voltando (estouro) e a entrada das vagas de carta. Corte do canto de cima à esquerda. Sempre sem janela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 ##       res://tests/playtest/ui_hud_animado_fotos.tscn -- --sem-titulo --seed=3 --start-floor=2 ##       --shots=res://production/qa/evidence/hud-animado/rodada-1

const MAIN_SCENE: String = "res://scenes/main.tscn"
const CROP: Rect2i = Rect2i(0, 0, 720, 300)
const CROP_SLOTS: Rect2i = Rect2i(0, 0, 720, 560)
const STEP: float = 1.0 / 60.0

var _shots: String = "res://production/qa/evidence/hud-animado/sonda"
var _main: Node = null
var _hud: CombatHud = null
var _hero: Hero = null
var _count: int = 0
var _calls_max: int = 0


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
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var room: CombatRoom = _main.get(&"room")
	_hud = _main.get(&"hud")
	_hero = room.hero
	await _wait(1.0)
	room.world.hold_enemies(9999.0)
	_hero.set_physics_process(false)
	_hero.set_process(false)
	_hud.set_process(false)
	_hud.card_slots().set_process(false)
	_set_life(1.0)
	_set_special(1.0)
	_hero._dodge_charges = _hero.max_dodge_charges()
	_hud.motion().reset_life(1.0)
	await _advance(0.7)

	# 1. vida parada em 100%, 50% e 20% (no pico e no vale do pulso)
	await _snap("a1-vida-100", CROP)
	_set_life(0.5)
	_hud.motion().reset_life(0.5)
	await _advance(0.05)
	await _snap("a2-vida-50", CROP)
	_set_life(0.2)
	_hud.motion().reset_life(0.2)
	for at: float in [0.3, 0.6, 0.9, 1.2]:
		await _advance(0.3 if at > 0.3 else 0.3)
		await _snap("a3-vida-20-pulso-%03d-ms" % roundi(at * 1000.0), CROP)

	# 2. ser atingido: 100% -> 60%
	_set_life(1.0)
	_hud.motion().reset_life(1.0)
	await _advance(0.1)
	_set_life(0.6)
	var elapsed: float = 0.0
	for at: float in [0.0, 0.017, 0.05, 0.083, 0.117, 0.15, 0.2, 0.3, 0.45, 0.55, 0.7, 0.9]:
		var wait: float = maxf(at - elapsed, STEP)
		await _advance(wait)
		elapsed += wait
		await _snap("b-atingido-%03d-ms" % roundi(at * 1000.0), CROP)

	# 3. Badalada: usada (esvazia) e pronta (varredura + brilho)
	_set_life(1.0)
	_hud.motion().reset_life(1.0)
	_set_special(1.0)
	await _advance(0.7)
	_set_special(0.0)
	for at: float in [0.05, 0.15, 0.25]:
		await _advance(0.1 if at > 0.05 else 0.05)
		await _snap("c1-badalada-usada-%03d-ms" % roundi(at * 1000.0), CROP)
	_set_special(0.5)
	await _advance(0.1)
	await _snap("c2-badalada-carregando-50", CROP)
	_set_special(1.0)
	for at: float in [0.03, 0.12, 0.22, 0.32, 0.45, 0.7]:
		await _advance(0.03 if at < 0.05 else 0.1)
		await _snap("c3-badalada-pronta-%03d-ms" % roundi(at * 1000.0), CROP)

	# 4. Esquiva: gasta, enchendo, voltando
	_hero._dodge_charges = 0
	_hero._dodge_recharge_left = 4.0
	for left: float in [4.0, 3.0, 2.0, 1.0, 0.4]:
		_hero._dodge_recharge_left = left
		await _advance(0.4 if left < 4.0 else 0.1)
		await _snap("d1-esquiva-enchendo-%d" % roundi(left * 10.0), CROP)
	_hero._dodge_charges = _hero.max_dodge_charges()
	_hero._dodge_recharge_left = 0.0
	for at: float in [0.03, 0.08, 0.14, 0.2, 0.3, 0.6]:
		await _advance(0.03 if at < 0.05 else 0.06)
		await _snap("d2-esquiva-voltou-%03d-ms" % roundi(at * 1000.0), CROP)

	# 5. a entrada das vagas de carta
	_hud.card_slots().play_entry()
	elapsed = 0.0
	for at: float in [0.0, 0.08, 0.16, 0.24, 0.32, 0.4, 0.5, 0.7]:
		await _advance_slots(at - elapsed)
		elapsed = at
		await _snap("e-vagas-%03d-ms" % roundi(at * 1000.0), CROP_SLOTS)
	# 6. quadros em tempo real (um a cada 3 passos = 20 por segundo) para os GIFs
	_set_life(1.0)
	_hud.motion().reset_life(1.0)
	_set_special(1.0)
	await _advance(0.7)
	_set_life(0.55)
	await _record("g1-atingido", 1.0, CROP)
	_set_life(0.2)
	_hud.motion().reset_life(0.2)
	await _record("g2-vida-baixa-pulso", 2.4, CROP)
	_set_life(1.0)
	_hud.motion().reset_life(1.0)
	_set_special(0.0)
	await _advance(0.5)
	_set_special(1.0)
	await _record("g3-badalada-pronta", 1.0, CROP)
	_hud.card_slots().play_entry()
	await _record("g4-vagas-entrada", 0.8, CROP_SLOTS, true)
	print("[sonda] pico de chamadas de desenho=%d" % _calls_max)
	_finish("fotos: %d" % _count, 0)


# Grava seconds de tempo real: uma foto a cada 3 passos (20 por segundo).
func _record(prefix: String, seconds: float, crop: Rect2i, slots: bool = false) -> void:
	var frames: int = roundi(seconds * 20.0)
	for i: int in frames:
		for step: int in 3:
			if slots:
				_hud.card_slots()._process(STEP)
			_hud._process(STEP)
		await _snap("%s-%02d" % [prefix, i], crop)


func _set_life(ratio: float) -> void:
	_hero.health = _hero.max_health * ratio


func _set_special(charge: float) -> void:
	_hero._special_cd_total = 10.0
	_hero._special_cd_left = 10.0 * (1.0 - charge)


# Anda o HUD em passos de 1/60 s por seconds.
func _advance(seconds: float) -> void:
	var steps: int = maxi(1, roundi(seconds / STEP))
	for i: int in steps:
		_hud._process(STEP)


func _advance_slots(seconds: float) -> void:
	var steps: int = roundi(seconds / STEP)
	for i: int in steps:
		_hud.card_slots()._process(STEP)
		_hud._process(STEP)


func _snap(label: String, crop: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image().get_region(crop)
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	_calls_max = maxi(_calls_max, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().paused = false
	get_tree().quit(code)
