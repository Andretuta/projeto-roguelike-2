class_name HeroInput
extends RefCounted
## Fotografia dos comandos do jogador em um quadro, já no plano do chão.

## Movimento no chão, com tamanho de 0 a 1.
var move: Vector2 = Vector2.ZERO
## Direção unitária da mira no chão. ZERO = sem mira (o herói usa a do movimento).
var aim: Vector2 = Vector2.ZERO
var attack_pressed: bool = false
var attack_held: bool = false
var special_pressed: bool = false
var dodge_pressed: bool = false
