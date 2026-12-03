class_name Enemy
extends Actor
## Base dos inimigos comuns: surge, anda, anuncia o golpe, golpeia e abre a brecha.
##
## Implementa as regras comuns de design/combate-e-cartas.md, seção 2: todo golpe
## é anunciado, a direção trava no fim do anúncio, um número limitado de inimigos
## anuncia ao mesmo tempo (AttackTokens) e o recém-surgido espera antes de agir.
## Os números vêm de assets/data/combat_enemies.json. Cada tipo de inimigo é uma
## subclasse que decide como andar e o que é o golpe.
##
## Percepção (seção 6.3): a onda 1 fica de sentinela, parada, até notar o herói
## (distância, dano ou aviso de um aliado perto); alertado, o inimigo não esquece.
## Inimigo fora da tela não anuncia golpe: só se aproxima. Pilares não tapam a
## visão; o inimigo contorna (CombatWorld.steer).
##
## Arte: com as tiras em assets/art/characters/ (actor_sprites.json), um
## ActorSprite filho mostra o estado, nos tempos do jogo: SPAWNING e SENTINEL =
## idle; MOVING = andar (ou idle, parado); TELEGRAPH = aviso esticado pelo
## anúncio, que segura o último quadro e pisca como a área no chão; STRIKING e o
## começo da brecha ("tail") = as fases do ataque; RECOVERING e STUNNED = brecha;
## acerto = quadro de dano e piscar branco; DYING = morte. Sem a arte, fica o
## placeholder desenhado em _draw_body.
##
## Estados e transições:
##   SPAWNING   -> MOVING      (fim da espera de surgir, se já alertado)
##   SPAWNING   -> SENTINEL    (fim da espera de surgir, de sentinela)
##   SENTINEL   -> MOVING      (notou o herói)
##   MOVING     -> TELEGRAPH   (a subclasse decide e pega uma ficha de ataque)
##   TELEGRAPH  -> STRIKING    (fim do anúncio: devolve a ficha e golpeia)
##   TELEGRAPH  -> STUNNED     (golpe do herói que cancela anúncios)
##   STRIKING   -> RECOVERING  (fim da pose do golpe)
##   RECOVERING -> MOVING      (fim da brecha)
##   STUNNED    -> MOVING      (fim do atordoamento)
##   qualquer   -> DYING       (vida em zero)

## O inimigo notou o herói (saiu da sentinela), por distância, dano ou aviso de um aliado.
signal noticed_hero
## O anúncio do golpe começou (a área vermelha aparece). Quem escuta: o áudio.
signal telegraph_started
## A direção do golpe travou (aim_lock segundos antes do golpe): daqui só a esquiva salva.
signal aim_locked
## O anúncio foi cancelado por um golpe do herói que cancela (o inimigo ficou atordoado).
signal telegraph_cancelled
## O anúncio acabou e o golpe saiu.
signal struck
## O inimigo disparou um projétil (só os de longe), já posto na sala.
signal projectile_fired(projectile: Projectile)

enum State { SPAWNING, MOVING, TELEGRAPH, STRIKING, RECOVERING, STUNNED, DYING, SENTINEL }

const DEATH_TIME: float = 0.28
const ALERT_MARK_TIME: float = 0.7
const _HEALTH_BAR_SIZE_PX: Vector2 = Vector2(56.0, 6.0)

## Identificador do tipo, igual à chave em combat_enemies.json.
var enemy_id: StringName = &""
## Os números deste tipo de inimigo.
var config: Dictionary = {}
var state: State = State.SPAWNING
## Direção do golpe anunciado, no chão.
var aim_dir: Vector2 = Vector2(1.0, 1.0).normalized()
# [L] Estados do inimigo (EnemyStatus, 02/12/2026; contrato em production/FERRAMENTAS.md)
## Os estados do inimigo (Parado, Lento, Ferrugem, Marca): um por inimigo, nunca nulo. A tela escuta
## status.changed e status.pulsed; as cartas aplicam aqui em vez de guardar estado de inimigo.
var status: EnemyStatus = EnemyStatus.new()
## Velocidade do relógio do inimigo: 1 = normal, 0.5 = Lento 50%, 0 = Parado ou na Hora Parada. Quem lê recebe o
## fator composto do status; quem escreve (fotos, testes) muda só o fator manual base dele.
var time_factor: float:
	get:
		return status.time_factor()
	set(value):
		status.base_factor = value
