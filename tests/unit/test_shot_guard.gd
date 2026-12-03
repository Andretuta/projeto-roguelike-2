extends GutTest
## A trava das fotos (tests/playtest/shot_guard.gd): o robô e as sondas recusam gravar numa pasta
## que já tem fotos, a não ser com --sobrescrever. Motivo: em 30/11/2026 uma rodada sobrescreveu
## duas fotos que não voltaram (production/FERRAMENTAS.md, seção "Trava de fotos").
##
## Rodar, na raiz do projeto (sem janela):
##   godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit

## Pasta própria deste processo: user:// é o mesmo para todas as rodadas do projeto,
## então rodadas em paralelo disputavam a mesma pasta (achado de 02/12/2026).
var FOLDER: String = "user://teste_trava_de_fotos_%d" % OS.get_process_id()


func before_each() -> void:
	_clean()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))


func after_all() -> void:
	_clean()


func test_pasta_que_nao_existe_nao_tem_fotos() -> void:
	_clean()
	assert_eq(ShotGuard.photo_count(FOLDER), 0)
	assert_eq(ShotGuard.refusal(FOLDER, false), "")


func test_pasta_vazia_pode_gravar() -> void:
	assert_eq(ShotGuard.photo_count(FOLDER), 0)
	assert_eq(ShotGuard.refusal(FOLDER, false), "")
	assert_false(ShotGuard.refuses(FOLDER))


func test_pasta_com_foto_recusa_e_diz_o_que_fazer() -> void:
	_photo(FOLDER.path_join("01-inicio.png"))
	assert_eq(ShotGuard.photo_count(FOLDER), 1)
	var message: String = ShotGuard.refusal(FOLDER, false)
	assert_string_contains(message, "FOTOS RECUSADAS")
	assert_string_contains(message, "01-inicio.png")
	assert_string_contains(message, "--shots=")
	assert_string_contains(message, ShotGuard.OVERWRITE_ARG)
	assert_true(ShotGuard.refuses(FOLDER), "sem --sobrescrever entre os argumentos do jogo, a pasta com foto é recusada")


func test_sobrescrever_libera() -> void:
	_photo(FOLDER.path_join("01-inicio.png"))
	assert_eq(ShotGuard.refusal(FOLDER, true), "")


func test_so_png_direto_na_pasta_conta() -> void:
	# Subpasta com foto (como antigo/) e arquivo que não é PNG não contam.
	var nested: String = FOLDER.path_join("antigo")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(nested))
	_photo(nested.path_join("velha.png"))
	var note: FileAccess = FileAccess.open(FOLDER.path_join("LEIAME.txt"), FileAccess.WRITE)
	note.store_string("nota")
	note.close()
	assert_eq(ShotGuard.photo_count(FOLDER), 0)
	assert_eq(ShotGuard.refusal(FOLDER, false), "")
	_photo(FOLDER.path_join("B.PNG"))
	assert_eq(ShotGuard.photo_count(FOLDER), 1, "a extensão vale em maiúscula também")


func test_mensagem_mostra_so_tres_nomes() -> void:
	for index: int in 5:
		_photo(FOLDER.path_join("foto-%d.png" % index))
	var message: String = ShotGuard.refusal(FOLDER, false)
	assert_string_contains(message, "5 foto(s)")
	assert_string_contains(message, "foto-0.png, foto-1.png, foto-2.png, ...")
	assert_false(message.contains("foto-3.png"))


func _photo(path: String) -> void:
	var image: Image = Image.create(4, 4, false, Image.FORMAT_RGB8)
	assert_eq(image.save_png(path), OK)


func _clean() -> void:
	var absolute: String = ProjectSettings.globalize_path(FOLDER)
	if not DirAccess.dir_exists_absolute(absolute):
		return
	_remove_tree(absolute)


func _remove_tree(absolute: String) -> void:
	for sub: String in DirAccess.get_directories_at(absolute):
		_remove_tree(absolute.path_join(sub))
	for file: String in DirAccess.get_files_at(absolute):
		DirAccess.remove_absolute(absolute.path_join(file))
	DirAccess.remove_absolute(absolute)
