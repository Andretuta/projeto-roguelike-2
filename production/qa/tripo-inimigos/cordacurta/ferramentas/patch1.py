import sys
p=sys.argv[1]; t=open(p,encoding="utf8").read()
t=t.replace("import anim_cordacurta_v2 as A","import anim_cordacurta_v3 as A")
ins='''
# --- massas para medir o eixo do tronco na tela ---
pesocorpo = np.zeros(len(REST))
for v in me.vertices:
    for g in v.groups:
        if vg[g.group] == "Corpo":
            pesocorpo[v.index] += g.weight
_cm = pesocorpo > 0.95
IDX_BASE = np.where(_cm & (REST[:, 2] > 0.22) & (REST[:, 2] < 0.27))[0]
IDX_TOPO = np.where(_cm & (REST[:, 2] > 0.56) & (REST[:, 2] < 0.62))[0]
_ck = np.where(pesochave > 0.5)[0]
IDX_PONTA = _ck[np.argsort(-REST[_ck, 2])[:max(20, len(_ck) // 50)]]

'''
t=t.replace('print(f"MASCARAS pes=', ins+'print(f"MASCARAS pes=',1)
fn='''def eixos_tela(ps):
    cs = [inv @ q_ for q_ in ps]

    def med(idx):
        return Vector((sum(cs[i].x for i in idx) / len(idx), sum(cs[i].y for i in idx) / len(idx), 0.0))
    b, t_, k = med(IDX_BASE), med(IDX_TOPO), med(IDX_PONTA)
    pe_ = [cs[i] for i in np.where(PES)[0]]
    pm = Vector((sum(c.x for c in pe_) / len(pe_), sum(c.y for c in pe_) / len(pe_), 0.0))

    def ang(a, c):
        return round(math.degrees(math.atan2(c.x - a.x, c.y - a.y)), 1)
    return {"tronco_graus": ang(b, t_), "pes_a_chave_graus": ang(pm, k), "pes_a_topo_graus": ang(pm, t_)}


'''
t=t.replace('info = {"altura_px_pedida"', fn+'info = {"altura_px_pedida"',1)
t=t.replace('"x_max_px": round(max(c.x for c in cs) / B.PX, 1),','"x_max_px": round(max(c.x for c in cs) / B.PX, 1),\n                **eixos_tela(pontos()),',1)
open(p,"w",encoding="utf8").write(t)
