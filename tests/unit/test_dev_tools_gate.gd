extends GutTest
## Console e Debug Menu: desligados com a feature de pacote ("web" ou
## "release") e ligados sem ela (editor, testes, .exe de depuração no PC).
## Usa os scripts de verdade dos nossos autoloads com um console falso, para não
## apagar o LimboConsole desta execução de testes.

const MENU_GATE: GDScript = preload("res://addons/debug_menu_gate/debug_menu_gate.gd")
const TORRE_CONSOLE: GDScript = preload("res://addons/torre_console/torre_console_commands.gd")
const CONSOLE_FAKE: GDScript = preload("res://tests/unit/console_fake.gd")
## Cena no lugar do menu de verdade: o menu real mede a GPU numa thread que o _exit_tree espera, e no
## GUT --headless isso travou a suíte por 10 minutos (01/12/2026). A cena de verdade só é conferida por existir.
const FAKE_MENU: String = "res://tests/unit/fake_debug_menu.tscn"

const WEB_PACKAGE: PackedStringArray = ["web", "template"]
const WEB_DEBUG_PACKAGE: PackedStringArray = ["web", "debug", "template"]
const PC_RELEASE: PackedStringArray = ["pc", "release", "template"]
const EDITOR: PackedStringArray = ["pc", "debug", "editor"]
const PC_DEBUG_EXE: PackedStringArray = ["pc", "debug", "template"]


func test_rule_turns_off_with_package_features() -> void:
	assert_false(DevToolsGate.allowed_for(WEB_PACKAGE), "pacote web de lançamento")
	assert_false(DevToolsGate.allowed_for(WEB_DEBUG_PACKAGE), "pacote web de depuração")
	assert_false(DevToolsGate.allowed_for(PC_RELEASE), ".exe de lançamento")


func test_rule_stays_on_without_package_features() -> void:
	assert_true(DevToolsGate.allowed_for(EDITOR), "editor")
	assert_true(DevToolsGate.allowed_for(PC_DEBUG_EXE), ".exe de depuração")


func test_this_test_run_counts_as_development() -> void:
	assert_true(DevToolsGate.allowed(), "nos testes tudo continua como antes")
	assert_false(DevToolsGate.current_features().has("web"))


func test_debug_menu_off_with_package_feature() -> void:
	var gate: Node = _menu_gate(WEB_PACKAGE)
	assert_null(gate.menu, "o menu não foi criado")
	assert_true(gate.is_queued_for_deletion(), "o nó do menu pediu para se apagar")
	await wait_physics_frames(2)
	assert_false(is_instance_valid(gate), "o nó do menu se apagou")


func test_the_real_debug_menu_scene_exists_without_being_loaded() -> void:
	assert_true(ResourceLoader.exists(MENU_GATE.MENU_SCENE), "a cena do menu de verdade está no projeto")


func test_debug_menu_on_without_package_feature() -> void:
	var gate: Node = _menu_gate(EDITOR, FAKE_MENU)
	await wait_physics_frames(2)
	assert_true(is_instance_valid(gate), "o nó do menu ficou")
	assert_not_null(gate.menu, "o menu foi criado")
	assert_true(gate.menu.is_inside_tree(), "o menu está na árvore")


func test_console_off_with_package_feature() -> void:
	var console: Node = _console_fake()
	var torre: Node = _torre_console(WEB_PACKAGE, console)
	assert_false(console.enabled, "o console parou de ler a tecla no mesmo quadro")
	assert_eq(console.commands.size(), 0, "nenhum comando registrado")
	assert_eq(console._options.autoexec_script, "", "não cria user://autoexec.lcs no navegador")
	assert_false(console._options.persist_history, "não grava histórico ao sair")
	await wait_physics_frames(2)
	assert_false(is_instance_valid(console), "o nó do console foi apagado")
	assert_false(is_instance_valid(torre), "o nó dos comandos se apagou")


func test_console_off_in_release_exe() -> void:
	var console: Node = _console_fake()
	_torre_console(PC_RELEASE, console)
	await wait_physics_frames(2)
	assert_false(is_instance_valid(console), "o nó do console foi apagado")


func test_console_on_without_package_feature() -> void:
	var console: Node = _console_fake()
	var torre: Node = _torre_console(EDITOR, console)
	await wait_physics_frames(2)
	assert_true(is_instance_valid(console), "o console ficou")
	assert_true(console.enabled, "o console continua ligado")
	assert_true(is_instance_valid(torre), "os comandos ficaram")
	assert_eq(console.commands, PackedStringArray(["inimigo", "andar", "sala", "torre", "subir", "curar", "badalada"]))


func _menu_gate(features: PackedStringArray, scene: String = "") -> Node:
	var gate: Node = MENU_GATE.new()
	gate.features = features
	if scene != "":
		gate.menu_scene = scene
	add_child_autofree(gate)
	return gate


func _console_fake() -> Node:
	var console: Node = CONSOLE_FAKE.new()
	console.name = "ConsoleFalso"
	add_child_autofree(console)
	return console


func _torre_console(features: PackedStringArray, console: Node) -> Node:
	var torre: Node = TORRE_CONSOLE.new()
	torre.features = features
	torre.console_path = console.get_path()
	add_child_autofree(torre)
	return torre
