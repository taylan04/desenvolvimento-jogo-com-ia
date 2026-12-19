import bpy,json,math,struct,sys
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[1];bpy.ops.wm.open_mainfile(filepath=str(R/'Sala_da_Justica.blend'))
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH'];verts=[o.matrix_world@v.co for o in meshes for v in o.data.vertices];lo=[min(v[i] for v in verts) for i in range(3)];hi=[max(v[i] for v in verts) for i in range(3)]
stats={'bounds_min':lo,'bounds_max':hi,'mesh_objects':len(meshes),'source_triangles':sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in meshes),'studio_tested':False,'lua_parser_available':False}
assert abs((hi[0]-lo[0])-18.55)<.01
data=(R/'Sala_da_Justica.glb').read_bytes();magic,ver,length=struct.unpack_from('<III',data);assert magic==0x46546c67 and ver==2 and length==len(data)
jlen=struct.unpack_from('<I',data,12)[0];doc=json.loads(data[20:20+jlen]);stats['glb_meshes']=len(doc['meshes']);stats['glb_triangles']=sum(doc['accessors'][p['indices']]['count']//3 for m in doc['meshes'] for p in m['primitives'])
print('COUNTS',stats,flush=True)
export_counts={m['name']:sum(doc['accessors'][p['indices']]['count']//3 for p in m['primitives']) for m in doc['meshes']}
stats['triangulation_differences']=[]
for o in meshes:
 o.data.calc_loop_triangles();n=len(o.data.loop_triangles);e=export_counts.get(o.data.name)
 if e is not None and e!=n:stats['triangulation_differences'].append({'object':o.name,'source':n,'export':e,'modifiers':[m.type for m in o.modifiers]})
print('DIFFERENCES',stats['triangulation_differences'],flush=True)
stats['max_primitive_triangles']=max(doc['accessors'][p['indices']]['count']//3 for m in doc['meshes'] for p in m['primitives']);assert stats['max_primitive_triangles']<=20000
stats['finite_vertices']=all(math.isfinite(c) for v in verts for c in v)
assert stats['finite_vertices']
stats['degenerate_source_triangles']=sum(sum(t.area<1e-14 for t in o.data.loop_triangles) for o in meshes)
assert abs(stats['source_triangles']-stats['glb_triangles'])<=stats['degenerate_source_triangles']
# Additional overview of the actual model.
if '--render' in sys.argv:
 s=bpy.context.scene;s.camera.location=(6,-6,7);s.camera.rotation_euler=(Vector((0,2,4))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.lens=18;s.render.resolution_x=1000;s.render.resolution_y=800;s.cycles.samples=20;s.render.filepath=str(R/'renders/visao_geral.png');bpy.ops.render.render(write_still=True)
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(R/'Sala_da_Justica.glb'));objects=[o for o in bpy.context.scene.objects if o.type=='MESH'];stats['reimport_triangles']=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in objects);assert stats['reimport_triangles']==stats['glb_triangles'];stats['glb_reimport_passed']=True
(R/'validation.json').write_text(json.dumps(stats,indent=2));print('ROOM_VALIDATED',stats,flush=True)