# [/L]
# [B] Vigia
## Falso para o chefe: o mundo não o empurra ao separar corpos (o herói recua inteiro).
var pushable: bool = true
# [/B]
# [P] animações por golpe (o Vigia; production/qa/tripo-inimigos/plano_vigia.md)
## Sufixo das animações do golpe em curso ("_a" a "_d" no Vigia; vazio nos outros inimigos): com "_b" o aviso
## toca "aviso_b" e o golpe "ataque_b" se o desenho tem essas animações; senão, "aviso" e "ataque".
var anim_suffix: String = ""
## Duração, em segundos, do estado atordoado quando ele toca uma animação própria por intervalo
## (a "virada" do Vigia); 0 = não se sabe.
var state_span: float = 0.0
# [/P]
## Falso enquanto o inimigo está de sentinela e ainda não notou o herói.
var alerted: bool = true
## Tamanho do desenho (1 = o da arte). A reserva do Tique é o Corda-Curta a 0,55
## ("art_scale" em combat_enemies.json; a arte que vale sai de EnemyArt.resolve).
var art_scale: float = 1.0
## Altura do corpo em px que a arte nova pede (barra de vida, "!", centro dos efeitos); <= 0 = a padrão do inimigo.
## Só desenho: nenhum número de gameplay usa (combat_enemies.json, "body_height_px"; EnemyArt).
var body_height_px: float = -1.0
## Elite (versão do jam, marca "corda_dupla"): friso dourado, não treme e não é
## empurrado ao levar golpe.
var is_elite: bool = false
## Marca do grupo que criou o inimigo ("" sem marca; "corda_dupla" é o elite).
var mark: String = ""
## [L] Hora Ligeira (Hora da Sala): multiplica só a velocidade de ANDAR ("move_speed"); aviso, golpe, recuperação e tiro
## seguem como estão. A sala põe depois de apply_group (1,0 sem Hora).
var move_speed_scale: float = 1.0
# Da marca: não treme e não é empurrado ao levar golpe.
var _no_shake: bool = false
var _no_knockback: bool = false

var _state_time: float = 0.0
var _lock_announced: bool = false
var _spawn_delay: float = 1.0
## Rede de segurança do nascimento (combat_enemies.json "spawn_failsafe_seconds"; 0 desliga): segundos de jogo (o relógio do mundo
## sem o fator do inimigo, que não anda na pausa nem na Hora Parada) que o inimigo aguenta em SPAWNING antes de terminar de nascer.
var _spawn_failsafe: float = 0.0
var _spawn_waited: float = 0.0
var _alert_mark_left: float = 0.0
var _death_time: float = DEATH_TIME

var _sprite: ActorSprite = null
# [P] camada de arte por cima do corpo (a cabeça trincada do Vigia na fase 2), só com o arquivo dela
var _layer: ActorSprite = null
var _layer_on: bool = false
# [/P]
var _anim_clock: float = 0.0
# Segundos desde que o golpe saiu (relógio do inimigo); -1 sem golpe recente.
var _strike_clock: float = -1.0
var _last_ground: Vector2 = Vector2.INF
var _walk_left: float = 0.0


