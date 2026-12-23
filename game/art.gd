extends Node3D
const TEAK="935430"
const PINE="d99250"
const ROPE="eeb863"
const DARK="243742"
const SAGE="328466"
const RED="d94625"
const PALETTE=["e85432","1d959b","e7ad33","5165bc","914581","375261"]
var cache={}
var quality=2

func node(parent,p=Vector3.ZERO):
 var n=Node3D.new()
 parent.add_child(n)
 n.position=p
 return n

func shape(parent,kind,p,size,col,glow=false):
 var id=str(kind,col,glow)
 if not cache.has(id):
  var mesh
  if kind==0: mesh=BoxMesh.new()
  elif kind==1:
   mesh=SphereMesh.new()
   mesh.radial_segments=16
   mesh.rings=9
  else:
   mesh=CylinderMesh.new()
   mesh.height=1
   mesh.radial_segments=12
   if kind==3: mesh.top_radius=0.01
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(col)
  mat.roughness=0.68
  mat.metallic=0.5 if col==DARK else 0
  mat.emission_enabled=glow
  if glow: mat.emission=Color(col)
  mesh.material=mat
  cache[id]=mesh
 var obj=MeshInstance3D.new()
 obj.mesh=cache[id]
 parent.add_child(obj)
 obj.position=p
 obj.scale=size
 return obj

func box(n,x,y,z,w,h,d,c): return shape(n,0,Vector3(x,y,z),Vector3(w,h,d),c)
func ball(n,x,y,z,w,h,d,c): return shape(n,1,Vector3(x,y,z),Vector3(w,h,d),c)
func pole(n,x,y,z,w,h,c): return shape(n,2,Vector3(x,y,z),Vector3(w,h,w),c)

func part(n,k):
 match k:
  "deck","steel":
   for i in 6:
    box(n,(i-2.5)*0.33,-0.085,0,0.318,0.17,1.98,["b96f40","c88148","d99352"][i%3] if k=="deck" else DARK)
   for z in [-0.77,0.77]:
    box(n,0,-0.24,z,1.98,0.2,0.28,TEAK)
    for x in [-0.84,0.84]: pole(n,x,0,z,0.058,0.015,DARK)
   for x in [-0.73,0.73]: pole(n,x,-0.4,0,0.44,1.9,"493431").rotation.x=PI/2
  "sail":
   pole(n,0,2.1,0,0.13,4.2,TEAK)
   for i in 16:
    var t=i/16.0
    box(n,0.1,1.16+2.7*t,sin(t*PI)*0.44,2.6-t*2,0.19,0.05,RED if i in [3,4,12,13] else "ffedbb")
   pole(n,0.1,1.06,0,0.08,2.9,TEAK).rotation.z=PI/2
  "wall","rail","window","roof":
   for x in [-0.9,0.9]:
    pole(n,x,0.5 if k=="rail" else 1.15,-0.89,0.14,1 if k=="rail" else 2.3,TEAK)
   if k=="roof":
    for i in 8: box(n,(i-3.5)*0.25,2.3,0,0.244,0.1,2.1,PINE)
   else:
    for i in 10:
     if (k=="rail" and i not in [1,3]) or (k=="window" and i in [4,5,6,7]): continue
     box(n,0,0.14+i*0.23,-0.87,1.9,0.209,0.085,PINE)
  "fire":
   for i in 8: ball(n,cos(i*PI/4)*0.42,0.09,sin(i*PI/4)*0.42,0.28,0.24,0.28,"5c5658")
   for i in 3: shape(n,3,Vector3(i*0.16-0.16,0.26,0),Vector3(0.26,0.74-i*0.13,0.26),"ff9222",true)
  "bed":
   box(n,0,0.1,0,1.1,0.18,1.8,"265c66")
   ball(n,0,0.23,-0.61,1,0.25,0.48,"eedcae")
  "still","motor":
   pole(n,0,0.33,0,0.8,0.66,DARK)
   pole(n,0,0.7,0,0.84,0.09,"70c9d2" if k=="still" else RED)
   pole(n,0.46,0.53,0,0.09,0.86,PINE)
   box(n,0.33,0.96,0,0.35,0.1,0.1,PINE)
  "lamp","beacon":
   var h=1.6 if k=="lamp" else 5.2
   pole(n,0,h/2,0,0.14,h,DARK)
   for i in 4: pole(n,0,h*0.25*i,0,0.21,0.23,RED)
   shape(n,2,Vector3(0,h,0),Vector3(0.43,0.5,0.43),"ffcc58",true)
   if k=="beacon":
    box(n,0,0.53,0,1.15,1.06,0.85,RED)
    for x in [-1,1]: box(n,x*0.76,3.8,0,1.3,0.11,0.76,DARK).rotation.z=0.2*x
  "crop":
   box(n,0,0.18,0,1.5,0.36,1.5,TEAK)
   for x in [-0.43,0.0,0.43]:
    for z in [-0.41,0,0.41]:
     ball(n,x,0.49,z,0.22,0.44,0.26,"7bb540").rotation.z=x
  "net":
   for i in 10:
    box(n,0,0.1,i*0.17-0.8,1.8,0.05,0.04,ROPE)
    box(n,i*0.17-0.8,0.12,0,0.04,0.05,1.8,ROPE)
  "wreck":
   for i in 7: box(n,0,i*0.32,0,3.5+i*0.34,0.29,11,TEAK)
   pole(n,0,3,0,0.25,6,TEAK).rotation.z=0.4
   box(n,0,2.7,3,2,1.5,2,"e28848")
  "box":
   box(n,0,0.39,0,1.32,0.78,0.84,TEAK)
   for x in [-0.47,0.47]: box(n,x,0.39,0,0.1,0.82,0.9,DARK)
   box(n,0,0.48,0.43,0.24,0.23,0.08,ROPE)
  "wood":
   box(n,0,0.08,0,0.33,0.15,1.35,PINE).rotation.y=0.57
  "trader": person(n,2)
  _:
   var col={"herb":"50c560","fruit":"ff8312","pearl":"b4fbff","ore":"c77439","iron":"536877","fiber":"eec56c","seed":"a49036"}.get(k,"807780")
   ball(n,0,0.18,0,0.55,0.42,0.44,col)
   if k=="fruit": ball(n,0.08,0.4,0,0.25,0.09,0.13,SAGE)
   if k in ["pearl","iron","ore"]: box(n,0.1,0.35,0,0.18,0.17,0.18,"c4f3ea").rotation.z=0.52
 if k in ["lamp","fire","beacon"] and quality>0:
  var light=OmniLight3D.new()
  n.add_child(light)
  light.position.y=1.5
  light.omni_range=6
  light.light_color=Color("ffba5c")
  light.light_energy=2.1

