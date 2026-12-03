extends CombatModifier
## Mão Ligeira (Pressa, Ataque): os golpes do combo ficam mais rápidos. Números em cards.json
## (attack_time_scale, um valor por nível). Só muda o tempo dos golpes (preparo, ativo, recuperação).

var _time_scale: float = 1.0


func setup(level: int, cfg: Dictionary) -> void:
	var scales: Array = cfg.get("attack_time_scale", [1.0])
	_time_scale = float(scales[clampi(level, 1, scales.size()) - 1])


func modify_spec(kind: StringName, spec: Dictionary, _hero: Hero) -> void:
	if kind != Strike.KIND_ATTACK:
		return
	for key: String in ["windup", "active", "recovery"]:
		if spec.has(key):
			spec[key] = float(spec[key]) * _time_scale