## Prepara o inimigo. cfg é a entrada dele em combat_enemies.json. Com
## start_alerted falso ele fica de sentinela até notar o herói.
func setup(id: StringName, cfg: Dictionary, spawn_delay: float, start_alerted: bool = true) -> void:
	enemy_id = id
	config = cfg
	alerted = start_alerted
	_spawn_delay = spawn_delay
	_spawn_failsafe = GameData.num(GameData.load_json(GameData.ENEMIES_PATH), "spawn_failsafe_seconds", 0.0)
	max_health = GameData.num(cfg, "max_health", 1.0)
	health = max_health
	body_radius = GameData.num(cfg, "body_radius", 0.4)
	# "art": de quem é o desenho (actor_sprites.json). O Tique tem o desenho 3D e, de reserva, o do Corda-Curta a 55%
	# (a chave "art_3d" e o bloco "fallback" de combat_enemies.json; EnemyArt.resolve).
	var art_pick: Dictionary = EnemyArt.resolve(cfg, String(id))
	art_scale = float(art_pick["art_scale"])
	body_height_px = float(art_pick["body_height_px"])
	if _sprite == null:
		_sprite = ActorSprite.make(str(art_pick["art"]))
		if _sprite != null:
			_sprite.name = "Sprite"
			add_child(_sprite)
			if _sprite.has("morte"):
				_death_time = _sprite.spec_num("morte", "seconds", DEATH_TIME)
			_update_sprite(0.0)


## O que o grupo da onda acrescenta (design/versao-jam-dados.md, sala 4): vida vezes
## health_scale (arredondada: 75 × 2,5 = 188) e a marca. mark_cfg é a entrada da
## marca em "marks" de combat_enemies.json: "elite" liga o friso dourado (EliteTrim,
## do [2] Artista Técnico), "no_shake" e "no_knockback" tiram o tremor e o
## empurrão. Chamar depois do setup().
func apply_group(health_scale: float, mark_id: String = "", mark_cfg: Dictionary = {}) -> void:
	if not is_equal_approx(health_scale, 1.0) and health_scale > 0.0:
		max_health = roundf(max_health * health_scale)
		health = max_health
	mark = mark_id
	if mark_id == "":
		return
	is_elite = bool(mark_cfg.get("elite", false))
	_no_shake = bool(mark_cfg.get("no_shake", false))
	_no_knockback = bool(mark_cfg.get("no_knockback", false))
	if is_elite:
		EliteTrim.apply(self)


func _init() -> void:
	status.bind(self)


func tick(delta: float) -> void:
	_tick_state(delta)
	_update_sprite(delta)
	# [L] os temporizadores dos estados andam no fim do passo (a ferrugem pode pulsar e matar)
	status.tick(delta)
	# [/L]


# [P]
## Liga ou desliga uma camada de arte (actor_id em actor_sprites.json) desenhada por cima do corpo, quadro a
## quadro igual a ele (ActorSprite.follow). Sem o arquivo dela, nada é desenhado.
func set_art_layer(actor_id: String, on: bool) -> void:
	if _sprite == null:
		return
	if on and _layer == null:
		_layer = ActorSprite.make(actor_id)
		if _layer != null:
			_layer.name = "SpriteLayer"
			add_child(_layer)
	_layer_on = on and _layer != null
	if _layer != null and not _layer_on:
		_layer.visible = false


## A camada de arte, ou null (sem arquivo ou ainda não ligada). Serve a testes e conferências.
func art_layer() -> ActorSprite:
	return _layer


# O nome da animação com o sufixo do golpe em curso, se o desenho tem essa animação com arte própria;
# senão o nome-base (o genérico).
func _anim(base: String) -> String:
	if anim_suffix == "" or _sprite == null:
		return base
	var named: String = base + anim_suffix
	return named if _sprite.has_own(named) else base
# [/P]


## Verdadeiro se o inimigo é desenhado com a arte (e não com o placeholder).
func has_art() -> bool:
	return _sprite != null


