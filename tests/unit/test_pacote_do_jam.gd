extends GutTest
## O pacote do jam (preset "Web" de export_presets.cfg): o que precisa estar desligado nele, provado sem exportar.
## [2] Programador Líder, 03/12/2026, pedido do chefe d7aae765. Estes testes leem os arquivos do projeto (preset,
## código-fonte, página do navegador); não rodam dentro do pacote.
##
## (1) O gancho de teste do navegador (src/ui/web_test_hook.gd) só nasce com a feature "teste_web". O preset "Web" (o do jam)
##     não a tem; só o "Web-teste", que não vai para o jam. Sem o nó, ninguém cria window.timerush_teste_estado, ninguém lê
##     window.timerush_teste_cmd e nenhum eval roda a cada 0,1 s (tudo isso está no _process do nó).
## (2) O console (LimboConsole, tecla `), os comandos da torre (TorreConsole) e o Debug Menu (F3, F4, F5) desligam com a
##     feature "web" ou "release" (DevToolsGate). Todo preset de Web tem "web", com modelo de depuração ou de lançamento.
## (3) Onde o código fala com a página (JavaScriptBridge), onde lê argumentos de linha de comando e que a página do jogo não
##     passa argumento nenhum: a lista conhecida abaixo. Arquivo novo na lista = teste vermelho: confira que não dá vantagem
##     no pacote do jam e, se estiver certo, ponha o arquivo na lista.

const PRESETS_PATH: String = "res://export_presets.cfg"
const JAM_PRESET: String = "Web"
const SHELL_PATH: String = "res://production/release/web-shell/index-timerush.html"
const SRC_PATH: String = "res://src"

## Quem fala com a página. As do áudio só lêem o endereço (?audio=, ?audio_teste=) e a sonda só roda com ?audio_teste=1.
const PAGE_TALKERS: PackedStringArray = [
	"res://src/audio/audio_director.gd", "res://src/audio/audio_probe.gd", "res://src/ui/web_test_hook.gd"]
## Quem lê argumentos de linha de comando. Na web a lista de argumentos é vazia (a página manda "args":[]); no PC só quem
## abre o .exe pelo terminal os passa. dev_tools_gate só DESLIGA (--simular-pacote).
const ARGUMENT_READERS: PackedStringArray = [
	"res://src/core/dev_tools_gate.gd", "res://src/core/jam_save.gd", "res://src/core/main.gd",
	"res://src/gameplay/combat_room.gd", "res://src/vfx/card_fx.gd"]


# --- Os presets de verdade -----------------------------------------------------------------------------------------

func test_the_jam_preset_exists_and_is_a_web_preset() -> void:
	var jam: Dictionary = _preset(JAM_PRESET)
	assert_false(jam.is_empty(), "Regra: o preset \"%s\" (o do jam) existe em export_presets.cfg." % JAM_PRESET)
	assert_eq(jam.get("platform", ""), "Web", "Regra: o preset do jam exporta para a web.")


func test_the_jam_preset_does_not_carry_the_test_feature() -> void:
	var jam: Dictionary = _preset(JAM_PRESET)
	var features: PackedStringArray = jam.get("custom_features", PackedStringArray())
	assert_false(features.has(String(WebTestHook.FEATURE)),
		"Regra: o preset do jam NÃO tem a feature \"teste_web\" (custom_features = %s)." % [features])
	assert_false(WebTestHook.allowed_for(true, features.has(String(WebTestHook.FEATURE))),
		"Regra: com as features do preset do jam o gancho de teste não liga.")


func test_no_preset_that_exports_to_a_jam_folder_carries_the_test_feature() -> void:
	for preset: Dictionary in _presets():
		var features: PackedStringArray = preset["custom_features"]
		if features.has(String(WebTestHook.FEATURE)):
			assert_ne(preset["name"], JAM_PRESET, "Regra: o preset do jam não carrega teste_web.")
			assert_false(str(preset["export_path"]).contains("vibejam"),
				"Regra: preset com teste_web (%s) não exporta para a pasta do jam (%s)." % [preset["name"], preset["export_path"]])


