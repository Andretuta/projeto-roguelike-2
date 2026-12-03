class_name Palette
extends RefCounted
## Cores da direção de arte (design/direcao-de-arte.md, seção 2).
## Os placeholders só usam estas cores.

const INK: Color = Color("0b0c16")
const NIGHT_DEEP: Color = Color("0e1430")
const NIGHT: Color = Color("1e2a55")
const SLATE: Color = Color("3b4a7a")
const BRASS_DARK: Color = Color("6b4a1e")
const BRASS: Color = Color("b8862f")
const GOLD: Color = Color("f2c94c")
const IVORY: Color = Color("f4ead5")
const NAVY: Color = Color("232b5c")
const IRON: Color = Color("4a4f5c")
const COPPER: Color = Color("a5522a")
const DANGER: Color = Color("e5383b")
const TIME_CYAN: Color = Color("3fe0e8")
const TIME_GLOW: Color = Color("c9fbff")
const WHITE: Color = Color(1.0, 1.0, 1.0)


## A mesma cor com outra opacidade.
static func alpha(color: Color, opacity: float) -> Color:
	return Color(color.r, color.g, color.b, opacity)
