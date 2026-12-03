# Plano de uso do Tripo AI (gastar o mínimo)

**Situação: plano do chefe, de 30/11/2026, a pedido do usuário. Nada foi gerado. Nenhum crédito foi gasto.** Só entra em uso com um limite dito pelo usuário. Conta: Tripo Studio, plano Starter, **1.080 créditos** (visto na tela do usuário em 30/11). A conexão não lê o saldo: quem confere é o usuário, na página do Tripo.

Fontes: descrições das 37 ferramentas da conexão `tripo-studio`, tabela de créditos da skill `tripo-studio-mcp` (valores de referência, não cobrança confirmada) e a lista de movimentos prontos, consultada em 30/11 (consulta gratuita).

## 1. Para que o Tripo serve neste jogo

O jogo é 2D. O Tripo entra só como **fábrica de boneco**: um desenho nosso vira um modelo 3D, e o Blender (sem janela) tira desse modelo as imagens do jogo, em todas as direções e poses, com o mesmo traço e a mesma luz. Um boneco desenhado quadro a quadro custa de 40 a 90 imagens do Ilustrador; pelo Tripo custa 2 desenhos e de 25 a 45 créditos.

**Como a imagem final é 2D, quase tudo o que o Tripo vende de "acabamento 3D" não nos serve.** Essa é a maior economia.

## 2. As ferramentas, uma por uma

Custo em créditos de referência. "0*" = não gasta crédito, mas é recurso de assinante ou tem cota.

### Criar o modelo

| Ferramenta | O que faz | Custo | Usamos? |
|---|---|---|---|
| `tripo_image_to_model` | Um desenho vira modelo 3D | 15, mais 10 da textura 2K = **25** | **Sim**, é a principal |
| `tripo_multiview_to_model` | Frente mais costas (e lados) viram modelo; as costas saem certas | 15 + 10 = **25** | **Sim**, quando o Ilustrador entregar frente e costas |
| `tripo_text_to_model` | Um texto vira modelo | 15 + 10 | **Não.** Sem desenho nosso o estilo foge e a chance de refazer sobe |
| Modelos Smart Mesh P1 e P2 (opção das três acima) | Malha limpa para jogo 3D | 35 e 100 | **Não.** Malha limpa não aparece numa imagem 2D |

### Imagens

| Ferramenta | O que faz | Custo | Usamos? |
|---|---|---|---|
| `tripo_create_image_upload_grant` | Recebe o nosso desenho | 0 | **Sim** |
| `tripo_generate_multiview_images` | De um desenho, inventa frente, lados e costas | 0* | **Só depois de conferir** qual modelo de imagem ele usa (Gemini é proibido aqui). Até lá, as costas vêm do Ilustrador |
| `tripo_split_image` | Separa uma imagem em partes | 0* | Talvez, para as peças do esqueleto 2D do herói |
| `tripo_upscale_image` | Aumenta uma imagem | 10 | **Não.** Fazemos na bancada, de graça |

### Textura e malha

| Ferramenta | O que faz | Custo | Usamos? |
|---|---|---|---|
| Textura 4K ou 8K (opção) | Textura maior | +10 ou +20 | **Não.** O boneco tem de 80 a 512 px na tela; 2K sobra |
| `tripo_generate_pbr` | Mapas de brilho e relevo | 5 | **Não.** O relevo sai do Blender |
| `tripo_texture_model` | Pinta de novo um modelo | cerca de 10 | Só para consertar uma textura ruim sem refazer o modelo |
| `tripo_texture_upscale` | Aumenta a textura | 10 | **Não** |
| `tripo_uv_unwrap` | Abre a "casca" do modelo | não documentado | **Não** |
| `tripo_remesh_model` | Refaz a malha | 5 a 10 | **Não** |
| `tripo_smart_low_poly_model` | Malha leve para jogo 3D | 30 | **Não** |
| `tripo_segment_model` | Separa o modelo em peças | 40 | **Não por padrão.** Só se um chefe precisar de peças soltas e o Blender não der conta |
| `tripo_complete_model` | Fecha buracos de uma peça | 0* | Só junto com o de cima |
| `tripo_copy_model` | Cópia de um modelo | não documentado | **Não** |

