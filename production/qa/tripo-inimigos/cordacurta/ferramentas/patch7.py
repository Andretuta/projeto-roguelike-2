import sys
def edit(p, pairs):
    t=open(p,encoding="utf8").read()
    for a,b in pairs:
        assert t.count(a)==1,("contagem",t.count(a),a[:70])
        t=t.replace(a,b)
    open(p,"w",encoding="utf8").write(t)
F=sys.argv[1]
edit(F+r"\render_cordacurta_v3.py",[
 ('"ne": float(kv.get("giro_ne", "0"))','"ne": float(kv.get("giro_ne", "25"))'),
 ('kv.get("dqs", "1") == "1"','kv.get("dqs", "0") == "1"'),
])
edit(F+r"\anim_cordacurta_v3.py",[
 ('ne_out=-22.0, ne_fwd=-35.0,','ne_out=-10.0, ne_fwd=0.0, ne_bob=0.02,'),
 ('ne_perna=0.035,','ne_perna=0.06,'),
 ('        if anim not in ("morte",):\n            p["perna_x"] = TUNE["ne_perna"]\n','        if anim not in ("morte",):\n            p["perna_x"] = TUNE["ne_perna"]\n            p["bob"] = p.get("bob", 0.0) + TUNE["ne_bob"]\n'),
])
print("ok")
