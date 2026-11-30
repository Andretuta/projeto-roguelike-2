class_name AttackTokens
extends RefCounted
## "Fichas de ataque": limita quantos inimigos de cada tipo anunciam um golpe ao
## mesmo tempo (design/combate-e-cartas.md, seções 2 e 6.2). Depois de um golpe
## a ficha descansa rest_time segundos antes de servir a outro inimigo.
## Os limites vêm de "attack_tokens" (da sala, ou de combat_enemies.json).

## Descanso da ficha depois de um golpe, em segundos.
var rest_time: float = 0.0

var _limits: Dictionary = {}
var _holders: Dictionary = {}
var _resting: Dictionary = {}


func _init(limits: Dictionary = {}, rest: float = 0.0) -> void:
	rest_time = rest
	for category: Variant in limits:
		_limits[StringName(str(category))] = int(limits[category])


## Avança o descanso das fichas.
func tick(delta: float) -> void:
	for category: Variant in _resting:
		var waits: Array = _resting[category]
		for i: int in range(waits.size() - 1, -1, -1):
			waits[i] = float(waits[i]) - delta
			if float(waits[i]) <= 0.0:
				waits.remove_at(i)


## Pede uma ficha do tipo dado. Verdadeiro se o inimigo já tem ou conseguiu uma.
func request(category: StringName, who: Object) -> bool:
	var list: Array = _holders.get(category, [])
	if who in list:
		return true
	if available(category) <= 0:
		return false
	list.append(who)
	_holders[category] = list
	return true


## Devolve a ficha do inimigo, se ele tiver uma. after_strike = verdadeiro quando
## o golpe saiu: aí a ficha descansa antes de ficar livre de novo.
func release(who: Object, after_strike: bool = false) -> void:
	for category: Variant in _holders:
		var list: Array = _holders[category]
		if not who in list:
			continue
		list.erase(who)
		if after_strike and rest_time > 0.0:
			var waits: Array = _resting.get(category, [])
			waits.append(rest_time)
			_resting[category] = waits


## Quantas fichas do tipo dado estão livres agora.
func available(category: StringName) -> int:
	var list: Array = _holders.get(category, [])
	var waits: Array = _resting.get(category, [])
	return maxi(0, limit(category) - list.size() - waits.size())


## Quantos inimigos do tipo dado estão anunciando agora.
func in_use(category: StringName) -> int:
	var list: Array = _holders.get(category, [])
	return list.size()


## Limite do tipo dado. Tipo sem limite nos dados não é limitado.
func limit(category: StringName) -> int:
	return int(_limits.get(category, 9999))
