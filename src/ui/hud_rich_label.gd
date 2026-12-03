class_name HudRichLabel
extends RichTextLabel
## Rótulo do HUD de uma linha com palavra e número (design/hud-letras.md, seção 1): a palavra em
## Cinzel Bold e o número em Alegreya Sans Bold com `lnum` e `tnum`, 2 px maior que a palavra,
## os dois na mesma linha de base ("ANDAR 3", "ONDA 2 / 4", "ESQUIVA  28,4 s").
##
## Só mostra: quem usa chama `show_parts` a cada quadro, e o rótulo só refaz o texto quando o
## conteúdo ou a cor mudam (refazer o layout todo quadro é custo à toa). A cor vai por trecho,
## não pelo tema, para a troca de cor não refazer o tema do rótulo.

## O número é maior que a palavra: o algarismo da Alegreya é um pouco mais baixo que a maiúscula
## do Cinzel (28 de Cinzel pede 30 de Alegreya, os dois com a mesma altura de 20 px).
const NUMBER_EXTRA_PX: int = 2
## Espaço entre a palavra e o número, em espaços do Cinzel.
const GAP: String = "  "

var _word_px: int = 24
var _align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
var _shown_key: String = ""


## Monta o rótulo: tamanho da palavra (o número fica 2 px maior), contorno de tinta, alinhamento
## e a caixa onde o texto cabe. `box` fica em coordenadas do pai.
func setup(box: Rect2, word_px: int, outline: int, align: HorizontalAlignment) -> void:
	position = box.position
	size = box.size
	_word_px = word_px
	_align = align
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_active = false
	fit_content = false
	autowrap_mode = TextServer.AUTOWRAP_OFF
	selection_enabled = false
	context_menu_enabled = false
	# O contorno passa da caixa (principalmente na borda da direita, onde o texto encosta).
	clip_contents = false
	add_theme_font_override(&"normal_font", UiFonts.title())
	add_theme_font_size_override(&"normal_font_size", word_px)
	add_theme_color_override(&"font_outline_color", Palette.INK)
	add_theme_constant_override(&"outline_size", outline)


## Mostra a palavra e, se houver, o número depois dela. Cor: a do texto todo.
func show_parts(word: String, number: String, color: Color) -> void:
	var key: String = "%s|%s|%s" % [word, number, color.to_html()]
	if key == _shown_key:
		return
	_shown_key = key
	clear()
	push_paragraph(_align)
	push_color(color)
	push_font(UiFonts.title(), _word_px)
	add_text(word if number == "" else word + GAP)
	pop()
	if number != "":
		push_font(UiFonts.numbers_bold(), _word_px + NUMBER_EXTRA_PX)
		add_text(number)
		pop()
	pop()
	pop()


## Largura do que está escrito, em px (o texto inteiro numa linha). Só vale depois de o rótulo
## entrar na árvore e desenhar um quadro.
func shown_width() -> float:
	return get_content_width()
