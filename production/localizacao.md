# Localização: formato, fontes e pendências

Dono: [2] Líder de Localização · 01/12/2026 · pedido do chefe (msg 969579a8).

## 1. Idiomas
- Jogo sai em português (base) e inglês. Quem escolheu: o usuário, pelo chefe.

## 2. Formato de texto de tela (enviado ao Programador Líder em 01/12, msg 580ab340)
- CSV de tradução da Godot 4.7, uma planilha por área em `locales/`: `ui.csv`, `narrativa.csv`, `combate.csv` se precisar.
- Cabeçalho `keys,pt,en`. UTF-8.
- Chave: ponto e contexto, minúscula, sem acento (`hud.vida.rotulo`, `dia.contador`).
- Nada de texto de tela no código: tudo por `tr("chave")`. Número e nome entram por placeholder `{n}`, `{nome}`.
- Número é formatado pela função de número, não escrito no texto. Inteiro com milhar: pt "4.381", en "4,381". Decimal: pt "28,4", en "28.4".
- Plural: sem plural automático. Chaves separadas quando muda com a quantidade.
- Contexto (onde aparece, limite de caracteres, variáveis): `locales/contexto.md`, uma linha por chave.
- Chave sem tradução mostra a própria chave na tela: o teste que barra isso é do Líder de Localização, a fazer quando a primeira fatia tiver texto.
- Ponto a corrigir: a regra do chefe diz "vírgula decimal em português". Isso vale para decimal. O contador "Dia 4.381" é inteiro: o ponto em pt é separador de milhar, e em en a vírgula. Ficou assim no formato.

## 3. Fontes (conferidas em 01/12 com fontTools 4.x, por leitura do arquivo)
- Alegreya Sans Regular e Bold: cobrem todos os acentos do português e do inglês (á à â ã é ê í ó ô õ ú ç, maiúsculas, aspas, travessão, reticências, espaço fino U+2009). OK.
- Cinzel `Cinzel[wght].ttf`: cobre os acentos do português e o inglês. **Não tem o espaço fino U+2009.** Hoje o separador "73 / 100" é Alegreya (`UiFonts.fraction`), então não aparece. Se um dia um número com separador for escrito em Cinzel, a engine usa outra fonte para esse caractere: evitar.
- Não conferi na engine (só no arquivo): ã, ç, õ e o peso Bold do Cinzel variável (já anotado em `design/hud-letras.md`, seção 6).

## 4. Pendências
- 03/12: tabela de textos do [2] Diretor de Narrativa chega. Eu traduzo para o inglês e reviso os nomes em inglês (inimigos, Badalada, Hora Parada, cartas).
- Teste de chave sem tradução: tem de ler o CSV e o código, não o arquivo `.translation` (ele não lista as mensagens, `get_message_count` dá 0). Aviso do Programador Líder, 01/12.
- Os CSV precisam estar em `internationalization/locale/translations` nas configurações do projeto; o Programador Líder faz isso ao criar os primeiros.
- Números: o Programador Líder troca `UiFonts.decimal` por funções que olham o idioma atual (pt "4.381" e "28,4"; en "4,381" e "28.4"). Ele avisa quando mudar.

## 5. Confirmado pelo Programador Líder (01/12, msg 4fc93020)
- Formato `keys,pt,en` testado na Godot 4.7.2 num projeto de teste (sem janela): importa sozinho; `tr("dia.contador").format(...)` funciona; chave faltando aparece como ela mesma; pt_BR usa a coluna pt; outro idioma cai no en (padrão da engine, fica assim para o jam).
- Coluna extra com nome começando em "_" (ex.: `_contexto`) é ignorada pela engine. O contexto pode ficar no próprio CSV, mas `locales/contexto.md` também serve.
- Plural por chaves separadas: aceito.

## 6. O que não conferi
- A tradução em si, a revisão dos nomes em inglês e o teste de chave sem tradução ainda não existem (dependem da tabela de 03/12 e da primeira fatia com texto).
- Ferramenta usada: fontTools, instalada no Python do usuário (`pip install --user`) para ler as fontes. Nada foi gravado no projeto.
