# Por que o som em amostra saiu mudo na web (01/12/2026)

Autor: [2] Programador Líder. Pedido do chefe d621e992. Medida de origem: `production/release/audio-sonda-2-2026-12-01/` (amostra e padrão: 0 de 30 golpes, pico 0 no analisador; stream: 29 de 30, p50 50,9 ms).

## Em uma frase

**Defeito nosso, disparado por um defeito do espelho de barramentos da Godot Web 4.7.2:** o jogo criava os barramentos de áudio em código com `AudioServer.add_bus()`, e o espelho que serve as vozes de amostra no navegador embaralha a ordem quando um barramento é adicionado assim; com os envios do manifesto, o som de amostra cai num ciclo que o navegador cala e o Master deixa de ligar ao destino. Não é a placa de som, nem o QOA, nem o volume.

## O que acontece, passo a passo

1. `src/audio/audio_buses.gd` (antes de hoje) chamava `AudioServer.add_bus()` uma vez por barramento. No C++ (`servers/audio/audio_server.cpp`, `add_bus`) a posição `-1` vai direto ao driver: `AudioDriver::add_sample_bus(-1)`.
2. No JavaScript do navegador (`GodotAudio.Bus.addAt`, em `index.js` da exportação) a voz de amostra tem um espelho próprio de barramentos. `addAt(-1)` cria o barramento no fim e depois o move com `Bus.move(id, -1)`, que faz `splice(toIndex - 1, ...)`, ou seja `splice(-2, ...)`: o novo barramento entra na penúltima posição (com poucos barramentos, antes do Master). A cada `add_bus` a ordem do espelho fica diferente da do motor.
3. O motor fala com o espelho por **índice** (`set_sample_bus_send(i, ...)`, `set_sample_bus_volume_db(i, ...)`, e o barramento de cada voz). Como a ordem não bate, o envio do UI para o Master é aplicado ao barramento que, no espelho, é o Master: `Bus.connect()` faz `getOutputNode().disconnect()` e **tira o Master do destino**; os demais barramentos formam um ciclo (o navegador cala ciclos sem atraso).
4. Resultado: nenhuma voz de amostra chega ao destino. O stream não passa por esse espelho (vai pelo worklet do driver), por isso tocou. O `conexoes_ao_destino: 2` igual nos três modos combina com isto (leitura minha, não conferida na página): o Master do espelho, ligado ao destino ao nascer e depois solto, e o worklet do stream.

## Prova (sem navegador, e o que ela não cobre)

- `tools/audio/sim_barramentos_web.py` roda o `GodotAudio.Bus` **real** do `index.js` exportado, no node, com um AudioContext falso que só guarda as ligações, e repete as chamadas que o jogo fazia. Saída em `sim_barramentos_web.json` (nesta pasta).
- Como estava (`add_bus(-1)` por barramento): ordem no espelho `Ambience, SFX, Warnings, UI, Music, Master`; **nenhum** dos 6 barramentos chega ao destino, todos em ciclo; o índice do SFX no motor (3) cai no barramento UI do espelho.
- Com o conserto (um `AudioServer.bus_count = 6` só): ordem `Master, Music, Ambience, SFX, Warnings, UI`, todos batem com o motor e **todos chegam ao destino**, sem ciclo.
- Não cobre: o navegador de verdade. A simulação prova o grafo de ligações, não o som. Falta a medida do Release Manager com o pacote novo.

## O que foi feito hoje

1. **Padrão do pacote web = stream para tudo** (`AudioDirector.sample_by_default = false`). Amostra só com `?audio=sample` na página. O abaixamento por código, o teto de vozes, o pré-registro (só quando há amostra), o modo `?audio_teste=1` e o resto do núcleo continuam. Testes: `audio_check` 89/89 (3 novas: padrão stream, nada a registrar, ordem dos barramentos), GUT 51/51.
2. **Conserto:** `src/audio/audio_buses.gd` cria os barramentos que faltam com um `AudioServer.bus_count` só (cópia antiga em `src/audio/antigo/audio_buses_com_add_bus_2026-12-01.gd.txt`). Um teste (`tests/unit/test_audio_web.gd`) falha se qualquer código de `src/` voltar a chamar `add_bus(`.

## Suspeitas do chefe e do Diretor de Áudio, uma a uma

| Suspeita | Resultado |
|---|---|
| (a) `sample_volume_db` somando o barramento duas vezes | **Não é a causa do silêncio** (os valores são de -4 a -7 dB, e a medida deu pico exatamente 0). Mas **vira defeito quando a amostra voltar**: o espelho aplica o volume do barramento às vozes de amostra (`Bus.setVolumeDb`, mudo, solo, envio); só os EFEITOS (compressor, limitador) são ignorados. O manifesto soma o volume do barramento ao `sample_volume_db`; hoje só o UI tem volume de barramento (-4 dB), então os eventos UI sairiam 4 dB mais baixos que o desenhado. Ajuste é do Diretor de Áudio, antes de ligar a amostra. |
| (b) registro da amostra / formato (QOA) | **Descartada pela leitura do código:** `AudioDriverWeb::register_sample` mistura o stream pelo próprio playback (decodifica QOA, IMA ADPCM, PCM igual) e `AudioStreamWAV::get_length` lê o cabeçalho QOA. Só se a amostra continuar muda depois do conserto vale o teste de um arquivo em PCM. |
| (c) barramento de amostra não espelha o SFX | **É esta**, na forma de ordem embaralhada (acima). |
| (d) `stop()` antes de a voz começar | Descartada: a sonda só toca e espera 1,0 s; nada para a voz. |
| (e) navegador sem placa de som | Não explica: o stream tocou no mesmo navegador. A placa só muda o valor absoluto do atraso. |

