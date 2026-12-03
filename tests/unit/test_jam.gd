extends GutTest
## Versão do jam: o contador do dia e o salvamento (JamSave), a fala da morte, a
## misericórdia, os números por idioma (UiFonts), o bando (CombatRoom.band_offset)
## e as chaves de texto que o código usa (existem em pt e en nas tabelas de locales/).

## Arquivo próprio deste processo: user:// é o mesmo para todas as rodadas do projeto
## (rodadas em paralelo disputavam o mesmo cfg, achado de 02/12/2026).
var TEST_FILE: String = "user://teste_timerush_%d.cfg" % OS.get_process_id()
const LOCALES: Array[String] = ["res://locales/ui.csv", "res://locales/narrativa.csv", "res://locales/combate.csv"]
## Chaves que o código do jam pede (HUD, título, telas da tentativa, jam.json).
const KEYS_USED: Array[String] = [
	"hud.vida", "hud.badalada", "hud.pronta", "hud.esquiva", "hud.segundos", "hud.andar", "hud.onda",
	"hud.sala_vencida", "hud.suba_elevador", "hud.subindo", "hud.pular", "hud.pausado",
	"titulo.nome", "titulo.clique", "titulo.controles.1", "titulo.controles.2", "titulo.controles.3",
	"titulo.som", "titulo.mudo",
]

var _saved_persist: bool = true
var _saved_path: String = ""


func before_each() -> void:
	_saved_persist = JamSave.persist
	_saved_path = JamSave.path
	JamSave.persist = true
	JamSave.path = TEST_FILE
	_remove_test_file()
	JamSave.read_again()


func after_each() -> void:
	_remove_test_file()
	JamSave.persist = _saved_persist
	JamSave.path = _saved_path
	JamSave.read_again()


func test_read_again_keeps_the_switches() -> void:
	JamSave.persist = false
	JamSave.read_again()
	assert_false(JamSave.persist, "ler de novo não religa a gravação (Script.reload() religaria)")
	assert_eq(JamSave.path, TEST_FILE, "ler de novo não troca o arquivo")


func test_day_starts_at_4381_and_rises_one_per_death() -> void:
	assert_eq(JamSave.deaths(), 0)
	assert_eq(JamSave.day(), 4381)
	assert_eq(JamSave.add_death(), 1)
	assert_eq(JamSave.day(), 4382)


func test_deaths_wins_and_mute_survive_a_new_visit() -> void:
	JamSave.add_death()
	JamSave.add_death()
	JamSave.add_win()
	JamSave.set_muted(true)
	JamSave.read_again()  # uma visita nova: lê do arquivo
	assert_eq(JamSave.deaths(), 2, "mortes voltam do arquivo")
	assert_eq(JamSave.wins(), 1, "chegadas ao fim voltam do arquivo")
	assert_true(JamSave.muted(), "o mudo volta do arquivo")
	assert_eq(JamSave.day(), 4383)


func test_without_persist_nothing_is_written() -> void:
	JamSave.persist = false
	JamSave.add_death()
	assert_false(FileAccess.file_exists(TEST_FILE), "o robô e os testes não gravam")
	assert_eq(JamSave.deaths(), 1, "na sessão a morte conta")


func test_a_win_does_not_change_the_day() -> void:
	JamSave.add_death()
	JamSave.add_win()
	assert_eq(JamSave.day(), 4382)


func test_mercy_scale_by_deaths() -> void:
	assert_almost_eq(JamSave.mercy_scale_for(0), 1.0, 0.0001)
	assert_almost_eq(JamSave.mercy_scale_for(1), 0.93, 0.0001)
	assert_almost_eq(JamSave.mercy_scale_for(2), 0.86, 0.0001)
	assert_almost_eq(JamSave.mercy_scale_for(3), 0.79, 0.0001)
	assert_almost_eq(JamSave.mercy_scale_for(40), 0.79, 0.0001, "para em 3 mortes (−21%)")


