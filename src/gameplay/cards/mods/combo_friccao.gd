extends CombatModifier
## Fricção (combo_friccao, Pressa + Ferrugem; 4ª vaga): o intervalo entre pulsos da Ferrugem cai (de 0,50 s para
## rust_pulse_interval, 0,33 s), com o dano de cada pulso igual ao de antes (dano por pilha x pilhas x intervalo base da
## tabela do EnemyStatus). Em 4,0 s uma pilha pulsa 12 vezes (12 x 0,33 = 3,96 s, longe da borda de 4,0 s em qualquer taxa
## de quadros) em vez de 8: +50% de dano total. A carta só diz o intervalo (Hero.rust_pulse_interval); quem pulsa é o
## EnemyStatus, que já pausa na Hora Parada e segue no Parado de carta. Combo apagado (falta um naipe) não está no herói,
## então não vale. Números em cards.json.

var _interval: float = 0.0


func setup(_level: int, cfg: Dictionary) -> void:
	_interval = float(cfg.get("rust_pulse_interval", 0.0))


func rust_pulse_interval() -> float:
	return _interval