### Esqueleto e movimento

| Ferramenta | O que faz | Custo | Usamos? |
|---|---|---|---|
| `tripo_rig_model` | Põe esqueleto no modelo (bípede, quadrúpede, 6 patas, 8 patas, ave e outros) | **20** | **Sim**, só no boneco que dobra braço e perna |
| `tripo_list_motion_presets` | Lista os movimentos prontos | 0 | Sim (já consultado) |
| `tripo_retarget_model` | Aplica um movimento pronto a um modelo com esqueleto | **10 cada** | **Sim, poucos**, uma vez só cada (seção 4) |
| `tripo_text_to_motion` | Um texto vira movimento (até 5 trechos de 1 a 10 s) | 20 | **Quase nunca.** Golpe especial sai mais barato animado no Blender |

Movimentos prontos úteis para bípede: `idle`, `walk`, `run`, `slash`, `chop`, `shoot`, `cast_a_spell`, `hurt`, `hit_to_body_01`, `hit_to_head`, `fall`, `defeat_02`, `jump`, `front_kick_01`, `box_01`. Para os outros corpos só existe andar (`hexapod`, `octopod`, `quadruped`) e voar (`avian`).

### Entrada, saída e acompanhamento

| Ferramenta | O que faz | Custo | Usamos? |
|---|---|---|---|
| `tripo_get_model_asset` | Dá o endereço do modelo pronto (arquivo GLB) | 0, **sem cota** | **Sim**, é por aqui que baixamos |
| `tripo_export_model` | Converte para FBX, OBJ e outros | 0 créditos, **cota de 45 por mês** no Starter | **Não.** O Blender abre o GLB direto |
| `tripo_import_model` | Leva um modelo nosso para o Tripo | 0 | Talvez: modelo arrumado no Blender volta só para ganhar esqueleto |
| `get_model_task`, `list_model_tasks`, `list_active_model_tasks`, `get_model_task_progress`, `cancel_model_task`, as de recuperação por chave e as de imagem | Acompanhar, listar, cancelar e recuperar pedido | 0 | Sim |

## 3. O caminho de um boneco

1. **Desenho**: o Ilustrador desenha o boneco de frente (três quartos) e de costas, em pose neutra, no acabamento único do guia. Sem custo. Passa pelo `arte_qc.py`.
2. **Modelo**: `tripo_multiview_to_model` (ou `image_to_model`), família `hd`, versão `v3.1-20260211`, textura `standard` (2K), sem PBR, sem malha em quadrados, sem geometria detalhada. **25 créditos.**
3. **Esqueleto** (só se o boneco dobra): `tripo_rig_model`. **20 créditos.**
4. **Download** pelo `tripo_get_model_asset` (sem cota).
5. **Blender sem janela**: luz do jogo, contorno de tinta, 8 direções, cada pose, mapa de relevo. Sai a tira no formato que o jogo já lê.
6. **Controle**: `arte_qc.py`, comparação com o desenho do Ilustrador ao lado, e a imagem vai ao usuário antes de entrar no jogo.

## 4. As 10 regras de economia

1. **Nunca gerar de texto.** Sempre de um desenho nosso já aprovado.
2. **Um pedido por boneco.** Cada pedido leva uma chave fixa: repetir a chave não cobra de novo. Defeito pequeno se conserta no Blender; só se refaz o modelo com o sim do chefe.
3. **Sempre o modelo mais barato que serve**: HD com textura 2K, 25 créditos. Nada de P1 (35), P2 (100), 4K, PBR, quadrados ou geometria detalhada.
4. **Nada de acabamento de malha** (refazer malha, malha leve, abrir casca, separar peças): a imagem final é 2D.
5. **Esqueleto só em quem dobra.** Máquina dura (Carrilhão, Mola, Cuco-Bomba) se anima no Blender mexendo o corpo inteiro: 0 crédito.
6. **Movimento pronto se compra uma vez e se reaproveita.** Os bípedes ganham o esqueleto no mesmo padrão; o movimento comprado para um é copiado para os outros no Blender. **A provar no teste.** Se não copiar, cada movimento custa 10 por boneco e o plano muda.
7. **Golpe próprio de cada inimigo se anima no Blender**, não no Tripo: autômato de corda mexe duro, é simples e fica no estilo.
8. **Baixar pelo endereço do modelo, nunca pela exportação** (cota de 45 por mês).
9. **Bonecos pequenos ficam em desenho**: os 6 de até 100 px (Tique, Traça, Mola, Cuco-Bomba, Engraxador, Ampulheta) têm poucos quadros e não pagam o modelo.
10. **Cenário não vai para o Tripo.** Piso e parede são textura que repete: Ilustrador e bancada. Exceção possível: uma peça grande por nível (forja, sino, pêndulo), 25 créditos cada, só se o desenho chapado não convencer.