## Controle: sem este teste, um leitor que nunca enxergasse custom_features faria os testes acima passarem sem provar nada.
func test_the_preset_reader_sees_a_test_feature_when_there_is_one() -> void:
	var path: String = "user://pacote_do_jam_controle.cfg"
	var file: ConfigFile = ConfigFile.new()
	file.set_value("preset.0", "name", "Controle")
	file.set_value("preset.0", "platform", "Web")
	file.set_value("preset.0", "custom_features", "teste_web, outra")
	file.set_value("preset.0", "export_path", "build/web-vibejam/index.html")
	file.set_value("preset.0.options", "html/export_icon", true)
	assert_eq(file.save(path), OK, "Regra (controle): o arquivo de controle grava.")
	var read: Array[Dictionary] = _presets(path)
	DirAccess.remove_absolute(path)
	assert_eq(read.size(), 1, "Regra (controle): o leitor acha o preset e ignora a seção de opções.")
	var features: PackedStringArray = read[0]["custom_features"] if not read.is_empty() else PackedStringArray()
	assert_eq(features, PackedStringArray(["teste_web", "outra"]), "Regra (controle): o leitor separa as features.")
	assert_true(WebTestHook.allowed_for(true, features.has(String(WebTestHook.FEATURE))),
		"Regra (controle): com a feature \"teste_web\" na web o gancho liga; é isso que o preset do jam não pode ter.")


func test_console_and_debug_menu_stay_off_in_every_web_preset() -> void:
	var seen: int = 0
	for preset: Dictionary in _presets():
		if preset["platform"] != "Web":
			continue
		seen += 1
		for template: String in ["release", "debug"]:
			var features: PackedStringArray = PackedStringArray(["web", "template", template])
			features.append_array(preset["custom_features"])
			assert_false(DevToolsGate.allowed_for(features),
				"Regra: preset \"%s\" com o modelo de %s: console, comandos da torre e Debug Menu desligados." % [preset["name"], template])
	assert_gt(seen, 0, "Regra: há pelo menos um preset de Web para conferir.")


# --- O gancho de teste do navegador ----------------------------------------------------------------------------------

func test_this_run_has_no_test_hook() -> void:
	assert_false(WebTestHook.wanted(), "Regra: sem a web e sem a feature o gancho está desligado.")
	assert_false(WebTestHook.allowed_for(true, false), "Regra: web sem a feature \"teste_web\" (o pacote do jam) não liga.")
	assert_false(WebTestHook.allowed_for(false, true), "Regra: a feature sem a web não liga.")


func test_the_hook_is_created_in_one_place_only_and_behind_wanted() -> void:
	var made: Array[String] = []
	for path: String in _gd_files(SRC_PATH):
		var lines: PackedStringArray = _code_lines(path)
		for index: int in lines.size():
			if not lines[index].contains("WebTestHook.new()"):
				continue
			made.append(path)
			var before: String = ""
			for back: int in range(index - 1, -1, -1):
				if lines[back] != "":
					before = lines[back]
					break
			assert_eq(before, "if WebTestHook.wanted():",
				"Regra: %s cria o gancho só logo depois de \"if WebTestHook.wanted():\"." % path)
	var expected: Array[String] = ["res://src/ui/card_offer_screen.gd"]
	assert_eq(made, expected, "Regra: o único lugar que cria o gancho é a tela de oferta de cartas.")


func test_the_hook_talks_to_the_page_only_inside_process() -> void:
	var path: String = "res://src/ui/web_test_hook.gd"
	var current: String = ""
	var calls: int = 0
	for line: String in _code_lines(path):
		if line.begins_with("func ") or line.begins_with("static func "):
			current = line
		if line.contains("JavaScriptBridge"):
			calls += 1
			assert_true(current.begins_with("func _process("),
				"Regra: o gancho só chama a página dentro do _process do nó (achei em: %s)." % current)
	assert_gt(calls, 0, "Regra: o teste enxerga as chamadas do gancho à página.")


