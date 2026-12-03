"""sonda_esqueletos.py - (Blender -b) lista ossos e poses de descanso do UAL2 (Quaternius, CC0) e do
esqueleto do heroi (Tripo), e as acoes de espada do UAL2. Saida: JSON."""
import bpy, sys, json, os
kv = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:])
sys.path.insert(0, kv["ferr"])
import boneco_3d_para_tiras as B  # noqa
out = {}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=kv["ual2"])
a = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
mw = a.matrix_world
out["ual2_obj"] = {"name": a.name, "mw": [list(r) for r in mw], "parent": a.parent.name if a.parent else None}
out["ual2"] = {b.name: {"parent": b.parent.name if b.parent else None,
                        "head": list(mw @ b.head_local), "tail": list(mw @ b.tail_local), "roll_mat": [list(r) for r in (mw.to_3x3() @ b.matrix_local.to_3x3())]}
               for b in a.data.bones}
out["ual2_acoes"] = {ac.name: list(ac.frame_range) for ac in bpy.data.actions}
out["fps"] = bpy.context.scene.render.fps
# heroi
bpy.ops.wm.read_factory_settings(use_empty=True)
pivo, arms, malhas, acoes = B._acoes_do_glb(kv["heroi"])
h = arms[0]
mw = h.matrix_world
out["heroi_obj"] = {"name": h.name, "mw": [list(r) for r in mw], "parent": h.parent.name if h.parent else None}
out["heroi"] = {b.name: {"parent": b.parent.name if b.parent else None,
                         "head": list(mw @ b.head_local), "tail": list(mw @ b.tail_local), "roll_mat": [list(r) for r in (mw.to_3x3() @ b.matrix_local.to_3x3())]}
                for b in h.data.bones}
json.dump(out, open(kv["saida"], "w"), indent=0)
print("SONDA_OK", len(out["ual2"]), len(out["heroi"]), len(out["ual2_acoes"]))
