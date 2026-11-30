class_name HeroInputSource
extends RefCounted
## De onde vêm os comandos do herói. O jogo usa PlayerInputSource; os testes
## usam uma fonte própria. Assim o herói não depende do teclado para ser testado.


## Lê os comandos deste quadro para o herói dado.
func read(_hero: Hero) -> HeroInput:
	return HeroInput.new()


## Para a câmera: vetor no chão (U) do herói até o cursor. Vector2.INF quando a
## mira não vem de um cursor (controle, testes).
func cursor_ground_offset(_hero: Hero) -> Vector2:
	return Vector2.INF


## Para a câmera: direção unitária do analógico de mira no chão; ZERO se solto.
func stick_aim(_hero: Hero) -> Vector2:
	return Vector2.ZERO
