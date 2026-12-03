# Plano de teste da versão do Vibe Jam (TIMERUSH)

Dono: [2] QA Lead · 01/12/2026 · para o envio de 15/12 (limite do jam: 21/12).
Base: `production/release/vibejam-dev-regras.md`. O recorte do jogo (`design/versao-jam.md`, [2] Game Designer) **ainda não existe**: os itens marcados **[DEPENDE DO CORTE]** só valem depois dele.

Legenda de quem confere: **R** = o robô confere (sem janela, com tempo limite) · **P** = só uma pessoa confere · **R+P** = o robô pega o grosso, a pessoa fecha.
Regra de portão: um item **Bloqueia** o envio se falhar; **Importante** pode ir com aviso ao usuário.

## 1. O que a revisão do site confere

| # | Item | Peso | Quem | Como |
|---|---|---|---|---|
| 1 | O jogo abre pelo link público (HTTPS) | Bloqueia | R+P | Robô: Edge/Chrome `--headless` abre o `index.html` servido em `127.0.0.1` e espera a primeira tela (já feito em `production/release/web-teste-navegador.md`). Pessoa: abrir o link **real do itch.io** uma vez. |
| 2 | A linha do SDK está no `<head>` e o ID é `vj_c65dedad3d61` | Bloqueia | R | Procurar a linha `vibejam.js` e o `data-game` no `index.html` exportado. |
| 3 | O site detecta o login VibeJam no jogo | Bloqueia | P | Só dá para ver logado, no link real. O robô não entra em conta. |
| 4 | Regras: sem anúncio, compra, cripto, cadastro próprio, coleta de dados | Bloqueia | R+P | Robô: procurar no pacote exportado por `fetch`/`XMLHttpRequest` e domínios externos (só o do SDK pode aparecer). Pessoa: ler o texto do cadastro. |
| 5 | Abre rápido, com tela de carregamento se passar de poucos segundos | Bloqueia | R+P | Robô mede o tempo até a primeira tela e se há tela de carregamento. Medida de hoje: 4,7 s local; ~68 MB brotli. Pessoa: abrir com internet lenta (Chrome, "Fast 4G"). |
| 6 | Capa 1280x720 até 3 MB; título 3–60; frase até 120 caracteres | Bloqueia | R | Contar caracteres e medir a imagem. |
| 7 | Créditos de engine, addons, fontes, sons e IA estão na descrição | Importante | P | Comparar a descrição com `production/CREDITOS.md`. |

## 2. O que quem vota vai fazer: 10 minutos jogando

O SDK só conta tempo com a aba visível. Quem vota precisa jogar 10 minutos; se o jogo acabar antes, a nota sai sem base.

| # | Item | Peso | Quem | Como |
|---|---|---|---|---|
| 8 | **10 minutos seguidos sem travar, sem erro, sem memória crescendo** | Bloqueia | R+P | Robô: `--autoplay` 10 min (e 15 min) no navegador oculto, medindo quadros por segundo, memória do JS e erros do console a cada minuto (protocolo `/soak-test`). Pessoa: uma rodada de 10 min jogando de verdade. |
| 9 | O jogo **dura** 10 minutos de conteúdo (não só de espera) | Bloqueia | P | Julgamento humano. **[DEPENDE DO CORTE]**: o corte diz quanto a subida dura. Hoje o time disse ao usuário que não segura. |
| 10 | Morrer e recomeçar | Bloqueia | R | Robô: deixar o herói morrer (vida baixa por argumento/teste), ver a tela, apertar a ação de recomeçar, ver a sala 1 de novo e a vida cheia. Repetir 5 vezes seguidas e ver se a memória sobe. Já existe `_check_death_and_restart` no smoke; falta repetir no **navegador**. |
| 11 | Vencer (chegar ao fim) e ter para onde ir depois | Bloqueia | R+P | Robô: `--start-floor=` e `--room=` para chegar no fim rápido e ver a tela final. Pessoa: ver se o final se entende. **[DEPENDE DO CORTE]**: o que é "vencer" (guardião final, "Continua"…). |
| 12 | Som só depois do primeiro clique (regra do navegador) | Bloqueia | R+P | Robô: no Chrome oculto, ver se o `AudioContext` fica `suspended` antes do clique e `running` depois, e se o jogo **não** dá erro antes do clique. Se houver tela de "clique para começar", ver que o clique a tira. Pessoa: ouvir som, música e efeitos, e o volume. |
| 13 | Pausa (Esc e Start do controle) | Bloqueia | R+P | Robô: teste de pausa por evento (Esc e Start, ver abaixo) e ver o texto de pausa na foto. Pessoa: ver que nada anda e o som se comporta. |
| 14 | Perder o foco da aba e voltar | Bloqueia | R+P | Robô: no Chrome oculto, trocar de aba (abrir outra aba e voltar) com o jogo no meio da luta; ver que o jogo pausa ou segue sem salto de tempo, sem inimigos teleportados, sem som preso. Pessoa: Alt+Tab real e janela minimizada. |
| 15 | Tela cheia (entrar, sair, Esc) | Importante | R+P | Robô: chamar a tela cheia por script e conferir o tamanho do canvas e a proporção 16:9. Pessoa: clicar no botão do itch.io e na tecla; ver barras pretas e mouse alinhado com a mira. |
| 16 | Tamanho da janela dentro do itch.io | Bloqueia | R+P | Robô: abrir a página num quadro (`iframe`) de 960x540, 1280x720 e 1920x1080 e conferir que o canvas cabe, sem barra de rolagem e sem corte. Pessoa: conferir o tamanho que o itch.io oferece na página do jogo (a configuração da página é do usuário). |
| 17 | Mira do mouse certa em qualquer tamanho/zoom da janela | Bloqueia | R+P | Robô: em cada tamanho do item 16, mexer o mouse por evento e ver que a mira acompanha. Pessoa: jogar em 1 janela redimensionada. |
| 18 | Chrome, Edge e Firefox | Bloqueia (Chrome, Edge) · Importante (Firefox) | R+P | Robô: Chrome e Edge (já instalados nesta máquina) `--headless`. **Firefox não está instalado aqui**: ou o usuário aceita instalar, ou pessoa confere no Firefox dela. O Safari fica de fora (não pedido). |
| 19 | Controle (Xbox) | Importante | R+P | Ver seção 4. Robô confere o mapa e a reação do herói; pessoa com controle real confere sensação e o botão de elevador. |
| 20 | Console do navegador sem erro novo | Importante | R | Os 128 avisos de WebGL (`bufferSubData`, `bindBuffer`) estão em aberto com o [2] Diretor Técnico: tratar como "conhecidos" até haver decisão. Qualquer erro vermelho novo bloqueia. |
| 21 | Dois cliques em "recomeçar", clique durante o carregamento, F5 no meio da luta | Importante | R | Script no navegador oculto. |
| 22 | Teclado e mouse fora do esperado (botão do meio, roda, clique fora da janela) | Importante | R+P | Robô injeta; pessoa tenta quebrar. |

