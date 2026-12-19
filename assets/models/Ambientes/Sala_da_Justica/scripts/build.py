import bpy,math,random,json
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi
R=Path(__file__).resolve().parents[1];random.seed(40)
bpy.ops.wm.open_mainfile(filepath=str(R.parent/'justica_rosto/Estatua_Justica_Ajustada.blend'))
for o in list(bpy.data.objects):
 if o.type!='MESH':bpy.data.objects.remove(o,do_unlink=True)
statue=list(bpy.context.scene.objects)
for o in statue:
 o.parent=None;o.name='Estatua_'+o.name
 for v in o.data.vertices:v.co=v.co*4.3+Vector((0,3.4,.8))
room=bpy.data.collections.new('Arquitetura');bpy.context.scene.collection.children.link(room);colliders=[]
def mat(name,c,metal=0,rough=.65):
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True;p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough;return m
stone=mat('Calcario envelhecido',(.27,.245,.19));dark=mat('Marmore noturno',(.029,.042,.043),.12,.27);gold=mat('Bronze arquitetonico',(.22,.14,.055),.78,.34);leaf=mat('Folhagem verde',(.035,.105,.055),0,.75);earth=mat('Terra',(.026,.018,.012));warm=mat('Alabastro luminoso',(.8,.55,.23));p=next(n for n in warm.node_tree.nodes if n.type=='BSDF_PRINCIPLED');p.inputs['Emission Color'].default_value=(1,.56,.21,1);p.inputs['Emission Strength'].default_value=2
def finish(o,name,m):
 o.name=name;o.data.materials.clear();o.data.materials.append(m)
 for c in list(o.users_collection):c.objects.unlink(o)
 room.objects.link(o)
 return o
def box(name,pos,size,m=stone,collision=False):
 bpy.ops.mesh.primitive_cube_add(size=1,location=pos);o=bpy.context.object;o.scale=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);finish(o,name,m)
 mod=o.modifiers.new('Arestas lapidadas','BEVEL');mod.width=.035;mod.segments=2;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
 if collision:colliders.append({'name':name,'position':pos,'size':size})
 return o
def cylinder(name,pos,r,depth,m=stone,n=48):
 bpy.ops.mesh.primitive_cylinder_add(vertices=n,radius=r,depth=depth,location=pos);o=finish(bpy.context.object,name,m)
 for p in o.data.polygons:p.use_smooth=True
 return o
def ring(name,pos,r,tube,m=gold):
 bpy.ops.mesh.primitive_torus_add(major_segments=64,minor_segments=8,location=pos,major_radius=r,minor_radius=tube);return finish(bpy.context.object,name,m)
box('Piso estrutural',(0,0,-.22),(18,17,.4),dark,True)
for x in range(-8,9,2):
 for y in range(-7,9,2):box('Laje de marmore',(x,y,.005),(1.98,1.98,.035),dark)
for x in [-8.6,8.6]:box('Filete de bronze',(x,0,.04),(.06,16,.025),gold)
for x in [-9,9]:box('Parede lateral',(x,0,5.7),(.35,17,11.4),stone,True)
box('Parede do tribunal',(0,8.5,5.7),(18,.35,11.4),stone,True)
for x in [-5.6,5.6]:box('Parede de entrada',(x,-8.5,5.7),(6.8,.35,11.4),stone,True)
box('Verga da entrada',(0,-8.5,8.4),(4.4,.35,6),stone,True)
for x in [-9,9]:
 for z in [.3,2.4,10.5,11]:box('Cornija lateral',(x,0,z),(.55,17,.16),gold if z==2.4 else stone)
for z in [.3,2.4,10.5,11]:box('Cornija posterior',(0,8.25,z),(18,.5,.16),stone)
for y in [-6,-1,4,7]:
 for x in [-7.5,7.5]:
  box('Plinto',(x,y,.25),(1.55,1.55,.5),stone,True)
  cylinder('Base da coluna',(x,y,.65),.68,.3);ring('Anel da base',(x,y,.82),.54,.08)
  # Fluted shaft, visible geometry rather than a plain cylinder.
  vv=[];ff=[];N=128
  for z,r in [(.8,.49),(1.2,.47),(8.8,.38),(9.2,.41)]:
   for j in range(N):a=j*2*pi/N;rr=r-.025*cos(a*24);vv.append((x+rr*cos(a),y+rr*sin(a),z))
  for k in range(3):
   for j in range(N):a=k*N+j;b=k*N+(j+1)%N;ff.append((a,b,b+N,a+N))
  me=bpy.data.meshes.new('Fuste');me.from_pydata(vv,[],ff);o=bpy.data.objects.new('Coluna canelada',me);room.objects.link(o);me.materials.append(stone)
  for z,r in [(9.2,.46),(9.35,.55),(9.5,.65)]:cylinder('Capitel',(x,y,z),r,.16)
  box('Abaco',(x,y,9.68),(1.45,1.45,.22),stone)
  for sg in [-1,1]:
   for a in range(12):
    t=a/11*2*pi;r=.19*(1-a/15);cylinder('Voluta ionica',(x+sg*.5+r*cos(t),y-.56,9.43+r*sin(t)),.045,.10,gold,12).rotation_euler[0]=pi/2
  colliders.append({'name':'Coluna','position':(x,y,4.8),'size':(1,9.6,1),'roblox':True})
