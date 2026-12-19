import bpy,json,math
import numpy as np
from mathutils import Vector,kdtree
from pathlib import Path
R=Path(__file__).resolve().parents[1];bpy.ops.wm.open_mainfile(filepath=str(R/'source/estatua_justica.blend'))
ob=bpy.data.objects['Cabeca'];verts=[v.co.copy() for v in ob.data.vertices];kd=kdtree.KDTree(len(verts))
for i,p in enumerate(verts):kd.insert(p,i)
kd.balance();sample=[p for p in verts[::23] if 1.67<p.z<1.87];best=(1e9,0,0)
for angle in np.linspace(-35,15,51):
 n=Vector((math.cos(math.radians(angle)),math.sin(math.radians(angle)),0))
 for offset in np.linspace(-.025,.025,41):
  err=sum(kd.find(p-2*(p.dot(n)-float(offset))*n)[2]**2 for p in sample)
  if err<best[0]:best=(err,float(angle),float(offset))
n=Vector((math.cos(math.radians(best[1])),math.sin(math.radians(best[1])),0));v=Vector((-n.y,n.x,0));print('SYMMETRY',best,flush=True)
local=np.array([[p.dot(n)-best[2],p.dot(v),p.z] for p in verts]);np.save(R/'source/head.npy',local)
for z in np.arange(1.65,1.86,.01):
 sl=local[(abs(local[:,2]-z)<.005)&(abs(local[:,0])<.009)]
 if len(sl):print('CENTER',round(z,3),[round(float(a),5) for a in sl[np.argmin(sl[:,1])]],flush=True)
(R/'source/face_frame.json').write_text(json.dumps({'angle':best[1],'offset':best[2]}))
