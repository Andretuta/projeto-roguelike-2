import sys
p=sys.argv[1]; t=open(p,encoding="utf8").read()
def rep(a,b):
    global t
    assert t.count(a)==1,("contagem",t.count(a),a[:70])
    t=t.replace(a,b)
rep('SOMBRA_CORPO = (0.82, 0.79, 0.80, 1.0)\nMEIO_CORPO = (1.16, 1.09, 1.00, 1.0)',
 'SOMBRA_K = float(kv.get("sombra", "0.70"))\nMEIO_K = float(kv.get("meio", "1.20"))\nP1_RAMPA = float(kv.get("p1", "0.20"))\nSOMBRA_CORPO = (SOMBRA_K, SOMBRA_K * 0.96, SOMBRA_K * 0.98, 1.0)\nMEIO_CORPO = (MEIO_K, MEIO_K * 0.94, MEIO_K * 0.86, 1.0)')
rep('luz = monta_rampa(nodes, links, bw.outputs[0], SOMBRA_CORPO, MEIO_CORPO, CLARO_CORPO, 0.14, 0.56)',
 'luz = monta_rampa(nodes, links, bw.outputs[0], SOMBRA_CORPO, MEIO_CORPO, CLARO_CORPO, P1_RAMPA, 0.56)')
rep('    links.new(mul.outputs[2], mv.inputs[6])',
'''    # FERRO: cintas, garras e pes saem em ferro (#383C47 sombra, #4A4F5C base, #6B7285 luz) em 3 tons de borda dura
    ferro_sai = mul.outputs[2]
    if fonte is not None:
        sep_h = nodes.new("ShaderNodeSeparateColor")
        sep_h.mode = "HSV"
        links.new(fonte, sep_h.inputs[0])
        mr_s = nodes.new("ShaderNodeMapRange")
        mr_s.clamp = True
        mr_s.inputs["From Min"].default_value = FERRO_S0
        mr_s.inputs["From Max"].default_value = FERRO_S1
        mr_s.inputs["To Min"].default_value = 1.0
        mr_s.inputs["To Max"].default_value = 0.0
        links.new(sep_h.outputs[1], mr_s.inputs["Value"])
        rf = nodes.new("ShaderNodeValToRGB")
        rf.color_ramp.interpolation = "CONSTANT"
        elf = rf.color_ramp.elements
        elf[0].position, elf[0].color = 0.0, FERRO_SOMBRA
        elf[1].position, elf[1].color = P1_RAMPA, FERRO_BASE
        e3f = elf.new(0.56)
        e3f.color = FERRO_LUZ
        links.new(bw.outputs[0], rf.inputs[0])
        mr_v = nodes.new("ShaderNodeMapRange")
        mr_v.clamp = True
        mr_v.inputs["From Min"].default_value = 0.03
        mr_v.inputs["From Max"].default_value = 0.30
        mr_v.inputs["To Min"].default_value = 0.82
        mr_v.inputs["To Max"].default_value = 1.22
        links.new(sep_h.outputs[2], mr_v.inputs["Value"])
        det = nodes.new("ShaderNodeVectorMath")
        det.operation = "SCALE"
        links.new(rf.outputs[0], det.inputs[0])
        links.new(mr_v.outputs[0], det.inputs["Scale"])
        mfe = nodes.new("ShaderNodeMix")
        mfe.data_type, mfe.blend_type = "RGBA", "MIX"
        links.new(mr_s.outputs[0], mfe.inputs[0])
        links.new(mul.outputs[2], mfe.inputs[6])
        links.new(det.outputs[0], mfe.inputs[7])
        ferro_sai = mfe.outputs[2]
    links.new(ferro_sai, mv.inputs[6])''')
rep('VERM_NODES = []','''VERM_NODES = []
FERRO_S0 = float(kv.get("ferro_s0", "0.60"))
FERRO_S1 = float(kv.get("ferro_s1", "0.76"))


def _hex_lin(h):
    return (srgb_lin(int(h[0:2], 16) / 255), srgb_lin(int(h[2:4], 16) / 255), srgb_lin(int(h[4:6], 16) / 255), 1.0)


FERRO_SOMBRA = _hex_lin("383C47")
FERRO_BASE = _hex_lin("4A4F5C")
FERRO_LUZ = _hex_lin("6B7285")''')
open(p,"w",encoding="utf8").write(t); print("ok")
