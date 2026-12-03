extends SceneTree
## Variante da sonda do chefe (heroi_corrida_vistas.gd) com a MIRA PARADA, como o mouse parado num canto da tela
## ([2] Artista Técnico, 02/12/2026; pedido do chefe bf662cfb). O herói corre 1,6 s em cada uma das 8 direções do
## teclado a 60 passos por segundo; por passo a sonda anota o pé na tela, a vista, o quadro, o espelho, o ajuste do
## desenho e a fase da corrida. Quem mede é tools/heroi_passada/analisa_mira_canto.py.
##
## Rodar, na raiz do projeto (sem janela):
##   godot --headless --path . -s res://tests/playtest/heroi_passada/heroi_corrida_vistas_mira.gd -- <saida.json> [mira_x,mira_y]
## mira_x,mira_y: direção da tela do herói para o mouse (padrão -1,-1 = canto de cima à esquerda).

const STEP: float = 1.0 / 60.0
const SECONDS: float = 1.6
const KEYS: Dictionary = {
	"direita": Vector2(1, 0), "direita_baixo": Vector2(1, 1), "baixo": Vector2(0, 1), "esquerda_baixo": Vector2(-1, 1),
	"esquerda": Vector2(-1, 0), "esquerda_cima": Vector2(-1, -1), "cima": Vector2(0, -1), "direita_cima": Vector2(1, -1),
}


func _initialize() -> void:
	await process_frame
	var out: String = "user://heroi_corrida_vistas_mira.json"
	var aim_screen: Vector2 = Vector2(-1.0, -1.0)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		var parts: PackedStringArray = args[1].split(",")
		aim_screen = Vector2(float(parts[0]), float(parts[1]))
	var report: Dictionary = {"passo_s": STEP, "segundos": SECONDS, "mira_tela": [aim_screen.x, aim_screen.y],
			"corrida": GameData.actor_sprite("heroi")["animations"]["corrida"], "direcoes": {}}
	for label: String in KEYS:
		var hero: Hero = Hero.new()
		hero.setup(GameData.load_json("res://assets/data/combat_hero.json"))
		get_root().add_child(hero)
		await process_frame
		var command: HeroInput = HeroInput.new()
		command.move = Iso.input_to_ground((KEYS[label] as Vector2).normalized())
		command.aim = Iso.screen_dir_to_ground(aim_screen.normalized())
		var rows: Array = []
		var steps: int = 0
		hero.stepped.connect(func(_origin: Vector2, _direction: Vector2) -> void: rows[rows.size() - 1]["passo"] = true)
		var left: float = SECONDS
		while left > STEP * 0.5:
			hero._tick_free(command, STEP)
			rows.append({})
			hero._advance_run_clock(STEP)
			hero._update_sprite()
			var feet: Vector2 = Iso.to_screen(hero.ground_pos)
			var sprite: ActorSprite = hero._sprite
			var row: Dictionary = rows[rows.size() - 1]
			row["x"] = snappedf(feet.x, 0.01)
			row["y"] = snappedf(feet.y, 0.01)
			row["vista"] = sprite.shown_side()
			row["quadro"] = sprite.frame_index()
			row["espelho"] = sprite.flip_h
			row["ajuste_x"] = sprite.offset.x + 128.0
			row["ajuste_y"] = sprite.offset.y + 224.0
			row["fase"] = snappedf(hero._run_phase, 0.0001)
			row["olha"] = [snappedf(hero.look_dir().x, 0.001), snappedf(hero.look_dir().y, 0.001)]
			row["mira"] = [snappedf(hero.facing.x, 0.001), snappedf(hero.facing.y, 0.001)]
			if row.has("passo"):
				steps += 1
			left -= STEP
		report["direcoes"][label] = {"passos": steps, "linhas": rows}
		hero.queue_free()
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(report))
	file.close()
	print("heroi_corrida_vistas_mira: gravado em ", out)
	quit(0)