func person(n,col):
 var skin=["bd7147","87442e","e6a976"][int(col)%3]
 ball(n,0,1.05,0,0.58,0.76,0.41,PALETTE[int(col)])
 ball(n,0,1.54,0,0.415,0.46,0.42,skin)
 ball(n,0,1.7,0.03,0.45,0.28,0.45,"36232a")
 for i in [-1,1]:
  ball(n,i*0.087,1.56,-0.188,0.038,0.044,0.035,DARK)
  var leg=node(n,Vector3(i*0.145,0.79,0))
  leg.name="leg"+str(i)
  ball(leg,0,-0.37,0,0.24,0.8,0.265,DARK)
  ball(leg,0,-0.71,-0.065,0.23,0.19,0.38,TEAK)
  var arm=node(n,Vector3(i*0.328,1.31,0))
  arm.name="arm"+str(i)
  ball(arm,0,-0.28,0,0.17,0.72,0.18,skin)
  ball(arm,0,-0.07,0,0.206,0.34,0.226,PALETTE[int(col)])
 box(n,0,1.1,0.22,0.38,0.46,0.21,"665040")
 box(n,0,1.18,0.33,0.32,0.05,0.04,ROPE)

func animal(n,k):
 if k=="shark":
  ball(n,0,0,0,0.73,0.74,3.3,"425766")
  ball(n,0,-0.17,0.1,0.683,0.51,3.0,"b9d8db")
  shape(n,3,Vector3(0,0.49,-0.16),Vector3(0.14,0.7,0.77),DARK).rotation.x=-0.38
  ball(n,0,0,-1.69,0.15,1.12,0.37,DARK).rotation.x=-0.55
  ball(n,0,0,0,1.98,0.12,0.59,DARK)
  return
 var deer=k=="deer"
 var col="c68c50" if deer else "593838"
 ball(n,0,0.73,0,0.6,0.68,1.42,col)
 ball(n,0,1.02 if deer else 0.79,0.65,0.48,0.55,0.69,col)
 ball(n,0,0.94 if deer else 0.73,0.97,0.33,0.21,0.2,DARK)
 for x in [-0.19,0.19]:
  for z in [-0.46,0.46]: pole(n,x,0.32,z,0.105,0.67,col)
  ball(n,x,1.28 if deer else 0.99,0.55,0.15,0.3,0.15,col).rotation.z=-x*2
  if deer: pole(n,x,1.53,0.63,0.045,0.75,ROPE).rotation.z=-x*2
