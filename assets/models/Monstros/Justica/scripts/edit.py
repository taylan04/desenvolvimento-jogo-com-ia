import bpy,math,json,hashlib,struct
import numpy as np
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[1];bpy.ops.wm.open_mainfile(filepath=str(R/'source/estatua_justica.blend'))
frame=json.loads((R/'source/face_frame.json').read_text());angle=math.radians(frame['angle']);n=Vector((math.cos(angle),math.sin(angle),0));forward=Vector((-n.y,n.x,0));offset=frame['offset']
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def g(x,z,xc,zc,sx,sz):return math.exp(-((x-xc)/sx)**2-((z-zc)/sz)**2)
def fingerprint(ob):
 a=np.empty(len(ob.data.vertices)*3,np.float32);ob.data.vertices.foreach_get('co',a);return hashlib.sha256(a.tobytes()).hexdigest()
before={o.name:fingerprint(o) for o in bpy.context.scene.objects if o.type=='MESH'};deltas={}
head=bpy.data.objects['Cabeca']
for ve in head.data.vertices:
 old=ve.co.copy();x=old.dot(n)-offset;y=old.dot(forward);z=old.z
 front=1-smooth(-.045,-.012,y)
 # Smooth compact transitions retain the original band, ears, hair and neck joint.
 envelope=smooth(1.650,1.675,z)*(1-smooth(1.785,1.800,z))*front
 # Nasal tip and bridge: real projection, subtly raised tip, restrained alar width.
 tip=g(x,z,0,1.758,.017,.018);bridge=g(x,z,0,1.781,.011,.023)
 dy=-.009*tip-.002*bridge
 dy+=.0017*(g(x,z,-.011,1.750,.004,.004)+g(x,z,.011,1.750,.004,.004))
 dz=.0028*g(x,z,0,1.754,.014,.014)
 # Reduce the projected mouth mound without erasing the existing lip cleft.
 mouth=g(x,z,0,1.729,.025,.012)
 dy+=.0065*mouth
 dz+=-(z-1.732)*.15*g(x,z,0,1.732,.025,.013)
 # Submental fullness, chin and mandibular width.
 dy+=.005*g(x,z,0,1.693,.038,.018)+.006*g(x,z,0,1.680,.036,.014)
 dz+=.0025*g(x,z,0,1.680,.033,.015)
 dx=-x*.085*math.exp(-((z-1.706)/.032)**2)*smooth(.016,.040,abs(x))
 # Retain a modest, rounded tip and soften the broad cheek-to-jaw transition.
 dx-=x*.055*g(x,z,0,1.752,.023,.014)
 ve.co=old+(n*dx+forward*dy+Vector((0,0,dz)))*envelope
 deltas[str(ve.index)]=list(ve.co-old)
head.data.update()
hand=bpy.data.objects['MaoDireita']
for ve in hand.data.vertices:
 z=ve.co.z
 if 1.986<z<2.065:
  t=(z-1.986)/.079;ve.co.y-=.010*math.sin(math.pi*t)**2
hand.data.update()
after={o.name:fingerprint(o) for o in bpy.context.scene.objects if o.type=='MESH'}
changed=[name for name in before if before[name]!=after[name]];assert set(changed)=={'Cabeca','MaoDireita'}
stats={'changed_objects':changed,'unchanged_objects':[name for name in before if before[name]==after[name]],'vertex_counts_preserved':True,'materials_preserved':True,'original_blend_sha256':hashlib.sha256((R/'source/estatua_justica.blend').read_bytes()).hexdigest(),'head_max_displacement':max(Vector(v).length for v in deltas.values())}
(R/'edits.json').write_text(json.dumps(stats,indent=2,ensure_ascii=False));np.savez_compressed(R/'source/head_edit_deltas.npz',deltas=np.array(list(deltas.values())))
head['Ajustes']='Nariz com maior projecao e ponta levemente elevada; labios menos projetados; queixo e mandibula refinados.'
hand['Ajustes']='Flexao suave do punho, preservando a base e os dedos em contato com a argola.'
bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(R/'Estatua_Justica_Ajustada.blend'),compress=True)
data=(R/'source/estatua_justica.glb').read_bytes();length=struct.unpack_from('<I',data,12)[0];doc=json.loads(data[20:20+length]);(R/'source/glb_structure.json').write_text(json.dumps(doc,indent=2))
print('EDITED',json.dumps(stats),flush=True)
