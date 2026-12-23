extends SceneTree
var link=preload("res://network.gd").new()
var stage=0
var begin=0
func _initialize():
 call_deferred("start")
func start():
 root.add_child(link)
 link.slot=998
 link.password="lagoon"
 link.secret="b".repeat(64)
 link.nick="Delta"
 if "server" in OS.get_cmdline_user_args():
  link.sim.fresh(192)
  assert(link.host(true,true))
  print("LISTENING")
  return
 link.entered.connect(joined)
 link.dropped.connect(func(reason): print(reason); quit(1))
 assert(link.connect_to("127.0.0.1"))
func joined():
 var p=link.sim.active[link.local]
 if stage==0:
  assert(p.bag.wood==12)
  link.action("craft","rod")
  link.action("build","still")
  link.say("Hello")
  stage=1
  begin=Time.get_ticks_msec()
 else:
  assert(p.bag.wood==10 and p.bag.rod==24 and link.sim.w.parts.size()==10)
  print("REJOIN_OK")
  link.stop()
  quit()
func _process(_dt):
 if stage==1 and link.role=="client":
  var p=link.sim.active[link.local]
  link.control([1.0,0.0,0.0,false,false,false])
  if p.x>0.6 and p.bag.has("rod") and link.sim.w.parts.size()==10:
   print("MOVEMENT_OK")
   stage=2
   link.stop()
   create_timer(1.0).timeout.connect(func(): assert(link.connect_to("127.0.0.1")))
 return false
