
import bpy, mathutils, math, bmesh
OUT = r"C:/Users/benja/xcom2-hybridsniper/SniperExports/HybridGame/Ikon"
V=mathutils.Vector
src = bpy.data.collections["Hybrid Sniper"]

def vis_objs():
    objs=[]
    def walk(c,hid):
        hid = hid or c.hide_render
        for o in c.objects:
            if o.type=='MESH' and not hid and not o.hide_render: objs.append(o)
        for ch in c.children: walk(ch,hid)
    walk(src,False); return objs
def bounds(objs):
    mn=V((1e9,)*3); mx=V((-1e9,)*3)
    for o in objs:
        for c in o.bound_box:
            w=o.matrix_world@V(c)
            for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
    return mn,mx
def sun(sc,name,dirv,strength,col,angle=0.3):
    l=bpy.data.lights.new(name,'SUN'); l.energy=strength; l.color=col; l.angle=angle
    o=bpy.data.objects.new(name,l); sc.collection.objects.link(o)
    o.rotation_euler=V(dirv).normalized().to_track_quat('Z','Y').to_euler()
def setup_render(sc,transparent):
    r=sc.render
    for eng in ("BLENDER_EEVEE","BLENDER_EEVEE_NEXT"):
        try:
            r.engine=eng; break
        except Exception as e: print("engine",eng,e)
    try: sc.eevee.taa_render_samples=64
    except Exception as e: print(e)
    r.resolution_x=1920; r.resolution_y=1080; r.resolution_percentage=100
    r.film_transparent=transparent
    r.image_settings.file_format='PNG'; r.image_settings.color_mode='RGBA' if transparent else 'RGB'
    for vt in ('Filmic','AgX'):
        try:
            sc.view_settings.view_transform=vt; break
        except Exception as e: pass
def shoot(sc,co,ctr,d,dist,lens,name):
    co.data.lens=lens
    co.location=ctr+V(d).normalized()*dist
    co.rotation_euler=(ctr-co.location).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=OUT+"/"+name
    bpy.ops.render.render(write_still=True, scene=sc.name)
    print("RENDERED",name)

# ---------------- rifle alone ----------------
sc = bpy.data.scenes.new("HY_WS")
sc.collection.children.link(src)
mn,mx=bounds(vis_objs()); ctr=(mn+mx)/2; L=(mx-mn).length
cam=bpy.data.cameras.new("WSCam"); cam.clip_start=1; cam.clip_end=8000
co=bpy.data.objects.new("WSCam",cam); sc.collection.objects.link(co); sc.camera=co
sun(sc,"Key",( 0.3,-0.8,0.9),7.0,(1.0,0.96,0.9))
sun(sc,"Fill",(-0.8,-0.5,0.2),2.2,(0.6,0.8,1.0),0.8)
sun(sc,"Rim",(-0.2,0.9,0.5),5.0,(0.35,0.95,0.9),0.2)
sun(sc,"Under",(0.2,-0.3,-0.9),0.5,(1.0,0.6,0.35),0.8)
w=bpy.data.worlds.new("WSWorld"); w.use_nodes=True
bg=w.node_tree.nodes.get("Background"); bg.inputs[0].default_value=(0.22,0.27,0.30,1); bg.inputs[1].default_value=1.0
sc.world=w
setup_render(sc,True)
if bpy.context.window: bpy.context.window.scene=sc
shoot(sc,co,ctr,(0.0,-1.0,0.04),L*2.6,85,"HY_R_Side.png")
shoot(sc,co,ctr,(-0.5,-0.82,0.26),L*2.45,75,"HY_R_Rear.png")
shoot(sc,co,ctr+V((10,0,0)),(0.93,-0.36,0.14),L*1.55,45,"HY_R_Front.png")
# hot coils
m=bpy.data.materials.get("HY_CoilHeat")
if m:
    for nn in ("HEAT_Charge","HEAT_Value"):
        n=m.node_tree.nodes.get(nn)
        if n: n.outputs[0].default_value=1.0
shoot(sc,co,ctr,(0.42,-0.88,0.22),L*2.45,75,"HY_R_Hot.png")
if m:
    for nn in ("HEAT_Charge","HEAT_Value"):
        n=m.node_tree.nodes.get(nn)
        if n: n.outputs[0].default_value=0.0

