"""Offline material turntable for art review, never a game capture.
blender -b -t 8 --factory-startup --python tools/inspect-hull.py
"""
import bpy as b,math,numpy as np,struct,os
from mathutils import Vector
from pathlib import Path
src=Path('game/Unity/Assets/Resources').resolve()
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
sc.render.engine='CYCLES'
sc.cycles.samples=int(os.getenv('SAMPLES','12'))
sc.cycles.max_bounces=3
sc.cycles.adaptive_threshold=.03
sc.cycles.use_denoising=False
sc.render.resolution_x=int(os.getenv('SIZE','1440'))
sc.render.resolution_y=int(sc.render.resolution_x*9/16)
sc.render.image_settings.file_format='JPEG'
sc.render.image_settings.quality=93
sc.view_settings.look='AgX - Medium High Contrast'
sc.world=b.data.worlds.new('Early haze')
sc.world.use_nodes=True
nodes=sc.world.node_tree.nodes
bg=nodes.get('Background')
sky=nodes.new('ShaderNodeTexSky')
sky.sky_type='NISHITA'
sky.sun_elevation=.22
sky.sun_rotation=2.19
sky.air_density=1.6
sky.dust_density=1.1
sky.sun_disc=False
sc.world.node_tree.links.new(sky.outputs[0],bg.inputs[0])
bg.inputs[1].default_value=.28
b.ops.object.light_add(type='SUN',location=(0,0,9))
sun=b.context.object
sun.rotation_euler=Vector((.85,.38,-.58)).to_track_quat('-Z','Y').to_euler()
sun.data.energy=4
sun.data.angle=.045
sun.data.color=(1,.76,.5)
lib={}
for line in (src/'palette.txt').read_text().splitlines():
    name,tex,tint,met,gloss=line.split()
    mat=b.data.materials.new(name)
    mat.use_nodes=True
    nd=mat.node_tree.nodes
    link=mat.node_tree.links.new
    bs=nd.get('Principled BSDF')
    bs.inputs['Metallic'].default_value=float(met)
    bs.inputs['Roughness'].default_value=1-float(gloss)
    mix=nd.new('ShaderNodeMixRGB')
    mix.blend_type='MULTIPLY'
    mix.inputs[0].default_value=1
    mix.inputs[2].default_value=tuple((c/255)**2.2 for c in bytes.fromhex(tint))+(1,)
    def image(suffix):
        node=nd.new('ShaderNodeTexImage')
        node.image=b.data.images.load(str(src/'Materials'/(tex+suffix+'.png')),check_existing=True)
        return node
    link(image('').outputs[0],mix.inputs[1])
    link(mix.outputs[0],bs.inputs['Base Color'])
    n=image('_n')
    n.image.colorspace_settings.name='Non-Color'
    normal=nd.new('ShaderNodeNormalMap')
    normal.inputs['Strength'].default_value=.64
    link(n.outputs[0],normal.inputs['Color'])
    link(normal.outputs[0],bs.inputs['Normal'])
    if name=='amber':
        bs.inputs['Emission Color'].default_value=(1,.3,.04,1)
        bs.inputs['Emission Strength'].default_value=8
    lib[name]=mat
def obj(name,p,t,mat,uv=None,n=None):
    data=b.data.meshes.new(name)
    data.from_pydata(p.tolist(),[],t.tolist())
    data.materials.append(mat)
    if uv is not None:
        data.uv_layers.new().data.foreach_set('uv',uv[t].astype('f').ravel())
    data.polygons.foreach_set('use_smooth',np.ones(len(t),dtype=bool))
    if n is not None:data.normals_split_custom_set_from_vertices(n.tolist())
    data.update()
    o=b.data.objects.new(name,data)
    sc.collection.objects.link(o)
    return o
def part(name,x,y,angle=0,z=.55):
    with open(src/'Ships'/(name+'.bytes'),'rb') as f:
        assert f.read(4)==b'PLT1'
        for i in range(struct.unpack('<i',f.read(4))[0]):
            mat=f.read(16).strip(b'\0').decode()
            a,c=struct.unpack('<ii',f.read(8))
            v=np.frombuffer(f.read(a*32),'<f4').reshape(-1,8)
            t=np.frombuffer(f.read(c*4),'<i4').reshape(-1,3)
            o=obj(name,v[:,:3],t,lib[mat],v[:,6:],v[:,3:6])
            o.location=(x,y,z)
            o.rotation_euler.z=angle
for x in (-2,0,2):
    for y in (-2,0,2):part('deck',x,y)
part('sail',2,0)
part('box',-2,0)
part('lamp',-2,2)
part('rail',0,2)
part('net',-2,-2)
part('still',2,-2)
part('crop',0,-2)
part('fiber',-.26,.41)
# A displaced studio water surface, separate from the Unity water shader.
m=b.data.materials.new('Studio sea')
m.use_nodes=True
nodes=m.node_tree.nodes
bs=nodes.get('Principled BSDF')
bs.inputs['Base Color'].default_value=(.006,.095,.134,1)
bs.inputs['Roughness'].default_value=.16
bs.inputs['IOR'].default_value=1.336
bs.inputs['Metallic'].default_value=.31
tex=nodes.new('ShaderNodeTexNoise')
tex.inputs['Scale'].default_value=1861
tex.inputs['Detail'].default_value=4
bump=nodes.new('ShaderNodeBump')
bump.inputs['Strength'].default_value=.34
bump.inputs['Distance'].default_value=.023
m.node_tree.links.new(tex.outputs['Fac'],bump.inputs['Height'])
m.node_tree.links.new(bump.outputs[0],bs.inputs['Normal'])
l=530
grid=np.sinh(np.linspace(-4.72,4.72,l))*6
x,y=np.meshgrid(grid,grid)
z=.112*np.sin(.36*x-.21*y)+.091*np.sin(.55*y)+.036*np.sin(2.81*x-3.85*y+.53*np.cos(x*3))+.028*np.cos(5.2*x+.7*y)
rng=np.random.default_rng(128)
z*=.38
for wavelength in [7,4.2,2.9,1.65,.88,.53,.26]:
    for k in range(3):
        a,phase=rng.uniform(0,6.28,2)
        z+=.018*wavelength**.7*np.sin((x*math.cos(a)+y*math.sin(a))*6.28/wavelength+phase)
i=np.arange(l*l).reshape(l,l)[:-1,:-1].reshape(-1,1)
obj('Water',np.stack((x,y,z),axis=-1).reshape(-1,3),(i+[0,1,l+1,0,l+1,l]).reshape(-1,3),m)
b.ops.object.camera_add()
cam=b.context.object
sc.camera=cam
cam.data.clip_end=560
for shot,eye,target,lens in [('yard',(-8.2,-11.8,5.51),(.14,.08,2.34),35),('workbench',(-.19,-2.39,1.8),(-1.82,.14,1.01),40)]:
    cam.location=eye
    cam.rotation_euler=(Vector(target)-Vector(eye)).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=lens
    sc.render.filepath=os.path.abspath(shot+'.jpg')
    b.ops.render.render(write_still=True)
