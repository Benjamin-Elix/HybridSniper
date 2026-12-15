
import bpy, mathutils, math, json
from bpy_extras.object_utils import world_to_camera_view
OUT = r"C:/Users/benja/xcom2-hybridsniper/SniperExports/HybridGame/Ikon/anim"
V=mathutils.Vector
W,H,FPS,N,SHOT=1280,720,24,108,72
src = bpy.data.collections["Hybrid Sniper"]
def vis_objs():
    objs=[]
    def walk(c,hid):
        hid = hid or c.hide_render
        for o in c.objects:
            if o.type=='MESH' and not hid and not o.hide_render: objs.append(o)
        for ch in c.children: walk(ch,hid)
    walk(src,False); return objs
sc = bpy.data.scenes.new("HY_Anim"); sc.collection.children.link(src)
objs=vis_objs()
mn=V((1e9,)*3); mx=V((-1e9,)*3)
for o in objs:
    for c in o.bound_box:
        w=o.matrix_world@V(c)
        for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
ctr=(mn+mx)/2; L=(mx-mn).length
# parent everything to one empty so the whole rifle can recoil
roots=[]
def allobjs(c):
    for o in c.objects:
        if o.parent is None: roots.append(o)
    for ch in c.children: allobjs(ch)
allobjs(src)
em=bpy.data.objects.new("HY_Recoil",None); sc.collection.objects.link(em)
for o in roots:
    mwo=o.matrix_world.copy(); o.parent=em; o.matrix_parent_inverse=mathutils.Matrix.Identity(4); o.matrix_world=mwo
# coil material: a charge wave from the chamber to the muzzle, then cooling
m=bpy.data.materials.new("ANIM_Coil"); m.use_nodes=True; nt=m.node_tree
b=nt.nodes.get("Principled BSDF")
b.inputs["Base Color"].default_value=(0.22,0.11,0.06,1); b.inputs["Metallic"].default_value=1.0; b.inputs["Roughness"].default_value=0.38
tc=nt.nodes.new("ShaderNodeTexCoord"); sep=nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(tc.outputs["Generated"],sep.inputs[0])
vc=nt.nodes.new("ShaderNodeValue"); vc.name="A_Front"; vh=nt.nodes.new("ShaderNodeValue"); vh.name="A_Heat"
sub=nt.nodes.new("ShaderNodeMath"); sub.operation='SUBTRACT'; nt.links.new(vc.outputs[0],sub.inputs[0]); nt.links.new(sep.outputs[0],sub.inputs[1])
div=nt.nodes.new("ShaderNodeMath"); div.operation='DIVIDE'; div.use_clamp=True; nt.links.new(sub.outputs[0],div.inputs[0]); div.inputs[1].default_value=0.30
mxn=nt.nodes.new("ShaderNodeMath"); mxn.operation='MAXIMUM'; nt.links.new(div.outputs[0],mxn.inputs[0]); nt.links.new(vh.outputs[0],mxn.inputs[1])
ramp=nt.nodes.new("ShaderNodeValToRGB"); nt.links.new(mxn.outputs[0],ramp.inputs[0])
cr=ramp.color_ramp; cr.elements[0].position=0.0; cr.elements[0].color=(0,0,0,1); cr.elements[1].position=1.0; cr.elements[1].color=(1.0,0.95,0.85,1)
for pos,col in ((0.25,(0.35,0.02,0.0,1)),(0.5,(1.0,0.16,0.01,1)),(0.75,(1.0,0.55,0.08,1))):
    e=cr.elements.new(pos); e.color=col
pw=nt.nodes.new("ShaderNodeMath"); pw.operation='POWER'; nt.links.new(mxn.outputs[0],pw.inputs[0]); pw.inputs[1].default_value=2.0
ml=nt.nodes.new("ShaderNodeMath"); ml.operation='MULTIPLY'; nt.links.new(pw.outputs[0],ml.inputs[0]); ml.inputs[1].default_value=28.0
nt.links.new(ramp.outputs[0],b.inputs["Emission Color"]); nt.links.new(ml.outputs[0],b.inputs["Emission Strength"])
for on in ("HY_Barrel_Windings","HY_Barrel_Core"):
    o=bpy.data.objects.get(on)
    if o:
        for s in o.material_slots: s.material=m
