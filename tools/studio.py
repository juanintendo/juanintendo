"""Blender 4.3.2 • clay miniature studio. Run from the project root.
blender -b -t 4 --factory-startup --python-exit-code 1 --python tools/studio.py -- hero 0
Modes hero, frames, model, bear, pin, mouth, fruit. Cart index 0 EFE, 1 Tío Rico.
"""
import bpy as b, sys, os, math as m
from mathutils import Vector
from pathlib import Path
out=Path.cwd()/'build'/'renders'
out.mkdir(parents=True,exist_ok=True)
args=sys.argv[sys.argv.index('--')+1:]
mode=args[0]
team=int(args[1]) if len(args)>1 else 0
pi=m.pi
tau=m.tau
def setup():
    b.ops.wm.read_factory_settings(use_empty=True)
    s=b.context.scene
    s.world=b.data.worlds.new("Cyclorama")
    s.world.color=(.54,.48,.68)
    s.render.engine='CYCLES'
    s.cycles.device='CPU'
    s.cycles.use_denoising=False
    s.cycles.max_bounces=4
    s.cycles.use_adaptive_sampling=True
    s.cycles.adaptive_threshold=.09
    s.render.film_transparent=True
    s.render.image_settings.file_format='PNG'
    s.render.image_settings.color_mode='RGBA'
    s.render.resolution_percentage=100
    s.view_settings.view_transform='AgX'
    s.view_settings.look='AgX - Medium High Contrast'
    b.ops.object.camera_add()
    s.camera=b.context.object
    s.camera.data.type='ORTHO'
    return s
s=setup()
def cam(p,scale):
    s.camera.location=p
    s.camera.rotation_euler=(-Vector(p)).to_track_quat('-Z','Y').to_euler()
    s.camera.data.ortho_scale=scale
def light(pos,rgb,power,w,h):
    b.ops.object.light_add(type='AREA',location=pos)
    ob=b.context.object
    ob.data.shape='RECTANGLE'
    ob.data.energy=power
    ob.data.size=w
    ob.data.size_y=h
    ob.data.color=rgb
    ob.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
light((-4,-5,7),(1,.87,.7),670,5,3)
light((5,-3,4),(.77,.85,1),390,1.1,5)
light((-4,3,2),(1,.045,.24),900,1,6)
light((2,4,4),(.15,.82,1),1200,5,2)
light((0,-1,-5),(.53,.19,1),115,4,1)

def material(name,col,rough=.37,metal=0,coat=.19,grain=.0):
    mat=b.data.materials.new(name)
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    links=mat.node_tree.links
    bs=nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value=(*col,1)
    bs.inputs['Roughness'].default_value=rough
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Coat Weight'].default_value=coat
    bs.inputs['Coat Roughness'].default_value=.21
    if grain:
        noise=nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value=28
        noise.inputs['Detail'].default_value=3
        bump=nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value=grain
        bump.inputs['Distance'].default_value=.018
        links.new(noise.outputs['Fac'],bump.inputs['Height'])
        links.new(bump.outputs[0],bs.inputs['Normal'])
    return mat
shell=material("Helado",(.88,.81,.65) if not team else (.68,.83,1),.35,grain=.22)
red=material("Fresa",(.66,.009,.018),.28,.08,grain=.15)
dark=material("Licorice",(.008,.003,.021),.47,grain=.24)
tire=material("Caucho",(.018,.012,.034),.6,grain=.45)
yellow=material("Mango",(1,.62,.005),.28)
cyan=material("Azul",(.006,.22,.85),.27)
green=material("Lima",(.086,.58,.04))
steel=material("Acero",(.81,.8,.86),.17,.95)
def obj(mat,bevel=0,sm=True):
    o=b.context.object
    o.data.materials.append(mat)
    if bevel:
        bev=o.modifiers.new("Round","BEVEL")
        bev.width=bevel
        bev.segments=5
        bev.harden_normals=True
        o.modifiers.new("Normals","WEIGHTED_NORMAL")
    if sm:
        for p in o.data.polygons: p.use_smooth=True
    return o