func _tick_state(delta: float) -> void:
	_tick_feedback(delta)
	queue_redraw()
	if state == State.DYING:
		_state_time += delta
		return
	_alert_mark_left = maxf(0.0, _alert_mark_left - delta)
	# Chegada do elevador: ninguém age, mas quem está surgindo termina de surgir.
	var held: bool = world.enemies_held()
	if held and state != State.SPAWNING:
		return
	var scaled: float = delta * time_factor
	_state_time += scaled
	_tick_always(scaled)
	match state:
		State.SPAWNING:
			_spawn_waited += delta
			var stuck: bool = _spawn_failsafe > 0.0 and _spawn_waited >= _spawn_failsafe and _state_time < _spawn_delay
			if stuck:
				push_warning("Enemy: %s preso em SPAWNING por %.1f s de jogo; termina de nascer (spawn_failsafe_seconds)" % [str(enemy_id), _spawn_waited])
				_state_time = _spawn_delay
			if _state_time >= _spawn_delay:
				_set_state(State.MOVING if alerted else State.SENTINEL)
		State.SENTINEL:
			var notice: float = GameData.num(world.perception, "alert_distance", 12.0)
			if world.hero != null and world.hero.is_alive() and to_hero().length() <= notice:
				alert()
		State.MOVING:
			if _shake_left <= 0.0 and world.hero != null and world.hero.is_alive():
				_tick_moving(scaled)
		State.TELEGRAPH:
			if world.hero != null and not world.hero.is_alive():
				# O herói caiu: o aviso some e o golpe (ou o tiro) não sai sobre o corpo.
				world.tokens.release(self)
				_set_state(State.MOVING)
			else:
				_tick_telegraph()
		State.STRIKING:
			if _state_time >= _num("strike_time"):
				_set_state(State.RECOVERING)
		State.RECOVERING:
			if _state_time >= _num("recovery"):
				_set_state(State.MOVING)
		State.STUNNED:
			if _state_time >= _num("cancel_stun"):
				_set_state(State.MOVING)


## O inimigo notou o herói: sai da sentinela e avisa os aliados por perto.
func alert() -> void:
	if alerted:
		return
	alerted = true
	_alert_mark_left = ALERT_MARK_TIME
	if state == State.SENTINEL:
		_set_state(State.MOVING)
	noticed_hero.emit()
	world.alert_chain(self)


## Quanto do anúncio já passou, de 0 a 1.
func telegraph_progress() -> float:
	return clampf(_state_time / maxf(_num("telegraph"), 0.001), 0.0, 1.0)


## Segundos que faltam para o golpe anunciado sair.
func telegraph_left() -> float:
	return maxf(0.0, _num("telegraph") - _state_time)


# [B] Hora Parada
## Na volta da Hora Parada: o aviso que tem menos de min_left segundos passa a ter
## min_left (o aviso pausa, não cancela). Sem aviso em curso, não faz nada. Se a
## direção já tinha travado e agora volta a faltar mais que "aim_lock", ela destrava
## e trava de novo (o som de trava toca outra vez).
func stretch_telegraph(min_left: float) -> void:
	if state != State.TELEGRAPH or telegraph_left() >= min_left - 1e-6:
		return
	_state_time = maxf(0.0, _num("telegraph") - min_left)
	if telegraph_left() > _num("aim_lock"):
		_lock_announced = false
# [/B]


## Verdadeiro quando a direção do golpe anunciado já travou.
func is_aim_locked() -> bool:
	return state == State.TELEGRAPH and telegraph_left() <= _num("aim_lock")


## Verdadeiro quando a animação de morte acabou e o nó pode sair.
func is_death_finished() -> bool:
	return state == State.DYING and _state_time >= _death_time


## Pontos na tela (px do mundo, sem o deslocamento da cena de subida) do aviso
## de golpe que está no chão agora; vazio se não há aviso. As paredes da frente
## abrem buraco sobre ele.
func warning_points() -> PackedVector2Array:
	return PackedVector2Array()


## Vetor até o herói, no chão.
func to_hero() -> Vector2:
	return world.hero.ground_pos - ground_pos


func draw_ground(canvas: CanvasItem) -> void:
	if state == State.DYING:
		return
	GroundDraw.contact_shadow(canvas, ground_pos, body_radius * 1.2, 0.5 * _spawn_progress())
	if world != null:
		GroundDraw.cast_shadow(canvas, ground_pos, body_radius * 1.2, world.light_cast(ground_pos),
				0.3 * _spawn_progress() * world.shadow_strength(ground_pos))
	if state == State.TELEGRAPH:
		_draw_telegraph(canvas)
	elif state == State.STRIKING:
		_draw_strike_flash(canvas)


