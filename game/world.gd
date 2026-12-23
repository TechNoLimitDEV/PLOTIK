extends RefCounted

const LIMIT = 4000
const GRID = 2.0
const ITEMS = {
 "wood":["Доска","Plank"],"iron":["Металл","Metal"],"fruit":["Манго","Mango"],
 "fiber":["Волокно","Fibre"],"stone":["Камень","Stone"],"seed":["Семена","Seeds"],
 "water":["Вода","Water"],"fish":["Рыба","Fish"],"meal":["Жаркое","Roast"],
 "herb":["Алоэ","Aloe"],"pearl":["Жемчуг","Pearl"],"ore":["Медь","Copper"],
 "rod":["Удочка","Rod"],"spear":["Острога","Spear"],"lens":["Бинокль","Binoculars"],
 "deck":["Настил","Deck"],"steel":["Стальной пол","Steel floor"],"wall":["Стена","Wall"],
 "rail":["Перила","Rail"],"window":["Окно","Window"],"roof":["Навес","Canopy"],
 "fire":["Костёр","Fire"],"bed":["Спальник","Bedroll"],"crop":["Грядка","Planter"],
 "box":["Сундук","Chest"],"lamp":["Фонарь","Lantern"],"still":["Опреснитель","Still"],
 "sail":["Парус","Sail"],"motor":["Мотор","Motor"],"net":["Сеть","Net"],
 "beacon":["Радиобуй","Radio buoy"],"trader":["Мира","Mira"],"shark":["Акула","Shark"],
 "boar":["Кабан","Boar"],"deer":["Олень","Deer"],"wreck":["Самописец","Recorder"]
}
const CRAFT = {"rod":{"wood":2,"fiber":1},"spear":{"wood":2,"iron":1},"lens":{"iron":2,"pearl":1}}
const PLANS = {
 "deck":{"wood":2},"steel":{"iron":3},"wall":{"wood":3},"rail":{"wood":1},
 "window":{"wood":2},"roof":{"wood":4,"fiber":1},"fire":{"stone":2,"wood":2},
 "bed":{"fiber":3},"crop":{"wood":2,"seed":1},"box":{"wood":3,"iron":1},
 "lamp":{"iron":1,"wood":1},"still":{"iron":2,"stone":1},"sail":{"wood":3,"fiber":2},
 "motor":{"iron":5,"ore":2},"net":{"fiber":3,"wood":1}
}
const BIOMES = [["Атолл","Atoll"],["Базальт","Basalt"],["Ледник","Ice"],["Мангры","Mangroves"]]
var w = {}
var players = {}
var active = {}
var inputs = {}
var index = {}
var wildlife = {}
var waiting = {}
var rng = RandomNumberGenerator.new()

func fresh(number, mode=1):
 rng.seed = int(number)
 w = {"format":2,"seed":int(number),"mode":mode,"time":0.0,"sun":8.0,
 "raft":{"x":0.0,"z":0.0,"angle":0.0,"anchor":true},"isles":[],"loot":{},
 "parts":{},"quests":[],"lost":0,"serial":0,"name":"PLOTIK","wind":0.0,"weather":0}
 players.clear()
 active.clear()
 inputs.clear()
 wildlife.clear()
 waiting.clear()
 for i in 20:
  var p = Vector2(0,-82)
  var radius = 52.0
  if i>0:
   for attempt in 1000:
    p = Vector2(rng.randf_range(-3700,3700),rng.randf_range(-3700,3700))
    if i==1: p = Vector2(375,-405)
    if i==2: p = Vector2(-490,-640)
    if w.isles.all(func(a): return pos(a).distance_to(p)>380): break
   radius = rng.randf_range(60,149)
  var biome = 2 if p.y < -2300 else [0,1,3][i%3]
  var a = {"x":p.x,"z":p.y,"r":radius,"h":radius*[0.17,0.36,0.25,0.21][biome],"type":biome,"phase":rng.randf()*6,"id":i}
  w.isles.append(a)
  drop("beacon",p,i)
  if i%5==0: drop("trader",p+Vector2(5,-3),i)
  drop("wreck",p+Vector2(radius*1.14,0),i)
  for n in 46:
   var u = p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.13,0.92)*radius
   var list = ["wood","fiber","stone","iron","seed","fruit","herb",["fruit","ore","iron","wood"][biome]]
   drop(list[rng.randi()%list.size()],u,i)
  for n in 9:
   drop("pearl" if n%3==0 else "ore",p+Vector2.from_angle(n*TAU/9)*radius*1.1,i)
 for x in range(-1,2):
  for z in range(-1,2): put("deck",Vector2(x,z)*GRID,true,0)
 for n in 24:
  drop(["wood","iron","fiber","fruit"][n%4],Vector2.from_angle(TAU*n/24)*(4+n%5),-1)
 reindex()

