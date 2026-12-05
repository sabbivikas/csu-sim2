"""Run blender -b -P tools/wardrobe2/model.py from the project root."""
import bpy, math, struct, zlib, json, sys, re, random
from array import array
from pathlib import Path
from mathutils import Vector
root=Path.cwd()
sys.path.insert(0,str(root/'tools/wardrobe2'))
from styles import INVENTORY
from tailor import Pattern, top, bottom, footwear, hair, headwear, accessory, detail
out=root/'assets/wardrobe2'
src=root/'tools/wardrobe2/library'
rig=(root/'scripts/people/rig.gd').read_text()
names=re.findall(r'"(mixamorig_\w+)"',rig.split('const BONES :=')[1].split('const N :=')[0])
parents=json.loads(rig.split('const PARENT := ')[1].split('\n')[0])
coords=[tuple(map(float,s.split(','))) for s in re.findall(r'Vector3\(([^)]+)\)',rig.split('const POS :=')[1].split('## Where')[0])]
def blender(p):return (p[0],-p[2],p[1])
def smooth(a,b,x):
    k=min(1,max(0,(x-a)/(b-a)))
    return k*k*(3-2*k)
def chain(x,joints,bones):
    w={};prev=1
    for i,b in enumerate(bones):
        v=smooth(*joints[i],x) if i<len(joints) else 0
        if prev-v>0:w[b]=prev-v
        prev=v
    return w
def weights(reg,p):
    x,y,z=p
    if reg==2:
        drape=(1-smooth(1.44,1.565,y))*.90
        return {5:1-drape,4:drape*.40,3:drape*.60}
    if reg==11 and y<.72:
        side=smooth(-.05,.05,x)
        knee=1-smooth(.44,.58,y)
        return {14:(1-side)*(1-knee),15:(1-side)*knee,18:side*(1-knee),19:side*knee}
    if reg in (3,5):
        b=10 if reg==3 else 6
        return chain(-y,[(-1.545,-1.325),(-1.234,-1.066),(-.969,-.871)],[b,b+1,b+2,b+3])
    if reg in (7,9):
        b=18 if reg==7 else 14
        w=chain(-y,[(-.58,-.44),(-.205,-.025)],[b,b+1,b+2])
        toe=w.get(b+2,0)*smooth(-.185,-.035,-.22-z)
        if toe:w[b+3]=toe;w[b+2]-=toe
        return w
    w=chain(y,[(.848,1.232),(1.082,1.318),(1.17,1.47),(1.334,1.586),(1.433,1.627)],[0,1,2,3,4,5])
    thigh=1-smooth(.88,1.13,y)
    if reg!=11:thigh*=1-.48*smooth(0,.1,z)*smooth(.72,.86,y)-.43*smooth(0,.08,-z)*smooth(.84,.92,y)
    side=smooth(-(.05 if reg==11 else .12),(.05 if reg==11 else .12),x)
    shoulder=.68*smooth(1.20,1.42,y)*(1-smooth(1.41,1.59,y))
    for b in w:w[b]*=max(0,1-thigh-shoulder)
    w[14]=thigh*(1-side);w[18]=thigh*side
    arm=smooth(.17,.25,abs(x))
    w[6]=shoulder*(1-side)*(1-arm);w[10]=shoulder*side*(1-arm);w[11 if x>0 else 7]=shoulder*arm
    return w
bpy.ops.wm.read_factory_settings(use_empty=True)
arm=bpy.data.armatures.new('Mixamo bind pose')
rigobj=bpy.data.objects.new('CSU • 22 joint fit rig',arm)
bpy.context.collection.objects.link(rigobj);bpy.context.view_layer.objects.active=rigobj;rigobj.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for i,name in enumerate(names):
    b=arm.edit_bones.new(name);b.head=blender(coords[i])
    kids=[k for k,parent in enumerate(parents) if parent==i]
    b.tail=blender(coords[kids[0]]) if kids else b.head+Vector((0,0,.045))
    if parents[i]>=0:b.parent=arm.edit_bones[parents[i]]
bpy.ops.object.mode_set(mode='OBJECT');rigobj.select_set(False)
palette=[(.66,.40,.26),(.13,.075,.04),(.13,.32,.28),(.73,.57,.35),(.15,.25,.40),(.52,.37,.28),(.36,.21,.33),(.055,.055,.07),(.83,.80,.71),(.35,.29,.20)]
mats=[]
for i in range(16):
    mat=bpy.data.materials.new('Dye '+str(i));mat.diffuse_color=(*palette[min(i,len(palette)-1)],1);mats.append(mat)
stats={}
def packed(fmt,vals):return array(fmt,vals).tobytes()
for group,items in INVENTORY.items():
    coll=bpy.data.collections.new(group.title());bpy.context.scene.collection.children.link(coll)
    for id,title in items.items():
        key=group+'-'+id
        payload=b'';stats[key]=[]
        for lod in range(2):
            m=Pattern(bool(lod));m.family=group
            if group in ('top','bottom','shoes','hat','hair'):
                {'top':top,'bottom':bottom,'shoes':footwear,'hat':headwear,'hair':hair}[group](m,id)
            elif group in ("bag","audio","neckwear","hatclip") or (group,id)==("wrist","rings"):accessory(m,group,id)
            else:detail(m,group,id)
            mesh=bpy.data.meshes.new(key+str(lod));mesh.from_pydata([blender(p) for p in m.points],[],m.faces)
            mesh.update();mesh.calc_loop_triangles()
            n=len(m.points);indices=[i for tri in mesh.loop_triangles for i in reversed(tri.vertices)]
            codes=m.codes
            joints=[];values=[]
            for p,code in zip(m.points,codes):
                pairs=sorted(weights(code[1],p).items(),key=lambda pair:-pair[1])[:4]
                total=sum(v for b,v in pairs)
                while len(pairs)<4:pairs.append((0,0))
                joints.extend(b for b,v in pairs);values.extend(v/total for b,v in pairs)
            payload+=struct.pack('<II',n,len(indices))
            payload+=packed('f',(v for p in m.points for v in p))
            payload+=packed('f',(v for pt in mesh.vertices for v in (pt.normal.x,pt.normal.z,-pt.normal.y)))
            payload+=bytes(q for c in codes for q in c)
            payload+=bytes(joints)+packed('f',values)+packed('i',indices)
            stats[key].append(len(indices)//3)
            if lod==1:
                bpy.data.meshes.remove(mesh);continue
            obj=bpy.data.objects.new(title,mesh);coll.objects.link(obj)
            for mat in mats:mesh.materials.append(mat)
            for face in mesh.polygons:
                face.material_index=codes[face.vertices[0]][0];face.use_smooth=True
            uv=mesh.uv_layers.new(name='Pattern grain')
            for loop in mesh.loops:
                x,y,z=m.points[loop.vertex_index];uv.data[loop.index].uv=(math.atan2(z,x)/(2*math.pi)+.5,y*2)
            groups=[obj.vertex_groups.new(name=name) for name in names]
            for i in range(n):
                for j in range(4):
                    if values[i*4+j]:groups[joints[i*4+j]].add([i],values[i*4+j],'REPLACE')
            mod=obj.modifiers.new('Mixamo fit','ARMATURE');mod.object=rigobj
            obj.parent=rigobj;obj.hide_set(True)
        (out/(key+'.wmesh')).write_bytes(struct.pack('<I',len(payload))+zlib.compress(payload,9))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(src/'Campus wardrobe.blend'),compress=True)
(root/'tools/wardrobe2/statistics.json').write_text(json.dumps(stats,indent=1)+'\n')
