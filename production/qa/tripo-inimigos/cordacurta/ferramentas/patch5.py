import sys
def edit(p, pairs):
    t=open(p,encoding="utf8").read()
    for a,b in pairs:
        assert t.count(a)==1,("contagem",t.count(a),a[:70])
        t=t.replace(a,b)
    open(p,"w",encoding="utf8").write(t)
F=sys.argv[1]
edit(F+r"\render_cordacurta_v3.py",[
 ('kv.get("garra_z", "0.125")','kv.get("garra_z", "0.20")'),
 ('elf[1].position, elf[1].color = P1_RAMPA, FERRO_BASE','elf[1].position, elf[1].color = float(kv.get("fp1", "0.22")), FERRO_BASE'),
 ('e3f = elf.new(0.56)','e3f = elf.new(float(kv.get("fp2", "0.84")))'),
])
edit(F+r"\anim_cordacurta_v3.py",[
 ('bg_fwd=158, bg_out=18,','bg_fwd=158, bg_out=-18,'),
 ('bg_fwd=172, bg_out=26,','bg_fwd=172, bg_out=-26,'),
 ('ne_out=-30.0,','ne_out=-30.0, ne_out_alto=48.0,'),
 ('        p["bg_out"] = p.get("bg_out", 0.0) + TUNE["ne_out"]\n','        p["bg_out"] = p.get("bg_out", 0.0) + (TUNE["ne_out_alto"] if (anim == "aviso" and k >= 1) else TUNE["ne_out"])\n'),
 ('dict(lean=16, bob=-0.020, shy=0.040, twist=10, bg_fwd=52, bg_out=16, bg_cot=0,','dict(lean=18, bob=-0.020, shy=0.045, twist=10, bg_fwd=30, bg_out=-4, bg_cot=0,'),
 ('dict(lean=12, bob=-0.014, shy=0.030, twist=8, bg_fwd=48, bg_out=16, bg_cot=0,','dict(lean=15, bob=-0.016, shy=0.038, twist=8, bg_fwd=28, bg_out=-3, bg_cot=0,'),
])
print("ok")