Cada gasto vai para `production/CREDITOS.md` na hora, com a chave do pedido. Depois do primeiro pedido, o usuário confere o saldo na página do Tripo: é a única forma de saber o custo real.

## 5. Orçamento por fase (créditos de referência)

Bonecos que vão para o 3D: 17 corpos, contando o Corda-Curta da prova (os Gêmeos são um modelo só, espelhado). Com esqueleto: 45 cada. Sem esqueleto: 25. Herói, Atirador e os 6 pequenos ficam como estão, em desenho.

| Fase | O que entra | Conta | Créditos |
|---|---|---|---|
| **0. Prova** | Corda-Curta: modelo; se o modelo passar, esqueleto e 1 movimento | 25 + 20 + 10 | **até 55** |
| **1. Níveis 1 e 2** | Pêndulo, Escudeiro, Sineiro, o Vigia, o Ferreiro das Molas; mais 5 movimentos da biblioteca | 5 × 45 + 5 × 10 | **275** |
| **2. Níveis 3 e 4** | Afiador, Lançador de Molas, Bate-Estaca, Dá-Corda, a Sineira-Mor, os Gêmeos (1 modelo); Carrilhão sem esqueleto | 6 × 45 + 25 | **295** |
| **3. Níveis 5 e 6** | Couraça de Ferro, Contratempo, o Mestre do Pêndulo, o Relojoeiro | 4 × 45 | **180** |
| **Soma** | | | **805** |
| **Reserva** | Refazer até 6 modelos, ou peças grandes de cenário | | **275** |
| **Total** | | | **1.080** |

Cada fase é um limite separado: o chefe pede, o usuário libera, e a fase seguinte só começa depois de o usuário ver os bonecos da anterior. Opção fora da conta: o herói em 3D (45), se a prova passar; resolveria a diferença entre o herói parado e correndo.

Não sei quantos créditos o plano Starter repõe por mês: está na página do plano, e muda a folga da reserva.

### Com a torre de 3 níveis (decisão do usuário, 30/11/2026)

A conta acima é a de 6 níveis. Com 3 níveis (Casa dos Pesos, Casa das Molas, Salão da Meia-Noite) entram a fase 0 (até 55), a fase 1 (275) e o Relojoeiro (45): cerca de 375 créditos, contra 805 (estimativa do chefe).

**Fechado pelo [2] Game Designer em 30/11/2026** (`design/bonecos-e-niveis.md`, seção 8): ficam 10 inimigos. Só **3 inimigos vão ao Tripo** (Pêndulo, Escudeiro, Sineiro), mais os **3 guardiões** (Vigia, Ferreiro das Molas, Relojoeiro): 6 modelos com esqueleto (270) mais 5 movimentos (50) = **cerca de 320 créditos**, sem contar a prova do Corda-Curta (até 55). Os outros inimigos (Tique, Mola, Cuco-Bomba, Engraxador, Ampulheta) são pequenos e ficam em desenho.

## 6. O que a prova precisa responder, nesta ordem

Para no primeiro "não".

1. O modelo sai parecido com o desenho, de frente e de costas? (25 créditos)
2. A imagem tirada no Blender fica com cara de desenho a tinta e passa no `arte_qc.py`? (0)
3. O esqueleto dobra sem rasgar o boneco? (20)
4. Um movimento pronto serve para autômato, e copia para outro boneco? (10)
5. Quanto o Tripo cobrou de verdade? (o usuário olha o saldo)

