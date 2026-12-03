# Tique SE r3 ? brutos com guia, 02/12/2026

Estado: candidatas para visto do Diretor de Arte; nenhuma tira final foi criada.

Seis folhas RGB, 1536?1024, grade 3?2 de c?lulas 512?512. Ocupa??o verificada: idle 4, andar 6, aviso 4, ataque 6, dano 2, morte 6. As c?lulas restantes est?o vazias. Todas opacas (alfa 255). Nenhuma c?lula ocupada ? id?ntica pixel a pixel a outra da mesma anima??o; isso n?o comprova movimento correto.

## Inspe??o visual

- Idle: quatro poses distintas ap?s segunda candidata. Chave oscila, casco sobe e desce. Limite inferior das figuras: y=447,447,447,445 (caixa por limiar, n?o contato anat?mico do p?).
- Andar: patas mudam entre os seis quadros; a altern?ncia exata dos dois trios n?o ficou comprovada. Corpo/cabe?a inclinam e variam; ainda precisa de visto de anatomia e passada.
- Aviso: quatro fases leg?veis, vermelho nos olhos; chave cinza da primeira candidata foi corrigida para lat?o na segunda.
- Ataque: q1?q2 preparo, q3?q4 esticados no bote, q5?q6 recupera??o. Figura chega a x=496 em c?lulas de 512 (16px de margem direita). N?o foi medido o deslocamento da mordida no jogo.
- Dano: duas rea??es distintas, por?m a figura muda de inclina??o e a linha inferior varia 18px; n?o ? uma tira alinhada.
- Morte: sequ?ncia de tombamento e recolhimento; olhos apagados, mas h? uma lente ?mbar residual em q2.
- Cores/estilo: chave de lat?o nas seis candidatas selecionadas; nenhum vermelho vis?vel fora de aviso/ataque. Casco ainda tem aspecto dourado e manchas claras, e o acabamento segue mais limpo que o Corda-Curta. N?o declaro a paleta exata nem tr?s tons por superf?cie aprovados.
- Anatomia: seis patas foram pedidas, mas v?rias ficam ocultas e n?o h? prova de seis patas consistentes em cada pose. Guias vieram de modelo com mais ap?ndices; s? as poses foram usadas.

## arte_qc nos arquivos brutos

Resultado literal: 0 de 6 passam. O programa foi executado sem editar, recortar ou reduzir as imagens. Os crit?rios s?o das tiras finais: estes brutos n?o t?m tamanho no nome nem alfa, e o fundo claro participa das medidas. Contorno e fechamento n?o foram medidos (null). As medidas abaixo n?o equivalem ao QC de um sprite acabado.

| Anima??o | Nitidez bruta | Borda dura (%) | Degrad? (%) | Preto puro na tinta (%) |
|---|---:|---:|---:|---:|
| idle | 97.5 | 4.7 | 6.0 | 1.6 |
| andar | 131.3 | 6.7 | 10.3 | 0.0 |
| aviso | 100.2 | 5.0 | 6.7 | 1.3 |
| ataque | 155.1 | 6.7 | 8.6 | 1.5 |
| dano | 45.7 | 2.4 | 3.3 | 0.7 |
| morte | 116.9 | 5.8 | 7.4 | 0.7 |

Falhas em todas: nome sem tamanho, borda dura abaixo de 38%, nitidez abaixo de 1300. N?o foi feita prepara??o de alfa nem redu??o: o bruto ? preservado conforme a habilidade de produ??o. O Acabador s? inicia ap?s o visto do Diretor de Arte.

## Arquivos

- Brutos: `assets/art/concept/brutos-ilustrador/char_tique_<idle|andar|aviso|ataque|dano|morte>_se_r3.png`.
- Primeiras candidatas de idle e aviso preservadas com `_candidata1`; andar anterior sem guia em `antigo/tique_r3_sem_guia_2026-12-02/`.
- Medidas: `production/qa/tique-2d-r3/medidas_brutos.json`.
- QC literal: `production/qa/tique-2d-r3/qc-brutos/arte_qc.json`.
- Guias: `production/qa/tripo-inimigos/tique/guias-2d/`.
- 8 gera??es nesta retomada; GPT Image nativo, 0 cr?ditos, registradas em `production/CREDITOS.md`.

Sem altera??o no jogo, sem retoque ou redu??o dos brutos.
