# Vibe Jam Dezembro 2026 (vibejam.dev): envio do navegador

Autor: [2] Release Manager · pedido do chefe (CHEFAO COPIAS), 01/12/2026
Estado: **pacote pronto e testado sem janela; nada publicado, enviado, pago nem criado conta.** O envio é do usuário.

## 1. O que está pronto

- **Pacote para o itch.io:** `build/itch-vibejam/torre-das-horas-navegador.zip` (53,1 MB zipado; 93,8 MB extraído). Tem `index.html` na raiz, como o itch exige.
- Pasta do mesmo pacote, sem zip, para conferência: `build/itch-vibejam/pasta/`.
- Preset "Web" no projeto (`export_presets.cfg`, novo). Ele exporta sem threads, com o SDK do VibeJam no `<head>` (ID `vj_c65dedad3d61`) e **sem a pasta `antigo/`** (ver 4). Pasta de saída `build/web-vibejam`; `build/` já está no `.gitignore`.
- Nome: o título dentro do jogo ainda é **"Torre das Horas"** (`project.godot`). O cadastro usa "TIMERUSH". Trocar o nome do jogo é decisão do usuário; não mexi.

## 2. Regras conferidas (fonte: vibejam.dev, lidas em 01/12/2026)

Li `https://vibejam.dev/regras` (versão 1.5) e `https://vibejam.dev/sdk` pelo navegador interno, com a página carregada. O resumo do chefe estava certo nos pontos principais. Pontos que faltavam ou que pesam:

- **Taxa de inscrição:** Pix, **R$ 30** nas 50 primeiras inscrições pagas da temporada, R$ 60 nas 50 seguintes, R$ 120 depois. Paga uma vez por jogo. Quem paga é o usuário; nós não pagamos.
- **"Feito durante a temporada":** "O desenvolvimento começa na abertura das inscrições. [...] Projetos antigos repaginados não valem." **Risco:** o projeto começou em 29/11/2026, antes da abertura (01/12). Pela letra da regra, isso pode ser recusado. Não decidimos isso; é do usuário.
- **Login VibeJam obrigatório** no navegador: uma linha no `<head>`, como o chefe disse. Inclusive, o SDK avisa: "Integração ainda não detectada" aparece se o script não estiver no HTML publicado.
- **Carregamento:** "Mostre uma tela de carregamento se o jogo demorar mais de alguns segundos." Ver item 5.
- **Até 2 jogos por conta** por temporada; **uma pessoa = uma conta**.
- **Datas (01/12 a 21/12; votação até 31/12):** não confirmei na página da temporada. Vêm do resumo do chefe, não verificadas por mim.
- **Recusa e troca de link:** "Depois da aprovação, trocar o link manda o jogo de volta para revisão." Escolha o link final antes de enviar.

## 3. Hospedagem: itch.io (escolhida pelo usuário)

Limites do itch para projeto HTML5, lidos em `https://itch.io/docs/creators/html5` em 01/12/2026:
- O zip precisa ter `index.html` (e os nomes diferenciam maiúsculas). **Nosso pacote cumpre.**
- No máximo **1.000 arquivos** extraídos. **Nosso pacote: 9 arquivos.**
- Tamanho extraído total até **500 MB**. **Nosso pacote: 94 MB.**
- Um arquivo, no máximo **200 MB**. **Nosso maior arquivo: 58,5 MB** (`index.pck`).
- Caminho de arquivo até 240 caracteres. **Nosso pacote: arquivos na raiz.**
- Compressão: o itch aplica **gzip automaticamente** em html, js, css, svg, wasm, wav, glb e pck, se forem enviados sem compactar. **Nosso pacote é enviado sem compactar**, então o itch comprime. Não precisamos cuidar disso.
- Outros formatos de arquivo: o itch só aceita zip.

Por que não GitHub Pages ou Cloudflare: o chefe deixou de exigir. Só para registro: o limite da Cloudflare Pages é **25 MiB por arquivo** (`https://developers.cloudflare.com/pages/platform/limits/`, lida em 01/12/2026), e nosso `index.pck` (58,5 MB) e `index.wasm` (39,5 MB) passam disso. Não serviria sem dividir os arquivos.

