class_name FeedbackLink
extends RefCounted
## O botão de sugestões do jam ([2] Programador de UI e HUD, 03/12/2026, pedido do usuário): abre um formulário (Google Forms)
## no navegador. Sem banco de dados, sem rede no jogo: só um link. Os dados ficam em assets/data/jam.json:
##   "feedback_enabled": chave geral (true/false);
##   "feedback_url": o link. VAZIO enquanto o link não chega: sem link válido o botão NÃO aparece em lugar nenhum (o pacote não
##   pode sair com botão morto). Só vale URL que comece com https:// (e sem espaço nem quebra de linha).
## Os textos vêm de locales/ui.csv (titulo.sugestoes, fim.sugestao). Quem desenha o botão: o menu do título (title_screen.gd) e as
## telas de morte e final (run_screens.gd); quem abre o link é open(), chamado de dentro do clique ou da tecla do jogador (no
## navegador o OS.shell_open vira window.open, que o bloqueador de pop-up só deixa passar com o gesto do jogador).

const PREFIX: String = "https://"
const MAX_LENGTH: int = 2048

## Quem abre o link. Vazio = OS.shell_open. Os testes põem um abridor falso aqui e nunca abrem um navegador de verdade.
static var opener: Callable = Callable()


## O link escrito em jam.json (sem espaços nas pontas); "" se não há.
static func url() -> String:
	return str(GameData.jam().get("feedback_url", "")).strip_edges()


## Verdadeiro se o texto é uma URL aceita: https://, com algo depois, sem espaço, sem quebra de linha, de tamanho razoável.
static func is_valid_url(text: String) -> bool:
	if not text.begins_with(PREFIX) or text.length() <= PREFIX.length() or text.length() > MAX_LENGTH:
		return false
	for bad: String in [" ", "	", "
", ""]:
		if text.contains(bad):
			return false
	return true


## Verdadeiro se o botão deve aparecer: a chave geral ligada E um link válido.
static func available() -> bool:
	var cfg: Dictionary = GameData.jam()
	if not bool(cfg.get("feedback_enabled", false)):
		return false
	return is_valid_url(url())


## Abre o formulário em outra aba. Devolve falso (e não faz nada) se o botão não está disponível. O jogo continua onde estava.
static func open() -> bool:
	if not available():
		return false
	var target: String = url()
	if opener.is_valid():
		opener.call(target)
	else:
		var result: Error = OS.shell_open(target)
		if result != OK:
			push_warning("FeedbackLink: não consegui abrir o link (erro %d)." % int(result))
			return false
	# O jogo perde o foco para a aba nova: nada de clique ou tecla "presos" quando ele voltar.
	Input.flush_buffered_events()
	return true
