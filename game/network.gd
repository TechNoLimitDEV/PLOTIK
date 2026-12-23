extends Node
const VERSION="0.1.0-alpha.1"
const PORT=27461
const World=preload("res://world.gd")
signal notice(code)
signal chat(line)
signal entered
signal dropped(reason)
var sim=World.new()
var role="idle"
var ids={}
var peers={}
var local=""
var secret=""
var nick=""
var color=0
var password=""
var slot=1
var autosave=90
var elapsed=0.0
var sync=0.0
var seq=0
var applied=-1
var last={}
var pending={}
var quota={}
var why="lost"
var steps=0
var address=""

func _ready():
 multiplayer.connected_to_server.connect(func(): hello.rpc_id(1,VERSION,nick,color,secret,password))
 multiplayer.connection_failed.connect(func(): disconnected("lost"))
 multiplayer.server_disconnected.connect(func(): disconnected(why))
 multiplayer.peer_connected.connect(func(id):
  if role=="host": pending[id]=Time.get_ticks_msec()+8000)
 multiplayer.peer_disconnected.connect(depart)

func disconnected(reason):
 stop()
 dropped.emit(reason)

func stop():
 if role in ["host","solo"]: sim.save_slot(slot)
 role="idle"
 if multiplayer.multiplayer_peer: multiplayer.multiplayer_peer.close()
 multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
 ids.clear()
 peers.clear()
 pending.clear()
 quota.clear()
 last.clear()
 sim=World.new()
 local=""
 applied=-1
 elapsed=0
 seq=0
 steps=0

func host(online,dedicated=false):
 if online:
  var link=ENetMultiplayerPeer.new()
  var err=link.create_server(PORT,16 if dedicated else 15,3)
  if err!=OK: return false
  multiplayer.multiplayer_peer=link
 role="host" if online else "solo"
 if not dedicated:
  local="owner"
  ids[1]=local
  sim.join_player(local,nick,color)
  entered.emit()
 return true

func connect_to(ip):
 address=ip
 var link=ENetMultiplayerPeer.new()
 if link.create_client(ip,PORT,3)!=OK: return false
 why="lost"
 role="joining"
 multiplayer.multiplayer_peer=link
 return true

func depart(id):
 pending.erase(id)
 quota.erase(id)
 last.erase(id)
 if role!="host" or not ids.has(id): return
 sim.leave(ids[id])
 ids.erase(id)
 sim.save_slot(slot)

func allow(id,cost):
 if role!="host" or not ids.has(id): return false
 var now=Time.get_ticks_msec()
 var q=quota.get(id,[now,90])
 q[1]=minf(90,q[1]+(now-q[0])*0.06)-cost
 q[0]=now
 quota[id]=q
 if q[1]< -120: multiplayer.multiplayer_peer.disconnect_peer(id)
 return q[1]>=0

@rpc("any_peer","call_remote","reliable")
func hello(version:String,name_in:String,col:int,token:String,pw:String):
 var id=multiplayer.get_remote_sender_id()
 if role!="host" or not pending.has(id): return
 var uid=token.sha256_text()
 if version!=VERSION or password!=pw or token.length()!=64 or not token.is_valid_hex_number() or name_in.length()>24 or uid in ids.values() or sim.active.size()>=16:
  denied.rpc_id(id,"version" if version!=VERSION else "denied")
  pending[id]=Time.get_ticks_msec()+500
  return
 pending.erase(id)
 ids[id]=uid
 sim.join_player(uid,name_in.strip_escapes().left(24),clampi(col,0,5))
 welcome.rpc_id(id,sim.w.isles,sim.w.seed,sim.w.mode,sim.w.name)
 replicate(id,true)

@rpc("authority","call_remote","reliable")
func denied(reason:String):
 why=reason

@rpc("authority","call_remote","reliable")
func welcome(isles:Array,world_seed,mode,title):
 if role!="joining": return
 sim.w={"isles":isles,"mode":mode,"seed":world_seed,"name":title}
 sim.reindex()
 local=str(multiplayer.get_unique_id())

