# Vibe Jam: viabilidade do jogo no navegador (medição, sem publicar nada)

Autor: [2] Release Manager · pedido do chefe (CHEFAO COPIAS), 30/11/2026
Status: medido e conferido. Nada foi publicado, enviado, inscrito nem criado conta. Nenhum arquivo do projeto foi alterado.

## 1. Regras conferidas na fonte

Fonte: https://vibejam.com/ (home, seção "RULES & INFO"), lida em 30/11/2026. A página não mostra data própria; o contador mostra o prazo de 2026. https://vibejam.com/rules devolveu 404.

Texto das regras de 2026 (citação da home):
- Jogo novo: "Only NEW games created during the jam period will be accepted. Do not submit games that existed prior to April 1, 2026."
- Navegador: "accessible on web without any login or signup and free-to-play (preferably its own domain or subdomain)."
- Carregamento: "NO loading screens and heavy downloads (!!!)". **Não há número de MB na regra.**
- Código de IA: "At least 90% of the code has to be written by AI."
- Trecho do jam: "Add the JS snippet" (script `widget.js` do vibejam.com). "games without it are disqualified". Também exige um único domínio para contar a entrada.
- Inscrição: "One entry per person".
- Prazo de 2026: 1 de maio de 2026, 13:37 UTC.

Fonte secundária: https://www.summerengine.com/blog/cursor-vibe-jam-2026-guide (data de metadado: 06/06/2026). Repete as regras e diz que 2027 é "a safe bet", sem anúncio nem fonte.

**2027:** não há regra, data de inscrição nem anúncio publicado. A home só tem o convite "Sponsor next year's Vibe Jam (April 2027)".

**O que o resumo estava errado (`design/historia-vibejam.md`, seção 8):**
1. O corte não é "início do jam" em abstrato: a regra cita **1º de abril de 2026** como data limite para jogo já existente. Para 2027 não há data; o equivalente seria o início do jam.
2. "Quase instantâneo" não aparece no texto lido. A regra é "NO loading screens and heavy downloads", sem limite numérico.
3. Faltava a exigência de **um único domínio** e de **o trecho JS ficar no jogo** (sem ele, desqualifica).

## 2. Exportação Web (feita só em cópia de rascunho)

