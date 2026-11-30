# Prova: esqueleto 2D do Corda-Curta (descartável)

Feita pelo [2] Diretor Técnico em 30/11/2026, a pedido do chefe. Não é usada pelo jogo; pode ser apagada depois do ADR-0003.

- `cordacurta_rig.gd`: o Corda-Curta em `Skeleton2D` + `Bone2D`, 12 partes `Sprite2D` presas aos ossos, 6 animações no `AnimationPlayer` (parado, andar, aviso, ataque, dano, morte) nos tempos de hoje.
- `prova.gd` / `prova.tscn`: comparação lado a lado com as tiras de quadros e a medição. Os comandos estão no topo de `prova.gd`, sempre por `tools/run_hidden.py`.
- Partes: enquanto `assets/art/characters/rig/cordacurta/` não tiver `<osso>.png`, usa retângulos provisórios. Os nomes dos ossos estão em `BONES`; o pivô de cada parte vem de `rig.json` (`{"tronco": {"pivot": [x, y]}}`, em px da imagem).
- Resultado e decisão: `docs/architecture/adr-0003-animacao-esqueleto-2d.md`.