func _draw() -> void:
	if _sprite != null:
		# Com a arte, este nó só desenha a barra de vida e as marcas por cima dela.
		_draw_overlay()
		return
	var opacity: float = 1.0
	var stretch: Vector2 = Vector2.ONE
	var offset: Vector2 = shake_offset()
	var color: Color = _base_color()
	match state:
		State.SPAWNING:
			opacity = _spawn_progress()
			stretch = Vector2.ONE * lerpf(0.4, 1.0, opacity)
		State.TELEGRAPH:
			stretch = Vector2(0.94, 1.12)
			if _telegraph_blink_on():
				color = Palette.WHITE if is_aim_locked() else Palette.DANGER
		State.STRIKING:
			stretch = Vector2(1.12, 0.9)
			offset += Iso.ground_dir_to_screen(aim_dir) * 16.0
		State.RECOVERING, State.STUNNED:
			# Brecha: cor mais apagada e corpo caído (direção de arte, seção 5).
			color = color.lerp(Palette.INK, 0.45)
			stretch = Vector2(1.06, 0.86)
		State.DYING:
			var gone: float = clampf(_state_time / _death_time, 0.0, 1.0)
			opacity = 1.0 - gone
			stretch = Vector2(1.0 + 0.3 * gone, 1.0 - 0.6 * gone)
	if is_flashing():
		color = Palette.WHITE
	draw_set_transform(offset, 0.0, stretch)
	_draw_body(Palette.alpha(color, opacity), opacity)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_overlay()


func _draw_overlay() -> void:
	_draw_health_bar()
	if _alert_mark_left > 0.0:
		# Sinal de "notou o herói": ouro, porque vermelho é só golpe.
		draw_string(ThemeDB.fallback_font, Vector2(-9.0, -_body_height_px() * art_scale - 30.0), "!",
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 44, Palette.GOLD)
	if world != null and world.debug_ai:
		draw_string(ThemeDB.fallback_font, Vector2(-40.0, -_body_height_px() * art_scale - 24.0),
				State.keys()[state], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Palette.IVORY)


# Gancho: anda e decide quando anunciar. Só é chamado com o herói vivo.
func _tick_moving(_delta: float) -> void:
	pass


# Gancho: relógios próprios que andam em qualquer estado (recarga do tiro).
func _tick_always(_delta: float) -> void:
	pass


# Gancho: o golpe sai agora (fim do anúncio).
func _perform_strike() -> void:
	pass


# Gancho: desenha a área vermelha do anúncio, igual à área real do golpe.
func _draw_telegraph(_canvas: CanvasItem) -> void:
	pass


# Gancho: desenha o clarão do golpe no chão.
func _draw_strike_flash(_canvas: CanvasItem) -> void:
	pass


# Gancho: desenha o corpo, com os pés em (0, 0).
func _draw_body(_color: Color, _opacity: float) -> void:
	pass


# Gancho: cor do corpo.
func _base_color() -> Color:
	return Palette.IRON


# Gancho: altura do corpo em px.
func _body_height_px() -> float:
	return 112.0


func center_height_px() -> float:
	return _body_height_px() * 0.5 * art_scale


# Começa a anunciar se estiver na tela e houver ficha de ataque livre.
func _try_begin_telegraph() -> bool:
	if not _is_on_screen():
		return false
	if not world.tokens.request(_token(), self):
		return false
	_set_state(State.TELEGRAPH)
	return true


func _tick_telegraph() -> void:
	if not is_aim_locked() and world.hero != null:
		var offset: Vector2 = to_hero()
		if offset.length_squared() > 0.0001:
			aim_dir = offset.normalized()
			facing = aim_dir
	if is_aim_locked() and not _lock_announced:
		_lock_announced = true
		aim_locked.emit()
	if _state_time >= _num("telegraph"):
		world.tokens.release(self, true)
		_perform_strike()
		_set_state(State.STRIKING)
		struck.emit()