func reindex():
 index.clear()
 for a in w.isles:
  for x in range(-1,2):
   for z in range(-1,2):
    var cell = Vector2i((pos(a)/400).floor())+Vector2i(x,z)
    if not index.has(cell): index[cell]=[]
    index[cell].append(a)

func pos(o): return Vector2(o.x,o.z)
func coord(o,p):
 o.x=p.x
 o.z=p.y

func terrain(a,p):
 var v = (p-pos(a))/a.r
 var d = v.length()
 var k = v.angle()+a.phase
 var shore = 1.0+0.07*sin(3*k)+0.04*sin(7*k+a.phase)
 var base = (shore-d)*a.h
 return maxf(-16,base+clampf(1.0-d,0,1)*a.h*(0.14*sin(v.x*11+a.phase)*cos(v.y*9)+0.08*sin(k*4)*d))

func ground(p):
 var y = -16.0
 for a in index.get(Vector2i((p/400).floor()),[]):
  if pos(a).distance_squared_to(p)<a.r*a.r*9: y=maxf(y,terrain(a,p))
 return y

func wave(p):
 return (sin(p.x*0.36+p.y*0.21+w.time*1.3)*0.16+sin(p.y*0.55-w.time*1.7)*0.105)*(2.2 if w.weather==2 else 1.0)

func key():
 w.serial+=1
 return str(int(w.serial))

func drop(kind,p,isle):
 w.loot[key()]={"k":kind,"x":p.x,"z":p.y,"isle":isle,"ready":0.0}

func put(kind,p,sea,rot):
 w.parts[key()]={"k":kind,"x":p.x,"z":p.y,"sea":sea,"rot":rot,"hp":100,"ready":w.time+12,"store":{}}

func location(o): return pos(o)+pos(w.raft) if o.get("sea",false) else pos(o)

func part_at(p,floor_only):
 for id in w.parts:
  var b=w.parts[id]
  if (b.k in ["deck","steel"])!=floor_only: continue
  var d=(location(b)-p).abs()
  if d.x<=1.001 and d.y<=1.001: return id
 return ""

func floor_y(p):
 var h=ground(p)
 var f=part_at(p,true)
 if f!="" and w.parts[f].sea: h=maxf(h,wave(pos(w.raft))+0.55)
 return h

func join_player(uid,nick,color):
 if not players.has(uid):
  players[uid]={"x":w.raft.x,"z":w.raft.z,"y":0.55,"v":0.0,"angle":0.0,
  "hp":100.0,"food":95.0,"drink":95.0,"air":100.0,"energy":100.0,"rest":100.0,"temp":37.0,
  "bag":{"wood":12,"fiber":6,"iron":4,"stone":3,"water":3,"fruit":4,"seed":1},
  "seen":[],"marks":[],"rep":0,"read":[],"cast":0.0,"swim":false,"moving":false,"swing":0.0}
 active[uid]=players[uid]
 players[uid].nick=nick
 players[uid].color=color
 inputs[uid]=[0.0,0.0,0.0,false,false,false]
 return players[uid]

func leave(uid):
 active.erase(uid)
 inputs.erase(uid)
 waiting.erase(uid)

func take(p,cost):
 if w.mode==0: return true
 for k in cost:
  if p.bag.get(k,0)<cost[k]: return false
 for k in cost: add(p.bag,k,-cost[k])
 return true

func add(b,k,n):
 b[k]=b.get(k,0)+n
 if b[k]<=0: b.erase(k)

func has_part(k):
 for b in w.parts.values():
  if b.k==k and b.sea: return true
 return false

