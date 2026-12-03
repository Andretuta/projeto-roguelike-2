# uso: python -I mede_entrega.py <atlas_antes.json> <atlas_depois.json>
import json, sys
a = json.load(open(sys.argv[1])); b = json.load(open(sys.argv[2]))
for an in ("idle", "andar"):
    for d in ("se", "ne"):
        fa, fb = a["animations"][an][d], b["animations"][an][d]
        ha = [f["h"] for f in fa]; hb = [f["h"] for f in fb]
        ba = [f["oy"] + f["h"] for f in fa]; bb = [f["oy"] + f["h"] for f in fb]
        wa = [f["w"] for f in fa]; wb = [f["w"] for f in fb]
        print(f"{an} {d}: altura antes {ha} (var {max(ha)-min(ha)})  depois {hb} (var {max(hb)-min(hb)}) | base(oy+h) antes {ba} depois {bb} | largura antes {wa} depois {wb}")
