# blender -b --python dump_ossos.py -- <glb> <saida.json> : cabeça/cauda de cada osso em coordenadas locais da malha (mesmas de tris_uv.npz)
import sys, json, bpy
glb, out = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
ob = max([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: len(o.data.vertices))
inv = ob.matrix_world.inverted()
d = {b.name: dict(cabeca=list((inv @ (arm.matrix_world @ b.head_local))), cauda=list((inv @ (arm.matrix_world @ b.tail_local)))) for b in arm.data.bones}
json.dump(d, open(out, "w"), indent=1)
print("OSSOS_OK", len(d), "escala_malha", list(ob.matrix_world.to_scale()))
