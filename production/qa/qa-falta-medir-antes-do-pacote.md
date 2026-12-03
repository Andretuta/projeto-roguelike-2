# O que falta medir antes do pacote web de 04/12 (QA Lead, 02/12/2026)

Por ordem de importância para o envio. R = o robô faz sem janela; P = só uma pessoa.

1. **Pacote exportado de verdade** (R): tamanho com brotli e gzip contra o alvo de 80 MB e o alerta de 100 MB (com o Tique e o Atirador novos), tempo até a primeira tela e tela de carregamento. Sem isso nada do resto vale para o jam.
2. **Pacote no Edge e no Chrome `--headless`** (R): console sem erro novo (128 avisos de WebGL em aberto), 10 minutos de autoplay com a memória do JS a cada minuto (`/soak-test`), e o clique do título com e sem aquecimento NO NAVEGADOR (a web sem threads é o caso difícil do aquecimento).
3. **Memória de vídeo por sala no WebGL** (R): só medimos `RENDER_TEXTURE_MEM_USED` no desktop (112 MB numa sala com 5 Atiradores e 2 Corda-Curta). Não há teto novo medido no navegador.
4. **Quadro a 144 Hz e em placa fraca** (R+P): tudo aqui é RTX 3060 a 60 Hz; a 144 só a simulação foi vista. Pelo menos uma rodada em placa integrada.
5. **Os picos de `casa_pesos_4`** (R): **reproduzida só com máquina saturada; medida limpa pendente** (Diretor Técnico, 02/12: sem causa no jogo, ver `evidence/picos-de-quadro/rodada-2-diretor-tecnico/LEIA-ME.md`). O chefe abre uma janela de ~25 min com a máquina parada e avisa antes do pacote de 04/12; só então rodar a torre 2× GL3 + 2× ANGLE e os 4 Atiradores. Ver também `evidence/picos-de-quadro/rodada-1/LEIA-ME.md`.
6. **Vigia 3D** (R+P): há fotos (`vigia_3d_fotos`) mas nenhum portão de regressão, e ele é o clímax do jam. Mesmo portão do Atirador: pé, escala, recorte, 5 recomeços, custo, reserva.
7. **Corda-Curta 3D** (R): há sonda de fotos, sem portão.
8. **Hora Parada (Q e LB) com inimigos e tiros 3D** (R): o eco agendado segue pendente do Líder, e o teste de reação de Q/LB ainda não existe no `controle_xbox_check`.
9. **Luz com mapa de normal de cada inimigo** (P: assinatura do Artista Técnico) e **sons dos tiros e impactos** (P: Diretor de Áudio).
10. **Dados**: rodar `python tests/tools/dados_hash.py --comparar production/qa/baseline-dados-2026-12-02.json` antes de cada pacote. Sem git, é a única forma de provar "nenhum número mudou".
11. **Regras do navegador** do `plano-jam.md` (foco da aba, som depois do clique, tela cheia, janela dentro do itch.io) e o **registro de licença** no `CREDITOS.md` dos assets novos.
