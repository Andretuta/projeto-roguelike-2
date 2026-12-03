extends CombatModifier
## Passo Duplo (Pressa, Esquiva): mais cargas de esquiva e recarga mais curta por carga.
## Números em cards.json (charges e cooldown_per_charge, um valor por nível).

var _charges: int = 1
var _cooldown: float = 0.0


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var charges: Array = cfg.get("charges", [1])
	var cooldowns: Array = cfg.get("cooldown_per_charge", [0.0])
	_charges = int(charges[mini(index, charges.size() - 1)])
	_cooldown = float(cooldowns[mini(index, cooldowns.size() - 1)])


func modify_spec(kind: StringName, spec: Dictionary, _hero: Hero) -> void:
	if kind != Strike.KIND_DODGE:
		return
	spec["charges"] = _charges
	spec["cooldown"] = _cooldown
