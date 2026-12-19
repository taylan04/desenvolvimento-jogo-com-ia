import bpy,struct,json,hashlib,math
import numpy as np
from mathutils import Vector,kdtree
from pathlib import Path
R=Path(__file__).resolve().parents[1];names=['Cabeca','MaoDireita'];original={}
bpy.ops.wm.open_mainfile(filepath=str(R/'source/estatua_justica.blend'))
for name in names:
 ob=bpy.data.objects[name];original[name]=[(v.co.copy(),v.normal.copy()) for v in ob.data.vertices]
bpy.ops.wm.open_mainfile(filepath=str(R/'Estatua_Justica_Ajustada.blend'))
expected={o.name:np.array([v.co[:] for v in o.data.vertices]) for o in bpy.context.scene.objects if o.type=='MESH'}
data=(R/'source/estatua_justica.glb').read_bytes();jl=struct.unpack_from('<I',data,12)[0];doc=json.loads(data[20:20+jl]);bstart=20+jl;bl,bt=struct.unpack_from('<II',data,bstart);assert bt==0x004e4942
oldbin=data[bstart+8:bstart+8+bl];binary=bytearray(oldbin);mask=np.zeros(len(binary),dtype=bool)
def info(ai):
 ac=doc['accessors'][ai];bv=doc['bufferViews'][ac['bufferView']];assert ac['componentType']==5126 and ac['type']=='VEC3'
 return ac,bv.get('byteOffset',0)+ac.get('byteOffset',0),bv.get('byteStride',12)
def convert(p):return (p.x,p.z,-p.y)
stats={'changed_meshes':names,'original_glb_sha256':hashlib.sha256(data).hexdigest(),'mapping_max_error':0,'source_normal_min_dot':1.0}
for name in names:
 mesh=next(m for m in doc['meshes'] if m['name']==name);ob=bpy.data.objects[name];kd=kdtree.KDTree(len(original[name]))
 for i,(p,n) in enumerate(original[name]):kd.insert(p,i)
 kd.balance()
 for prim in mesh['primitives']:
  pa,po,ps=info(prim['attributes']['POSITION']);na,no,ns=info(prim['attributes']['NORMAL']);assert pa['count']==na['count'];positions=[];normals=[]
  for i in range(pa['count']):
   a,b,c=struct.unpack_from('<3f',binary,po+i*ps);point=Vector((a,-c,b));_,index,distance=kd.find(point);assert distance<1e-6,(name,distance)
   stats['mapping_max_error']=max(stats['mapping_max_error'],distance)
   a,b,c=struct.unpack_from('<3f',binary,no+i*ns);normal=Vector((a,-c,b));dot=normal.dot(original[name][index][1]);stats['source_normal_min_dot']=min(stats['source_normal_min_dot'],dot);assert dot>.99,(name,dot)
   pos=convert(ob.data.vertices[index].co);norm=convert(ob.data.vertices[index].normal);positions.append(pos);normals.append(norm)
   struct.pack_into('<3f',binary,po+i*ps,*pos);struct.pack_into('<3f',binary,no+i*ns,*norm);mask[po+i*ps:po+i*ps+12]=True;mask[no+i*ns:no+i*ns+12]=True
  for ac,vals in [(pa,positions),(na,normals)]:
   if 'min' in ac:ac['min']=[min(v[j] for v in vals) for j in range(3)]
   if 'max' in ac:ac['max']=[max(v[j] for v in vals) for j in range(3)]
assert np.array_equal(np.frombuffer(oldbin,dtype=np.uint8)[~mask],np.frombuffer(binary,dtype=np.uint8)[~mask]);stats['other_binary_data_unchanged']=True
j=json.dumps(doc,separators=(',',':'),ensure_ascii=False).encode();j+=b' '*((-len(j))%4);total=12+8+len(j)+8+len(binary);out=struct.pack('<III',0x46546c67,2,total)+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(binary),0x004e4942)+binary
dest=R/'Estatua_Justica_Ajustada.glb';dest.write_bytes(out)
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(dest))
errors={}
for name in names:
 ob=bpy.data.objects[name];kd=kdtree.KDTree(len(expected[name]))
 for i,p in enumerate(expected[name]):kd.insert(Vector(p),i)
 kd.balance();errors[name]=max(kd.find(ob.matrix_world@v.co)[2] for v in ob.data.vertices);assert errors[name]<1e-6
stats['reimport_max_errors']=errors;stats['reimport_passed']=True;stats['glb_bytes']=len(out);stats['studio_import_tested']=False
(R/'validation.json').write_text(json.dumps(stats,indent=2));print('VALIDATED',json.dumps(stats),flush=True)