func test_only_known_files_talk_to_the_page() -> void:
	var talkers: Array[String] = []
	for path: String in _gd_files(SRC_PATH):
		for line: String in _code_lines(path):
			if line.contains("JavaScriptBridge"):
				talkers.append(path)
				break
	talkers.sort()
	var expected: Array[String] = []
	for path: String in PAGE_TALKERS:
		expected.append(path)
	expected.sort()
	assert_eq(talkers, expected, "Regra: só estes arquivos falam com a página (JavaScriptBridge).")


# --- Atalhos e argumentos ----------------------------------------------------------------------------------------------

func test_no_function_key_or_polled_key_shortcut_in_the_game() -> void:
	var f_keys: RegEx = RegEx.create_from_string("\\bKEY_F\\d{1,2}\\b")
	assert_not_null(f_keys.search("if key.keycode == KEY_F3:"), "Regra (controle): o filtro enxerga uma tecla F.")
	var found: Array[String] = []
	var scanned: int = 0
	for path: String in _gd_files(SRC_PATH):
		scanned += 1
		for line: String in _code_lines(path):
			if f_keys.search(line) != null or line.contains("is_key_pressed") or line.contains("is_physical_key_pressed"):
				found.append("%s: %s" % [path, line])
	assert_gt(scanned, 100, "Regra (controle): o teste varre o código do jogo todo.")
	assert_eq(found, [] as Array[String], "Regra: nenhuma tecla F nem tecla lida direto do teclado no jogo.")


func test_only_known_files_read_command_line_arguments() -> void:
	var readers: Array[String] = []
	for path: String in _gd_files(SRC_PATH):
		for line: String in _code_lines(path):
			if line.contains("get_cmdline_user_args") or line.contains("get_cmdline_args"):
				readers.append(path)
				break
	readers.sort()
	var expected: Array[String] = []
	for path: String in ARGUMENT_READERS:
		expected.append(path)
	expected.sort()
	assert_eq(readers, expected, "Regra: só estes arquivos leem argumentos de linha de comando.")


func test_the_web_page_passes_no_command_line_arguments() -> void:
	var html: String = FileAccess.get_file_as_string(SHELL_PATH)
	assert_ne(html, "", "Regra: a página do jogo (production/release/web-shell) existe.")
	assert_true(html.contains("$GODOT_CONFIG"), "Regra: a página usa a configuração do próprio export (args vazio).")
	assert_false(html.contains("args"), "Regra: a página não põe argumento nenhum (--autoplay, --room...) na linha de comando.")


# --- Ajudantes ---------------------------------------------------------------------------------------------------------

## Os presets de um export_presets.cfg: nome, plataforma, features extras, pasta de saída.
func _presets(path: String = PRESETS_PATH) -> Array[Dictionary]:
	var file: ConfigFile = ConfigFile.new()
	var error: int = file.load(path)
	assert_eq(error, OK, "Regra: %s tem de abrir." % path)
	var found: Array[Dictionary] = []
	for section: String in file.get_sections():
		if not section.begins_with("preset.") or section.ends_with(".options"):
			continue
		var features: PackedStringArray = []
		for item: String in str(file.get_value(section, "custom_features", "")).split(",", false):
			features.append(item.strip_edges())
		found.append({
			"name": str(file.get_value(section, "name", "")),
			"platform": str(file.get_value(section, "platform", "")),
			"custom_features": features,
			"export_path": str(file.get_value(section, "export_path", "")),
		})
	return found


func _preset(preset_name: String) -> Dictionary:
	for preset: Dictionary in _presets():
		if preset["name"] == preset_name:
			return preset
	return {}


## Todo .gd de uma pasta, sem entrar nas pastas "antigo".
func _gd_files(path: String) -> Array[String]:
	var found: Array[String] = []
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return found
	for sub: String in dir.get_directories():
		if sub != "antigo":
			found.append_array(_gd_files(path.path_join(sub)))
	for file: String in dir.get_files():
		if file.ends_with(".gd"):
			found.append(path.path_join(file))
	return found


## As linhas de código de um arquivo: sem CR, sem recuo, sem as que só têm comentário.
func _code_lines(path: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		var text: String = line.strip_edges(true, true)
		if text.begins_with("#"):
			text = ""
		lines.append(text)
	return lines
