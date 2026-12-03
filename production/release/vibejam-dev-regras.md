# Vibe Jam Dezembro 2026 (vibejam.dev): regras e o que elas pedem de nós

Lido pelo chefe em 01/12/2026 em https://vibejam.dev/ , https://vibejam.dev/regras (regras oficiais, versão 1.5) e https://vibejam.dev/sdk . É outro evento, diferente do vibejam.com analisado em `vibejam-viabilidade.md`.

## Datas da temporada
- Inscrições: 01/12 a 21/12/2026. Votação: até 31/12/2026. Revisão em até 48 h.

## Regras que pesam
- Taxa por jogo, por Pix, no primeiro envio para revisão: R$ 30 nas 50 primeiras inscrições pagas, R$ 60 nas 50 seguintes, R$ 120 depois. Reenviar jogo recusado não cobra de novo. 30% vão para o prêmio.
- Solo ou equipe de até 4. Até 2 jogos por conta. Uma pessoa, uma conta.
- "Feito durante a temporada. O desenvolvimento começa na abertura das inscrições. Engines, bibliotecas, templates públicos e assets livres são permitidos, com os créditos na descrição. Projetos antigos repaginados não valem." **O nosso projeto nasceu em 29/11/2026, dois dias antes da abertura: risco de recusa. Decisão do usuário.**
- Qualquer engine, com ou sem IA. Jogo de navegador roda sem instalação.
- Grátis e limpo: sem paywall, anúncios, compras, cripto ou coleta de dados pessoais. Sem cadastro próprio.
- "Abre rápido. Mostre uma tela de carregamento se o jogo demorar mais de alguns segundos."
- Link público com HTTPS: itch.io (HTML5), GitHub Pages, Cloudflare Pages, Netlify, Vercel ou domínio próprio. Trocar o link depois da aprovação manda o jogo de volta para a revisão. Depois de 21/12, só correção de bug crítico.
- Login VibeJam obrigatório. Navegador: `<script src="https://vibejam.dev/sdk/v1/vibejam.js" data-game="ID" defer></script>` no `<head>`. O ID do rascunho do usuário é `vj_c65dedad3d61` (público). Fora do navegador: login por código e 3 chamadas HTTP.
- Cadastro: título (3 a 60), frase (até 120), descrição, onde roda, link, capa 16:9 (1280x720, até 3 MB), gênero, controles. Opcional: 6 capturas, vídeo, repositório, engine, ferramentas, equipe, embed, origens extras.
- Votação: só quem jogou 10 minutos (contados pelo SDK com a aba visível). Notas de 1 a 5 em Diversão, Visual, Áudio e Originalidade; feedback de 40 caracteres. Pódio pede 5 avaliações. Média bayesiana.
- Proibido: troca de votos, multicontas, bots para simular tempo.

## O que falta do nosso lado
1. Jogo que segure 10 a 15 minutos (`design/versao-jam.md`, [2] Game Designer).
2. Exportação Web com a linha do SDK, tela de carregamento e pacote menor (`production/release/vibejam-dev-envio.md`, [2] Release Manager).
3. Textos do cadastro (`design/cadastro-vibejam.md`, [2] Diretor de Narrativa).
4. Capa e 6 capturas (`production/release/vibejam-dev/capa/`, [2] Diretor de Arte).
5. Do usuário: escolher a hospedagem, decidir sobre a data de início, pagar e enviar.