## 3. Ordem recomendada

1. Pacote exportado (Release Manager) → robô: itens 1, 2, 4, 5, 6, 20 (dez minutos).
2. Corte pronto (Game Designer) → itens 9 e 11 passam a ter critério.
3. Robô, rodadas longas: item 8 (10 e 15 min), 10, 12, 13, 14, 16, 17, 21.
4. **Uma pessoa**: itens 3, 8 (10 min jogando), 9, 11, 12 (som), 15, 16 (itch.io), 19 (controle), 18 (Firefox). Eu preparo uma folha de 1 página para ela.
5. Congelar o pacote no dia 13/12 (2 dias de folga para o prazo de 15/12): depois disso só correção de bug que bloqueia.

## 4. Controle de Xbox (resultado de hoje)

Teste novo: `tests/smoke/controle_xbox_check.gd` (injeta eventos de controle de verdade, `--headless`). Resultado: **26 de 26 passaram**.

Rodar: `"C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/smoke/controle_xbox_check.gd --quit-after 6000`

**Pendente (aviso do Diretor Técnico, 01/12):** a Hora Parada entra em 02/12 como a ação `hora_parada`, na tecla **Q** e no **LB** (botão 9). Quando a ação existir, acrescentar ao `controle_xbox_check.gd`: (a) no mapa, Q e botão 9 em `hora_parada`; (b) apertar LB e ver a Hora Parada começar; (c) conferir que Q/LB não colidem com outra ação. A lógica fica pronta só até 06/12; o teste de reação espera por isso.

O que o robô **não** sabe: o botão físico de um controle real (nome e posição dos botões em outro modelo), a zona morta de um analógico gasto, e **como o navegador vê o controle**. No navegador a API de controle só acorda depois do primeiro botão apertado, e o Firefox numera os botões diferente em alguns controles. Isso é item de pessoa com controle real, **no navegador**, nos três navegadores.

## 5. O que o robô não consegue verificar (resumo)

- Se o jogo é **divertido**, se 10 minutos "passam rápido", se o final se entende.
- Se o **som** soa bem e no volume certo (o robô só vê se o áudio liga).
- O login VibeJam e a contagem dos 10 minutos pelo SDK no site real.
- A página real do itch.io (tamanho oferecido, tela cheia do itch.io, bloqueios do quadro).
- Firefox (não instalado), celular e notebook fraco (a placa daqui é uma RTX 3060; a medida de quadros não vale para placa integrada).
- Sensação do controle real.

## 6. Pendências que bloqueiam este plano

- `design/versao-jam.md` (itens 9, 10, 11 e a duração).
- Pacote Web com a linha do SDK e tela de carregamento (Release Manager).
- Decisão sobre o Firefox (item 18).