- Godot 4.7.2 (`4.7.2.stable.official.ed1daf0bf`) com os modelos de exportação Web já instalados em `%APPDATA%\Godot\export_templates\4.7.2.stable`. Não baixei nada.
- Modelo usado: **sem threads** (`web_nothreads_release.zip`), que não exige cabeçalhos de isolamento de origem.
- Projeto **não tem `export_presets.cfg`**. Criei o preset "Web" e um preset de teste "Web-corte" **só na cópia de rascunho**: `C:\Users\andre\OpenBot\Agents\agent-72131a7b-edf6-4f0d-8812-99b7951f1d3f\web-draft\projeto\`. O projeto real não mudou.
- Saída (fora do repositório): `C:\Users\andre\OpenBot\Agents\agent-72131a7b-edf6-4f0d-8812-99b7951f1d3f\web-export\full\` e `...\web-export\corte\`.
- Comando: `Godot_v4.7.2-stable_win64_console.exe --headless --path <rascunho> --export-release "Web"`. Sem janela; 15 s por exportação.
- A cópia excluiu `.git` e `production/` (1,8 GB de evidências e ferramentas). Não são recursos do jogo, mas se o `production/` real for importado, o pacote pode ficar maior que o medido.

## 3. Medidas

| Arquivo | Bruto | gzip | brotli |
|---|---|---|---|
| `index.wasm` (motor Godot) | 39,5 MB | 10,1 MB | 6,9 MB |
| `index.pck` (jogo e arte), completo | 65,9 MB | 54,8 MB | 52,2 MB |
| `index.js` | 0,28 MB | 0,07 MB | 0,06 MB |
| **Total que o navegador baixa, completo** | **105,7 MB** | **65,0 MB** | **59,2 MB** |
| `index.pck`, preset de corte | 37,7 MB | 29,0 MB | 28,0 MB |
| **Total, corte** | **77,5 MB** | **39,2 MB** | **35,0 MB** |

Peso do pck por pasta (estimativa pelo tamanho dos arquivos importados em `.godot/imported`; cobre cerca de 33 dos 66 MB; o resto não foi atribuído):
- `assets/art/environment` ~17,8 MB (peças de parede e piso; é a maior parte)
- `assets/art/concept` ~7,0 MB (desenhos de referência, não são usados no jogo)
- `assets/art/characters` ~4,5 MB
- `assets/audio/music` ~1,8 MB, `sfx` ~0,9 MB, `amb` ~0,6 MB
- `assets/art/ui` ~0,8 MB

Tempo até a primeira tela, em 20 Mb/s (2,5 MB/s), só download, sem contar compilação do wasm nem o servidor:
- Completo, brotli: ~24 s; gzip: ~26 s
- Corte, brotli: ~14 s; gzip: ~16 s

O wasm (39,5 MB bruto) é o motor. Ele é um custo fixo de qualquer jogo Godot na Web.

## 4. O que não funciona ou não foi testado na Web

- **Threads:** o modelo sem threads foi usado. `tower_run.gd:414` usa `load_threaded_get_status`; no navegador sem threads o carregamento vira síncrono. Não quebra, mas pode travar o quadro na troca de sala. Não testado.
- **Shaders:** oito shaders de canvas em `src/shaders/`, no renderer Compatibility. Devem rodar em WebGL2. **Não testado.**
- **Áudio:** `wav` e `oggvorbisstr` (47 arquivos). Web exige interação do usuário antes do primeiro som. Não testado.
- **Gravação de dados:** `FileAccess`/`DirAccess` em `game_data.gd`, `main.gd`, `room_kit.gd`, `combat_room.gd`. No navegador é arquivo virtual, sem disco. Não testado.
- **Não rodei o jogo no navegador.** Não abri janela nem browser no PC do usuário. Falta um teste visual numa página de rascunho; eu peço o que for preciso.
- **Estado do jogo:** `scenes/main.tscn` é um aviso provisório. A única sala jogável é `combat_room`. O resultado de tamanho vale para o projeto como está hoje, com uma sala, e cresce com as salas novas.

## 5. Cortes possíveis (estimativa; só o primeiro foi medido)

| Corte | Economia estimada | Situação |
|---|---|---|
| Tirar `assets/art/concept` do pacote | ~7 MB no pck bruto (medido junto com o item abaixo) | Seguro: o código não carrega esses arquivos |
| Tirar as peças `*_tile_*` de `environment` | ~18 MB no pck bruto (medido junto) | **Não seguro:** `room_kit.gd` monta as peças pelo nome (`parede_tile_*`, `piso_tile*`). Tirar quebra o visual |
| Tela de título ser a própria sala | Não reduz tamanho; tira 1 tela | Só ajuda a percepção de entrada |
| Carregar a sala 2 e 3 depois da primeira | Reduz o pck inicial em peças não usadas nas salas 2 e 3 | Não medido: as salas 2 e 3 ainda não existem |
| Texturas menores ou compressão lossy (WebP) no importador | Não medido | Precisa mexer em import; pode mudar o look da arte |
| Apenas o wasm que o jogo usa (build customizada do motor) | Não estimado | Fora de escopo para o [2] Release Manager |

Corte medido com o preset "Web-corte" (exclui `concept/*` e `environment/*_tile_*`) dá 37,7 MB de pck. Ele serve como medida de tamanho, **não como build jogável**.

## 6. Risco da regra "jogo novo feito durante o jam" (só o que a regra diz)

- A regra de 2026 exclui jogo que "existed prior to April 1, 2026", ou seja, que existia antes do início do jam.
- O projeto foi criado em 29/11/2026 (conceito em `design/game-brief.md`; repositório com commits de 30/11/2026).
- Se a regra de 2027 for igual e o jam começar em abril de 2027, **este jogo já existe antes do início**, e pela regra de 2026 seria recusado.
- A regra não diz nada sobre começar só com ideia, sobre protótipo, nem sobre código reaproveitado. Isso fica por conta da organização.
- Risco: **alto**, se a regra se repetir. Não há regra de 2027 publicada, então o risco é de suposição. A decisão é do usuário (via chefe).

## 7. O que falta para o usuário decidir ou para o próximo passo

1. Decidir se o alvo é o Vibe Jam (regra de 2027 ainda não existe).
2. Se for: teste de navegador com a build de rascunho (eu peço o que for preciso).
3. Corte de arte para o pacote de navegador: escolher entre tirar o `concept/`, reduzir texturas ou aceitar o peso atual.
4. Nenhum preset Web foi adicionado ao projeto. Se quiserem, eu crio `export_presets.cfg` com o nome "Web" e aviso.