def cube(pos,dims,mat,bevel=.04):
    b.ops.mesh.primitive_cube_add(size=1,location=pos)
    o=b.context.object
    for v in o.data.vertices:
        for i in range(3): v.co[i]*=dims[i]
    return obj(mat,bevel)
def sphere(pos,scale,mat):
    b.ops.mesh.primitive_uv_sphere_add(segments=44,ring_count=28,location=pos)
    o=obj(mat)
    o.scale=scale
    return o
def cyl(pos,r,l,mat,axis='y',bevel=.02):
    rot=(pi/2,0,0) if axis=='y' else ((0,pi/2,0) if axis=='x' else (0,0,0))
    b.ops.mesh.primitive_cylinder_add(vertices=56,radius=r,depth=l,location=pos,rotation=rot)
    return obj(mat,bevel)
def tube(coords,r,mat):
    cu=b.data.curves.new('Bend','CURVE')
    cu.dimensions='3D'
    cu.bevel_depth=r
    cu.bevel_resolution=5
    cu.use_fill_caps=True
    sp=cu.splines.new('BEZIER')
    sp.bezier_points.add(len(coords)-1)
    for p,v in zip(sp.bezier_points,coords):
        p.co=v
        p.handle_left_type=p.handle_right_type='AUTO'
    o=b.data.objects.new('Bend',cu)
    b.context.collection.objects.link(o)
    cu.materials.append(mat)
    return o
def empty(pos=(0,0,0)):
    b.ops.object.empty_add(location=pos)
    return b.context.object
def parent(o,p):
    o.parent=p
    o.matrix_parent_inverse=p.matrix_world.inverted()
def render(name,size,samples):
    s.render.resolution_x=s.render.resolution_y=size
    s.cycles.samples=samples
    s.render.filepath=str(out/(name+'.png'))
    b.ops.render.render(write_still=True)
def lettering(word,center,w,h,mat,side=0):
    b.ops.object.text_add(location=center,rotation=(pi/2,0,side))
    ob=b.context.object
    ob.data.body=word
    ob.data.align_x='CENTER'
    ob.data.align_y='CENTER'
    face='DejaVuSans-Bold.ttf' if team else 'DejaVuSerif-Bold.ttf'
    ob.data.font=b.data.fonts.load('/usr/share/fonts/truetype/dejavu/'+face,check_existing=True)
    ob.data.extrude=.013
    ob.data.bevel_depth=.006
    ob.data.bevel_resolution=3
    ob.data.materials.append(mat)
    b.context.view_layer.update()
    ob.scale.x=w/ob.dimensions.x
    ob.scale.y=h/ob.dimensions.y
    return ob

