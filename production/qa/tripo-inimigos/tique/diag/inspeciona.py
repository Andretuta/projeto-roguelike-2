import bpy, sys, bmesh
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\assets\art\concept\tripo-inimigos\tique_modelo_texto_v1_ajustado7.glb")
for o in bpy.data.objects:
    print("OBJ", o.name, o.type, tuple(round(v,3) for v in o.dimensions), tuple(round(v,3) for v in o.location), tuple(round(v,3) for v in o.scale))
    if o.type=="MESH":
        me=o.data; print("  verts",len(me.vertices),"faces",len(me.polygons),"mats",[m.name for m in me.materials])
        bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
        seen=set(); isl=[]
        for v in bm.verts:
            if v.index in seen: continue
            stack=[v]; comp=[]; seen.add(v.index)
            while stack:
                a=stack.pop(); comp.append(a.index)
                for e in a.link_edges:
                    b=e.other_vert(a)
                    if b.index not in seen: seen.add(b.index); stack.append(b)
            isl.append(comp)
        print("  ilhas", len(isl), sorted([len(c) for c in isl], reverse=True)[:40])
        co=np.array([tuple(o.matrix_world@v.co) for v in me.vertices])
        print("  bbox min", co.min(0).round(3), "max", co.max(0).round(3))
        for i,c in enumerate(sorted(isl,key=len,reverse=True)[:16]):
            p=co[c]; print("   ilha",i,len(c),"centro",p.mean(0).round(3),"min",p.min(0).round(2),"max",p.max(0).round(2))
for im in bpy.data.images: print("IMG", im.name, im.size[:])
