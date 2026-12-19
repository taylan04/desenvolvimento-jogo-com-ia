import bpy,json
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(R/'source/estatua_justica.blend'))
info=[]
for o in bpy.context.scene.objects:
 d={'name':o.name,'type':o.type,'location':list(o.location),'rotation':list(o.rotation_euler),'scale':list(o.scale)}
 if o.type=='MESH':
  vv=[o.matrix_world@v.co for v in o.data.vertices];d.update(vertices=len(vv),polygons=len(o.data.polygons),bounds=[[min(v[i] for v in vv) for i in range(3)],[max(v[i] for v in vv) for i in range(3)]],materials=[m.name for m in o.data.materials],modifiers=[(m.name,m.type) for m in o.modifiers],uv=[u.name for u in o.data.uv_layers])
 info.append(d)
(R/'source/inventory.json').write_text(json.dumps({'objects':info,'images':[{'name':im.name,'size':list(im.size),'packed':bool(im.packed_file)} for im in bpy.data.images]},indent=2));print(json.dumps(info),flush=True)
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH'];vv=[o.matrix_world@v.co for o in meshes for v in o.data.vertices];lo=Vector([min(v[i] for v in vv) for i in range(3)]);hi=Vector([max(v[i] for v in vv) for i in range(3)]);center=(lo+hi)/2;span=max(hi-lo)
s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=16;s.cycles.use_denoising=True;s.render.threads_mode='FIXED';s.render.threads=6;s.render.resolution_x=650;s.render.resolution_y=850;s.render.resolution_percentage=100
world=bpy.data.worlds.new('Inspection');world.use_nodes=True;bg=next(n for n in world.node_tree.nodes if n.type=='BACKGROUND');bg.inputs[0].default_value=(.25,.25,.25,1);bg.inputs[1].default_value=.5;s.world=world
studio=bpy.data.collections.new('INSPECAO');s.collection.children.link(studio)
for k,p in enumerate([(-1,-2,2),(2,0,1),(0,2,2)]):
 dat=bpy.data.lights.new('Softbox','AREA');dat.energy=span*span*90;dat.shape='DISK';dat.size=span;ob=bpy.data.objects.new('Softbox',dat);studio.objects.link(ob);ob.location=center+Vector(p)*span;ob.rotation_euler=(center-ob.location).to_track_quat('-Z','Y').to_euler()
dat=bpy.data.cameras.new('Inspection');cam=bpy.data.objects.new('Inspection',dat);studio.objects.link(cam);s.camera=cam;dat.type='ORTHO';dat.ortho_scale=span*1.16
for label,axis in [('A',(0,-3,.1)),('B',(3,0,.1))]:
 cam.location=center+Vector(axis)*span;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();s.render.filepath=str(R/'renders'/f'original_{label}.png');bpy.ops.render.render(write_still=True)
bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(R/'source/inspection.blend'),compress=True)