# camera, lights, world (camera sees a dark backdrop, the rifle is lit by a brighter one)
cam=bpy.data.cameras.new("ACam"); cam.lens=75; cam.clip_start=1; cam.clip_end=8000
co=bpy.data.objects.new("ACam",cam); sc.collection.objects.link(co); sc.camera=co
tgt=ctr+V((6,0,0))
co.location=tgt+V((0.42,-0.88,0.22)).normalized()*L*2.75
co.rotation_euler=(tgt-co.location).to_track_quat('-Z','Y').to_euler()
def sun(name,dirv,strength,col,angle=0.3):
    l=bpy.data.lights.new(name,'SUN'); l.energy=strength; l.color=col; l.angle=angle
    o=bpy.data.objects.new(name,l); sc.collection.objects.link(o)
    o.rotation_euler=V(dirv).normalized().to_track_quat('Z','Y').to_euler()
sun("Key",( 0.3,-0.8,0.9),6.0,(1.0,0.96,0.9)); sun("Fill",(-0.8,-0.5,0.2),1.8,(0.6,0.8,1.0),0.8)
sun("Rim",(-0.2,0.9,0.5),5.0,(0.35,0.95,0.9),0.2); sun("Under",(0.2,-0.3,-0.9),0.5,(1.0,0.6,0.35),0.8)
w=bpy.data.worlds.new("AWorld"); w.use_nodes=True; wt=w.node_tree
out=wt.nodes.get("World Output"); bg1=wt.nodes.get("Background"); bg1.inputs[0].default_value=(0.20,0.25,0.28,1)
bg2=wt.nodes.new("ShaderNodeBackground"); bg2.inputs[0].default_value=(0.012,0.022,0.030,1)
lp=wt.nodes.new("ShaderNodeLightPath"); mix=wt.nodes.new("ShaderNodeMixShader")
wt.links.new(lp.outputs["Is Camera Ray"],mix.inputs[0]); wt.links.new(bg1.outputs[0],mix.inputs[1]); wt.links.new(bg2.outputs[0],mix.inputs[2]); wt.links.new(mix.outputs[0],out.inputs["Surface"])
sc.world=w
r=sc.render
for eng in ("BLENDER_EEVEE","BLENDER_EEVEE_NEXT"):
    try:
        r.engine=eng; break
    except Exception as e: print(e)
try: sc.eevee.taa_render_samples=32
except Exception as e: print(e)
r.resolution_x=W; r.resolution_y=H; r.resolution_percentage=100; r.film_transparent=False
r.image_settings.file_format='JPEG'; r.image_settings.quality=93
for vt in ('Filmic','AgX'):
    try:
        sc.view_settings.view_transform=vt; break
    except Exception: pass
if bpy.context.window: bpy.context.window.scene=sc
meta=[]
for f in range(N):
    if f<12: c=0.0
    elif f<SHOT:
        u=(f-12)/(SHOT-12); c=u*u*(3-2*u)
    else: c=1.0
    if f<SHOT:
        vc.outputs[0].default_value=c*1.32; vh.outputs[0].default_value=0.12*c
        amp=0.0
    else:
        k=f-SHOT
        vc.outputs[0].default_value=0.0; vh.outputs[0].default_value=0.30+0.70*math.exp(-k/13.0)
        amp=math.exp(-k/4.5)*math.cos(k*0.55)
    em.location=V((-6.0*amp,0,0.6*amp)); em.rotation_euler=(0,math.radians(-2.0)*amp,0)
    bpy.context.view_layer.update()
    p0=em.matrix_world@V((45.5,0,5.4)); p1=em.matrix_world@V((45.5+4000,0,5.4))
    a=world_to_camera_view(sc,co,p0); bq=world_to_camera_view(sc,co,p1)
    meta.append({"f":f,"mx":a.x*W,"my":(1-a.y)*H,"fx":bq.x*W,"fy":(1-bq.y)*H,"heat":max(c,vh.outputs[0].default_value)})
    r.filepath=OUT+"/f_%04d.jpg"%f
    bpy.ops.render.render(write_still=True, scene=sc.name)
    print("FRAME",f)
json.dump({"W":W,"H":H,"FPS":FPS,"N":N,"SHOT":SHOT,"frames":meta},open(OUT+"/meta.json","w"))
print("ALL_DONE")