def cart():
    pivot=empty()
    for x in [-1.04,1.04]:
        axle=cyl((x,0,-.975),.095,1.97,steel)
        parent(axle,pivot)
        for y in [-.69,.69]:
            mount=cube((x,y,-.7),(.29,.14,.56),dark)
            parent(mount,pivot)
    wheels=[]
    for x in [-1.04,1.04]:
        for side in (-1,1):
            y=.83*side
            o=empty((x,y,-.975))
            parent(o,pivot)
            wheels.append(o)
            parent(cyl((x,y,-.975),.377,.27,tire,bevel=.082),o)
            for radius,depth,ink in [(.272,.139,dark),(.236,.15,red if team else steel),(.176,.156,dark),(.137,.17,red),(.076,.19,steel)]:
                parent(cyl((x,y+side*depth,-.975),radius,.04,ink,bevel=.012),o)
            for j in range(6):
                a=tau*j/6
                parent(cyl((x+.202*m.sin(a),y+side*.178,-.975+.202*m.cos(a)),.021,.009,dark,bevel=.003),o)
            for j in range(3):
                a=tau*j/3
                parent(sphere((x+.306*m.sin(a),y+side*.13,-.975+.306*m.cos(a)),(.032,.01,.032),shell),o)
    body=empty((0,0,-.51))
    parent(body,pivot)
    existing=set(b.data.objects)
    # Extruded profile with a rounded nose and short flat back.
    shape=[(-1.6,-.45),(1.6,-.45),(1.43,.04),(1.18,.74),(.99,1.06),(.74,1.20),(-.98,1.20),(-1.28,1.09),(-1.48,.76)]
    if team: shape=[(-1.58,-.45),(1.6,-.45),(1.43,.04),(1.28,.90),(1.08,1.13),(.82,1.20),(-1.06,1.2),(-1.31,1.08),(-1.45,.87)]
    n=len(shape)
    vertices=[(x,y,z) for y in (-.84,.84) for x,z in shape]
    faces=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
    for i in range(n):
        j=(i+1)%n
        faces.append((j,i,i+n,j+n))
    mesh=b.data.meshes.new("Tin")
    mesh.from_pydata(vertices,[],faces)
    o=b.data.objects.new("Tin",mesh)
    b.context.collection.objects.link(o)
    b.context.view_layer.objects.active=o
    obj(shell,.16)
    cube((0,0,-.58),(3.1,1.61,.14),dark,.067)
    cube((0,0,-.46),(3.44,1.91,.185),red,.089)
    cube((0,0,-.345),(3.36,1.84,.06),steel,.029)
    cube((-.15,0,1.20),(1.64,1.38,.074),steel,.035)
    lid=cube((-.15,0,1.246),(1.53,1.29,.061),shell,.028)
    tube([(-.42,0,1.27),(-.37,0,1.368),(.10,0,1.368),(.14,0,1.27)],.036,steel)
    tube([(-1.31,-.61,.78),(-1.64,-.61,1.22),(-1.78,-.56,1.44),(-1.78,0,1.46),(-1.78,.56,1.44),(-1.64,.61,1.22),(-1.31,.61,.78)],.047,steel)
    cyl((-1.78,0,1.46),.078,1.07,dark)
    for side in [-1,1]:
        phase=0 if side==-1 else pi
        if not team:
            lettering("EFE",(-.10,.854*side,.373),2.08,1.13,red,phase)
        else:
            for z,name,palette in [(.72,'TIO',[red,cyan,green]),(.076,'RICO',[green,red,cyan,red])]:
                w=1.84/len(name)
                for i,k in enumerate(name):
                    x=-.03-side*((i+.5)*w-.92)
                    lettering(k,(x,.855*side,z),w*(.27 if k=="I" else .94),.50,palette[i],phase)
            for z in [1.035,-.236]: cube((-.04,.854*side,z),(1.99,.031,.064),yellow,.014)
        for x in (-1.318,1.318): sphere((x,.836*side,-.17),(.045,.018,.045),steel)
    # Small enamel badge on the slanted front.
    o=cyl((1.315,0,.444),.46,.05,red,'x')
    o.rotation_euler.y=1.28
    o=cyl((1.338,0,.455),.39,.06,shell,'x')
    o.rotation_euler.y=1.28
    o=lettering("TR" if team else "EFE",(1.382,0,.465),.618,.366,red,pi/2)
    o.rotation_euler.x=1.28
    for ob in set(b.data.objects)-existing:
        parent(ob,body)
    if mode=='hero':
        cam((9,-18,5.1),4.47)
        pivot.rotation_euler.y=-.10
        render('hero'+str(team),720,36)
        return
    cam((3.3,-20,3.8),4.55)
    if mode=='model':
        s.frame_start,s.frame_end,s.render.fps=1,80,24
        s.render.resolution_x=s.render.resolution_y=720
        s.cycles.samples=36
        pivot.name='01 • Giro de pista'
        body.name='02 • Suspensión'
        for j,w in enumerate(wheels): w.name=f'03 • Rueda {j+1}'
        for j,label in [(1,'Rodaje'),(9,'Tirabuzón'),(41,'Giro'),(65,'Aterrizaje')]:
            s.timeline_markers.new(label,frame=j)
        # Bake the embossed lettering as geometry, so the file is portable.
        for item in list(s.objects):
            if item.type!='FONT': continue
            b.ops.object.select_all(action='DESELECT')
            b.context.view_layer.objects.active=item
            item.select_set(True)
            b.ops.object.convert(target='MESH')
    for i in range(80):
        a=tau*i/8
        for wheel in wheels: wheel.rotation_euler.y=a
        body.scale.z=1+.016*m.sin(a)
        body.rotation_euler.y=.015*m.cos(a)
        pivot.rotation_euler.x=tau*(i-8)/32 if 8<=i<40 else 0
        pivot.rotation_euler.z=tau*(i-40)/24 if 40<=i<64 else 0
        if i>=64:
            u=(i-64)/15
            body.scale.z=1-.18*m.cos(tau*u)
            body.rotation_euler.y=.11*m.sin(tau*u)
            pivot.rotation_euler.z=.25*m.sin(tau*u)
        if mode=='model':
            for element in wheels+[pivot,body]:
                element.keyframe_insert(data_path="rotation_euler",frame=i+1)
            body.keyframe_insert(data_path="scale",frame=i+1)
        else:
            render(f'cart{team}_{i:02}',160,6)
    if mode=='model':
        s.frame_set(1)
        b.ops.object.select_all(action='DESELECT')
        b.context.view_layer.objects.active=pivot
        pivot.select_set(True)
        for area in b.context.screen.areas:
            if area.type=='VIEW_3D':
                area.spaces.active.region_3d.view_perspective='CAMERA'
                area.spaces.active.overlay.show_overlays=False
                area.spaces.active.shading.color_type='MATERIAL'
        b.ops.wm.save_as_mainfile(filepath=str(out/('Tio-Rico.blend' if team else 'EFE.blend')),compress=True)
