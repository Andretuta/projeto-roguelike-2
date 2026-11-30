extends Node
## Liga o Debug Menu (addons/debug_menu: "Antz's Debug Menu" 1.3.0, MIT, de
## Hugo Locurcio e Antz) só em build de teste: no editor, nos testes e no .exe de
## depuração. No .exe de lançamento este nó se apaga sem carregar nada, e a pasta
## addons/debug_menu fica fora da exportação (filtro de exclusão do preset).
## Instalado pelo [2] Diretor Técnico em 30/11/2026 (production/FERRAMENTAS.md, seção 5).
##
## No jogo: F3 mostra ou esconde (compacto, detalhado), F4 muda a letra, F5 salva
## uma foto em user://screenshots. Começa escondido.
## Para o robô ou uma medição, sem tecla: passe depois de "--" um destes
##   --debug-menu=compact   --debug-menu=detailed
## O menu mostra FPS, tempo de quadro, CPU, GPU, chamadas de desenho e VRAM.

const MENU_SCENE: String = "res://addons/debug_menu/debug_menu.tscn"

## O CanvasLayer do menu (null no lançamento ou sem a pasta do addon).
var menu: CanvasLayer = null


func _ready() -> void:
	if not OS.is_debug_build() or not ResourceLoader.exists(MENU_SCENE):
		queue_free()
		return
	var scene: PackedScene = load(MENU_SCENE) as PackedScene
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
