class_name UiFonts
extends RefCounted
## As letras do jogo (design/hud-letras.md, seção 1): Cinzel Bold para títulos e números
## curtos, Alegreya Sans Regular e Bold para texto corrido. As duas famílias são SIL Open
## Font License 1.1; a licença de cada uma fica ao lado dos arquivos, em assets/fonts/, e a
## origem está em production/FERRAMENTAS.md e production/CREDITOS.md.
##
## O Cinzel vem num arquivo variável (peso de 400 a 900): o Bold é o mesmo arquivo com o eixo
## de peso em 700, uma FontVariation guardada aqui (uma só para o jogo todo).
##
## Números (design/hud-letras.md, seção 1): o algarismo 1 do Cinzel parece um I romano, então
## palavra é Cinzel e todo número é Alegreya Sans, com algarismos alinhados (`lnum`) e de largura
## igual (`tnum`). Sem isso a Alegreya desenha "100" como "1oo" (algarismos de texto antigo, o
## 0 pequeno e redondo) e o número treme ao mudar. As duas variações ficam em arquivos .tres ao
## lado das fontes; a conferência de que os recursos funcionam na engine está em
## production/FERRAMENTAS.md.

const CINZEL: FontFile = preload("res://assets/fonts/cinzel/Cinzel[wght].ttf")
const SANS_REGULAR: FontFile = preload("res://assets/fonts/alegreya_sans/AlegreyaSans-Regular.ttf")
const SANS_BOLD: FontFile = preload("res://assets/fonts/alegreya_sans/AlegreyaSans-Bold.ttf")
const NUMBERS_BOLD: FontVariation = preload("res://assets/fonts/alegreya_sans/AlegreyaSans-Bold-numeros.tres")
const NUMBERS_REGULAR: FontVariation = preload("res://assets/fonts/alegreya_sans/AlegreyaSans-Regular-numeros.tres")
## Peso do Cinzel nos títulos e números (Bold).
const TITLE_WEIGHT: int = 700

static var _title: FontVariation = null


## Cinzel Bold: títulos e números. Só tem maiúsculas bonitas (as minúsculas são capitulares
## pequenas): usar em palavra curta, de preferência já em caixa alta.
static func title() -> Font:
	if _title == null:
		var variation: FontVariation = FontVariation.new()
		variation.base_font = CINZEL
		var server: TextServer = TextServerManager.get_primary_interface()
		variation.variation_opentype = {server.name_to_tag("weight"): TITLE_WEIGHT}
		_title = variation
	return _title


## Alegreya Sans Regular: texto corrido (mensagens, descrição de carta).
static func text() -> Font:
	return SANS_REGULAR


## Alegreya Sans Bold: dicas curtas, destaques e a linha de comandos de baixo.
static func text_bold() -> Font:
	return SANS_BOLD


## Alegreya Sans Bold com `lnum` e `tnum`: todo número solto do HUD (vida, andar, onda, segundos)
## e frase em Bold que leva número (dica "Sala vencida!", "Subindo para o andar 3").
static func numbers_bold() -> Font:
	return NUMBERS_BOLD


## Alegreya Sans Regular com `lnum` e `tnum`: texto corrido de painel que leva número.
static func numbers_regular() -> Font:
	return NUMBERS_REGULAR


## Decimal no jeito do idioma da tela: "28,4" em português, "28.4" em inglês (e nos
## outros, que caem no inglês). É o único lugar que escolhe o separador: todo número
## com casa decimal que aparece na tela passa por aqui. locale vazio = o de agora.
static func decimal(value: float, places: int = 1, locale: String = "") -> String:
	var rounded: float = snappedf(value, pow(10.0, -places))
	if rounded == 0.0:
		rounded = 0.0  # tira o sinal do zero negativo ("-0,0")
	var text: String = String.num(rounded, places)
	return text.replace(".", ",") if _is_portuguese(locale) else text


## Inteiro com separador de milhar do idioma: "4.381" em português, "4,381" em
## inglês. A Godot não tem isso pronto. locale vazio = o de agora.
static func integer(value: int, locale: String = "") -> String:
	var digits: String = str(absi(value))
	var groups: PackedStringArray = []
	while digits.length() > 3:
		groups.insert(0, digits.right(3))
		digits = digits.left(digits.length() - 3)
	groups.insert(0, digits)
	var text: String = ("." if _is_portuguese(locale) else ",").join(groups)
	return ("-" + text) if value < 0 else text


static func _is_portuguese(locale: String) -> bool:
	var code: String = locale if locale != "" else TranslationServer.get_locale()
	return code.begins_with("pt")


## "73 / 100": dois números com barra, com espaço fino (U+2009, 1/3 de em) dos dois lados. O
## espaço comum da Alegreya Sans é muito estreito (5 px em corpo 30) e "1 / 1" sairia "1/1".
static func fraction(top: int, bottom: int) -> String:
	return "%d\u2009/\u2009%d" % [top, bottom]