## 4. Tamanho

| Arquivo | Bruto | gzip (nível 9) | brotli (nível 9) |
|---|---|---|---|
| `index.pck` (jogo e arte, sem `antigo/`) | 58,5 MB | 45,4 MB | 42,9 MB |
| `index.wasm` (motor) | 39,5 MB | 10,1 MB | 7,9 MB |
| `index.js` | 0,28 MB | 0,07 MB | — |
| **Total que o navegador baixa (com gzip do itch)** | **98,3 MB** | **~55,6 MB** | — |

- Com o gzip do itch, o download fica em **~56 MB**: **~22 s a 20 Mb/s** (2,5 MB/s), antes de o jogo abrir. Mais o tempo de compilar o wasm.
- Antes (com `antigo/`): pck de 78,3 MB. **Tirar `antigo/` economizou 19,8 MB brutos, sem mudar nada que o jogo carrega** (grep: nenhum `src/`, `scenes/` ou `assets/data/` aponta para `antigo/`).
- **Meta do chefe (abaixo de 40 MB sem tirar nada que o jogo usa): não atingida.** Faltam ~16 MB comprimidos.
- **Medida que atinge a meta, mas muda a arte (não aplicada):** comprimir as texturas com perda (`compress/mode=1`, qualidade padrão 0,7), em 179 texturas de `assets/art/` (fora de `concept/` e `antigo/`). O pck caiu de 58,5 para **19,1 MB brutos** (medido sem gzip). **Muda o visual de cada textura.** Precisa de aprovação do [2] Diretor de Arte e do `tools/arte_qc.py` (regra da arte, em `design/` e `production/`). Não apliquei no projeto. Meu teste foi só na cópia de rascunho.

## 5. Tela de carregamento

- **Ficou a padrão da Godot** (barra de carregamento). Não personalizei: o chefe disse "só se for barato", e a cara própria pede um HTML próprio (`html/custom_html_shell`), que não fiz.
- Na minha medição local, a tela útil aparece em **~4,7 s**. Na internet, a primeira tela demora mais (o download). Pela regra, o jogo precisa de tela de carregamento "se demorar mais de alguns segundos". **Atende, com a barra padrão**, mas não tem a cara do jogo.

## 6. Selo do VibeJam (posição)

- **Escolhido: canto inferior direito** (o padrão do SDK, `data-position` não foi preenchido).
- Teste: o selo "Entrar com VibeJam" aparece no canto de baixo à direita. **Não cobre a vida, a Badalada, andar e onda (em cima), nem o texto de comandos** (embaixo à esquerda). Captura `production/release/vibejam-dev-teste-2/05-jogo-com-selo.png`.
- O selo fica sobre a faixa escura de baixo, à direita. Se o usuário quiser outro canto, muda `html/head_include` (`data-position`).

## 7. Testes sem janela

Servidor local só em `127.0.0.1`, Edge em modo sem janela, Playwright. Scripts fora do projeto: `web-test\teste_sdk_itch.py`.

- Script do SDK está na página: **sim.** `window.VibeJam` existe no navegador (é um objeto).
- Selo: **aparece** (captura 04 e 05).
- Jogo: abre, anda com a tecla D e mostra a sala com o selo (captura `05`). Sem erro de página e sem falha de rede. Não repeti a luta nesta rodada: a rodada anterior, sem `antigo/` e sem SDK, mostrou luta.
- **Console: não apareceu nenhuma linha com `[VibeJam]`.** O SDK está carregado e o selo aparece, mas não consegui ver a mensagem de log que o chefe pediu para procurar. Pode ser que o SDK não escreva nada no console.
- **Login: não testado** (exige conta; ninguém criou conta nem entrou).
- **Avisos do WebGL (mesmo problema anterior): 128 de `bindBuffer` e `bufferSubData`, depois o navegador para de mostrar erros.** Continua na build nova. É problema do motor, em investigação pelo [2] Diretor Técnico. Não mexi no código.
- Áudio: 4 avisos de "AudioContext não pode começar sem clique", normal de navegador. Não verifiquei som depois do clique.

