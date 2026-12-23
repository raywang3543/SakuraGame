"""Run in Blender on the extracted triangle stream, with the output glb path after --."""
import bpy, numpy as np, sys, os, glob
from math import pi,cos
bpy.ops.wm.read_factory_settings(use_empty=True)
tri=np.fromfile('garden.raw',np.float32).reshape(-1,3,12)
mats=[]
for i in range(len(glob.glob('tex*.png'))):
    m=bpy.data.materials.new('Garden%02d'%i)
    m.use_nodes=True
    ns=m.node_tree.nodes
    bs=ns.get('Principled BSDF')
    tex=ns.new('ShaderNodeTexImage')
    tex.image=bpy.data.images.load(os.path.abspath(f'tex{i}.png'))
    if tex.image.size[0]==256 and np.all(np.array(tex.image.pixels[:80])>.99):
        white=i
    m.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
    m.node_tree.links.new(tex.outputs['Alpha'],bs.inputs['Alpha'])
    m.use_backface_culling=False
    m.surface_render_method='DITHERED'
    mats.append(m)
print('White',white,flush=True)

def clip(poly,axis,dist):
    a,b=[],[]
    if not len(poly):return a,b
    p=poly[-1];d=p[axis]-dist(p)
    for q in poly:
        e=q[axis]-dist(q)
        if (d<0)!=(e<0):
            v=p+(q-p)*(d/(d-e));a.append(v);b.append(v)
        (a if e<0 else b).append(q)
        p,d=q,e
    return a,b

def part(data,axis,boundary,pins,extent):
    # Cut a triangular mesh against the extrusion of a scalloped line.
    u=2-axis
    line=[(-30.,boundary)]
    for c,sign in pins:
        for i in range(13):
            line.append((c-1.22+2.44*i/12,boundary+sign*1.0*(1-cos(pi*i/6))/2))
    line.append((30.,boundary))
    left=data[:,:,axis].max(axis=1)<boundary-1.14
    right=data[:,:,axis].min(axis=1)>boundary+1.14
    extra=[[],[]]
    def emit(side,poly):
        for j in range(2,len(poly)):
            extra[side].append((poly[0],poly[j-1],poly[j]))
    for tri in data[~(left|right)]:
        lo,hi=tri[:,u].min(),tri[:,u].max()
        remainder=tri
        for (l,x),(h,y) in zip(line,line[1:]):
            if h<=lo:continue
            if h<hi:
                stripe,remainder=clip(remainder,u,lambda p:h)
            else:stripe=remainder
            a,b=clip(stripe,axis,lambda p:x+(y-x)*(p[u]-l)/(h-l))
            emit(0,a);emit(1,b)
            if h>=hi:break
    # Internal cedar faces close the cut through the plinth.
    for (l,x),(h,y) in zip(line,line[1:]):
        l=max(l,extent[0]);h=min(h,extent[1])
        if h<=l: continue
        for side in (0,1):
            quad=[]
            for t,s,z in [(l,x,-1.87),(h,y,-1.87),(h,y,.105),(l,x,.105)]:
                v=np.zeros(12,np.float32)
                v[u]=t;v[axis]=s;v[1]=z
                v[axis+3]=1-2*side;v[u+3]=-(y-x)/(h-l)*v[axis+3]
                v[6:9]=[.34,.148,.065];v[11]=white
                quad.append(v)
            if (side==1) != (axis==0):quad.reverse()
            emit(side,quad)
    return tuple(np.concatenate([data[m],np.asarray(extra[k],np.float32)]) for k,m in enumerate([left,right]))

back,rest=part(tri,2,-2.8,[(-6.8,1),(-1.6,-1),(1.65,1),(6.7,-1)],(-9.2,9.2))
mid,front=part(rest,2,3.25,[(-6.35,1),(0,1),(6.25,-1)],(-9.2,9.2))
pieces=[]
for row,cuts,center,extent in [(back,[-3.17,.05,3.17],-5.8,(-9.18,-2.8)),(mid,[-3.25,3.25],.3,(-2.8,3.25)),(front,[-3.96,3.96],6.2,(3.25,9.18))]:
    for j,x in enumerate(cuts):
        first,row=part(row,0,x,[(center,(-1)**(j+len(pieces)//4))],extent)
        pieces.append(first)
    pieces.append(row)

for i,d in enumerate(pieces):
    v=d.reshape(-1,12)
    mesh=bpy.data.meshes.new('Slice%d'%i)
    obj=bpy.data.objects.new('Tile%d'%i,mesh)
    bpy.context.collection.objects.link(obj)
    mesh.vertices.add(len(v));mesh.loops.add(len(v));mesh.polygons.add(len(d))
    xyz=v[:,[0,2,1]].copy();xyz[:,1]*=-1
    mesh.vertices.foreach_set('co',xyz.astype('f').ravel())
    mesh.loops.foreach_set('vertex_index',np.arange(len(v),dtype='i'))
    mesh.polygons.foreach_set('loop_start',np.arange(0,len(v),3,dtype='i'))
    indices,ids=np.unique(np.rint(d[:,0,11]).astype('i'),return_inverse=True)
    for idx in indices:mesh.materials.append(mats[idx])
    mesh.polygons.foreach_set('material_index',ids.astype('i'))
    mesh.update()
    uv=mesh.uv_layers.new(name='UVMap')
    uv.data.foreach_set('uv',v[:,9:11].copy().ravel())
    c=mesh.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='POINT')
    c.data.foreach_set('color',np.column_stack([v[:,6:9],np.ones(len(v),np.float32)]).ravel())
    mesh.color_attributes.active_color=c
    normals=v[:,[3,5,4]].copy();normals[:,1]*=-1
    mesh.polygons.foreach_set('use_smooth',np.ones(len(d),dtype=bool))
    mesh.normals_split_custom_set_from_vertices(normals.tolist())
    print(i,len(d),xyz.min(0),xyz.max(0),flush=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(sys.argv[-1]),export_format='GLB',export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_yup=True)
