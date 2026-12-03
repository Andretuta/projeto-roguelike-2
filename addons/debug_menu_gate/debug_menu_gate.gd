extends Node
## Liga o Debug Menu (addons/debug_menu: "Antz's Debug Menu" 1.3.0, MIT, de
## Hugo Locurcio e Antz) só em build de teste: no editor, nos testes e no .exe de
## depuração. No .exe de lançamento e na web este nó se apaga sem carregar nada; a pasta
## addons/debug_menu pode ficar fora da exportação (filtro de exclusão do preset), mas hoje o preset
## "Web" a leva dormente (03/12/2026: conferido no pacote de ensaio; ver FERRAMENTAS.md §45).
## Instalado pelo [2] Diretor Técnico em 30/11/2026 (production/FERRAMENTAS.md, seção 5).
##
## No jogo: F3 mostra ou esconde (compacto, detalhado), F4 muda a letra, F5 salva
## uma foto em user://screenshots. Começa escondido.
## Para o robô ou uma medição, sem tecla: passe depois de "--" um destes
##   --debug-menu=compact   --debug-menu=detailed
## O menu mostra FPS, tempo de quadro, CPU, GPU, chamadas de desenho e VRAM.
## Desde 01/12/2026 também fica desligado no pacote da web (DevToolsGate, em
## src/core/dev_tools_gate.gd); para conferir sem exportar: -- --simular-pacote.

const MENU_SCENE: String = "res://addons/debug_menu/debug_menu.tscn"

## O CanvasLayer do menu (null no pacote, no lançamento ou sem a pasta do addon).
var menu: CanvasLayer = null
## Features que decidem se o menu existe; os testes trocam antes de pôr na árvore.
var features: PackedStringArray = DevToolsGate.current_features()
## A cena do menu. Os testes põem uma cena falsa: o menu de verdade mede a GPU numa thread que o
## _exit_tree espera (thread.wait_to_finish), e no GUT --headless isso pode travar por minutos.
var menu_scene: String = MENU_SCENE


func _ready() -> void:
	if not DevToolsGate.allowed_for(features) or not ResourceLoader.exists(menu_scene):
		queue_free()
		return
	var scene: PackedScene = load(menu_scene) as PackedScene
	if scene == null:
		return
	menu = scene.instantiate() as CanvasLayer
	add_child(menu)
	for arg: String in OS.get_cmdline_user_args():
		match arg:
			"--debug-menu=compact":
				menu.set("style", 1)
			"--debug-menu=detailed":
				menu.set("style", 2)
