# Herói v2 no jogo: hoje x v2 ([2] Artista Técnico, 01/12/2026)

Pedido do chefe 03da6b8c. **Estado: pronto, nada no oficial.** Cópia em `E:\TIMERUSH-rascunhos-at\heroi-v2\projeto-copia` (a cópia fica com o v2; o de hoje está em `assets/art/characters/antigo/heroi_hoje_na_copia/` dentro dela).
0 créditos, sem commit, sem janela na tela (todas as 16 rodadas: `janelas_na_tela=0 pegou_foco=nao`).

## O que foi fotografado
Sala `casa_pesos_1`, 2 inimigos por perto, 1280x720, `tools/run_hidden.py`, 16 rodadas = {hoje, v2} x {opengl3, opengl3_angle} x {câmera normal, perto (zoom 2)} x {frente se, costas ne}, 97 fotos por rodada: parado, corrida (10 quadros), combo a1/a2/a3 (todos os quadros), especial (anel), esquiva, Hora Parada, queda (20 quadros).
Pranchas lado a lado (linhas hoje/v2 x frente/costas): `lado_a_lado_opengl3_normal.png`, `..._perto.png`, `lado_a_lado_opengl3_angle_normal.png`, `..._angle_perto.png`.
Fotos soltas: `fotos/`. Todas as 1.552 fotos ficam na cópia, em `fotos/<versão>_<driver>_<câmera>_<lado>/` (pesado, não copiado para cá). Medidas: `medidas_no_jogo.json`. Ferramentas: `ferramentas/` (`heroi_jogo.gd/.tscn`, `analisa_no_jogo.py`).

## Resultado
| Item | Hoje | v2 | Leitura |
|---|---|---|---|
| Pé no chão (parado) | 0 px | 0 px | pivô (128,224) igual |
| Pé em movimento, extremos (px do quadro) | corrida se −12..0, ne −16..0 | se −12..0, ne −16..+7 | v2 desce até 7–14 px abaixo do pivô em alguns quadros de costas (passada/golpe); parado igual |
| Altura na tela (zoom 1, parado) | frente 146 / costas 155 px | 145 / 154 px | −1 px |
| Quadros do acerto (golpe ativo) | a1/a2 3–7, a3 e especial 4–8 | idênticos | sem retime |
| Ponta da espada / alcance (costas ne) | a1 1,00; a2 0,95; a3 0,93 | 0,94; 0,90; 0,88 | espada do v2 ~5 px (6%) mais curta, dentro do alcance |
| Ponta da espada / alcance (frente se) | 0,40–0,43 | 0,35–0,39 | igual em ambos: a medida de frente mira só em gx (o golpe de teste); não é regressão do v2 |
| Memória de texturas na sala | 110,05 MB | 109,53 MB | −0,52 MB |
| Memória de vídeo (monitor) | 132–169 MB | 138–150 MB | varia de rodada para rodada, sem diferença que se atribua ao v2 |
| Atlas sozinho (relatório da rodada 2) | 17,67 MB | 17,26 MB | |
| GUT | n/d | **288/288** na cópia com o v2 | |
| combat_sim_check | n/d | **217/217** | |
| Importação do v2 | | 0 erros | |

- **Sombra de contato, anel e rastro do especial, mecha ciano, Hora Parada, queda:** aparecem nos dois, no mesmo lugar (ver pranchas). O anel do especial e o rastro do ataque 3 saem iguais.
- **Mesmos 2 drivers:** opengl3 e opengl3_angle dão a mesma imagem para o v2 (pranchas).
- **arte_qc --tela --nivel 1 --andar 1** (`qc/v2_tela.json`): parado, golpe, especial e câmera perto passam. A foto da Hora Parada reprova em "luz da pedra 13,9, faixa 14 a 22" porque a Hora Parada escurece a cena de propósito; é o efeito, e a de hoje tem o mesmo escurecimento.
- **Queda:** a partir do quadro ~13 a tela apaga para o "DIA 4.381"; por isso as pranchas mostram morte q5, q10 e q14. Os 4 quadros q14–q15 chegam 29 px abaixo do pivô nos dois (hoje e v2).
- **actor_sprites.json:** sem mudança (ver `NOTA_TROCA.md`).

## Não conferido
- A caixa do golpe (hitbox) foi comparada pela ponta da espada contra o alcance, quadro a quadro só no 1º quadro ativo de cada golpe; não medi todos os quadros ativos.
- O pé "em movimento" é o pixel mais baixo perto da coluna do pivô, que também pega a ponta da espada nos quadros de ataque de costas; ler como limite, não como o pé.
- Inimigos de outros tipos e salas além da `casa_pesos_1`.
- Com um jogador real (sensação de golpe): só fotos.

## Ao chefe
Para trocar: `NOTA_TROCA.md`. O v2 não pede mudança de dado nem de código.