func _on_damaged(strike: Strike) -> void:
	alert()
	# O elite (marca "Corda Dupla") não treme nem é empurrado: segue andando e golpeando.
	_shake_left = 0.0 if _no_shake else _feel("enemy_shake_time")
	if not _no_knockback:
		apply_knockback(strike.push_direction(ground_pos), strike.knockback)
	if health > 0.0 and strike.cancels_telegraph and state == State.TELEGRAPH \
			and bool(config.get("cancellable", true)):
		world.tokens.release(self)
		_set_state(State.STUNNED)
		telegraph_cancelled.emit()


func _on_died(_strike: Strike) -> void:
	status.clear_all()  # [L]
	_set_state(State.DYING)
	world.fx.burst(ground_pos, center_height_px(), _base_color(), _body_height_px() * 0.5 * art_scale)
	world.notify_enemy_died(self)


func _set_state(new_state: State) -> void:
	if world != null and world.debug_ai:
		print("[ai] %s %d: %s -> %s" % [enemy_id, get_instance_id(),
				State.keys()[state], State.keys()[new_state]])
	var started_telegraph: bool = new_state == State.TELEGRAPH and state != State.TELEGRAPH
	state = new_state
	_state_time = 0.0
	if new_state == State.TELEGRAPH:
		_lock_announced = false
	if started_telegraph:
		telegraph_started.emit()
	if new_state == State.STRIKING:
		_strike_clock = 0.0
	elif new_state == State.TELEGRAPH or new_state == State.DYING:
		_strike_clock = -1.0


# Anda no chão na direção dada, contornando pilares.
func _walk(direction: Vector2, speed: float, delta: float) -> void:
	ground_pos += world.steer(ground_pos, direction, body_radius) * speed * move_speed_scale * delta  # [L] Hora Ligeira


# Dentro da tela, com a folga de "offscreen_slack_u": só assim pode anunciar.
func _is_on_screen() -> bool:
	return world.is_on_screen(ground_pos, GameData.num(world.perception, "offscreen_slack_u", 1.5))


func _num(key: String, fallback: float = 0.0) -> float:
	return GameData.num(config, key, fallback)


func _token() -> StringName:
	return StringName(str(config.get("token", "melee")))


func _spawn_progress() -> float:
	if state != State.SPAWNING:
		return 1.0
	return clampf(_state_time / maxf(_spawn_delay * 0.5, 0.001), 0.0, 1.0)


