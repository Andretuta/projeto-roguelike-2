extends CombatModifier
## Combo de teste (tests/unit/test_combo_slot.gd): não faz nada. Só existe para a CardFactory montar "um combo"
## enquanto os combos de verdade (cards/mods/combo_*.gd, do Programador de Gameplay) não estão nos dados.

var level: int = 0


func setup(new_level: int, _cfg: Dictionary) -> void:
	level = new_level
