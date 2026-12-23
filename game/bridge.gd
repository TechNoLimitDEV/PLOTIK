extends Node
# Private loopback transport from the packaged rules process to its desktop window.
# Only this process holds world state, inventory authority and the ENet session.
var socket=StreamPeerTCP.new()
var net
var commands=""
var started=false
var timer=0.0
var info=""
var end_time=0.0
var waiting=0.0
var welcome=false
var tick_id=0
var token=""
var language=0
var connected=false
var last_save=0
var joining=false
var preview_kind=""
var rotation=0

func begin(session):
 net=session
 var cfg=ConfigFile.new()
 cfg.load("user://prefs.cfg")
 net.secret=cfg.get_value("game","key","")
 if net.secret=="":
  net.secret=Crypto.new().generate_random_bytes(32).hex_encode()
  cfg.set_value("game","key",net.secret)
  cfg.save("user://prefs.cfg")
 net.nick=OS.get_environment("PLOTIK_NICK").left(24)
 if net.nick=="": net.nick=cfg.get_value("game","nick","Skipper")
 net.color=cfg.get_value("game","color",0)
 net.password=OS.get_environment("PLOTIK_PASSWORD")
 net.slot=clampi(int(OS.get_environment("PLOTIK_SLOT")),1,5)
 net.notice.connect(tell)
 net.chat.connect(tell)
 net.entered.connect(func(): started=true; welcome=true)
 net.dropped.connect(func(reason): tell(reason); started=false; joining=false)
 token=OS.get_environment("PLOTIK_SESSION")
 if token.length()!=64 or socket.connect_to_host("127.0.0.1",int(OS.get_environment("PLOTIK_PORT")))!=OK:
  get_tree().quit(4)

func tell(msg):
 info=msg
 end_time=Time.get_ticks_msec()+3600
func send_frame(data):
 return socket.put_data((JSON.stringify(data)+"\n").to_utf8_buffer())==OK

func stop():
 net.stop()
 socket.disconnect_from_host()
 get_tree().quit()

func handle(cmd):
 if not cmd is Dictionary: return
 if cmd.has("quit"):
  stop()
  return
 if cmd.has("start") and not started and not joining:
  net.slot=clampi(int(cmd.get("slot",1)),1,5)
  if cmd.has("password"): net.password=str(cmd.password).left(64)
  if cmd.has("nick"): net.nick=str(cmd.nick).left(24)
  if cmd.start=="client":
   joining=net.connect_to(cmd.get("ip","127.0.0.1"))
   if not joining: tell("lost")
  else:
   if not net.sim.load_slot(net.slot):
    if FileAccess.file_exists("user://world%d.json"%net.slot) or FileAccess.file_exists("user://world%d.json.bak"%net.slot):
     tell("savefail")
     return
    net.sim.fresh(int(cmd.get("seed",72)),int(cmd.get("mode",1)))
    net.sim.put("sail",Vector2(2,0),true,0)
    net.sim.put("box",Vector2(-2,0),true,0)
    net.sim.put("lamp",Vector2(-2,-2),true,0)
   if not net.host(cmd.start=="host"): tell("lost")
  return
 if not started: return
 if cmd.has("preview"):
  preview_kind=str(cmd.preview)
  rotation=clampi(int(cmd.get("rot",0)),0,3)
 if cmd.has("move"): net.control(cmd.move)
 if cmd.has("act"):
  if cmd.act=="save":
   if net.role!="client": tell("saved" if net.sim.save_slot(net.slot) else "savefail")
  else: net.action(cmd.act,cmd.get("item",""),int(cmd.get("rot",0)))
 if cmd.has("chat"): net.say(cmd.chat.left(150))

func _process(dt):
 socket.poll()
 if not connected:
  waiting+=dt
  if waiting>15:
   stop()
   return
  if socket.get_status()==StreamPeerTCP.STATUS_CONNECTED:
   socket.set_no_delay(true)
   connected=send_frame({"token":token})
  return
 if socket.get_status()!=StreamPeerTCP.STATUS_CONNECTED:
  stop()
  return
 if socket.get_available_bytes()>0:
  commands+=socket.get_utf8_string(socket.get_available_bytes())
  while "\n" in commands:
   var idx=commands.find("\n")
   var line=commands.left(idx)
   commands=commands.substr(idx+1)
   handle(JSON.parse_string(line))
 timer-=dt
 if timer>0: return
 timer=0.05
 if Time.get_ticks_msec()>end_time: info=""
 if not started:
  send_frame({"notice":info,"joining":joining})
  return
 var s=net.sim
 var p=s.active[net.local]
 var t=s.target(p)
 var state={"me":p,"raft":s.w.raft,"time":s.w.time,"sun":s.w.sun,"weather":s.w.weather,"quests":s.w.quests.size(),"notice":info,"target":"" if t.is_empty() else t[2].k,"others":[]}
 if not t.is_empty() and t[2].k=="box": state.chest=t[2].store
 if s.PLANS.has(preview_kind):
  var plan=s.preview(p,preview_kind,rotation)
  var u=plan.point
  state.ghost=[preview_kind,u.x,s.wave(s.pos(s.w.raft))+.55 if plan.sea else s.ground(u),u.y,rotation,plan.ok]
 if welcome:
  state.items=s.ITEMS
  state.plans=s.PLANS
  state.craft=s.CRAFT
  state.isles=s.w.isles
  state.seed=s.w.seed
  welcome=false
 for uid in s.active:
  if uid!=net.local:
   var other=s.active[uid]
   state.others.append([other.x,other.y,other.z,other.angle,other.nick])
 if tick_id%3==0:
  state.props=[]
  for group in [s.w.parts,s.w.loot,s.wildlife]:
   for k in group:
    var o=group[k]
    if (not o.has("hp") or o.has("home")) and o.ready>s.w.time: continue
    var u=s.location(o)
    if u.distance_squared_to(s.pos(p))>140*140: continue
    var sea=o.get("sea",false)
    var y=s.ground(u)
    if sea: y=s.wave(s.pos(s.w.raft))+.55
    elif o.get("isle",0)<0 or o.k=="shark": y=s.wave(u)
    state.props.append([str(k),o.k,u.x,y,u.y,o.get("rot",0),sea,o.get("angle",0),o.get("isle",0)])
 tick_id+=1
 if not send_frame(state): stop()