Capturas da rodada: `production/release/vibejam-dev-teste-2/04-sdk-selo-canto.png` e `05-jogo-com-selo.png`. Rodada anterior (sem SDK): `production/release/vibejam-dev-teste/`.

## 8. Passo a passo para o usuário (itch.io)

Ajuste os nomes dos botões conforme a tela; eles podem mudar.

1. Entre em itch.io (conta dele). **Não foi criada conta por nós.**
2. Clique em "Create new project" (criar projeto).
3. Título: o nome do jogo (TIMERUSH ou "Torre das Horas", a decisão é dele). Em "Kind of project" (tipo de projeto), escolha **HTML**.
4. Em "Uploads" (arquivos), envie `torre-das-horas-navegador.zip` e marque a opção **"This file will be played in the browser"** (este arquivo é jogado no navegador).
5. Em "Embed options" (opções de janela), defina o tamanho da janela de jogo: **1280 × 720** é o que testamos. Marque tela cheia se quiser.
6. Preencha a descrição, a capa (16:9, 1280×720, até 3 MB, pelo cadastro do vibejam.dev) e a categoria.
7. Salve e publique ("Save" e depois publicar). Copie o **endereço da página do jogo** (algo como `https://NOME.itch.io/NOME-DO-JOGO`). Use esse endereço, não o do arquivo.
8. Entre em vibejam.dev, crie a conta (ou entre), abra **Enviar jogo**, crie o rascunho e confira que o ID é `vj_c65dedad3d61`. Cole o endereço do itch no campo de link, com HTTPS.
9. Confirme o pagamento da taxa (R$ 30, Pix) só se decidir enviar. Nós não pagamos.
10. Envie para revisão. A organização responde em até 48 horas.

## 9. Textos e créditos (conferidos com o pacote)

Conferi o bloco de créditos de `design/cadastro-vibejam.md` (Diretor de Narrativa) contra o que existe no projeto:

- **Godot 4.7.2, MIT:** certo.
- **Input Helper (MIT), `addons/input_helper`:** certo, com LICENSE.
- **Fontes Cinzel e Alegreya Sans, OFL 1.1:** `assets/fonts/alegreya_sans/` tem `OFL.txt`. Cinzel: a pasta existe; não confirmei o `OFL.txt` dela.
- **Sons CC0 (Kenney, artisticdude, StarNinjas, rubberduck, BMacZero, bart, AntumDeluge, PagDev, n4):** batem com a lista de `production/CREDITOS.md` (lotes de áudio, seção CC0).
- **Whumpkit Lite (MIT):** o código tem o aviso de licença em `src/gameplay/room_camera.gd`. Pasta `addons/whumpkit_lite/` **não existe** no projeto; o código foi adaptado. Manter o aviso.

**Não batem (precisam de correção no cadastro antes de enviar):**
1. **"GUT, LimboConsole e Debug Menu: ferramentas de teste, fora da versão final"** — **está errado.** O `project.godot` carrega `LimboConsole`, `DebugMenu` e `TorreConsole` como *autoload* (rodam dentro do jogo), e o export inclui `addons/gut`. Ou se corrige o texto, ou o chefe decide tirar esses addons do jogo (com cuidado: o autoload quebra se o arquivo sumir). Recomendo corrigir o texto e avisar o [2] Programador Líder de que o console de depuração vai no pacote público.
2. **"Beehave (bitbrain) e Maaack's Game Template"** — **não existem no projeto** (não há pasta nem referência). Tirar a linha, ou mantê-la só quando entrar.
3. **"Dois laços gerados com IA no ElevenLabs Sound Effects v3"** — não achei essa informação em `production/CREDITOS.md` (busca por "elevenlabs" sem resultado). Não confirmado.
4. **Tripo Studio:** o próprio texto já diz que não entra. Ok.

## 10. Termos de uso das ferramentas de IA (lidos em 01/12/2026, páginas públicas)

Não entrei em conta, não comprei nada. Só li páginas públicas.