if mode in ('hero','frames','model'): cart()

# Cast candy and chromed props. Fuse each handful of soft forms into one mould.
def melt(parts,voxel=.04,iters=7):
    b.ops.object.select_all(action='DESELECT')
    for o in parts:o.select_set(True)
    b.context.view_layer.objects.active=parts[0]
    b.ops.object.join()
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    o=b.context.object
    o.data.remesh_voxel_size=voxel
    b.ops.object.voxel_remesh()
    mo=o.modifiers.new('Mould','SMOOTH')
    mo.factor=1
    mo.iterations=iters
    for p in o.data.polygons:p.use_smooth=True
    return o

def safety_pin(offset=0):
    def curve(points,r):
        return tube([(x+offset,y,z) for x,y,z in points],r,steel)
    curve([(-1.28,-.48,1.68),(-1.01,-.65,-1.62),(-.78,-.66,-1.9),
            (-.63,-.68,-2.16),(-.37,-.7,-2.22),(-.10,-.71,-1.97),
            (-.16,-.72,-1.72),(-.44,-.72,-1.81),(-.71,-.71,-1.75),
            (-.79,-.67,-1.95),(-.47,-.66,-2.26),(-.17,-.65,-2.04),
            (.0,-.63,-1.76),(.69,-.39,1.84)],.059)
    b.ops.mesh.primitive_cone_add(vertices=40,radius1=.059,radius2=.001,depth=.46,location=(.735+offset,-.377,2.06),rotation=(-.07,.19,0))
    obj(steel)
    curve([(-1.28,-.48,1.51),(-1.28,-.48,1.93),(-1.04,-.48,2.17),(-.8,-.48,2.11),(-.67,-.48,1.84),(-.6,-.48,1.60)],.152)
    curve([(-.68,-.46,1.95),(-.75,-.46,1.73),(-.86,-.46,1.63)],.116)