# Escolhe a animação e o quadro pelo estado (ver o cabeçalho). O relógio da
# arte segue o do inimigo: Lento anda devagar, Parado congela.
func _update_sprite(delta: float) -> void:
	if _sprite == null:
		return
	# Luz da sala no desenho (bloco "lighting" do actor_sprites.json; hoje só o Tique 3D). Sem o bloco, nada.
	if world != null and _sprite.is_lit():
		ActorLighting.light(_sprite, world.kit_scenery(), ground_pos)
	var scaled: float = delta if state == State.DYING else delta * time_factor
	_anim_clock += scaled
	if _strike_clock >= 0.0:
		_strike_clock += scaled
	# Andando de verdade (e não só parado esperando a vez): andar; senão, idle.
	# A folga de 0,12 s evita trocar de animação a cada quadro.
	if _last_ground.is_finite() and delta > 0.0 and ground_pos.distance_to(_last_ground) > 0.3 * delta:
		_walk_left = 0.12
	else:
		_walk_left = maxf(0.0, _walk_left - delta)
	_last_ground = ground_pos
	_sprite.position = shake_offset()
	_sprite.scale = Vector2.ONE * art_scale
	_sprite.rotation = 0.0
	_sprite.set_flash(is_flashing())
	_sprite.set_opacity(1.0)
	_sprite.set_glow(Palette.DANGER, 0.0)
	var hurt: bool = _shake_left > 0.0
	match state:
		State.DYING:
			var gone: float = clampf(_state_time / _death_time, 0.0, 1.0)
			if _sprite.has("morte"):
				_sprite.play_span("morte", gone, facing)
			else:
				_sprite.play_span("idle", 0.0, facing)
				_sprite.set_opacity(1.0 - gone)
		State.SPAWNING:
			var shown: float = _spawn_progress()
			_sprite.set_opacity(shown)
			if _sprite.has_own("despertar"):
				# [P] O despertar do Vigia: a animação própria sobre a espera inteira (2,0 s).
				_sprite.play_span("despertar", clampf(_state_time / maxf(_spawn_delay, 0.001), 0.0, 1.0), facing)
			else:
				_sprite.scale = Vector2.ONE * lerpf(0.4, 1.0, shown) * art_scale
				_sprite.play_clock("idle", _anim_clock, facing)
		State.TELEGRAPH:
			_sprite.play_span(_anim("aviso"), telegraph_progress(), aim_dir)
			if _telegraph_blink_on():
				_sprite.set_glow(Palette.WHITE if is_aim_locked() else Palette.DANGER, 0.55)
		State.STRIKING:
			_play_attack()
		State.RECOVERING, State.STUNNED:
			if hurt:
				_play_hurt()
			elif state == State.RECOVERING and _in_attack_tail():
				_play_attack()
			elif state == State.STUNNED and state_span > 0.0 and _sprite.has_own("virada"):
				# [P] A virada de fase do Vigia: a animação própria sobre os 2,0 s parado.
				_sprite.play_span("virada", clampf(_state_time / state_span, 0.0, 1.0), facing)
			else:
				_sprite.play_clock(_anim("brecha"), _state_time, facing)
				# Brecha: cor mais apagada (direção de arte, seção 5).
				_sprite.set_glow(Palette.INK, 0.3)
		_:
			if hurt:
				_play_hurt()
			elif _in_attack_tail():
				_play_attack()
			elif state == State.MOVING and _walk_left > 0.0:
				_sprite.play_clock("andar", _anim_clock, facing)
			else:
				_sprite.play_clock("idle", _anim_clock, facing)
	if _layer != null and _layer_on:
		_layer.follow(_sprite)


# O golpe na arte: o quadro ativo enquanto ele acerta (strike_time) e a volta
# nos primeiros "tail" segundos depois.
func _play_attack() -> void:
	var named: String = _anim("ataque")
	if _sprite.spec_flag(named, "span"):
		# [P] Golpe comprido (o Pêndulo e a Estocada do Vigia): a animação toda sobre a duração do golpe.
		_sprite.play_span(named, clampf(maxf(_strike_clock, 0.0) / maxf(_num("strike_time"), 0.001), 0.0, 1.0), aim_dir)
		return
	_sprite.play_phases(named, 0.0, _num("strike_time"), _sprite.spec_num(named, "tail", 0.3),
			maxf(_strike_clock, 0.0), aim_dir)


func _play_hurt() -> void:
	_sprite.play_clock("dano", _feel("enemy_shake_time") - _shake_left, facing)


func _in_attack_tail() -> bool:
	var named: String = _anim("ataque")
	var tail: float = 0.0 if _sprite.spec_flag(named, "span") else _sprite.spec_num(named, "tail", 0.3)
	return _strike_clock >= 0.0 and _strike_clock < _num("strike_time") + tail


# Pisca cada vez mais rápido ao longo do anúncio; bem rápido depois de travar.
func _telegraph_blink_on() -> bool:
	if is_aim_locked():
		return fmod(_state_time, 0.08) < 0.04
	var period: float = lerpf(0.3, 0.14, telegraph_progress())
	return fmod(_state_time, period) < period * 0.4


func _draw_health_bar() -> void:
	if state == State.DYING or health >= max_health:
		return
	var size: Vector2 = _HEALTH_BAR_SIZE_PX
	var at: Vector2 = Vector2(-size.x * 0.5, -_body_height_px() * art_scale - 18.0)
	draw_rect(Rect2(at - Vector2(2.0, 2.0), size + Vector2(4.0, 4.0)), Palette.INK)
	draw_rect(Rect2(at, Vector2(size.x * health / max_health, size.y)), Palette.IVORY)
