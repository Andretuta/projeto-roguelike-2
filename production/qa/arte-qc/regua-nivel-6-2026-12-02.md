# Régua do nível 6 (Salão da Meia-Noite): corrigida (Diretor de Arte, 02/12/2026)

Pedido do chefe (msg f2aaac06): o Diretor Técnico viu `--tela --nivel 6` reprovar as 8 fotos do passeio do Salão, antes e depois da correção dele ("o matiz da pedra mudou"). Fotos: `production/qa/evidence/uvquad-2026-12-01/antes-salao-tour` e `depois-salao-tour`.

## Quem estava errado: a régua. A pedra do Salão não regrediu.

- Matiz da pedra medido: **antes 293 a 295, depois 293 a 294** (as 16 fotos). A correção do Diretor Técnico não mexeu na cor.
- A imagem-alvo aprovada (`assets/art/concept/alvo_salao_interior_2688x1520.png`) mede **295** e também reprovava na régua antiga (255 a 290). Uma régua que reprova o próprio alvo está velha.
- Luz (16,4 a 18,3) e croma (22,6 a 24,9) estavam dentro da faixa; só o matiz (e o latão por foto, abaixo) reprovavam.

## O que mudei (`tools/arte_qc_niveis.json`, chave "6")

| Campo | Valor antigo | Valor novo | Motivo |
|---|---|---|---|
| `pedra_matiz` | 255 a 290 | **280 a 308** | alvo e jogo medem 293 a 295; faixa de ±13 em volta; a Casa dos Pesos (matiz 259) continua reprovando no nível 6, a régua ainda separa os níveis |
| `latao_min_pct` (por foto) | 6,0 | **4,0** | alinhada com a régua `--tela` (30/11 e 01/12): piso 4% por foto, porque vistas de borda mostram o muro de fora |
| `latao_media_min_pct` (conjunto) | não existia | **6,0** | a exigência de 6% passou a ser a média do passeio, como na `--tela` |

Código (`tools/arte_qc.py`): no modo `--nivel` passou a imprimir a média do latão do conjunto quando a regra tem `latao_media_min_pct`; `--andar` num nível sem andares agora dá uma mensagem clara em vez de `KeyError: 'andares'`. Croma (14 a 26), luz (14 a 24) e claro (2%) não mudaram.

## Resultado depois da correção

- `depois-salao-tour`: 8/8 passam, média de latão 6,85%.
- `antes-salao-tour`: 1 reprova de verdade (`01-inicio`, latão 3,9%, abaixo do piso de 4%); média 6,22%. Esse é o Salão de antes da correção do Diretor Técnico, e ela subiu o latão para 4,7%.
- Alvo do Salão no nível 6: passa.
- Controle negativo: foto da Casa dos Pesos com `--nivel 6` reprova por matiz (259 fora de 280 a 308).
- Casa dos Pesos com `--nivel 1 --andar 1` (3 fotos `depois-casa`): 3/3 passam, sem mudança.

## Não conferi
- O matiz do nível 5 (285 a 325) se sobrepõe ao novo do 6 (280 a 308) em 285 a 308; já se sobrepunha (285 a 290). Não medi fotos do nível 5 (não existem no jogo).
- Não olhei as 16 fotos uma a uma; medi.