func test_death_line_by_number_of_deaths() -> void:
	var expected: Dictionary = {
		1: "hist.morte.01", 2: "hist.morte.02", 3: "hist.morte.03", 4: "hist.morte.03",
		5: "hist.morte.05", 7: "hist.morte.05", 8: "hist.morte.08", 11: "hist.morte.08",
		12: "hist.morte.12", 19: "hist.morte.12", 20: "hist.morte.20", 300: "hist.morte.20",
	}
	for count: int in expected:
		assert_eq(JamSave.death_line_key(count, 0), expected[count], "%d mortes" % count)
	assert_eq(JamSave.death_line_key(5, 0, true), "hist.morte.vigia", "morte para o Vigia vale por cima")
	assert_eq(JamSave.death_line_key(5, 1, true), "hist.morte.depois", "depois de vencer, vale por cima de todas")


func test_numbers_follow_the_language() -> void:
	assert_eq(UiFonts.integer(4381, "pt_BR"), "4.381")
	assert_eq(UiFonts.integer(4381, "en"), "4,381")
	assert_eq(UiFonts.integer(1234567, "pt"), "1.234.567")
	assert_eq(UiFonts.integer(381, "pt"), "381")
	assert_eq(UiFonts.integer(-4381, "en"), "-4,381")
	assert_eq(UiFonts.decimal(28.44, 1, "pt"), "28,4")
	assert_eq(UiFonts.decimal(28.44, 1, "en"), "28.4")
	assert_eq(UiFonts.decimal(-0.01, 1, "pt"), "0,0", "sem o sinal do zero negativo")
	assert_eq(UiFonts.integer(4381, "de"), "4,381", "outros idiomas caem no inglês")


func test_band_neighbors_are_one_unit_apart() -> void:
	for n: int in [2, 6, 8]:
		var first: Vector2 = CombatRoom.band_offset(0, n, 1.0)
		var second: Vector2 = CombatRoom.band_offset(1, n, 1.0)
		assert_almost_eq(first.distance_to(second), 1.0, 0.001, "%d no bando" % n)
	assert_eq(CombatRoom.band_offset(0, 1, 1.0), Vector2.ZERO, "sozinho fica no ponto")


func test_title_starts_on_release_not_on_press() -> void:
	var title: TitleScreen = TitleScreen.new()
	add_child_autofree(title)
	watch_signals(title)
	var escape: InputEventKey = InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	title._unhandled_input(escape)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	title._unhandled_input(click)
	assert_false(title.has_begun(), "no aperto ainda não começa (o herói não nasce com o botão seguro)")
	click = click.duplicate() as InputEventMouseButton
	click.pressed = false
	title._unhandled_input(click)
	assert_true(title.has_begun(), "ao soltar, começa")
	assert_signal_emit_count(title, "started", 1)


func test_final_screen_takes_e_only_after_the_button_shows() -> void:
	var screens: RunScreens = RunScreens.new()
	add_child_autofree(screens)
	watch_signals(screens)
	screens.show_final(4381)
	var interact: InputEventAction = InputEventAction.new()
	interact.action = &"interact"
	interact.pressed = true
	screens._unhandled_input(interact)
	assert_false(screens.can_play_again(), "o botão ainda está aparecendo")
	assert_signal_not_emitted(screens, "play_again_pressed", "E logo no começo não pula o Continua.")
	await wait_seconds(3.2)
	assert_true(screens.can_play_again(), "o botão apareceu")
	screens._unhandled_input(interact)
	assert_signal_emit_count(screens, "play_again_pressed", 1, "E vale como o botão depois que ele aparece")