## O que ainda não se sabe

- Se, com o conserto, a amostra toca no navegador: **medida do Release Manager** (`?audio_teste=1&audio=sample`, pacote novo). Um navegador com som de verdade e uma pessoa **não** são necessários para saber se a amostra deixou de ser muda (o analisador do Release Manager basta); só valem para o atraso absoluto e para ouvir o equilíbrio.
- Se o atraso em amostra é mesmo menor que o do stream (o que justificaria ligar a amostra): vem da mesma medida.
- Outros defeitos do espelho (`Bus.move` ignora os casos de `-1` e de mover para cima) não nos afetam enquanto os barramentos nascerem num `bus_count` só e ninguém chamar `move_bus`/`remove_bus` em jogo.
- Defeito na Godot: sim, o `addAt`/`move` do espelho. Vale reportar ao projeto Godot depois; não é urgência nossa e não foi feito.

## Para ligar a amostra de novo (só depois da medida que a ouvir)

1. Diretor de Áudio: refazer `sample_volume_db` sem o termo do barramento (só `volume_db` + folga).
2. Programador Líder: `AudioDirector.sample_by_default = true`; reabrir os testes de amostra do `audio_check` (já estão prontos com `by_manifest`).
3. Release Manager: repetir a medida limpa nos três modos e, se a amostra ganhar em atraso, aprovar com o Diretor de Áudio.

## Atualização (01/12/2026, depois das sondas 3 e 7 do Release Manager): a amostra toca, e o "+3 dB" provavelmente é do analisador

- **Medido pelo Release Manager (sonda 7):** o volume chega à voz de amostra (`volume_db_da_voz` -4,0, ganho lido `l_db` -4,0, barramento e master 0). Com o mesmo `?audio_vol=-16` o pico do analisador foi 0,1991 em amostra e 0,1408 em stream: a amostra aparece 1,26 vezes mais alta que o arquivo (0,89), isto é, **+3,01 dB, exatamente a raiz de 2**.
- **Não é o dado:** os arquivos são mono, QOA, pico 0,891. Repeti no desktop o que o registro de amostra da Godot faz (`AudioDriverWeb::register_sample`: instancia o playback, `start()`, mistura `mix_rate x duração` quadros) com `AudioStreamPlayback.mix_audio`: pico 0,885 / 0,904 / 0,891 / 0,843 nos quatro arquivos, o nível do arquivo (`mix_amostra_desktop.txt`, nesta pasta; sonda em `tools/audio/probe_mix_amostra.gd`). O registro da amostra não sai mais alto que o stream.
- **Hipótese (forte, não provada):** artefato do analisador. A voz de amostra passa por um espelho de barramento que é um sinal de **6 canais** (o `SampleNodeBus` termina num `ChannelMerger` de 6 entradas). Um `AnalyserNode` com entrada de 6 canais reduz tudo a mono pela regra de 5.1 do Web Audio: `mono = 0,7071 x (L + R) + C + 0,5 x (SL + SR)`; com L = R = v e o resto 0, dá **1,414 v** (+3,01 dB). O stream chega em 2 canais, e a conta de estéreo (`0,5 x (L + R)`) dá v. O destino de verdade tem 2 canais e reduz 5.1 para estéreo com `L = L + 0,7071 x C + 0,7071 x SL`, que é **v**: o que o jogador ouve em amostra seria o nível do arquivo vezes o volume pedido (-4 dB, pico 0,56), sem os +3 dB.
- **Como tirar a dúvida (Release Manager):** antes do analisador, forçar 2 canais: `const tap = ctx.createGain(); tap.channelCount = 2; tap.channelCountMode = 'explicit'; tap.channelInterpretation = 'speakers';` e ligar tudo (o que ia ao destino) em `tap`, `tap` no analisador, analisador no destino. Repetir `?audio=sample` e `?audio=stream` com `&audio_vol=-16`: se a hipótese vale, os dois picos ficam iguais (uns 0,14); sem `audio_vol`, o golpe em amostra (-4 dB) mede 0,56 e o stream (-1 dB) 0,79.
- **Se confirmada:** não há defeito de dado, o pico de luta em amostra medido antes (+0,3 dBFS, 8 amostras acima de 0) estava 3 dB alto, e a folga de -3 dB do Diretor de Áudio precisa ser revista com a medida corrigida. Nada disso muda o padrão atual (stream) até a decisão do chefe.

## Decisão final (01/12/2026): artefato confirmado e padrão de volta em amostra

- **Release Manager (tap de 2 canais, audio-tap2-h5):** com `&audio_vol=-16`, amostra e stream dão o mesmo pico por golpe, 0,1408 nos dois. O "+3 dB" era do analisador de 6 canais, não do som. Hipótese da seção anterior confirmada.
- **Luta de 60 s com Master −3 dB (audio-tap2-h6):** amostra pico −3,04 dBFS, 0 estouros, 7 vozes no máximo, 0 erros; stream −4,0 dBFS. Atraso: amostra uns 8 a 11 ms, stream uns 51 a 56 ms.
- **Decisão do chefe:** padrão do pacote Web = AMOSTRA nos efeitos curtos (`AudioDirector.sample_by_default = true`); música, ambiente e laços em stream; `?audio=stream` é a saída de emergência. Testes: `audio_check` 90/90, GUT 76/76.
- **Não conferido no navegador:** Badalada abaixando a música, som posicional em amostra, luta do Vigia (mais vozes) e o ouvido de uma pessoa.
