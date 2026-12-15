
import bpy, mathutils, math
OUT = r"C:/Users/benja/xcom2-hybridsniper/SniperExports/HybridGame/Ikon/att"
V=mathutils.Vector
cells={
 "Scope":   {"Basic":["HY Sikte: Scope Basic"],"Advanced":["HY Sikte: Scope Advanced"],"Superior":["HY Sikte: Scope Superior"]},
 "Laser":   {"Basic":["HY Laser: Basic"],"Advanced":["HY Laser: Advanced"],"Superior":["HY Laser: Superior"]},
 "Repeater":{"Basic":["HY Munning: Repeater Basic"],"Advanced":["HY Munning: Repeater Advanced"],"Superior":["HY Munning: Repeater Superior"]},
 "Magazine":{"Basic":["HY Magasin: Expanded Basic"],"Advanced":["HY Magasin: Expanded Advanced"],"Superior":["HY Magasin: Expanded Superior"]},
 "Trigger": {"Basic":["HY Grep: Hair Trigger Basic","HY Avtrekker: Hair Trigger Basic"],"Advanced":["HY Grep: Hair Trigger Advanced","HY Avtrekker: Hair Trigger Advanced"],"Superior":["HY Grep: Hair Trigger Superior","HY Avtrekker: Hair Trigger Superior"]},
 "Stock":   {"Basic":["HY Kolbe: Stock Basic"],"Advanced":["HY Kolbe: Stock Advanced"],"Superior":["HY Kolbe: Stock Superior"]},
}
sc=bpy.data.scenes.new("HY_Att")
cam=bpy.data.cameras.new("C"); cam.lens=85; cam.clip_start=0.1; cam.clip_end=5000
co=bpy.data.objects.new("C",cam); sc.collection.objects.link(co); sc.camera=co
def sun(name,dirv,strength,col,angle=0.3):
    l=bpy.data.lights.new(name,'SUN'); l.energy=strength; l.color=col; l.angle=angle
    o=bpy.data.objects.new(name,l); sc.collection.objects.link(o)
    o.rotation_euler=V(dirv).normalized().to_track_quat('Z','Y').to_euler()
sun("Key",( 0.3,-0.8,0.9),7.0,(1.0,0.96,0.9)); sun("Fill",(-0.8,-0.5,0.2),2.4,(0.6,0.8,1.0),0.8)
sun("Rim",(-0.2,0.9,0.5),5.0,(0.35,0.95,0.9),0.2); sun("Under",(0.2,-0.3,-0.9),0.6,(1.0,0.6,0.35),0.8)
w=bpy.data.worlds.new("W"); w.use_nodes=True
bg=w.node_tree.nodes.get("Background"); bg.inputs[0].default_value=(0.24,0.29,0.32,1); sc.world=w
r=sc.render
for eng in ("BLENDER_EEVEE","BLENDER_EEVEE_NEXT"):
    try:
        r.engine=eng; break
    except Exception as e: print(e)
try: sc.eevee.taa_render_samples=48
except Exception as e: print(e)
r.resolution_x=900; r.resolution_y=600; r.resolution_percentage=100; r.film_transparent=True
r.image_settings.file_format='PNG'; r.image_settings.color_mode='RGBA'
for vt in ('Filmic','AgX'):
    try:
        sc.view_settings.view_transform=vt; break
    except Exception: pass
if bpy.context.window: bpy.context.window.scene=sc
for typ,tiers in cells.items():
    for tier,cols in tiers.items():
        objs=[]
        for cn in cols:
            c=bpy.data.collections.get(cn)
            if c is None: print("MISSING",cn); continue
            objs+= [o for o in c.all_objects if o.type=='MESH']
        old=[(o,o.hide_render) for o in objs]
        for o in objs:
            o.hide_render=False
            if o.name not in sc.collection.objects: sc.collection.objects.link(o)
        bpy.context.view_layer.update()
        mn=V((1e9,)*3); mx=V((-1e9,)*3)
        for o in objs:
            for c in o.bound_box:
                wv=o.matrix_world@V(c)
                for i in range(3): mn[i]=min(mn[i],wv[i]); mx[i]=max(mx[i],wv[i])
        ctr=(mn+mx)/2; L=(mx-mn).length
        co.location=ctr+V((0.38,-0.88,0.28)).normalized()*L*3.6
        co.rotation_euler=(ctr-co.location).to_track_quat('-Z','Y').to_euler()
        r.filepath=OUT+"/%s_%s.png"%(typ,tier)
        bpy.ops.render.render(write_still=True, scene=sc.name)
        print("CELL",typ,tier,len(objs))
        for o,h in old:
            sc.collection.objects.unlink(o); o.hide_render=h
print("ALL_DONE")