func tick(dt):
 w.time+=dt
 w.sun=fmod(w.sun+dt/60,24)
 w.wind=sin(w.time/71+w.seed)*PI
 w.weather=int(abs(sin(floor(w.time/115)+w.seed*0.73))*99)%4 if w.time>115 else 0
 var r=w.raft
 var motion=Vector2.ZERO
 if not r.anchor:
  var speed=3.0
  if has_part("sail"): speed+=4+cos(r.angle-w.wind)*2
  if has_part("motor"): speed+=9
  motion=(Vector2(sin(r.angle),-cos(r.angle))*speed+Vector2.from_angle(w.wind)*0.48)*dt
  var next=pos(r)+motion
  if maxf(abs(next.x),abs(next.y))>3990 or ground(next)>-0.8:
   motion=Vector2.ZERO
   r.anchor=true
 for uid in active:
  var p=active[uid]
  p.riding=part_at(pos(p),true)!="" and p.y>=-0.2
 coord(r,pos(r)+motion)
 for uid in active:
  var p=active[uid]
  if p.riding: coord(p,pos(p)+motion)
  move(p,inputs[uid],dt)
  if p.hp<=0: rescue(p)
 if int(w.time)!=int(w.time-dt):
  for l in w.loot.values():
   if l.isle<0:
    var d=pos(l)-pos(r)
    if d.length()>32 or (l.ready>0 and l.ready<=w.time):
     coord(l,pos(r)+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(6,15))
     l.ready=0
    else: coord(l,pos(l)+Vector2.from_angle(w.wind)*0.35)
  if w.weather==2 and int(w.time)%10==0:
   for b in w.parts.values():
    if b.sea and b.k!="steel": b.hp=maxi(1,b.hp-5)
  spawn_animals()
 animals(dt)

func move(p,input,dt):
 p.angle=input[2]
 var f=Vector2(sin(p.angle),-cos(p.angle))
 var dir=(f*input[1]+Vector2(-f.y,f.x)*input[0]).limit_length()
 var sprint=input[3] and p.energy>1
 p.moving=dir.length()>0.01
 var here=pos(p)
 var sea=wave(here)
 var h=floor_y(here)
 p.swim=h<sea-0.3 and p.y<sea+0.1
 var next=(here+dir*dt*(3.4 if p.swim else (7.5 if sprint else 4.4))).clamp(Vector2.ONE*-LIMIT,Vector2.ONE*LIMIT)
 var obstacle=part_at(next,false)
 if obstacle!="" and w.parts[obstacle].k in ["wall","window","rail"]:
  var b=w.parts[obstacle]
  var q=(next-location(b)).rotated(-b.rot*PI/2)
  if q.y< -0.55 and p.y<h+ (0.8 if b.k=="rail" else 2.1): next=here
 if floor_y(next)-maxf(p.y,sea)<1.1: coord(p,next)
 h=floor_y(pos(p))
 if p.swim:
  p.v=-2.8 if input[5] else (3.8 if input[4] else clampf((sea-1.08-p.y)*3,-2,2))
 elif input[4] and p.y<=h+0.06: p.v=5.8
 else: p.v-=dt*16
 p.y=maxf(h,p.y+p.v*dt)
 if p.y<=h+0.001: p.v=0
 p.swing=maxf(0,p.swing-dt)
 for a in w.isles:
  if not int(a.id) in p.seen and pos(a).distance_to(pos(p))<a.r+120: p.seen.append(int(a.id))
 if w.mode==0: return
 var rate=dt*(1.55 if w.mode==2 else 1)
 p.food=maxf(0,p.food-rate*0.115)
 p.drink=maxf(0,p.drink-rate*0.18)
 p.air=clampf(p.air+dt*(-5 if p.y+1.5<sea else 16),0,100)
 p.energy=clampf(p.energy+dt*(-9 if sprint and p.moving else 5),0,100)
 p.rest=maxf(0,p.rest-rate*0.055)
 var cover=part_at(pos(p),false)
 var warm=cover!="" and w.parts[cover].k in ["fire","roof","bed"]
 p.temp=move_toward(p.temp,33.0 if (p.swim or w.weather==2 or p.z< -2300) and not warm else 37.0,dt*(0.018 if not warm else 0.18))
 var damage=p.food<=0 or p.drink<=0 or p.rest<=0 or p.temp<34
 p.hp=clampf(p.hp+rate*(-12 if p.air<=0 else (-1.6 if damage else (0.28 if p.food>65 and p.drink>65 else 0.0))),0,100)

func rescue(p):
 coord(p,pos(w.raft))
 p.y=1
 p.hp=80
 p.drink=50
 p.food=50
 p.temp=37
 p.air=100
 p.rest=80
 for k in p.bag.keys(): add(p.bag,k,-int(p.bag[k]/4.0))
 w.lost+=1

func spawn_animals():
 for uid in active:
  var p=active[uid]
  for a in w.isles:
   if pos(a).distance_to(pos(p))>a.r+100: continue
   for j in 4:
    var id=str(int(a.id))+"-"+str(j)
    if wildlife.has(id): continue
    var u=pos(a)+Vector2.from_angle(j*2.7)*(a.r*(1.21 if j==0 else 0.62))
    wildlife[id]={"k":["shark","boar","deer","deer"][j],"x":u.x,"z":u.y,"home":[u.x,u.y],"angle":0.0,"ready":0.0,"bite":0.0,"hp":2}

