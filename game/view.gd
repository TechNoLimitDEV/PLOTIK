extends "res://art.gd"
var cam=Camera3D.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var sea=ShaderMaterial.new()
var clouds=ShaderMaterial.new()
var ocean=MeshInstance3D.new()
var rain=CPUParticles3D.new()
var sim
var actors={}
var islands={}
var stamp=0.0
var third=false
var ghost
var focus=Vector3.ZERO
var loaded=false
var target_point=Vector3.ZERO
var under=false
var jobs={}
var distance=750

func setup(world,level):
 sim=world
 quality=level
 distance=[290,450,650,850,1050,1400][level]
 add_child(cam)
 cam.current=true
 cam.near=0.065
 cam.far=distance*1.6
 add_child(sun)
 sun.shadow_enabled=quality>=1
 sun.directional_shadow_max_distance=35+level*14
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 var we=WorldEnvironment.new()
 we.environment=env
 add_child(we)
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 clouds.shader=preload("res://sky.gdshader")
 env.sky.sky_material=clouds
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=0.76
 env.tonemap_white=4.0
 env.fog_sky_affect=0.1
 env.fog_enabled=true
 sea.shader=preload("res://ocean.gdshader")
 sea.set_shader_parameter("detail",1.0 if quality>=1 else 0.0)
 var plane=PlaneMesh.new()
 plane.size=Vector2(480,480)
 plane.subdivide_width=80+quality*65
 plane.subdivide_depth=plane.subdivide_width
 plane.material=sea
 ocean.mesh=plane
 ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(ocean)
 var farwater=MeshInstance3D.new()
 var horizon=PlaneMesh.new()
 horizon.size=Vector2(distance*4,distance*4)
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color("246579")
 horizon.material=mat
 farwater.mesh=horizon
 ocean.add_child(farwater)
 farwater.position.y=-0.68
 rain.amount=150+level*180
 rain.lifetime=0.8
 rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 rain.emission_box_extents=Vector3(10,1,10)
 rain.direction=Vector3(0.1,-1,0)
 rain.spread=3
 rain.initial_velocity_min=14
 rain.initial_velocity_max=19
 var drop=BoxMesh.new()
 drop.size=Vector3(0.014,0.42,0.014)
 rain.mesh=drop
 rain.emitting=false
 add_child(rain)
 ghost=box(self,0,0,0,1.96,0.12,1.96,"50ffaa")
 var green=StandardMaterial3D.new()
 green.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 ghost.material_override=green
 ghost.hide()

