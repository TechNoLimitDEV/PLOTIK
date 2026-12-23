extends Control
var sim
var player
func point(p): return size*0.5+p*size/8000.0
func _draw():
 if not player: return
 draw_rect(Rect2(Vector2.ZERO,size),Color("0f4556"))
 for i in 9:
  var z=i*size.x/8.0
  draw_line(Vector2(z,0),Vector2(z,size.y),Color("24586a"))
  draw_line(Vector2(0,z),Vector2(size.x,z),Color("24586a"))
 for a in sim.w.isles:
  if a.id in player.seen:
   draw_circle(point(sim.pos(a)),maxf(4,a.r*size.x/8000),Color("abd483"))
 for m in player.marks: draw_circle(point(Vector2(m[0],m[1])),4,Color("ffc05c"))
 var q=point(sim.pos(player))
 draw_circle(point(sim.pos(sim.w.raft)),6,Color("e48154"),false,2)
 draw_line(q,q+Vector2(sin(player.angle),-cos(player.angle))*16,Color.WHITE,2)
 draw_circle(q,4,Color.WHITE)
