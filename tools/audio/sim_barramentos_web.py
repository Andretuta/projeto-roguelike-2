"""Simula, no node, o espelho de barramentos de amostra da Godot Web (o JavaScript GodotAudio.Bus do
index.js exportado) com as MESMAS chamadas que o jogo faz ao montar os barramentos, e confere se uma
voz de amostra no SFX chega ao destino. Sem navegador: o AudioContext é falso e só guarda ligações.
Os barramentos vêm de assets/data/audio_events.json (ordem, envio e volume do manifesto).
Uso: python -I tools/audio/sim_barramentos_web.py <index.js da exportação> [saida.json]
"""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[2]
manifest = json.loads((root / "assets/data/audio_events.json").read_text(encoding="utf-8"))
buses_spec = [[name, spec.get("send"), spec.get("volume_db", 0.0)] for name, spec in manifest["buses"].items()]
index_js = Path(sys.argv[1]).read_text(encoding="utf-8", errors="replace")
start = index_js.index("var GodotAudio={")
end = index_js.index(";function _godot_audio_get_sample_playback_position")
godot_audio = index_js[start:end]

harness = r"""
class FNode {
  constructor(kind) { this.kind = kind; this.out = new Set(); this.gain = { value: 1 }; }
  connect(d) { this.out.add(d); return d; }
  disconnect() { this.out.clear(); }
}
const dest = new FNode('destination');
const ctx = {
  destination: dest, currentTime: 0, sampleRate: 48000,
  createGain() { return new FNode('gain'); },
  createChannelSplitter() { return new FNode('splitter'); },
  createChannelMerger() { return new FNode('merger'); },
  createBufferSource() { return new FNode('source'); },
};
(0, eval)(GODOT_AUDIO_TEXT);
const GA = globalThis.GodotAudio;

const SPEC = BUSES_SPEC;  // [nome, envio, volume_db], na ordem do manifesto

function reset() {
  GA.ctx = ctx; GA.samples = new Map(); GA.sampleNodes = new Map(); GA.buses = []; GA.busSolo = null;
  dest.out.clear();
}
// Do nó, segue as ligações: chega ao destino? tem ciclo? quantos ganhos de bus pelo caminho?
function trace(node) {
  const seen = new Set(); let reached = false; let cycle = false;
  function walk(n, stack) {
    if (n === dest) { reached = true; return; }
    if (stack.has(n)) { cycle = true; return; }
    if (seen.has(n)) { return; }
    seen.add(n);
    const next = new Set(stack); next.add(n);
    for (const o of n.out) { walk(o, next); }
  }
  walk(node, new Set());
  return { chega_ao_destino: reached, ciclo: cycle };
}
function tagOf(bus, tags) { return tags.get(bus) || '?'; }
function report(titulo, tags) {
  const res = { titulo, ordem_js: GA.buses.map(b => tagOf(b, tags)), buses: {} };
  SPEC.forEach(([name], i) => {
    const b = GA.Bus.getBusOrNull(i);
    // A voz de amostra do jogo usa o bus de índice do motor: o JS pega GodotAudio.buses[i].
    res.buses[name] = { indice_motor: i, bus_js_nesse_indice: b ? tagOf(b, tags) : null,
                        confere: b ? tagOf(b, tags) === name : false, ...(b ? trace(b.getInputNode()) : {}) };
  });
  return res;
}
function applyBuses() {
  SPEC.forEach(([name, send, vol], i) => {
    GA.set_sample_bus_volume_db(i, vol);
    if (send) { GA.set_sample_bus_send(i, SPEC.findIndex(s => s[0] === send)); }
  });
  GA.set_sample_bus_mute(0, false);
}
function tagByCount(tags, knownBefore) {
  // Marca os buses novos na ordem de criação (o motor cria Music, Ambience, SFX, Warnings, UI).
  return GA.buses.filter(b => !knownBefore.has(b));
}

const results = {};

// A) O que o jogo fazia: set_sample_bus_count(1) no começo e um AudioServer.add_bus() por barramento (at_pos = -1).
{
  reset();
  const tags = new Map();
  GA.Bus.setCount(1); tags.set(GA.buses[0], 'Master');
  for (let i = 1; i < SPEC.length; i++) {
    const before = new Set(GA.buses);
    GA.add_sample_bus(-1);
    for (const nb of tagByCount(tags, before)) { tags.set(nb, SPEC[i][0]); }
  }
  applyBuses();
  results.add_bus = report('add_bus(-1) por barramento (como estava)', tags);
}
// B) Conserto: um AudioServer.set_bus_count(6) só (o motor chama set_sample_bus_count(6)).
{
  reset();
  const tags = new Map();
  GA.Bus.setCount(1); tags.set(GA.buses[0], 'Master');
  const before = new Set(GA.buses);
  GA.set_sample_bus_count(SPEC.length);
  GA.buses.filter(b => !before.has(b)).forEach((b, k) => tags.set(b, SPEC[k + 1][0]));
  applyBuses();
  results.set_bus_count = report('set_bus_count(6) uma vez (conserto)', tags);
}
console.log(JSON.stringify(results));
"""

with tempfile.TemporaryDirectory() as tmp:
    script = Path(tmp) / "sim.js"
    script.write_text("var GODOT_AUDIO_TEXT = " + json.dumps(godot_audio) + ";\nvar BUSES_SPEC = "
                      + json.dumps(buses_spec) + ";\n" + harness, encoding="utf-8")
    out = subprocess.run(["node", str(script)], capture_output=True, text=True, timeout=60)
    if out.returncode != 0:
        print(out.stderr)
        sys.exit(1)
    data = json.loads(out.stdout.strip().splitlines()[-1])

for key, res in data.items():
    print("==", res["titulo"])
    print("   ordem dos buses no JS:", res["ordem_js"])
    for name, info in res["buses"].items():
        print("   %-9s indice %d -> JS '%s'  confere=%s  chega_ao_destino=%s  ciclo=%s" % (
            name, info["indice_motor"], info["bus_js_nesse_indice"], info["confere"],
            info.get("chega_ao_destino"), info.get("ciclo")))
if len(sys.argv) > 2:
    Path(sys.argv[2]).write_text(json.dumps(data, indent=1, ensure_ascii=False), encoding="utf-8")
