import sys, os, json, glob
from PIL import Image, ImageDraw, ImageFont
pasta, out = sys.argv[1], sys.argv[2]
med = json.load(open(sys.argv[4] if len(sys.argv) > 4 else "poses_def.json", encoding="utf-8"))["poses"]
nomes = sorted(med)
vistas = sys.argv[3].split(",") if len(sys.argv) > 3 else ["frente", "tq"]
cw, ch = 300, 345
cols = 3; rows = (len(nomes) + cols - 1) // cols
W = cols * cw * len(vistas); H = rows * (ch + 46)
sh = Image.new("RGB", (W, H), (24, 26, 36))
dr = ImageDraw.Draw(sh)
try: ft = ImageFont.truetype("arial.ttf", 17)
except Exception: ft = ImageFont.load_default()
for i, n in enumerate(nomes):
    c, r = i % cols, i // cols
    x0, y0 = c * cw * len(vistas), r * (ch + 46)
    for j, v in enumerate(vistas):
        im = Image.open(os.path.join(pasta, "%s__%s.png" % (n, v))).convert("RGB").resize((cw, ch), Image.LANCZOS)
        sh.paste(im, (x0 + j * cw, y0 + 46))
    m = med[n]
    dr.text((x0 + 6, y0 + 4), n, fill=(240, 240, 240), font=ft)
    txt = "haste+lente x corpo: %.1f cm [%s]" % (m["folga_cm_a_1m80"], m["mais_perto"])
    if "laminas_cm_a_1m80" in m: txt += "  | laminas: %.1f cm" % m["laminas_cm_a_1m80"]
    dr.text((x0 + 6, y0 + 24), txt, fill=(120, 220, 140) if m["folga_cm_a_1m80"] >= 6 else (255, 130, 110), font=ft)
sh.save(out)
print("folha", sh.size)
