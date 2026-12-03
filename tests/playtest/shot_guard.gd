class_name ShotGuard
extends RefCounted
## Trava das fotos: o robô e as sondas de teste recusam gravar fotos numa pasta que já tem fotos,
## a não ser que quem rodou peça de propósito com --sobrescrever.
##
## Por quê: em 30/11/2026 uma rodada do robô sem --shots gravou na pasta padrão e escreveu por cima
## de duas fotos de 29/11 que não voltaram (production/qa/evidence/ não vai para o git, não havia
## outra cópia). Regra do estúdio: toda rodada com imagem grava numa pasta nova. Esta classe faz a
## regra valer na ferramenta, para valer também para os outros bots, não só para quem leu a skill.
##
## Uso (robô e sondas; tools/run_hidden.py faz a mesma conferência antes de abrir a Godot):
##   if ShotGuard.refuses(pasta):
##       get_tree().quit(2)
##       return
## "Foto" aqui é um PNG direto dentro da pasta; subpastas (como antigo/) não contam.
## Teste: tests/unit/test_shot_guard.gd.

## Opção que libera gravar em pasta com fotos. Vai depois do "--" da Godot, junto das outras
## opções do robô (o run_hidden.py a repassa sozinho quando recebe --sobrescrever).
const OVERWRITE_ARG: String = "--sobrescrever"


## Quantos PNGs há direto na pasta (res://, user:// ou caminho do disco). Pasta que não existe: 0.
static func photo_count(folder: String) -> int:
	return photo_names(folder).size()


## Nomes dos PNGs direto na pasta, em ordem.
static func photo_names(folder: String) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	var dir: DirAccess = DirAccess.open(folder)
	if dir == null:
		return names
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.to_lower().ends_with(".png"):
			names.append(entry)
		entry = dir.get_next()
	dir.list_dir_end()
	names.sort()
	return names


## O motivo de recusar, em português, ou "" se pode gravar. overwrite: veio --sobrescrever.
static func refusal(folder: String, overwrite: bool) -> String:
	if overwrite:
		return ""
	var names: PackedStringArray = photo_names(folder)
	if names.is_empty():
		return ""
	var shown: PackedStringArray = names.slice(0, 3)
	var more: String = "" if names.size() <= 3 else ", ..."
	return ("FOTOS RECUSADAS: a pasta %s já tem %d foto(s) (%s%s) e gravar aqui escreveria por cima delas.\n"
			+ "  Use uma pasta nova:  --shots=res://production/qa/evidence/<pasta-nova>\n"
			+ "  Para não tirar fotos:  --no-shots\n"
			+ "  Se é de propósito, refazer as mesmas fotos:  %s") % [
			folder, names.size(), ", ".join(shown), more, OVERWRITE_ARG]


## Para o robô e as sondas, antes da primeira foto: se a pasta já tem fotos e a rodada não veio com
## --sobrescrever, escreve a recusa no erro e devolve true (quem chamou deve parar e sair com 2).
static func refuses(folder: String) -> bool:
	var message: String = refusal(folder, OS.get_cmdline_user_args().has(OVERWRITE_ARG))
	if message == "":
		return false
	printerr(message)
	return true