func terrain_data(a,res,world):
 var verts=PackedVector3Array()
 var colors=PackedColorArray()
 var indices=PackedInt32Array()
 var normals=PackedVector3Array()
 var origin=world.pos(a)
 var step=a.r*3/res
 for z in res+1:
  for x in res+1:
   var p=Vector2(x-res*0.5,z-res*0.5)*step
   var point=origin+p
   var h=world.terrain(a,point)
   verts.append(Vector3(p.x,h,p.y))
   var normal=Vector3(world.terrain(a,point-Vector2.RIGHT)-world.terrain(a,point+Vector2.RIGHT),2,world.terrain(a,point-Vector2.DOWN)-world.terrain(a,point+Vector2.DOWN)).normalized()
   normals.append(normal)
   var grass=Color(["579349","79766e","ecfcff","32875b"][int(a.type)])
   var sand=Color("b1d9e5" if a.type==2 else "f5cd83")
   var col=sand.lerp(grass,smoothstep(0.7,2.1,h))
   if normal.y<0.82: col=Color("816d65")
   colors.append(col.lightened(0.08*sin(x*3.2+z*2.7)))
   if z<res and x<res:
    var i=z*(res+1)+x
    indices.append_array(PackedInt32Array([i,i+1,i+res+1,i+1,i+res+2,i+res+1]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=verts
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_INDEX]=indices
 return arrays

func land(a,data,lod):
 var root=node(self,Vector3(a.x,0,a.z))
 var m=ArrayMesh.new()
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var mat=StandardMaterial3D.new()
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.vertex_color_use_as_albedo=true
 m.surface_set_material(0,mat)
 var surface=MeshInstance3D.new()
 surface.mesh=m
 root.add_child(surface)
 var rng=RandomNumberGenerator.new()
 rng.seed=int(sim.w.seed)+int(a.id)*51
 var groups={}
 for i in (18 if lod else 70+quality*32):
  var p=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.2,0.98)*a.r
  var h=sim.terrain(a,sim.pos(a)+p)
  if h<0.22: continue
  var base=Vector3(p.x,h,p.y)
  var size=rng.randf_range(0.68,1.54)
  if a.type==2 or i%4==0 or (a.type==1 and i%2==0):
   var rock=ball(root,p.x,h,p.y,3*size,4*size,2.8*size,"a5d6e1" if a.type==2 else "746962")
   rock.rotation.z=rng.randf_range(-0.65,0.65)
  else:
   var tilt=rng.randf_range(-0.32,0.32)
   var trunk=pole(root,p.x,h+2.38*size,p.y,0.34*size,5.3*size,"8a5631")
   trunk.rotation.z=tilt
   var crown=trunk.position+trunk.basis.y.normalized()*2.55*size
   for j in 8:
    var u=Vector3(sin(j*2.4),0,cos(j*2.4))
    var leaf=shape(root,1,crown+u*1.15*size+Vector3.UP*(j%3)*0.22,Vector3(0.92,0.29,3.8)*size,["348746","6eae38","266645"][j%3])
    leaf.rotation=Vector3(0.22-j%3*0.24,j*2.4,0)
   if not lod:
    for j in 3:
     ball(root,p.x+cos(j*2.1),h+0.32,p.y+sin(j*2.1),1.6,1.6,1.43,["257953","448c39","82ae41"][j])
  if i%7==0 and a.id==0:
   var hut=node(root,base)
   box(hut,0,1.3,0,3.7,2.6,3.7,TEAK)
   shape(hut,3,Vector3(0,3.2,0),Vector3(6.6,2.1,6.6),ROPE)
   box(hut,0,1,1.87,1.23,2,0.08,DARK)
 # Batch identical vegetation meshes in island-local coordinates.
 for child in root.get_children():
  if child==surface or not child is MeshInstance3D: continue
  if not groups.has(child.mesh): groups[child.mesh]=[]
  groups[child.mesh].append(child.transform)
  child.free()
 for mesh in groups:
  var group=MultiMeshInstance3D.new()
  group.multimesh=MultiMesh.new()
  group.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  group.multimesh.mesh=mesh
  group.multimesh.instance_count=groups[mesh].size()
  for i in groups[mesh].size(): group.multimesh.set_instance_transform(i,groups[mesh][i])
  root.add_child(group)
 islands[a.id]=[root,lod]

func stream(center):
 for a in sim.w.isles:
  var d=sim.pos(a).distance_to(center)-a.r
  var lod=d>185
  if jobs.has(a.id):
   var job=jobs[a.id]
   if job[0].is_alive(): continue
   var data=job[0].wait_to_finish()
   jobs.erase(a.id)
   if islands.has(a.id): islands[a.id][0].queue_free()
   land(a,data,job[1])
  if d>distance:
   if islands.has(a.id):
    islands[a.id][0].queue_free()
    islands.erase(a.id)
  elif jobs.size()<2 and (not islands.has(a.id) or islands[a.id][1]!=lod):
   var thread=Thread.new()
   jobs[a.id]=[thread,lod]
   thread.start(terrain_data.bind(a,26 if lod else 76+quality*12,sim))

func _exit_tree():
 for job in jobs.values(): job[0].wait_to_finish()

func atmosphere(t):
 var w=sim.w
 var a=(w.sun-6)*TAU/24
 var dir=Vector3(cos(a)*0.85,sin(a),-0.42).normalized()
 var day=smoothstep(-0.22,0.31,dir.y)
 var dusk=1-smoothstep(0.0,0.44,abs(dir.y))
 var storm=1.0 if w.weather==2 else 0.0
 var top=Color("08132e").lerp(Color("1479c5"),day)
 var horizon=Color("172e46").lerp(Color("c3eff6"),day).lerp(Color("ff9158"),dusk*0.9)
 horizon=horizon.lerp(Color("5b707a"),storm*0.7)
 clouds.set_shader_parameter("zenith",top.lerp(Color("273744"),storm*0.68))
 clouds.set_shader_parameter("horizon",horizon)
 clouds.set_shader_parameter("sun_dir",dir)
 clouds.set_shader_parameter("clock",t)
 clouds.set_shader_parameter("storm",storm)
 sea.set_shader_parameter("amplitude",2.2 if storm else 1.0)
 sea.set_shader_parameter("sun_dir",dir)
 sea.set_shader_parameter("time",t)
 sea.set_shader_parameter("tint",horizon)
 sun.position=dir*100
 sun.look_at(Vector3.ZERO)
 sun.light_color=Color.WHITE.lerp(Color("ff9754"),dusk)
 sun.light_energy=day*(0.88-0.65*storm)
 if storm and fmod(t,19)<0.12: sun.light_energy=4.5
 env.ambient_light_color=Color("668ed4").lerp(Color("fff3db"),day)
 env.ambient_light_energy=0.24+day*0.17
 under=cam.position.y<sim.wave(Vector2(cam.position.x,cam.position.z))
 env.fog_light_color=Color("087d87") if under else horizon
 env.fog_density=0.105 if under else ([0.0016,0.009,0.018,0.036][int(w.weather)])
 rain.position=cam.position+Vector3.UP*8
 rain.emitting=w.weather in [1,2] and not under
 ocean.position=Vector3(round(cam.position.x/10)*10,0,round(cam.position.z/10)*10)

