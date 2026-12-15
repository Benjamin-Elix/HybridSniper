
import bpy, mathutils, math, sys
OUT = r"C:/Users/benja/xcom2-hybridsniper/SniperExports/HybridGame/Ikon/HY_Render_A.png"
src = bpy.data.collections["Hybrid Sniper"]
sc = bpy.data.scenes.new("HY_Workshop")
sc.collection.children.link(src)
# bounds of what renders
objs=[]
def walk(c,hid):
    hid = hid or c.hide_render
    for o in c.objects:
        if o.type=='MESH' and not hid and not o.hide_render: objs.append(o)
    for ch in c.children: walk(ch,hid)
walk(src,False)
mn=mathutils.Vector((1e9,)*3); mx=mathutils.Vector((-1e9,)*3)
for o in objs:
    for c in o.bound_box:
        w=o.matrix_world@mathutils.Vector(c)
        for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
ctr=(mn+mx)/2; L=(mx-mn).length
# camera
cam=bpy.data.cameras.new("WSCam"); cam.lens=75; cam.clip_start=1; cam.clip_end=5000
co=bpy.data.objects.new("WSCam",cam); sc.collection.objects.link(co)
d=mathutils.Vector((0.350000,-0.900000,0.280000)).normalized()
co.location=ctr+d*L*2.050000
co.rotation_euler=(ctr-co.location).to_track_quat('-Z','Y').to_euler()
sc.camera=co
def sun(name,dirv,strength,col,angle=0.3):
    l=bpy.data.lights.new(name,'SUN'); l.energy=strength; l.color=col; l.angle=angle
    o=bpy.data.objects.new(name,l); sc.collection.objects.link(o)
    o.rotation_euler=mathutils.Vector(dirv).normalized().to_track_quat('Z','Y').to_euler()   # light points along -Z, so Z faces the source
sun("Key",( 0.3,-0.8,0.9),4.0,(1.0,0.96,0.9))
sun("Fill",(-0.8,-0.5,0.2),1.2,(0.6,0.8,1.0),0.8)
sun("Rim",(-0.2,0.9,0.5),5.0,(0.35,0.95,0.9),0.2)
sun("Under",(0.2,-0.3,-0.9),0.5,(1.0,0.6,0.35),0.8)
w=bpy.data.worlds.new("WSWorld"); w.use_nodes=True
bg=w.node_tree.nodes.get("Background"); bg.inputs[0].default_value=(0.10,0.13,0.15,1); bg.inputs[1].default_value=1.0
sc.world=w
r=sc.render
for eng in ("BLENDER_EEVEE","BLENDER_EEVEE_NEXT"):
    try:
        r.engine=eng; break
    except Exception as e: print("engine",eng,e)
try: sc.eevee.taa_render_samples=64
except Exception as e: print(e)
r.resolution_x=1920; r.resolution_y=1080; r.resolution_percentage=100
r.film_transparent=True
r.image_settings.file_format='PNG'; r.image_settings.color_mode='RGBA'
try: sc.view_settings.view_transform='Filmic'
except Exception as e:
    try: sc.view_settings.view_transform='AgX'
    except Exception as e2: print(e2)
r.filepath=OUT
bpy.context.window.scene=sc if bpy.context.window else sc
bpy.ops.render.render(write_still=True, scene=sc.name)
print("RENDER_DONE", OUT, "engine", r.engine)