# ---------------- on Veil's workbench ----------------
wb = bpy.data.scenes.new("HY_WB")
wb.collection.children.link(src)
tab=bpy.data.objects["SM_HY_VeilTable"]
t2=tab.copy(); t2.data=tab.data.copy(); t2.hide_render=False; wb.collection.objects.link(t2)
# remove the low-detail rifle that is baked into the table model
bm=bmesh.new(); bm.from_mesh(t2.data); mw=t2.matrix_world
dead=[v for v in bm.verts if (lambda p: -66<p.x<63 and -275.5<p.y<-239 and 59.8<p.z<70.5)(mw@v.co)]
print("proxy verts removed",len(dead))
bmesh.ops.delete(bm,geom=dead,context='VERTS'); bm.to_mesh(t2.data); bm.free()
# lay the real rifle on the table top
roots=[]
def allobjs(c):
    for o in c.objects:
        if o.parent is None: roots.append(o)
    for ch in c.children: allobjs(ch)
allobjs(src)
em=bpy.data.objects.new("HY_OnTable",None); wb.collection.objects.link(em)
for o in roots:
    mwo=o.matrix_world.copy(); o.parent=em; o.matrix_parent_inverse=mathutils.Matrix.Identity(4); o.matrix_world=mwo
S=0.9
R=mathutils.Matrix.Rotation(math.radians(90),4,'X')@mathutils.Matrix.Rotation(math.radians(180),4,'Z')
M=R@mathutils.Matrix.Scale(S,4)
# where does the visible rifle end up after M? then move it onto the planks
pts=[]
for o in vis_objs():
    for c in o.bound_box: pts.append(M@(o.matrix_world@V(c)))
mn2=V((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts))); mx2=V((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))
target=V((-0.5,-258.0,59.6))
T=mathutils.Matrix.Translation(V((target.x-(mn2.x+mx2.x)/2, target.y-(mn2.y+mx2.y)/2, target.z-mn2.z)))
em.matrix_world=T@M
bpy.context.view_layer.update()
# room
def plane(name,loc,rot,size,col):
    me=bpy.data.meshes.new(name); s=size/2
    me.from_pydata([(-s,-s,0),(s,-s,0),(s,s,0),(-s,s,0)],[],[(0,1,2,3)])
    o=bpy.data.objects.new(name,me); o.location=loc; o.rotation_euler=rot; wb.collection.objects.link(o)
    mt=bpy.data.materials.new(name); mt.use_nodes=True
    b=mt.node_tree.nodes.get("Principled BSDF"); b.inputs["Base Color"].default_value=(*col,1); b.inputs["Roughness"].default_value=0.85
    me.materials.append(mt)
plane("WBFloor",(0,-260,-0.9),(0,0,0),3000,(0.055,0.055,0.06))
plane("WBWall",(0,-140,300),(math.radians(90),0,0),3000,(0.07,0.075,0.08))
sun(wb,"Lamp",(-0.25,-0.35,0.9),6.5,(1.0,0.74,0.46),0.12)
sun(wb,"Cool",(0.8,-0.5,0.3),1.1,(0.45,0.7,1.0),0.9)
sun(wb,"Back",(0.3,0.2,0.6),1.4,(0.3,0.85,0.8),0.3)
w2=bpy.data.worlds.new("WBWorld"); w2.use_nodes=True
b2=w2.node_tree.nodes.get("Background"); b2.inputs[0].default_value=(0.03,0.035,0.045,1); b2.inputs[1].default_value=1.0
wb.world=w2
cam2=bpy.data.cameras.new("WBCam"); cam2.clip_start=1; cam2.clip_end=8000
c2=bpy.data.objects.new("WBCam",cam2); wb.collection.objects.link(c2); wb.camera=c2
setup_render(wb,False)
if bpy.context.window: bpy.context.window.scene=wb
shoot(wb,c2,V((0,-262,62)),(0.42,-0.80,0.42),640,42,"HY_Bench_Wide.png")
shoot(wb,c2,V((-2,-258,64)),(0.30,-0.62,0.72),245,50,"HY_Bench_Close.png")
shoot(wb,c2,V((-10,-258,64)),(-0.75,-0.55,0.36),210,45,"HY_Bench_Low.png")
print("ALL_DONE")
