# Teste do jogo no navegador (rodada 1)

Autor: [2] Release Manager · pedido do chefe, 30/11/2026 (noite)
Resultado: **roda no navegador.** Entrada, salão com o herói, luta e tiro funcionam nas capturas. Não foi testado o som, a tela cheia, salvar, nem a sala 1 (`casa_pesos_1`).

## O que foi feito

- Exportação Web nova (modelo sem threads) na cópia de rascunho, fora do projeto: `web-export\round2\full\`. O projeto não mudou; ainda não há `export_presets.cfg` nele.
- Servidor local só em `127.0.0.1:8765`, Python, fechado ao final (porta confirmada fechada).
- Navegador: **Microsoft Edge, modo sem janela (`headless`)**, pelo Playwright já instalado. Nenhuma instalação nova, nenhuma conta, nada enviado.
- Script: `C:\Users\andre\OpenBot\Agents\agent-72131a7b-edf6-4f0d-8812-99b7951f1d3f\web-test\teste_navegador.py` (fora do projeto).
- Capturas em `production\release\web-teste\`: `01-tela-inicial.png`, `02-salao-com-heroi.png`, `03-luta.png`. Medidas e console completo em `production\release\web-teste\resultados.json`.

## Números

| Medida | Resultado |
|---|---|
| Página carregada (local) | 0,9 s |
| Motor da Godot iniciou | 1,6 s |
| Renderizador pronto (primeira tela útil) | **4,7 s** (local, sem rede) |
| Quadros por segundo, parado | 163 |
| Quadros por segundo, andando | 157 |
| Quadros por segundo, luta | 153 |
| Memória do JavaScript, início / luta | 123 MB / 137 MB (não inclui a memória do wasm) |
| Renderizador do navegador | **Placa de vídeo real**: NVIDIA RTX 3060, via ANGLE (Direct3D 11), WebGL 2.0. Não é desenho por software. |

Os quadros por segundo valem para esta placa, não para celular ou notebook fraco.

## Tamanho (a partir da build de hoje)

| Arquivo | Bruto | gzip | brotli |
|---|---|---|---|
| `index.wasm` (motor) | 39,5 MB | 10,1 MB | 6,9 MB |
| `index.pck` (jogo e arte), completo | 78,3 MB | 65,1 MB | 61,1 MB |
| **Total completo** | **~118 MB** | **~75 MB** | **~68 MB** |
| `index.pck`, corte (sem `*_tile_*`) | 39,8 MB | 30,8 MB | 29,8 MB |
| **Total corte** | **~79 MB** | **~41 MB** | **~37 MB** |

Abrir em 20 Mb/s (2,5 MB/s), só download, com compressão:
- Completo: ~27 s (brotli) a ~30 s (gzip), antes de a tela aparecer.
- Corte: ~15 s (brotli) a ~16 s (gzip).

Atenção: o corte **tira peças de arte que o código usa** (`room_kit.gd` monta as paredes e pisos pelo nome). Por isso o corte **não foi testado no navegador** e não é uma build jogável. O número serve só como medida.

Os números da nota antiga (`vibejam-viabilidade.md`) estão desatualizados: a arte cresceu desde então.

## O que conferi nas capturas

- Tela inicial: barra de vida, badalada, andar, texto de comandos na parte de baixo; inimigos, herói e cenário aparecem.
- Salão com herói: herói anda, luz e sombra aparecem, inimigos próximos.
- Luta: herói ataca; a vida caiu de 100 para 93, então o dano chega.

## Avisos do console (o que precisa de correção ou de conferência)

- **WebGL: 128 avisos de `bufferSubData: no buffer` e `bindBuffer: element array buffers can not be bound to a different target`**, e depois o navegador parou de mostrar erros ("too many errors"). Isso aparece no motor Godot com o renderizador Compatibility, em WebGL. O jogo continua desenhando, mas **pode esconder um problema real de desenho**. Precisa de investigação pelo [2] Programador Líder ou pelo [2] Diretor Técnico (é engine). Eu não consegui dizer a causa.
- **Áudio: 5 avisos "AudioContext was not allowed to start"**. É o comportamento normal do navegador: o som só começa depois de um clique. Não verifiquei se o som toca depois do clique, nem se algum som falha ao carregar.
- Nenhum erro de página e nenhuma falha de rede.

## O que não consegui conferir

- **Som:** não confirmei que toca depois do clique.
- **Sala 1 (`casa_pesos_1`):** no navegador a build abre o jogo padrão (andar 1). Para testar a sala 1 precisa de uma build de rascunho com `tower.start_room` apontando para ela. Não fiz.
- **Letras novas:** a tela mostra o texto, mas não comparei a fonte com a de referência.
- **Teclado e mouse:** WASD, clique e espaço responderam. Tela cheia e teclas da pausa não foram testados.
- **Salvar dados:** não testado.
- **Shaders:** as capturas mostram iluminação e sombras, mas não comparei cada um dos sete shaders.
- **Celular:** não testado.

## O que falta para virar um link que o usuário abre

1. **Onde hospedar** (opções, sem contratar nada): GitHub Pages (grátis, arquivos estáticos; o limite de tamanho é de 1 GB por site, e o nosso pacote cabe), Itch.io (grátis, aceita HTML5; tem regra própria de tamanho), ou um servidor próprio/serviço pago. Escolha e conta são do usuário.
2. **O que o servidor precisa enviar:** compressão **brotli ou gzip** para `.wasm` e `.pck` (sem isso, o download fica no tamanho bruto, ~118 MB); tipo `application/wasm` para o `.wasm`; HTTPS (o navegador exige fora de `localhost`).
3. **Tempo estimado a 20 Mb/s:** ~27 s para a tela aparecer na build completa. Abaixo de 30 s mas longe da regra "sem carregamento pesado" (`vibejam-viabilidade.md`).

## Limpeza

- Servidor local fechado; porta 8765 fechada; nenhum processo do Edge ficou aberto.
- Não há arquivo temporário novo dentro do projeto, além das capturas e deste relatório. A cópia de rascunho e a pasta `web-export\` ficam fora do repositório.
