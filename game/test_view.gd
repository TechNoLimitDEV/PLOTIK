extends SceneTree
var scene
var s=preload("res://world.gd").new()
var tick=0
func _initialize():
 call_deferred("start")
func start():
 scene=preload("res://view.gd").new()
 root.add_child(scene)
 s.fresh(72)
 s.join_player("1","Pilot",2)
 s.put("sail",Vector2(2,0),true,1)
 scene.setup(s,2)
func _process(dt):
 if not scene: return false
 s.tick(minf(dt,0.033))
 scene.draw_world(dt,"",0,0,"",0,75)
 tick+=1
 if tick>15 and scene.islands.size()>0:
  print("VIEW_OK")
  quit()
 return false