**ElevenLabs** (`https://elevenlabs.io/terms-of-use` e `.../terms`, "Last Updated: 09 October 2026"; `https://elevenlabs.io/pricing`):
- Seção 1(c): para quem usa **plano gratuito**, o uso é "**non-commercial purposes**" (só não comercial). Quem usa **plano pago** pode usar para fins comerciais.
- Na página de preços, o plano Starter (US$ 6/mês) lista "Commercial License" como adição.
- Saída (output) pode ser usada fora do serviço (seção 4(a)); os direitos sobre a saída são do usuário (4(c)(ii)).
- Não há exigência de crédito (atribuição).
- **Resposta para a pergunta do chefe:** um jogo grátis com prêmio em dinheiro é **zona cinzenta**. Os termos não definem "comercial". Pelo texto, áudio feito em plano grátis não é claramente liberado para um jogo que paga prêmio. Opção segura: usar plano pago ou não usar áudio gerado no grátis. Decisão do usuário.
- Não li a "Prohibited Use Policy" nem os "Service-Specific Terms" (links na própria página). Podem ter regras extras.

**Higgsfield** (`https://higgsfield.ai/terms`, "Last updated: October 23, 2026"; `https://higgsfield.ai/pricing`):
- Seção 4.4: "Company does not claim ownership of any of your Inputs or Outputs, nor does it restrict your commercial use of Outputs." (A empresa não reivindica as saídas e não restringe o uso comercial.) Os direitos sobrevivem ao cancelamento da assinatura.
- Não exige atribuição para as imagens comuns.
- Cláusula 5.1(e) proíbe atividades comerciais **dentro do serviço** (sorteios, concursos) sem permissão. Um jogo publicado fora não cai nela, pela leitura.
- Créditos: o resumo das seções de créditos **não** li de forma verbatim. Não consegui confirmar se o uso comercial depende de plano pago. Pela leitura, não há exigência de plano pago para a saída.
- A página de preços não traz o texto sobre plano "Ultra" de imagens; o termo "Ultra" aparece só no plano de agente. Não confirmei o plano "ultra" que o chefe citou.

**Resumo para o chefe:** imagens do Higgsfield (`gpt_image_2_6`): pelos termos, uso comercial liberado, sem atribuição. Sons do ElevenLabs: só plano pago está claramente liberado para uso comercial; grátis, zona cinzenta para jogo com prêmio.

## 11. Licença e créditos do modelo (`LICENSE`)

- O arquivo `LICENSE` na raiz é **MIT, "Copyright (c) 2026 Donchitos"**. Veio no commit `ad540fe` ("Game Studio Agent Architecture — complete setup"), ou seja, é o **modelo de estúdio** (Claude Code Game Studios). Não mexi no arquivo.
- **Como creditar o modelo na descrição do jogo** (sugestão de texto, para o usuário decidir): "Estrutura de desenvolvimento: Claude Code Game Studios, de Donchitos, licença MIT." A licença MIT pede que o aviso de copyright fique em cópias do software. Se o código do modelo entrou no jogo, o aviso tem de ir junto (ele já está no `LICENSE` do projeto). Se o modelo só ajudou a organizar o trabalho, o crédito é cortesia.
- **Licença do jogo em si:** não há decisão. Recomendação minha (o usuário decide): código sob MIT com o aviso do modelo preservado, se quiser código aberto; arte, música e nome **sem licença aberta** (todos os direitos reservados), porque a arte é gerada por IA e tem termos das ferramentas. Não é conselho jurídico.

## 12. O que não consegui conferir

- **Datas do vibejam.dev** (inscrição 01/12–21/12, votação até 31/12): não li na página da temporada.
- **Login VibeJam de ponta a ponta:** não testei (exige conta).
- **Console `[VibeJam]`:** não apareceu no log.
- **Avisos WebGL:** continuam, causa não encontrada aqui.
- **Som** após clique: não verifiquei.
- **Itch:** nomes dos botões conferidos só pelo que li na documentação, não na tela. Não criei projeto, não subi nada.
- **Tempo de download real:** é cálculo (56 MB a 20 Mb/s), não medição.
- **Fonte Cinzel:** não confirmei a licença OFL dentro da pasta.