if mode=='bear':
    gum=material('Frambuesa',(.93,.018,.116),.255,.02,.43,.105)
    bs=gum.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Subsurface Weight'].default_value=.21
    bs.inputs['Subsurface Scale'].default_value=.35
    bs.inputs['Transmission Weight'].default_value=.13
    parts=[]
    def drop(x,y,z,a,h,d):
        parts.append(sphere((x,y,z),(a,h,d),gum))
    drop(.02,-.1,-.28,.805,.655,1.04)
    drop(.02,-.19,-.59,.78,.62,.65)
    drop(.02,-.07,1,.884,.601,.789)
    drop(.12,-.60,.85,.394,.23,.297)
    for i in [-1,1]:
        drop(.04+.65*i,-.05,1.48,.309,.303,.321)
        drop(.112+.328*i,-.61,1.174,.094,.084,.132)
        drop(.02+.685*i,-.285,-.13,.345,.455,.481)
        drop(.02+.487*i,-.31,-1.214,.436,.527,.48)
    bear=melt(parts,.031,9)
    bear.rotation_euler=(.045, .195, .085)
    sphere((.327,-.795,.91),(.156,.102,.107),gum)
    safety_pin()
    cam((0,-18,.9),4.90)
    render('bear',668,24)
if mode=='pin':
    safety_pin(.22)
    cam((0,-20,1),4.90)
    render('pin',640,24)
if mode=='mouth':
    # Curved lips made with variable-radius swept rings.
    lip=material('Chicle',(.86,.011,.147),.28,.03,.38,.16)
    tongue=material('Lengua',(.954,.052,.26),.31,0,.25,.19)
    def lip_mesh(upper):
        vertices=[]
        faces=[]
        for i in range(73):
            u=i/72
            k=2*u-1
            r=m.sin(pi*u)**.52
            z=(1.03*r-.19*m.exp(-k*k*33)) if upper else (-.94*r)
            for j in range(24):
                a=tau*j/24
                vertices.append((1.89*k,-.437*r+(.36*r+.02)*m.cos(a),z+(.301*r+.016)*m.sin(a)))
                if i:
                    t=i*24+j
                    q=i*24+(j+1)%24
                    faces.append((t-24,q-24,q,t))
        mesh=b.data.meshes.new("Lip")
        mesh.from_pydata(vertices,[],faces)
        o=b.data.objects.new("Smile",mesh)
        b.context.collection.objects.link(o)
        o.data.materials.append(lip)
        for p in mesh.polygons:p.use_smooth=True
    lip_mesh(True)
    lip_mesh(False)
    sphere((0,.14,0),(1.72,.38,1.01),dark)
    for i in range(10):
        x=(i-4.5)*.291
        tooth=cube((x,-.30+.24*x*x,.5-.15*x*x),(.303,.35,.581),shell,.09)
        tooth.rotation_euler.y=x*.22
    for j in [-1,1]:
        b.ops.mesh.primitive_cone_add(vertices=48,radius1=.031,radius2=.212,depth=.99,location=(.97*j,-.386,.055),rotation=(0,.22*j,0))
        obj(shell,.028)
    o=melt([sphere((0,-.63,-.535),(.795,.56,.47),tongue),sphere((.017,-.955,-.905),(.756,.495,.565),tongue),sphere((.258,-1.25,-1.205),(.634,.358,.442),tongue)],.032,12)
    cam((2,-22,-1.6),4.1)
    render('mouth',660,24)
if mode=='fruit':
    for i in [-1,1]:
        fruit=sphere((i*.70,0,-.52+i*.136),(.76,.72,.74),red)
        tube([(i*.67,0,-.04),(i*.53,0,.53),(.02,0,1.21),(.28,0,1.47)],.078,green)
    leaf=sphere((.7,0,1.19),(.73,.18,.264),green)
    leaf.rotation_euler.y=.25
    cam((1,-14,2),3.38)
    render('fruit',216,18)