func animals(dt):
 for b in wildlife.values():
  if b.ready>w.time: continue
  var d=Vector2.from_angle(w.time*0.45+b.home[0])
  var home=Vector2(b.home[0],b.home[1])
  if pos(b).distance_to(home)>10: d=(home-pos(b)).normalized()
  for p in active.values():
   var v=pos(p)-pos(b)
   if v.length()>11 or (b.k=="shark")!=p.swim: continue
   d=v.normalized()*(-3 if b.k=="deer" else 2)
   if b.k!="deer" and v.length()<1.6 and w.time>b.bite and w.mode!=0:
    p.hp-=9
    b.bite=w.time+2.5
  var next=pos(b)+d*dt
  if (ground(next)<-0.6)==(b.k=="shark"): coord(b,next)
  b.angle=atan2(d.x,d.y)

func target(p):
 var best=3.5
 var found=[]
 for group in ["animals","loot","parts"]:
  var objects=wildlife if group=="animals" else w[group]
  for id in objects:
   var b=objects[id]
   if b.k in ["deck","steel","wall","rail","window","roof","sail","motor","lamp"]: continue
   if group!="parts" and b.ready>w.time: continue
   var u=location(b)
   var distance=u.distance_to(pos(p))
   if distance>=best: continue
   var y=ground(u) if group=="loot" and b.isle>=0 else (wave(u) if group=="loot" or b.k=="shark" else floor_y(u))
   if abs(y-p.y)>3.2: continue
   best=distance
   found=[group,id,b]
 return found

func preview(p,k,rot):
 var f=Vector2(sin(p.angle),-cos(p.angle))
 var u=pos(p)+f*2.35
 var sea=pos(w.raft).distance_to(u)<55 and ground(u)<0
 var origin=pos(w.raft) if sea else Vector2.ZERO
 var grid=(u-origin).snapped(Vector2.ONE*GRID)
 u=grid+origin
 var deck=part_at(u,true)
 var okay=part_at(u,false)=="" and w.parts.size()<512 and abs(u.x)<LIMIT and abs(u.y)<LIMIT
 if k in ["deck","steel"]:
  var adjacent=false
  for d in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
   var id=part_at(u+d*GRID,true)
   if id!="" and w.parts[id].sea: adjacent=true
  okay=okay and deck=="" and (not sea or (adjacent and grid.length()<50))
 else: okay=okay and (not sea or deck!="")
 return {"k":k,"x":grid.x,"z":grid.y,"sea":sea,"rot":rot,"ok":okay,"point":u}