## 13. Arquivos

- Projeto: `export_presets.cfg` (novo), `production/release/vibejam-dev-envio.md` (este), `build/itch-vibejam/torre-das-horas-navegador.zip` e `build/itch-vibejam/pasta/` (gitignored), `production/release/vibejam-dev-teste-2/` (capturas e JSON).
- Fora do projeto: cópia de rascunho `web-draft\projeto\` (com os testes de compressão, que não entraram no pacote), `web-export\` e `web-test\`.
- Nada foi commitado nem enviado.

## Regra de todo pacote web (teste e jam), desde 02/12/2026 22:06

Pedido do chefe (CHEFAO COPIAS), vale para todo pacote exportado, o de teste e o do jam:

1. Depois de exportar, antes de qualquer zip ou publicação, rodar: `python -I tools/web_conserta_gl_ids.py <pasta-do-pacote>`
2. Conferir com: `python -I tools/web_conserta_gl_ids.py <pasta-do-pacote> --conferir` (tem de dizer "já consertado").
3. Se a ferramenta disser que o trecho não foi achado (o Emscripten mudou), o pacote não sai.

Motivo: a cola WebGL do Emscripten no `index.js` exportado (contador `GL.getNewId`) enchia as tabelas de `null` a cada quadro; o heap do navegador subia sem parar (medida do Diretor Técnico em `production/qa/evidence/memoria-web/LEIA-ME.md`). O original do `index.js` fica em `build/<pasta>_antes_gl_ids/`.

## 13. Passo a passo atualizado (03/12/2026): o que o usuário faz

Ordem. Tudo o que tem **[usuário]** só ele faz; o time prepara e confere.

1. **[time] Pacote final:** o chefe pede o export do preset `Web`. Depois, **sempre**: `python -I tools/web_conserta_gl_ids.py build/web-vibejam` e `python -I tools/web_conserta_gl_ids.py build/web-vibejam --conferir` (tem de dizer "já consertado"). Se a ferramenta não achar o trecho, o pacote não sai.
2. **[time] Zip:** compactar o conteúdo de `build/web-vibejam/` com `index.html` na raiz (não a pasta). Conferir o zip (`testzip`), tamanho e arquivos (medido no ensaio de 03/12: ~39,3 MB, 9 arquivos).
3. **[time] Conferência no navegador:** abrir sem janela, título TIMERUSH, sem erro de página nem de console, selo do VibeJam sem cobrir HUD.
4. **[feito 03/12, pelo chefe] Conta e página do itch.io (publicada, com o sim do usuário):** criar a conta (ou entrar) e o projeto. O time monta a página como **rascunho** com `production/release/pagina-itch.md`, no navegador do OpenBot, com o login dele.
5. **[feito 03/12, o usuário mandou o link] Link do formulário de sugestões** (https://forms.gle/G8tfqvMFGtppFrxb8): criar o Google Forms com `production/release/formulario-sugestoes.md` e mandar a URL ao chefe, que a põe em `assets/data/jam.json` (`feedback_url`).
6. **[falta, usuário] Conta no vibejam.dev:** criar conta, copiar o ID do jogo e confirmar que o SDK acusa a integração no link do itch.io (regra: link HTTPS público).
7. **[usuário] Decidir a data de início:** o texto do cadastro não fala de data. Se o formulário perguntar a data de início ou pedir para declarar que tudo foi feito na temporada, **parar e levar a pergunta ao chefe** (não responder sem a decisão dele).
8. **[falta, usuário] Pix e envio:** a taxa é R$ 30 nas primeiras 50 inscrições pagas. Só o usuário paga e clica em enviar; o time não faz nenhum dos dois.
9. **[falta, usuário] Depois do envio:** a revisão leva até 48 h; o convite do grupo de WhatsApp dos devs chega ao enviar, com avisos e prazos.

Datas da temporada (lidas em 03/12 em vibejam.dev): inscrições de 01/12 a 21/12; votação de 01/12 a 31/12. Depois de 21/12 só correção de bug crítico.
