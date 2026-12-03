class_name DevToolsGate
extends RefCounted
## Decide se as ferramentas de teste existem nesta execução: o console
## (LimboConsole, tecla `), os comandos da torre (TorreConsole) e o Debug Menu
## (F3, F4, F5). Pedido do chefe em 01/12/2026: no pacote público nada disso pode
## abrir nem aparecer, por tecla, toque ou controle.
##
## Ligadas: editor, testes, robô e .exe de depuração no PC (como antes).
## Desligadas: pacote da web (feature "web") e qualquer build de lançamento
## (feature "release", que é o mesmo que OS.is_debug_build() falso).
##
## Quem desliga são os nossos autoloads (addons/debug_menu_gate e
## addons/torre_console); o código dos addons de terceiros não muda. O
## TorreConsole, que carrega depois do LimboConsole, apaga o nó do console. Por
## isso as pastas addons/debug_menu_gate e addons/torre_console precisam entrar no
## pacote (são dois scripts pequenos, sem arte).
##
## Para ver o pacote sem exportar: passe depois de "--" o argumento
## --simular-pacote (só desliga, nunca liga nada).
## Para voltar ao comportamento antigo: tire "web" de PACKAGE_FEATURES.

## Qualquer uma destas features desliga as ferramentas.
const PACKAGE_FEATURES: PackedStringArray = ["web", "release"]
## Argumento de linha de comando que finge o pacote (vira a feature "web").
const SIMULATE_ARG: String = "--simular-pacote"
## Onde o autoload do console de terceiros fica.
const CONSOLE_PATH: NodePath = ^"/root/LimboConsole"
## Features do sistema que contam para a decisão (as outras não mudam nada).
const _CHECKED: PackedStringArray = ["web", "release", "debug", "editor", "template", "pc"]


## As features desta execução que contam para a decisão.
static func current_features() -> PackedStringArray:
	var found: PackedStringArray = []
	for feature: String in _CHECKED:
		if OS.has_feature(feature):
			found.append(feature)
	if not OS.is_debug_build() and not found.has("release"):
		found.append("release")
	if OS.get_cmdline_user_args().has(SIMULATE_ARG) and not found.has("web"):
		found.append("web")
	return found


## Regra pura: com qualquer feature de pacote, desligado.
static func allowed_for(features: PackedStringArray) -> bool:
	for feature: String in PACKAGE_FEATURES:
		if features.has(feature):
			return false
	return true


## Regra para esta execução.
static func allowed() -> bool:
	return allowed_for(current_features())


## Desliga e apaga o nó do console de terceiros (sem mexer no código dele).
## Também zera as duas opções que gravariam arquivo no navegador: o
## user://autoexec.lcs (criado num call_deferred do próprio console) e o
## histórico salvo ao sair da árvore. Aceita null e nó já apagado.
static func shut_down_console(console: Node) -> void:
	if console == null or console.is_queued_for_deletion():
		return
	var options: Object = console.get("_options") as Object
	if options != null:
		options.set("autoexec_script", "")
		options.set("persist_history", false)
	if "enabled" in console:
		console.set("enabled", false)  # para de ler a tecla e esconde, já neste quadro
	console.set_process_input(false)
	console.set_process_unhandled_input(false)
	console.queue_free()
