class_name CombatModifier
extends RefCounted
## Ponto de extensão das cartas de poder (passo 2 do Build order).
##
## Uma carta é uma subclasse que sobrescreve só os ganchos de que precisa e é
## equipada com Hero.equip_modifier(vaga, carta). As vagas são SLOT_ATTACK,
## SLOT_SPECIAL e SLOT_DODGE (design/combate-e-cartas.md, seção 3). Nada aqui é
## usado no passo 1: o herói chama os ganchos, e sem cartas eles não fazem nada.
##
## Exemplos de onde cada carta entra:
## - Mão Ligeira: modify_spec(Strike.KIND_ATTACK) multiplica windup/active/recovery.
## - Passo Duplo: modify_spec(Strike.KIND_DODGE) muda charges e cooldown.
## - Lâmina Corroída, Golpe Arrastado, Badalada Muda: on_strike_hit aplica o estado.
## - Corda Cheia: on_strike_hit chama hero.reduce_special_cooldown().
## - Badalada Dupla, Golpe em Eco: on_strike_started agenda a repetição com
##   hero.world.schedule_strike(atraso, strike.duplicate_strike()).
## - Passo em Eco, Rastro de Ferrugem: on_dodge_started.
## - Instante Perfeito: on_hit_avoided.

const SLOT_ATTACK: StringName = &"attack"
const SLOT_SPECIAL: StringName = &"special"
const SLOT_DODGE: StringName = &"dodge"


## Muda os números de uma ação antes de ela começar. kind é Strike.KIND_ATTACK,
## KIND_SPECIAL ou KIND_DODGE; spec é uma cópia dos dados da ação (as mesmas
## chaves de assets/data/combat_hero.json, mais "combo_index" no ataque).
func modify_spec(_kind: StringName, _spec: Dictionary, _hero: Hero) -> void:
	pass


## O golpe do herói entrou na fase ativa (ainda não acertou ninguém).
func on_strike_started(_hero: Hero, _strike: Strike) -> void:
	pass


## O golpe do herói acertou estes inimigos. Não é chamado para ecos.
func on_strike_hit(_hero: Hero, _strike: Strike, _victims: Array[Actor]) -> void:
	pass


## A esquiva começou em origin, na direção dada.
func on_dodge_started(_hero: Hero, _origin: Vector2, _direction: Vector2) -> void:
	pass


## Um golpe atravessou o herói enquanto ele estava invencível pela esquiva.
func on_hit_avoided(_hero: Hero, _strike: Strike) -> void:
	pass