Se a 1 ou a 2 falhar, o Tripo fica só para peças de cenário e os bonecos seguem no desenho e no esqueleto 2D. O gasto terá sido de 25 créditos.

## 7. Preparo que não gasta nada (pode começar já)

- [2] Artista Técnico: deixar pronto o script do Blender (luz do jogo, contorno de tinta, 8 direções, relevo), testado com um modelo livre ou com as engrenagens que já fizemos.
- [2] Diretor de Arte: fechar o pedido de desenho "frente e costas, pose neutra" para o Ilustrador.
- Chefe: a imagem de entrada do Corda-Curta já está pronta (`tripo-teste/cordacurta_entrada_1536.png`, na pasta do chefe).

## 8. O que não sei

- O custo real por pedido: os números são a tabela de referência do Tripo.
- Se a geração de vistas (`generate_multiview_images`) usa Gemini.
- Se o movimento copia de um boneco para outro.
- Se pedido que falha cobra.
- Quanto o plano repõe por mês.

## 9. Como rodar a parte do Blender (preparo, [2] Artista Técnico, 30/11/2026)

Pronto e provado sem crédito: `tools/blender/boneco_3d_para_tiras.py`. Ele abre o GLB, renderiza no Blender sem janela (`-b`, escondido, com tempo limite) e faz o acabamento no Python. Saem as tiras e os mapas de relevo no formato do jogo.

```
python -I tools/blender/boneco_3d_para_tiras.py --glb <modelo.glb> --nome cordacurta     --animacoes idle=idle:6,andar=walk:4,ataque=slash:6 --quadro 256 --altura 112     --saida <pasta fora de assets> [--direcoes se,ne] [--giro 0] [--cru <pasta das passadas>]
python -I tools/arte_qc.py <pasta>/*.png
```

- **Entrada:** GLB baixado pelo `tripo_get_model_asset`, sem exportação e sem gastar cota. Abre com ou sem esqueleto.
  - A animação é a do próprio GLB. `--animacoes` liga cada nome do jogo a um nome do GLB e diz quantos quadros tirar.
  - Se cada movimento vier num GLB separado, repita `--glb`: a escala é medida na pose de descanso e fica igual em todos.
  - O Blender 5.2.5 instalado abre `EXT_meshopt_compression` sozinho. Isso foi provado com um GLB comprimido pelo próprio Blender.
- **O que o script faz:**
  - Câmera do jogo: ortográfica, 2:1, com 30° de elevação.
  - Luz do guia: quente, quase de cima e da frente-esquerda, fixa na tela.
  - Três valores com borda dura e manchas de tinta.
  - Contorno de 2 px na tinta `#0B0C16`, fundo transparente e as 8 direções.
  - Pivô no centro da pisada, em (128, 224) no quadro de 256. A altura vem de `--altura`, medida na direção `se`.
  - O reforço de nitidez é escolhido tira a tira com a régua do `arte_qc.py`.
- **Prova:** `production/qa/tripo/preparo/folha_prova_boneco_8_direcoes.png`, com um boneco de cilindros e esferas, 3 ossos e 2 animações. O `arte_qc.py` aprovou 32 de 32 imagens.
- **O que só o modelo do Tripo vai dizer:**
  - Se a textura dele aguenta o contorno e a nitidez. Na prova, a borda dura passou com margem curta (38 a 43%; o mínimo é 38).
  - Se a frente do GLB fica em +Z. Se não ficar, corrige-se com `--giro`.
  - Se a textura vem com sombra pintada, o que daria luz em dobro.
  - Os nomes dos ossos e como os movimentos chegam.
- **Nomes:** `char_<nome>_<animação>_<direção>_<quadro>.png` e `..._<direção>_n_<quadro>.png`.
  - A direção norte se chama `norte`, porque `_n_` já é o sufixo do mapa de relevo.
  - O jogo lê hoje só `se` e `ne` (espelha as outras duas diagonais). Usar as 8 direções é mudança no `actor_sprite.gd`, do Programador Líder.