func draw_world(dt,uid,yaw,pitch,build,rot,fov):
 var w=sim.w
 stamp+=dt
 var center=sim.pos(w.raft)
 var t=w.time
 ghost.hide()
 if uid=="":
  cam.position=Vector3(6+sin(t*0.17)*1.8,3.3+sin(t*0.5)*0.2,8)
  cam.look_at(Vector3(-2,1.45,-3))
 else:
  var player=sim.active[uid]
  center=sim.pos(player)
  target_point=Vector3(player.x,player.y+1.54,player.z)
  if not loaded or focus.distance_to(target_point)>4: focus=target_point
  focus=focus.lerp(target_point,1-exp(-19*dt))
  loaded=true
  cam.rotation=Vector3(pitch,-yaw,0)
  cam.position=focus
  if third: cam.position+=cam.basis.z*4.2+Vector3.UP*0.72
  if build!="":
   var plan=sim.preview(player,build,rot)
   ghost.position=Vector3(plan.point.x,sim.floor_y(plan.point)+0.13,plan.point.y)
   if plan.sea: ghost.position.y=sim.wave(sim.pos(w.raft))+0.68
   ghost.scale.y=0.15 if build in ["deck","steel"] else 0.8
   ghost.material_override.albedo_color=Color(0.15,1,0.65,0.61) if plan.ok else Color(1,0.24,0.05,0.6)
   ghost.show()
 cam.fov=fov
 atmosphere(t)
 stream(center)
 var live={}
 for kind in ["parts","loot","animals","people"]:
  var objects=sim.active if kind=="people" else (sim.wildlife if kind=="animals" else w[kind])
  for id in objects:
   if kind=="people" and id==uid and not third: continue
   var obj=objects[id]
   if kind in ["animals","loot"] and obj.ready>t: continue
   var loc=sim.location(obj)
   if loc.distance_squared_to(center)>22500: continue
   var key=kind+str(id)
   live[key]=true
   var height=0.0
   if kind=="people": height=obj.y
   elif kind=="parts": height=sim.wave(sim.pos(w.raft))+0.55 if obj.sea else sim.ground(loc)
   elif kind=="animals": height=sim.wave(loc)-0.44 if obj.k=="shark" else sim.ground(loc)
   else: height=sim.wave(loc) if obj.isle<0 else sim.ground(loc)
   var dest=Vector3(loc.x,height,loc.y)
   if not actors.has(key):
    var root=node(self,dest)
    actors[key]=root
    if kind=="people": person(root,obj.color)
    elif kind=="animals": animal(root,obj.k)
    else: part(root,obj.k)
   var n=actors[key]
   n.position=n.position.lerp(dest,1-exp(-18*dt)) if n.position.distance_to(dest)<5 else dest
   if kind=="parts": n.rotation.y=-obj.rot*PI/2
   elif kind=="people":
    n.rotation=Vector3(-1.1 if obj.swim else 0.0,-obj.angle,0)
    for i in [-1,1]:
     var gait=sin(t*10)*0.64*i if obj.moving else 0.0
     n.get_node("leg"+str(i)).rotation.x=gait
     n.get_node("arm"+str(i)).rotation.x=-gait+sin(obj.swing*8)*1.4
   elif kind=="animals": n.rotation.y=lerp_angle(n.rotation.y,obj.angle,dt*6)
   elif obj.isle<0: n.rotation.z=sin(t+obj.x)*0.13
 for key in actors.keys():
  if not live.has(key):
   actors[key].queue_free()
   actors.erase(key)
