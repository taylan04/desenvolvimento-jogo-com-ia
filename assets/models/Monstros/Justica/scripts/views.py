import bpy,sys,math
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[1];args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [];version=args[0] if args else 'antes'
path=R/'source/estatua_justica.blend' if version=='antes' else R/'Estatua_Justica_Ajustada.blend';bpy.ops.wm.open_mainfile(filepath=str(path))
s=bpy.context.scene
for o in list(s.objects):
 if o.type in ['LIGHT','CAMERA']:o.hide_render=True
world=bpy.data.worlds.new('Conferencia');world.use_nodes=True;bg=next(n for n in world.node_tree.nodes if n.type=='BACKGROUND');bg.inputs[0].default_value=(.12,.13,.15,1);bg.inputs[1].default_value=.5;s.world=world
for pos,energy,size in [((-.5,-.8,2.3),60,.8),((.6,-.1,1.9),35,.7),((0,.8,2.2),65,.7)]:
 dat=bpy.data.lights.new('Conferencia','AREA');dat.energy=energy;dat.shape='DISK';dat.size=size;ob=bpy.data.objects.new('Conferencia',dat);s.collection.objects.link(ob);ob.location=pos;ob.rotation_euler=(Vector((0,0,1.75))-ob.location).to_track_quat('-Z','Y').to_euler()
dat=bpy.data.cameras.new('Conferencia');cam=bpy.data.objects.new('Conferencia',dat);s.collection.objects.link(cam);s.camera=cam;dat.type='ORTHO'
s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.use_denoising=True;s.render.threads_mode='FIXED';s.render.threads=6;s.render.resolution_x=760;s.render.resolution_y=760;s.render.resolution_percentage=100
s.view_settings.view_transform='AgX';s.view_settings.exposure=-1.3;s.view_settings.gamma=1
clay=bpy.data.materials.new('Argila de conferencia');clay.use_nodes=True;bs=next(n for n in clay.node_tree.nodes if n.type=='BSDF_PRINCIPLED');bs.inputs['Base Color'].default_value=(.32,.34,.37,1);bs.inputs['Roughness'].default_value=.68
views=[('frente',(0,-1,1.77),(0,.015,1.76),.34),('perfil',(1,0,1.77),(0,.015,1.76),.34),('tres_quartos',(.65,-1,1.82),(0,.015,1.76),.34),('mao',(-.75,-1,2.15),(-.365,-.055,2.035),.23),('inteira',(1.39,-4.04,1.616),(-.08,0,1.08),2.48)]
views=[(name,{'frente':(-.423,-.906,1.77),'perfil':(.906,-.423,1.77),'tres_quartos':(.15,-1,1.80)}.get(name,pos),target,scale) for name,pos,target,scale in views]
if len(args)>1:views=[v for v in views if v[0] in args[1:]]
for name,pos,target,scale in views:
 cam.location=pos;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler();dat.ortho_scale=scale
 s.view_layers[0].material_override=clay if name in ['frente','perfil','mao'] else None
 s.render.filepath=str(R/'renders'/f'{version}_{name}.png');bpy.ops.render.render(write_still=True);print('VIEW',version,name,flush=True)