for z,r in [(.12,3.1),(.32,2.8),(.55,2.5),(.72,2.2)]:cylinder('Degrau da estatua',(0,3.4,z),r,.18,dark);ring('Filete do degrau',(0,3.4,z+.1),r-.04,.025)
colliders.append({'name':'Dais','position':(0,3.4,.40),'size':(4.4,4.4,.8)})
for r in [1.35,1.5,2.0]:ring('Selo de julgamento',(0,-2,.055),r,.028,gold)
for j in range(24):
 a=j*2*pi/24;o=box('Marca radial',(1.75*cos(a),-2+1.75*sin(a),.055),(.16,.035,.02),gold);o.rotation_euler.z=a
for name,x,y in [('Receber',-3,-.6),('Oferecer',3,-.6),('Compartilhar',0,-5.2)]:
 cylinder('Pedestal_'+name,(x,y,.65),.48,1.3,dark);ring('Coroa_'+name,(x,y,1.32),.42,.045);cylinder('Luz_'+name,(x,y,1.34),.34,.035,warm)
 colliders.append({'name':'Pedestal','position':(x,y,.65),'size':(.9,.9,1.3)})
for x in [-5.7,5.7]:
 for y in [-5,2.2,6.8]:
  cylinder('Vaso grego',(x,y,.45),.55,.9,stone);ring('Borda do vaso',(x,y,.91),.55,.055);cylinder('Terra',(x,y,.9),.49,.02,earth)
  for j in range(15):
   a=j*2.4;length=random.uniform(.8,1.7);vv=[];ff=[]
   for k in range(14):
    t=k/13;rad=.10+.8*t;z=.94+length*sin(t*pi*.65);w=.13*sin(pi*t)
    for sign in [-1,1]:vv.append((x+rad*cos(a)+sign*w*sin(a),y+rad*sin(a)-sign*w*cos(a),z))
   for k in range(13):ff.append((2*k,2*k+1,2*k+3,2*k+2))
   me=bpy.data.meshes.new('Folha');me.from_pydata(vv,[],ff);o=bpy.data.objects.new('Folhagem',me);room.objects.link(o);me.materials.append(leaf);mod=o.modifiers.new('Folha espessa','SOLIDIFY');mod.thickness=.006;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
# Coffered ceiling framing an open central skylight.
for x in [-6,6]:box('Teto lateral',(x,0,11.4),(6,17,.25),stone,True)
for y in [-6,6]:box('Teto transversal',(0,y,11.4),(6,5,.25),stone,True)
for x in [-7.5,-4.5,4.5,7.5]:
 for y in [-6,-3,0,3,6]:box('Caixotao',(x,y,11.16),(2.8,2.8,.18),dark);box('Rebaixo do caixotao',(x,y,11.04),(2.4,2.4,.08),stone)
for x in [-3.1,3.1]:box('Moldura claraboia',(x,0,11.1),(.18,7.1,.3),gold)
for y in [-3.5,3.5]:box('Moldura claraboia',(0,y,11.1),(6.3,.18,.3),gold)
for x in [-6,6]:
 for y in [-4,4]:
  cylinder('Braseiro',(x,y,1.35),.32,.18,gold);cylinder('Suporte do braseiro',(x,y,.7),.12,1.3,gold)
  for j in range(5):bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,radius=.1,location=(x+.12*cos(j),y+.12*sin(j),1.56));o=finish(bpy.context.object,'Chama de apresentacao',warm);o.scale=(.7,.7,2.4)
# Saving includes the approved statue without remodeling it.
S=bpy.context.scene;world=bpy.data.worlds.new('Tribunal noturno');world.use_nodes=True;bg=next(n for n in world.node_tree.nodes if n.type=='BACKGROUND');bg.inputs[0].default_value=(.035,.05,.08,1);bg.inputs[1].default_value=.3;S.world=world
studio=bpy.data.collections.new('Apresentacao');S.collection.children.link(studio)
for name,pos,power,color,size in [('Claraboia',(0,0,11),2200,(.63,.77,1),5),('Estatua',(0,-1,9),1700,(1,.72,.42),4),('Entrada',(0,-7,5),1000,(.65,.78,1),5),('Recorte',(0,7,9),2200,(1,.64,.30),3)]:
 d=bpy.data.lights.new(name,'AREA');d.energy=power;d.color=color;d.size=size;o=bpy.data.objects.new(name,d);studio.objects.link(o);o.location=pos;o.rotation_euler=(Vector((0,3,4))-o.location).to_track_quat('-Z','Y').to_euler()
camdata=bpy.data.cameras.new('Entrada');cam=bpy.data.objects.new('Entrada',camdata);studio.objects.link(cam);cam.location=(0,-7.9,2.1);cam.rotation_euler=(Vector((0,2,4.6))-cam.location).to_track_quat('-Z','Y').to_euler();camdata.lens=20;S.camera=cam
S.render.engine='CYCLES';S.cycles.samples=32;S.cycles.use_denoising=True;S.render.threads_mode='FIXED';S.render.threads=6;S.render.resolution_x=1280;S.render.resolution_y=960;S.render.resolution_percentage=100;S.view_settings.view_transform='AgX';S.view_settings.exposure=0
bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(R/'Sala_da_Justica.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for o in S.objects:
 if o.type=='MESH':o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(R/'Sala_da_Justica.glb'),export_format='GLB',use_selection=True,export_animations=False)
(R/'colliders.json').write_text(json.dumps(colliders));S.render.filepath=str(R/'renders/tribunal.png');bpy.ops.render.render(write_still=True)
print('ROOM_READY',flush=True)
