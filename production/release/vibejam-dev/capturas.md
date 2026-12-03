# Vibe Jam (TIMERUSH): capa e 6 capturas

Dono: [2] Diretor de Arte · 01/12/2026 · pedido do chefe (msg 28be792e). Sem gasto de créditos. Nada publicado nem enviado.

## Capas (1280x720, até 3 MB)

**01/12: o usuário reprovou as duas capas montadas.** O chefe gera a capa ilustrada no Higgsfield; estas ficam guardadas como estão. Lição: capa é ilustração inteira, com luz e profundidade, não boneco colado sobre cenário.

| Arquivo | O que é | Tamanho |
|---|---|---|
| `capa/capa_A_arte-alvo_1280x720.png` | **Recomendada.** Imagem-alvo do Salão (corte sem a porta de madeira da esquerda) como fundo, herói grande no mostrador com o anel de ciano da Badalada, título TIMERUSH em Cinzel Bold ouro | 1,5 MB |
| `capa/capa_B_jogo_1280x720.png` | Captura real do jogo (herói no mostrador, Corda-Curta em volta), sem HUD (corte), título TIMERUSH | 1,2 MB |
| `capa/capa_*_teste_320x180.png` | Versão reduzida de teste da lista de jogos | 0,1 MB |

Montadas por `tools/capa_vibejam.py` (nada gerado; imagem-alvo + arte do herói + fonte Cinzel). Título lê em 320x180 nas duas. A é bem mais forte que B (herói grande, cor, o mostrador no centro). O texto é só o nome, sem frase.

## As 6 capturas (1920x1080) — **revisado em 01/12: o jogo do jam é só o nível 1 (Casa dos Pesos); o Salão não aparece**

Primeira lista (com Salão) vale só como rascunho de enquadramento; **as finais são todas da Casa dos Pesos (`casa_pesos_1`, kit `n1`) e saem depois da fonte nova dos números.** Rascunhos em `capturas-rascunho/`. Cada linha diz o enquadramento da foto final (robô: `--autoplay=casa` com `--room=casa_pesos_1` **depois do segundo `--`**, `--hd`, pasta nova).

| # | Tema | Hoje | Enquadramento exato da foto final |
|---|---|---|---|
| 1 | Luta na Casa dos Pesos | rascunho: `capturas-rascunho/3-casa-dos-pesos.png` (fonte `production/qa/evidence/hud-numeros-n1/03-luta.png`) | herói no centro (960 ± 150, 540 ± 100) golpeando um Corda-Curta, 2 a 3 inimigos de 2 tipos visíveis (Corda-Curta + Atirador), 1 peso grande e a pilha de corda à vista, nenhum pilar a menos de 120 px do herói |
| 2 | Badalada | **falta** | 0,15 a 0,30 s depois do clique direito: anel de ciano inteiro, 2 a 3 inimigos dentro, herói no centro, **sem pilar a menos de 160 px**, HUD com "BADALADA 4,0 s" e a Esquiva, sem cunha vermelha na frente do herói |
| 3 | Os pesos | **falta** | câmera junto da parede do fundo: dois ou três contrapesos grandes pendurados por corrente, janela alta e lanterna fria atrás, herói correndo na frente; os pesos **sem tocar o chão** |
| 4 | Subida de elevador | rascunho: `capturas-rascunho/4-subida-de-elevador.png` ("Subindo para o andar 2", placa II) | o mesmo quadro da foto `10-subida-poco` do robô: herói em pé no elevador, correntes e placa à vista. O poço não é do Salão |
| 5 | Casa dos Pesos, vista aberta | `n1/jogo/01-sala-vazia.png` (sem inimigos) como base | sala inteira com os 3 pilares, os pesos e o mostrador do piso, herói parado perto do centro; sem a parede de riscos |
| 6 | Escolha de carta | **falta (a tela ainda não existe)** | quando a tela de oferta estiver no jogo: as 3 cartas lado a lado, sem texto de fala; é a foto que mostra que é um roguelike. Se não ficar pronta, a 6ª é a luta na sala 2 com o bando de Tique |

**Não usar:** a foto 02 da Casa dos Pesos (parede de riscos): em grupos de 5 pode sair uma contagem de treze. Nenhuma foto com o Salão, nem com a porta de madeira.

## "Proibido mostrar" (`design/narrativa.md`, linha 112 em diante): conferido

- **XIII, treze, data, dia 1, luz do dia:** nas duas capas e nas 6 capturas não há. O mostrador do piso tem só I a XII (contei nas capas e nas capturas 1, 5 e 6). A bandeira da captura 5 tem um relógio sem número. A tela das capturas 4 e 6 diz "andar 2", "Tempo: 28,4 s" e "Vida perdida", nada de dia. Só a noite azul nas janelas.
- **Porta (nota antiga; o Salão não está no jam, pergunta adiada para depois do jam):** **atenção.** O Salão do jogo mostra uma **porta de madeira em arco com engrenagem** na parede do fundo (as câmeras 6 e 7 do passeio, e o canto esquerdo da imagem-alvo). A história diz que "a porta" no jam é só a da décima terceira hora. Evitei a porta nas capas (a capa A corta a imagem-alvo à direita dela; a B corta a captura abaixo da parede) e nas 6 capturas (nenhuma é das câmeras 6 e 7). Isso é uma **pergunta para o Diretor de Narrativa**: a porta de madeira do Salão pode ficar à vista no jogo? Se não, é troca de peça no kit, e eu faço a lista.
- **Texto e marcas de terceiros:** só TIMERUSH, Cinzel (OFL); sem logo nem personagem de terceiro. Os "lugares guardados" (Sinos, Oficina, Pêndulo) e o Vigia não aparecem.
- **Contorno de porta na parede lisa:** não há parede lisa nem fresta nas imagens.

## Controle de qualidade (`tools/arte_qc.py`)

- Capturas 1, 5 e 6: `--tela`, passam. Captura 3: `--tela --nivel 1 --andar 1`, passa. Captura 4 (a subida): reprova luz (5,8) e latão (3,9%): é o poço escuro, a régua é de sala; é esperado e fica registrado. As outras 7 fotos do passeio dão média de latão 7,2%.
- Capas: o modo que cabe é `--tela --com-hud` (a régua de tela com a imagem inteira). A: luz 12,4, latão 8,4%, croma 13,5; B: luz 10,4, latão 5,9%. As duas "reprovam" a luz mínima de 14 porque a capa leva faixa escura e vinheta de propósito (para o título ler). Não são telas do jogo e não mexi na régua. Com `--nivel 6`, A também passa de 2% de claro (2,2%: é o casaco marfim do herói, grande na capa).

## O que não conferi

- As capturas finais ainda não existem (esperam a fonte nova dos números). Vi os rascunhos, não a foto final.
- Não vi as capas na lista real do vibejam.dev, só a versão reduzida a 320x180.
- Não conferi o peso exigido na tela de cadastro além dos 3 MB (as duas têm menos de 1,6 MB).
- Rodadas de teste gravadas em pastas novas: `rodada-01-fight/`, `rodada-02-heroi/`, `rodada-03-passeio/`, `rodada-04-casa/` (esta saiu com a sala padrão, porque o argumento `--room` foi para o lugar errado; não uso). Nenhuma janela apareceu na tela do usuário (`janelas_na_tela=0`).