func test_death_veil_waits_for_the_fall_and_the_bell_goes_with_the_veil() -> void:
	# O véu espera "death_screen_delay" para a queda do herói aparecer; o sino (death_shown) e o
	# giro do dia contam a partir do começo do véu (atraso 0,3 s, véu 0,1 s, dia 0,9 s depois dele).
	var screens: RunScreens = RunScreens.new()
	add_child_autofree(screens)
	watch_signals(screens)
	var veil: ColorRect = screens.get(&"_veil") as ColorRect
	screens.show_death(4381, 4382, "hist.morte.01", 0.1, 0.3)
	assert_signal_not_emitted(screens, "death_shown", "o sino não toca no instante da morte")
	await wait_seconds(0.2)
	assert_eq(veil.color.a, 0.0, "aos 0,2 s o véu ainda não começou: a queda aparece")
	assert_signal_not_emitted(screens, "death_shown")
	await wait_seconds(0.25)
	assert_signal_emit_count(screens, "death_shown", 1, "o sino toca quando o véu começa (0,3 s)")
	assert_almost_eq(veil.color.a, 1.0, 0.01, "o véu fechou aos 0,45 s (0,3 + 0,1 + folga)")
	assert_signal_not_emitted(screens, "day_changed", "o dia ainda não girou")
	await wait_seconds(0.9)
	assert_signal_emit_count(screens, "day_changed", 1, "o dia gira 0,9 s depois do começo do véu")
	assert_eq(get_signal_parameters(screens, "day_changed")[0], 4382)


func test_death_without_a_delay_is_the_old_immediate_veil() -> void:
	var screens: RunScreens = RunScreens.new()
	add_child_autofree(screens)
	watch_signals(screens)
	screens.show_death(4381, 4382, "hist.morte.01", 0.25)
	assert_signal_emit_count(screens, "death_shown", 1, "sem atraso o sino sai já, como antes")


func test_the_jam_data_has_the_death_delay_and_a_total_up_to_3_5_seconds() -> void:
	var jam: Dictionary = GameData.jam()
	assert_almost_eq(GameData.num(jam, "death_screen_delay"), 0.55, 0.0001)
	assert_lte(GameData.num(jam, "restart_after_death_seconds"), 3.5 + 0.0001)
	assert_gt(GameData.num(jam, "restart_after_death_seconds"),
			GameData.num(jam, "death_screen_delay") + GameData.num(jam, "death_screen_fade"), "o recomeço vem depois do véu fechar")


func test_every_key_used_exists_in_portuguese_and_english() -> void:
	var table: Dictionary = _read_tables()
	var jam: Dictionary = GameData.jam()
	var keys: Array[String] = KEYS_USED.duplicate()
	for field: String in ["opening_line", "day_line", "death_line_boss", "death_line_after_win", "final_title",
			"final_title_boss", "final_day", "final_button"]:
		keys.append(str(jam.get(field, "")))
	for line: Variant in jam.get("death_lines", []):
		keys.append(str((line as Dictionary).get("key", "")))
	var missing: Array[String] = []
	for key: String in keys:
		var row: Array = table.get(key, [])
		if row.size() < 2 or str(row[0]).strip_edges() == "" or str(row[1]).strip_edges() == "":
			missing.append(key)
	assert_eq(missing, [] as Array[String], "toda chave usada tem pt e en")


func test_placeholders_match_between_languages() -> void:
	var table: Dictionary = _read_tables()
	var wrong: Array[String] = []
	var pattern: RegEx = RegEx.create_from_string("\\{[a-z]+\\}")
	for key: String in table:
		var row: Array = table[key]
		var pt: Array[String] = []
		var en: Array[String] = []
		for found: RegExMatch in pattern.search_all(str(row[0])):
			pt.append(found.get_string())
		for found: RegExMatch in pattern.search_all(str(row[1])):
			en.append(found.get_string())
		pt.sort()
		en.sort()
		if pt != en:
			wrong.append(key)
	assert_eq(wrong, [] as Array[String], "os {marcadores} são os mesmos em pt e en")


# chave -> [pt, en], lido direto dos CSV (a tradução importada não lista as chaves).
func _read_tables() -> Dictionary:
	var table: Dictionary = {}
	for path: String in LOCALES:
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		assert_not_null(file, path)
		if file == null:
			continue
		var header: PackedStringArray = file.get_csv_line()
		var pt_at: int = header.find("pt")
		var en_at: int = header.find("en")
		while not file.eof_reached():
			var row: PackedStringArray = file.get_csv_line()
			if row.size() <= maxi(pt_at, en_at) or row[0] == "":
				continue
			table[row[0]] = [row[pt_at], row[en_at]]
	return table


func after_all() -> void:
	_remove_test_file()


func _remove_test_file() -> void:
	if FileAccess.file_exists(TEST_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE))