func act(uid,cmd,arg="",rot=0):
 var p=active[uid]
 p.swing=0.36
 var on=part_at(pos(p),true)
 var aboard=on!="" and w.parts[on].sea
 match cmd:
  "build":
   if not PLANS.has(arg) or (arg=="motor" and p.read.is_empty() and w.mode!=0): return "tech"
   var plan=preview(p,arg,rot)
   if not plan.ok: return "place"
   if not take(p,PLANS[arg]): return "lack"
   put(arg,pos(plan),plan.sea,rot)
  "repair","remove":
   var u=pos(p)+Vector2(sin(p.angle),-cos(p.angle))*2.35
   var id=part_at(u,false)
   if id=="": id=part_at(u,true)
   if id=="": return "place"
   var b=w.parts[id]
   if cmd=="repair":
    if b.hp>=100 or not take(p,{"wood":1}): return "lack"
    b.hp=100
   else:
    if not b.store.is_empty() or (b.sea and b.k in ["deck","steel"] and pos(b).length()<0.5): return "place"
    for k in PLANS[b.k]: add(p.bag,k,int(PLANS[b.k][k]/2.0))
    w.parts.erase(id)
  "anchor","helm":
   if not aboard: return "raft"
   if cmd=="anchor": w.raft.anchor=not w.raft.anchor
   else:
    w.raft.angle=p.angle
    w.raft.anchor=false
  "craft":
   if not CRAFT.has(arg) or not take(p,CRAFT[arg]): return "lack"
   add(p.bag,arg,1 if arg=="lens" else 24)
  "eat":
   if not arg in ["water","fruit","meal","herb"] or not take(p,{arg:1}): return "lack"
   if arg=="water": p.drink=minf(100,p.drink+45)
   if arg=="fruit":
    p.drink=minf(100,p.drink+12)
    p.food=minf(100,p.food+22)
   if arg=="herb": p.hp=minf(100,p.hp+35)
   if arg=="meal": p.food=minf(100,p.food+55)
  "fish":
   if ground(pos(p))>0.3 or not p.bag.has("rod"): return "rod"
   if p.cast==0:
    p.cast=w.time+4
    return "wait"
   if w.time<p.cast: return "wait"
   if w.time>p.cast+5:
    p.cast=0
    return "late"
   p.cast=0
   add(p.bag,"rod",-1)
   add(p.bag,"fish",1)
  "mark":
   if p.marks.size()>=24: p.marks.pop_front()
   p.marks.append([p.x,p.z])
  "give":
   if not ITEMS.has(arg) or not p.bag.has(arg): return "lack"
   for other in active:
    if other!=uid and pos(active[other]).distance_to(pos(p))<4:
     add(p.bag,arg,-1)
     add(active[other].bag,arg,1)
     return "ok"
   return "near"
  "use","store","fetch":
   var t=target(p)
   if t.is_empty(): return "near"
   var b=t[2]
   if cmd!="use" and b.k!="box": return "near"
   if t[0]=="animals":
    if not p.bag.has("spear"): return "spear"
    add(p.bag,"spear",-1)
    b.hp-=1
    if b.hp<=0:
     b.hp=2
     b.ready=w.time+180
     add(p.bag,"fish",2)
   elif t[0]=="loot":
    match b.k:
     "beacon":
      if not b.isle in p.read: p.read.append(b.isle)
      if not b.isle in w.quests: w.quests.append(b.isle)
      return "log"+str(mini(3,w.quests.size()))
     "trader":
      if not take(p,{"fish":1}): return "trade"
      p.rep+=1
      add(p.bag,"iron",2 if p.rep>=3 else 1)
      add(p.bag,"water",1)
      return "deal"
     "wreck":
      add(p.bag,"iron",4)
      add(p.bag,"ore",2)
      b.ready=w.time+600
     _:
      add(p.bag,b.k,2)
      b.ready=w.time+(25 if b.isle<0 else 210)
   elif b.k=="box":
    if cmd=="use": return "box"
    var source=p.bag if cmd=="store" else b.store
    if not source.has(arg): return "lack"
    add(source,arg,-1)
    add(b.store if cmd=="store" else p.bag,arg,1)
   elif b.k=="bed":
    waiting[uid]=w.time+30
    for other in active:
     if waiting.get(other,-1)<w.time: return "sleep"
    for other in active.values():
     other.rest=100
     other.hp=minf(100,other.hp+30)
    w.sun=7
    waiting.clear()
   elif b.k=="fire":
    if not take(p,{"fish":1}): return "lack"
    add(p.bag,"meal",1)
   elif b.k in ["crop","net","still"]:
    if b.ready>w.time: return "wait"
    add(p.bag,{"crop":"fruit","net":"fish","still":"water"}[b.k],1)
    b.ready=w.time+30
   else: return "near"
  _: return "invalid"
 return "ok"

func save_slot(slot):
 var path="user://world%d.json"%slot
 var data=JSON.stringify({"world":w,"players":players},"",true,true)
 var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if f==null: return false
 f.store_string(data.sha256_text()+"\n"+data)
 f.flush()
 var ok=f.get_error()==OK
 f.close()
 if not ok or not read_file(path+".tmp"): return false
 var dir=DirAccess.open("user://")
 if FileAccess.file_exists(path) and read_file(path):
  if dir.copy(path,path+".bak")!=OK: return false
 return dir.rename(path+".tmp",path)==OK

func read_file(path):
 if not FileAccess.file_exists(path) or FileAccess.get_file_as_bytes(path).size()>16000000: return null
 var f=FileAccess.open(path,FileAccess.READ)
 if not f: return null
 var digest=f.get_line()
 var raw=f.get_buffer(f.get_length()-f.get_position()).get_string_from_utf8()
 if digest!=raw.sha256_text(): return null
 var data=JSON.parse_string(raw)
 if not data is Dictionary or not data.get("world") is Dictionary or not data.get("players") is Dictionary: return null
 var obj=data.world
 if obj.get("format")==1:
  obj.lost=0
  obj.format=2
 if obj.get("format")!=2 or not obj.has_all(["isles","parts","loot","time","raft","serial","mode","sun","seed","quests","name"]): return null
 if not obj.isles is Array or not obj.loot is Dictionary or not obj.parts is Dictionary: return null
 return data

func load_slot(slot):
 var path="user://world%d.json"%slot
 for suffix in ["",".bak"]:
  var data=read_file(path+suffix)
  if data:
   w=data.world
   players=data.players
   active.clear()
   inputs.clear()
   waiting.clear()
   wildlife.clear()
   rng.seed=int(w.seed)+int(w.time)
   reindex()
   return true
 return false
