extends SceneTree
## SONDA (só prova; não é usada pelo jogo) do Programador Líder, 02/12/2026: mostra, fora do jogo, a corrida de texturas do
## renderizador SEM JANELA da Godot 4.7.2 que fazia o arranque soltar, em ~1 de cada 5 vezes:
##     ERROR: Parameter "t" is null.   at: texture_2d_initialize (./servers/rendering/dummy/storage/texture_storage.h:85)
## A pilha do GDScript aponta para onde a thread principal fez a 1ª chamada de render depois (no jogo era o ponteiro do menu,
## title_screen.gd _update_pointer); o ponteiro só desenha polígonos e não cria textura: ele só "descarrega" a fila.
##
## Causa: o dono de texturas do renderizador dummy é um RID_PtrOwner SEM trava entre threads (o do OpenGL, drivers/gles3, é
## RID_Owner<Texture, true>). Texturas criadas por threads (o carregador: ResourceLoader.load_threaded_request) ao mesmo tempo
## que a thread principal cria ou solta as dela corrompem a tabela. Só existe com --headless; opengl3 e web não têm o problema.
## O jogo se protege em src/gameplay/first_room_warmup.gd (skipped_here) e na chave "em_headless" de first_room_warmup.json.
##
## Uso (sem janela; 4 threads criam 400 texturas cada, a principal cria 100 por quadro durante 20 quadros):
##   godot --headless --path . -s res://tests/playtest/corrida_textura_sem_janela.gd -- --threads=4   -> dezenas de erros "t is null"
##   godot --headless --path . -s res://tests/playtest/corrida_textura_sem_janela.gd -- --threads=0   -> nenhum erro (só a principal)
## Medida de 02/12/2026: threads=0 em 6 rodadas, 0 erros; threads=4 em 6 rodadas, de 11 a 42 erros "t is null" por rodada.
## Se uma versão nova da Godot passar a dar 0 erros com --threads=4, a chave "em_headless" pode voltar a true.

var _threads: Array[Thread] = []
var _frames: int = 0
var _main_made: int = 0


func _work() -> void:
	for i: int in 400:
		var image: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		var texture: ImageTexture = ImageTexture.create_from_image(image)
		texture = null


func _initialize() -> void:
	var count: int = 0
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--threads="):
			count = int(argument.trim_prefix("--threads="))
	print("[corrida] threads=", count)
	for i: int in count:
		var thread: Thread = Thread.new()
		thread.start(_work)
		_threads.append(thread)


func _process(_delta: float) -> bool:
	_frames += 1
	for i: int in 100:
		var image: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		var texture: ImageTexture = ImageTexture.create_from_image(image)
		texture = null
		_main_made += 1
	if _frames >= 20:
		for thread: Thread in _threads:
			thread.wait_to_finish()
		print("[corrida] fim, a principal criou ", _main_made)
		return true
	return false
