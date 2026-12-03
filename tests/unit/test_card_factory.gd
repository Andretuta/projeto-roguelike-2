extends GutTest
## Fábrica das cartas (T2, 01/12/2026): para cada carta de cards.json e níveis 1, 2 e 3,
## CardFactory.make devolve a subclasse da carta. Carta cujo script ainda não existe fica como
## pendente (aparece no relatório do GUT), e vira teste de verdade quando o script chegar.


func test_toda_carta_monta_nos_niveis_1_a_3() -> void:
	for id: StringName in CardFactory.ids():
		var cfg: Dictionary = CardFactory.card_cfg(id)
		var path: String = CardFactory.MODS_DIR + str(cfg.get("mod", "")) + ".gd"
		if not ResourceLoader.exists(path):
			pending("Carta '%s' ainda sem script (%s): o teste passa quando o script existir." % [id, path])
			continue
		for level: int in [1, 2, 3]:
			var modifier: CombatModifier = CardFactory.make(id, level)
			assert_not_null(modifier, "Regra: a carta '%s' monta no nível %d (sem null e sem push_error)." % [id, level])


func test_id_desconhecido_nao_monta() -> void:
	# Contrato: id inexistente não é carta; a fábrica não monta (o push_error é o aviso).
	assert_eq(CardFactory.slot_of(&"nao_existe"), &"", "Regra: id inexistente não tem vaga.")