func replicate(id,full=false):
 var p=sim.active[ids[id]]
 var stuff={}
 for k in sim.w.loot:
  var o=sim.w.loot[k]
  if sim.pos(o).distance_squared_to(sim.pos(p))<180*180: stuff[k]=o
 var fauna={}
 for k in sim.wildlife:
  var o=sim.wildlife[k]
  if sim.pos(o).distance_squared_to(sim.pos(p))<180*180: fauna[k]=o
 var people={}
 for i in ids:
  var person=sim.active[ids[i]]
  if i==id: people[str(i)]=person
  else:
   var entry={}
   for k in ["x","z","y","angle","nick","color","moving","swim","swing"]: entry[k]=person[k]
   people[str(i)]=entry
 var data={}
 for k in ["sun","time","weather","wind","raft","quests","parts","lost"]: data[k]=sim.w[k]
 data.loot=stuff
 var packet=var_to_bytes([seq,data,people,fauna])
 if full: initial.rpc_id(id,packet.compress(FileAccess.COMPRESSION_DEFLATE))
 elif seq%5==0: refresh.rpc_id(id,packet.compress(FileAccess.COMPRESSION_DEFLATE))
 else:
  data.erase("parts")
  data.erase("loot")
  packet=var_to_bytes([seq,data,people,fauna])
  if packet.size()>50000: return
  snapshot.rpc_id(id,packet.compress(FileAccess.COMPRESSION_DEFLATE))

@rpc("authority","call_remote","reliable")
func initial(packet:PackedByteArray):
 if role!="joining" or local=="": return
 receive(packet)
 if sim.active.has(local):
  role="client"
  entered.emit()

@rpc("authority","call_remote","unreliable_ordered",1)
func snapshot(packet:PackedByteArray):
 if role=="client": receive(packet)

@rpc("authority","call_remote","reliable")
func refresh(packet:PackedByteArray):
 if role=="client":
  var state=bytes_to_var(packet.decompress_dynamic(4194304,FileAccess.COMPRESSION_DEFLATE))
  if state is Array and state.size()==4:
   sim.w.parts=state[1].parts
   sim.w.loot=state[1].loot
   receive(packet)

func receive(packet):
 var frames=bytes_to_var(packet.decompress_dynamic(4194304,FileAccess.COMPRESSION_DEFLATE))
 if not frames is Array or frames.size()!=4 or frames[0]<=applied: return
 applied=frames[0]
 sim.w.merge(frames[1],true)
 sim.active=frames[2]
 sim.wildlife=frames[3]

@rpc("any_peer","call_remote","unreliable_ordered",2)
func steer(x:float,y:float,a:float,sprint:bool,jump:bool,dive:bool):
 var id=multiplayer.get_remote_sender_id()
 if not allow(id,1) or not is_finite(x) or not is_finite(y) or not is_finite(a): return
 sim.inputs[ids[id]]=[clampf(x,-1,1),clampf(y,-1,1),wrapf(a,-PI,PI),sprint,jump,dive]
 last[id]=Time.get_ticks_msec()

func control(v):
 if role=="client":
  if Engine.get_physics_frames()%2==0: steer.rpc_id(1,v[0],v[1],v[2],v[3],v[4],v[5])
 elif local!="": sim.inputs[local]=v

func action(cmd,arg="",rot=0):
 if role=="client": order.rpc_id(1,cmd,arg,rot)
 elif local!="": notice.emit(sim.act(local,cmd,arg,rot))

@rpc("any_peer","call_remote","reliable")
func order(cmd:String,arg:String,rot:int):
 var id=multiplayer.get_remote_sender_id()
 if not allow(id,9) or cmd.length()>12 or arg.length()>16 or rot<0 or rot>3: return
 response.rpc_id(id,sim.act(ids[id],cmd,arg,rot))

@rpc("authority","call_remote","reliable")
func response(code:String): notice.emit(code)

func say(line):
 if role=="client": speak.rpc_id(1,line)
 else: broadcast(1,line)

@rpc("any_peer","call_remote","reliable")
func speak(line:String):
 var id=multiplayer.get_remote_sender_id()
 if allow(id,24) and line.length()<=150: broadcast(id,line)

func broadcast(id,line):
 var msg=sim.active[ids[id]].nick+"  •  "+line.strip_escapes().left(150)
 chat.emit(msg)
 for peer in ids:
  if peer!=1: relay.rpc_id(peer,msg)

@rpc("authority","call_remote","reliable")
func relay(line:String): chat.emit(line)

func _physics_process(dt):
 if role not in ["host","solo"]: return
 if role=="solo" and get_tree().paused: return
 steps+=1
 if steps%2: return
 var now=Time.get_ticks_msec()
 for id in pending.keys():
  if now>pending[id]:
   pending.erase(id)
   multiplayer.multiplayer_peer.disconnect_peer(id)
 for id in ids:
  if id!=1 and now-last.get(id,now)>400: sim.inputs[ids[id]]=[0.0,0.0,sim.active[ids[id]].angle,false,false,false]
 if not ids.is_empty(): sim.tick(dt*2)
 elapsed+=dt*2
 if elapsed>=autosave:
  elapsed=0
  if not sim.save_slot(slot): notice.emit("savefail")
 if role=="host" and steps%4==0:
  seq+=1
  for id in ids:
   if id!=1: replicate(id)
