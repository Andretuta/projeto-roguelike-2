extends GutTest
## Baralho das cartas (T1, 01/12/2026): nova, melhoria e troca com o nível que a regra manda,
## bônus "Na hora" limitado ao nível 3, zerar ao morrer e o mapa do cards.json (vaga e naipe).


func test_nova_entra_no_nivel_1_na_vaga_vazia() -> void:
	var deck: CardDeck = CardDeck.new()
	var result: Dictionary = deck.take(&"pressa_ataque")
	assert_eq(result["kind"], &"nova", "Regra: carta numa vaga vazia é Nova.")
	assert_eq(result["slot"], CombatModifier.SLOT_ATTACK, "Regra: a Mão Ligeira vai para a vaga Ataque.")
	assert_eq(int(result["level"]), 1, "Regra: uma carta Nova entra no nível 1.")
	assert_eq(deck.card_in(CombatModifier.SLOT_ATTACK), &"pressa_ataque", "Regra: a vaga Ataque guarda a carta.")
	assert_eq(deck.level_of(&"pressa_ataque"), 1, "Regra: o baralho diz que a carta está no nível 1.")


func test_melhoria_sobe_um_nivel() -> void:
	var deck: CardDeck = CardDeck.new()
	deck.take(&"pressa_ataque")
	var result: Dictionary = deck.take(&"pressa_ataque")
	assert_eq(result["kind"], &"melhoria", "Regra: a carta que o herói já tem é Melhoria.")
	assert_eq(int(result["level"]), 2, "Regra: Melhoria sobe 1 nível (1 -> 2).")
	assert_eq(deck.level_of(&"pressa_ataque"), 2, "Regra: o baralho guarda o nível 2.")


func test_troca_entra_no_nivel_da_que_saiu() -> void:
	var deck: CardDeck = CardDeck.new()
	deck.take(&"pressa_ataque")
	deck.take(&"pressa_ataque")  # Mão Ligeira no nível 2
	var result: Dictionary = deck.take(&"ferrugem_ataque")
	assert_eq(result["kind"], &"troca", "Regra: carta nova numa vaga ocupada por outra é Troca.")
	assert_eq(int(result["level"]), 2, "Regra: a Troca entra no nível da carta que saiu (2).")
	assert_eq(deck.card_in(CombatModifier.SLOT_ATTACK), &"ferrugem_ataque", "Regra: a carta nova ocupa a vaga.")
	assert_eq(deck.level_of(&"pressa_ataque"), 0, "Regra: a carta que saiu não fica no baralho.")


func test_bonus_na_hora_limitado_ao_nivel_3() -> void:
	var deck: CardDeck = CardDeck.new()
	var result: Dictionary = deck.take(&"eco_especial", 5)
	assert_eq(int(result["level"]), 3, "Regra: o bônus Na hora nunca passa do nível 3.")
	assert_eq(deck.level_of(&"eco_especial"), 3, "Regra: o baralho guarda no máximo o nível 3.")


func test_bonus_soma_depois_da_regra() -> void:
	var deck: CardDeck = CardDeck.new()
	var result: Dictionary = deck.take(&"pausa_especial", 1)
	assert_eq(int(result["level"]), 2, "Regra: o bônus soma ao nível que a carta teria (1 + 1 = 2).")


func test_clear_zera_as_cartas() -> void:
	var deck: CardDeck = CardDeck.new()
	deck.take(&"pressa_ataque")
	deck.take(&"pressa_esquiva")
	deck.clear()
	assert_eq(deck.card_in(CombatModifier.SLOT_ATTACK), &"", "Regra 6: morrer zera as cartas (Ataque).")
	assert_eq(deck.card_in(CombatModifier.SLOT_DODGE), &"", "Regra 6: morrer zera as cartas (Esquiva).")
	assert_eq(deck.level_of(&"pressa_ataque"), 0, "Regra 6: morrer zera os níveis.")


func test_mapa_de_vaga_e_naipe_do_json() -> void:
	assert_eq(CardFactory.slot_of(&"pressa_ataque"), CombatModifier.SLOT_ATTACK, "Dados: Mão Ligeira é da vaga ataque (attack).")
	assert_eq(CardFactory.slot_of(&"eco_especial"), CombatModifier.SLOT_SPECIAL, "Dados: Badalada Dupla é da vaga especial (special).")
	assert_eq(CardFactory.slot_of(&"pressa_esquiva"), CombatModifier.SLOT_DODGE, "Dados: Passo Duplo é da vaga esquiva (dodge).")
	assert_eq(CardFactory.suit_of(&"ferrugem_ataque"), &"ferrugem", "Dados: Lâmina Corroída é do naipe ferrugem.")
	assert_eq(CardFactory.slot_of(&"eco_ataque"), CombatModifier.SLOT_ATTACK, "Dados: Golpe em Eco é da vaga ataque (attack).")
	assert_eq(CardFactory.slot_of(&"pressa_especial"), CombatModifier.SLOT_SPECIAL, "Dados: Badalada Rápida é da vaga especial (special).")
	assert_eq(CardFactory.max_level(), 3, "Dados: o nível máximo é 3.")
	assert_eq(CardFactory.ids().size(), 12, "Dados: são 12 cartas (as 7 do Lote 1 e as 5 novas do Pacote 2: Passo em Eco, Golpe Arrastado, Instante Perfeito, Badalada Oxidante e Rastro de Ferrugem).")
	assert_eq(CardFactory.slot_of(&"nao_existe"), &"", "Dados: carta inexistente não tem vaga.")
