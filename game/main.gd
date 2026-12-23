extends Node
const Net=preload("res://network.gd")
const View=preload("res://view.gd")
const W=preload("res://world.gd")
const MINT="77f0cd"
const GOLD="ffbd6a"
var net=Net.new()
var view
var sound
var ui: CanvasLayer
var hud: CanvasLayer
var root
var card
var banner
var status
var goal
var vitals
var prompt
var feed
var messages=[]
var opt={"lang":0,"slot":1,"nick":"Skipper","color":0,"quality":2,"scale":1.0,"fps":60,"fov":75,"mouse":0.0026,"invert":false,"fullscreen":false,"vsync":true,"master":0.8,"music":0.32,"sea":0.65,"wind":0.5,"effects":0.8,"ui":0.5,"save":90,"ip":"127.0.0.1","key":"","aa":1}
var current=""
var playing=false
var dedicated=false
var title_world
var yaw=0.0
var pitch=-0.16
var build=""
var rot=0
var msg_time=0.0
var timer=0.0
var controls={}
var audio_time=0.0
var chatbox
var demo=""
var tested=false
var benchmark=0.0
var frames=0
var last_fps=0
var click_action=false
var selected="wood"
var chat_time=0.0
var restart=false

func tr2(ru,en): return ru if opt.lang==0 else en
func item(k): return W.ITEMS.get(k,[k,k])[int(opt.lang)]
func _ready():
 add_child(net)
 var args=OS.get_cmdline_user_args()
 if "--stride" in args or "--unity" in args:
  dedicated=true
  var bridge=preload("res://bridge.gd").new()
  add_child(bridge)
  bridge.begin(net)
  return
 dedicated="--server" in args or OS.get_executable_path().get_file()=="PLOTIK-Dedicated-Server"
 get_tree().auto_accept_quit=false
 if dedicated:
  net.slot=1
  net.password=OS.get_environment("PLOTIK_PASSWORD")
  if not net.sim.load_slot(1):
   if occupied(1):
    push_error("No valid world or backup")
    get_tree().quit(2)
    return
   net.sim.fresh(742)
  if not net.host(true,true):
   get_tree().quit(3)
   return
  print("PLOTIK_READY UDP 27461")
  if "--smoke" in args: get_tree().create_timer(1).timeout.connect(shutdown)
  return
 var cfg=ConfigFile.new()
 if cfg.load("user://prefs.cfg")==OK:
  for k in opt: opt[k]=cfg.get_value("game",k,opt[k])
 else:
  var gpu=RenderingServer.get_video_adapter_name().to_lower()
  if "intel" in gpu: opt.quality=0
 if opt.key=="": opt.key=Crypto.new().generate_random_bytes(32).hex_encode()
 if "--safe" in args:
  opt.quality=0
  opt.scale=0.75
  opt.fullscreen=false
 if "--en" in args: opt.lang=1
 if "--ru" in args: opt.lang=0
 if "--capture" in args: demo="menu"
 if "--smoke" in args: demo="smoke"
 if "--probe" in args:
  call_deferred("probe")
  return
 apply()
 net.entered.connect(enter)
 net.notice.connect(notify)
 net.chat.connect(func(line):
  messages.append(line)
  if messages.size()>5: messages.pop_front()
  chat_time=10)
 net.dropped.connect(func(reason):
  home()
  multiplayer_page()
  notify(reason))
 sound=preload("res://sound.gd").new()
 add_child(sound)
 hud=CanvasLayer.new()
 ui=CanvasLayer.new()
 add_child(hud)
 add_child(ui)
 ui.layer=3
 banner=Label.new()
 var overlay=CanvasLayer.new()
 overlay.layer=5
 add_child(overlay)
 overlay.add_child(banner)
 banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
 banner.grow_horizontal=Control.GROW_DIRECTION_BOTH
 banner.position.y=86
 style_text(banner,19,GOLD)
 banner.add_theme_stylebox_override("normal",panel("122d3bee",12))
 banner.hide()
 home()
 if demo!="": call_deferred("exercise")

func exercise():
 await get_tree().create_timer(1.3).timeout
 if demo=="menu": await capture("menu")
 net.slot=997
 net.sim.fresh(72)
 net.sim.put("sail",Vector2(2,0),true,1)
 net.sim.put("box",Vector2(-2,0),true,0)
 net.sim.put("lamp",Vector2(2,-2),true,0)
 net.host(false)
 await get_tree().create_timer(1.3).timeout
 if demo=="menu":
  pitch=-0.25
  await capture("deck")
  view.third=true
  pitch=-0.28
  await capture("voyage")
  net.sim.w.sun=17.7
  await capture("evening")
  hud.hide()
  banner.hide()
  net.sim.w.sun=17.15
  pitch=-0.19
  yaw=-0.15
  await capture("sunset")
  net.sim.w.sun=10.4
  view.third=false
  net.sim.coord(me(),Vector2(7,-47))
  me().y=net.sim.ground(net.sim.pos(me()))
  pitch=-0.08
  yaw=-0.21
  await capture("shore")
  net.sim.coord(me(),Vector2(-7,-12))
  me().y=-0.66
  yaw=2.65
  pitch=0.1
  await capture("raft")
 inventory()
 await get_tree().process_frame
 plans()
 await get_tree().process_frame
 chart()
 await get_tree().process_frame
 options()
 await get_tree().process_frame
 resume()
 net.slot=997
 if not net.sim.save_slot(997):
  get_tree().quit(1)
  return
 print("GAME_OK")
 shutdown()

func capture(label):
 await get_tree().create_timer(0.55).timeout
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_jpg(OS.get_environment("PLOTIK_SHOTS")+"/"+label+".jpg",0.91)

func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST: shutdown()
func shutdown():
 net.stop()
 get_tree().quit()

func persist():
 var c=ConfigFile.new()
 for k in opt: c.set_value("game",k,opt[k])
 c.save("user://prefs.cfg")
func apply():
 net.nick=opt.nick
 net.color=opt.color
 net.autosave=opt.save
 net.secret=opt.key
 net.slot=opt.slot
 Engine.max_fps=int(opt.fps)
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if opt.vsync else DisplayServer.VSYNC_DISABLED)
 DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if opt.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
 get_viewport().scaling_3d_scale=opt.scale
 get_viewport().msaa_3d=int(opt.aa)
 persist()

func scene(world):
 if view:
  remove_child(view)
  view.queue_free()
 view=View.new()
 add_child(view)
 view.setup(world,int(opt.quality))

func home():
 playing=false
 get_tree().paused=false
 if net.role!="idle": net.stop()
 hud.hide()
 title_world=W.new()
 title_world.fresh(72)
 title_world.put("sail",Vector2(2,0),true,1)
 title_world.put("lamp",Vector2(-2,2),true,0)
 title_world.put("box",Vector2(-2,0),true,0)
 title_world.put("crop",Vector2(0,-2),true,0)
 title_world.w.sun=15.4
 scene(title_world)
 menu()

func panel(col,pad=16):
 var s=StyleBoxFlat.new()
 s.bg_color=Color(col)
 s.set_corner_radius_all(10)
 s.content_margin_left=pad
 s.content_margin_right=pad
 s.content_margin_top=pad*0.62
 s.content_margin_bottom=pad*0.62
 return s
func style_text(n,size,col):
 n.add_theme_font_size_override("font_size",size)
 n.add_theme_color_override("font_color",Color(col))
 n.add_theme_color_override("font_shadow_color",Color("00000080"))
 n.add_theme_constant_override("shadow_offset_y",2)
func label(parent,txt,size=16,col="e6f4f4"):
 var n=Label.new()
 n.text=txt
 style_text(n,size,col)
 parent.add_child(n)
 return n
func row(parent):
 var h=HBoxContainer.new()
 h.add_theme_constant_override("separation",10)
 parent.add_child(h)
 return h
func button(parent,txt,fn,primary=false):
 var b=Button.new()
 b.text=txt
 b.focus_mode=Control.FOCUS_ALL
 b.alignment=HORIZONTAL_ALIGNMENT_LEFT
 b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_font_size_override("font_size",17)
 b.add_theme_stylebox_override("normal",panel("72e3c2" if primary else "224758eb",14))
 b.add_theme_color_override("font_color",Color("0c3341" if primary else "f4fafa"))
 for k in ["hover","pressed","focus"]:
  b.add_theme_stylebox_override(k,panel("36717a" if k!="focus" else "31708085",14))
 b.pressed.connect(func():
  sound.click.play()
  fn.call())
 parent.add_child(b)
 return b
func field(parent,value,limit=24,hidden=false):
 var f=LineEdit.new()
 f.max_length=limit
 f.text=value
 f.secret=hidden
 f.custom_minimum_size.x=190
 f.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 parent.add_child(f)
 return f
func clear_ui():
 if root:
  ui.remove_child(root)
  root.queue_free()
  root=null
func page(id,title,width=460):
 clear_ui()
 current=id
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 root=Control.new()
 ui.add_child(root)
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var outer=PanelContainer.new()
 root.add_child(outer)
 outer.add_theme_stylebox_override("panel",panel("072130ed",26))
 outer.position=Vector2(44,34)
 outer.size=Vector2(width,652)
 var scroll=ScrollContainer.new()
 outer.add_child(scroll)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 card=VBoxContainer.new()
 card.add_theme_constant_override("separation",7)
 card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(card)
 label(card,"◈   P L O T I K    /    0.1.0  ALPHA",14,MINT)
 label(card,title,46 if id=="menu" else 30)
 outer.modulate.a=0
 create_tween().tween_property(outer,"modulate:a",1,0.18)
func back():
 button(card,tr2("‹  Назад","‹  Back"),resume if playing else menu)

func occupied(i):
 var path="user://world%d.json"%i
 return FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")

func menu():
 page("menu",tr2("ПЛОТИК","PLOTIK"),395)
 label(card,tr2("АРХИПЕЛАГ  /  ТИХАЯ ВОЛНА","ARCHIPELAGO  /  QUIET WAVE"),14,GOLD)
 if occupied(opt.slot): button(card,tr2("Продолжить","Continue"),func(): launch(false,false),true)
 button(card,tr2("Новая игра","New game"),func(): worlds(true),not occupied(opt.slot))
 button(card,tr2("Загрузить мир","Load world"),func(): worlds(false))
 button(card,tr2("Мультиплеер","Multiplayer"),multiplayer_page)
 button(card,tr2("Персонаж","Character"),character)
 button(card,tr2("Настройки","Settings"),options)
 button(card,tr2("Авторы","Credits"),credit)
 var h=row(card)
 button(h,"RU  /  EN",func(): opt.lang=1-opt.lang; persist(); menu())
 button(h,tr2("Выход","Quit"),shutdown)
 label(card,tr2("20 островов    ·    64 км²","20 islands    ·    64 km²"),15,MINT)

func credit():
 page("credit",tr2("Авторы","Credits"))
 label(card,"TechNoLimitDEV  /  PLOTIK\nGodot Engine 4.5.1  ·  MIT\nhttps://godotengine.org/license")
 label(card,tr2("Модели, звук и шейдеры созданы\nдля проекта ПЛОТИК.","Original procedural art, sound and\nshaders for PLOTIK."))
 button(card,"Godot / MIT",func(): OS.shell_open("https://godotengine.org/license/"))
 back()

func character():
 page("character",tr2("Персонаж","Character"))
 var namebox=field(card,opt.nick)
 label(card,tr2("Куртка и внешность","Jacket and appearance"))
 var h=row(card)
 for i in 6:
  var b=button(h,"◆",func(): opt.color=i; net.color=i; persist(); character())
  b.add_theme_color_override("font_color",Color(View.PALETTE[i]))
  if i==opt.color: b.text="◉"
 button(card,tr2("Сохранить","Save"),func():
  if namebox.text.strip_edges()!="": opt.nick=namebox.text.strip_edges()
  apply()
  menu(),true)
 back()

func worlds(create,online=false):
 page("worlds",tr2("Миры","Worlds"),570)
 if create:
  label(card,tr2("Название мира","World name"))
  controls.title=field(card,tr2("Тихая волна","Quiet Wave"))
  label(card,"Seed")
  controls.seed=field(card,str(randi()%1000000),8)
  controls.mode=OptionButton.new()
  for s in [tr2("Творческий","Creative"),tr2("Выживание","Survival"),tr2("Штормовой","Hard")]: controls.mode.add_item(s)
  controls.mode.select(1)
  card.add_child(controls.mode)
 label(card,tr2("Выберите слот","Choose a slot"),16,MINT)
 for i in range(1,6):
  var used=occupied(i)
  if used==create: continue
  var s=W.new()
  var txt=tr2("Свободно","Empty")
  if used: txt=s.w.name if s.load_slot(i) else tr2("Ошибка данных","Damaged")
  var line=row(card)
  button(line,str(i)+"   /   "+txt,func(): opt.slot=i; launch(create,online))
  if used: button(line,tr2("Управление","Manage"),func(): manage(i))
 if create: button(card,tr2("Импорт мира","Import world"),import_world)
 back()

func manage(i):
 var s=W.new()
 if not s.load_slot(i):
  notify("savefail")
  return
 page("manage",tr2("Мир","World"))
 var title=field(card,s.w.name)
 button(card,tr2("Переименовать","Rename"),func():
  s.w.name=title.text
  notify("saved" if s.save_slot(i) else "savefail")
  worlds(false))
 button(card,tr2("Экспорт","Export"),func():
  var f=FileDialog.new()
  f.access=FileDialog.ACCESS_FILESYSTEM
  f.file_mode=FileDialog.FILE_MODE_SAVE_FILE
  f.current_file="PLOTIK-%d.json"%i
  root.add_child(f)
  f.file_selected.connect(func(path):
   var data=JSON.stringify({"world":s.w,"players":s.players},"",true,true)
   var file=FileAccess.open(path,FileAccess.WRITE)
   if file:
    file.store_string(data.sha256_text()+"\n"+data)
    file.close()
    notify("saved")
   else: notify("savefail"))
  f.popup_centered_ratio(0.7))
 back()

func import_world():
 var f=FileDialog.new()
 f.access=FileDialog.ACCESS_FILESYSTEM
 f.file_mode=FileDialog.FILE_MODE_OPEN_FILE
 f.filters=PackedStringArray(["*.json"])
 root.add_child(f)
 f.file_selected.connect(func(path):
  var s=W.new()
  var data=s.read_file(path)
  if data:
   for i in range(1,6):
    if not occupied(i):
     s.w=data.world
     s.players=data.players
     if s.save_slot(i):
      worlds(false)
      return
  notify("savefail"))
 f.popup_centered_ratio(0.7)

func launch(create,online):
 net.slot=opt.slot
 if create:
  net.sim.fresh(int(controls.seed.text),controls.mode.selected)
  net.sim.w.name=controls.title.text
 elif not net.sim.load_slot(opt.slot):
  notify("savefail")
  return
 persist()
 if not net.host(online): notify("lost")

func multiplayer_page():
 page("multi",tr2("Экипаж","Crew"),510)
 label(card,tr2("Адрес сервера   /   UDP 27461","Server address   /   UDP 27461"))
 var ip=field(card,opt.ip,120)
 label(card,tr2("Пароль   ·   пустой для открытой игры","Password   ·   empty for public room"))
 var pw=field(card,net.password,48,true)
 button(card,tr2("Подключиться","Join"),func():
  opt.ip=ip.text.strip_edges()
  net.password=pw.text
  persist()
  if net.connect_to(opt.ip):
   page("joining",tr2("Соединение…","Connecting…"))
   button(card,tr2("Отмена","Cancel"),func(): net.stop(); multiplayer_page())
  else: notify("lost"),true)
 button(card,tr2("Открыть свой мир","Host saved world"),func(): net.password=pw.text; worlds(false,true))
 button(card,tr2("Создать сетевой мир","Host new world"),func(): net.password=pw.text; worlds(true,true))
 label(card,tr2("Для доверенной сети или VPN.\nТрафик Alpha не зашифрован.","Use a trusted LAN or VPN.\nAlpha traffic is unencrypted."),16,GOLD)
 back()

func options():
 page("options",tr2("Настройки","Settings"),630)
 label(card,RenderingServer.get_video_adapter_name().left(54)+"  /  OpenGL",14,MINT)
 var q=OptionButton.new()
 for name_ in ["Potato","Low","Medium","High","Ultra","Cinematic"]: q.add_item(name_)
 q.select(opt.quality)
 q.item_selected.connect(func(i): opt.quality=i)
 card.add_child(q)
 for k in ["fullscreen","vsync","invert"]:
  var check=CheckButton.new()
  check.text={"fullscreen":tr2("Полный экран","Fullscreen"),"vsync":"VSync","invert":tr2("Инверсия Y","Invert Y")}[k]
  check.button_pressed=opt[k]
  check.toggled.connect(func(v): opt[k]=v)
  card.add_child(check)
 for a in [["fps","FPS",30,180,15],["scale",tr2("Масштаб","Render scale"),0.5,1.5,0.05],["aa","MSAA  0 / 2x / 4x / 8x",0,3,1],["fov","FOV",50,105,1],["mouse",tr2("Мышь","Mouse"),0.0005,0.009,0.0001],["save",tr2("Автосохранение, с","Autosave, s"),30,300,15]]:
  slider(a)
 for k in ["master","music","wind","sea","effects","ui"]:
  slider([k,tr2({"master":"Общая","music":"Музыка","wind":"Ветер","sea":"Океан","effects":"Эффекты","ui":"Интерфейс"}[k],k.capitalize()),0,1,0.05])
 label(card,tr2("Compatibility  ·  SSR, SDFGI и FSR 2 недоступны","Compatibility  ·  SSR, SDFGI and FSR 2 unavailable"),14,GOLD)
 button(card,tr2("Применить","Apply"),func():
  apply()
  scene(net.sim if playing else title_world)
  if playing: resume()
  else: menu(),true)
 button(card,tr2("Замерить FPS за 10 секунд","Measure FPS for 10 seconds"),func():
  apply()
  scene(net.sim if playing else title_world)
  benchmark=10
  frames=0
  if playing: resume()
  else: menu())

func slider(a):
 var h=row(card)
 var txt=label(h,a[1])
 txt.custom_minimum_size.x=183
 var s=HSlider.new()
 s.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 s.min_value=a[2]
 s.max_value=a[3]
 s.step=a[4]
 s.value=opt[a[0]]
 h.add_child(s)
 var value=label(h,str(s.value),15,MINT)
 value.custom_minimum_size.x=69
 s.value_changed.connect(func(v): opt[a[0]]=v; value.text=str(v))

func enter():
 playing=true
 messages.clear()
 var p=me()
 yaw=p.angle
 pitch=-0.16
 build=""
 scene(net.sim)
 for n in hud.get_children(): n.queue_free()
 hud.show()
 status=label(hud,"",16)
 status.position=Vector2(22,20)
 goal=label(hud,"",16)
 goal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
 goal.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 goal.position=Vector2(get_viewport().get_visible_rect().size.x-26,20)
 vitals=label(hud,"",17)
 vitals.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
 vitals.position=Vector2(22,get_viewport().get_visible_rect().size.y-95)
 prompt=label(hud,"",17)
 prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 prompt.grow_horizontal=Control.GROW_DIRECTION_BOTH
 prompt.position.y+=75
 feed=label(hud,"",16)
 feed.position=Vector2(26,330)
 for n in [status,goal,vitals,prompt,feed]: n.add_theme_stylebox_override("normal",panel("072130d8",14))
 var dot=label(hud,"+",21)
 dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 resume()
 notify("intro")

func me(): return net.sim.active[net.local]
func resume():
 current=""
 clear_ui()
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 net.set_physics_process(true)

func pause():
 if net.role=="solo": net.set_physics_process(false)
 page("pause",tr2("На борту","On deck"),510)
 button(card,tr2("Продолжить","Resume"),resume,true)
 if net.role!="client": button(card,tr2("Сохранить мир","Save world"),save_now)
 button(card,tr2("Рюкзак  /  I","Pack  /  I"),inventory)
 button(card,tr2("Строительство  /  B","Build  /  B"),plans)
 button(card,tr2("Карта  /  M","Chart  /  M"),chart)
 button(card,tr2("Настройки","Settings"),options)
 button(card,tr2("В главное меню","Leave world"),func(): net.set_physics_process(true); home())
 label(card,tr2("ЭКИПАЖ","CREW")+"   ·   "+str(net.sim.active.size())+" / 16",16,MINT)
 for person in net.sim.active.values(): label(card,person.nick)
func save_now():
 if net.role!="client": notify("saved" if net.sim.save_slot(net.slot) else "savefail")
func cost(items):
 var fields=[]
 for k in items: fields.append(item(k)+" ×"+str(items[k]))
 return "   ".join(fields)

func plans():
 page("build",tr2("Мастерская","Workshop"),630)
 label(card,tr2("ЛКМ строить   ·   R вращать   ·   ПКМ отменить","Click to place   ·   R rotate   ·   Right click to cancel"),15,MINT)
 label(card,tr2("Мотор открывается у радиобуя","Scan a radio buoy to unlock the motor"),15,GOLD)
 back()
 for k in W.PLANS:
  button(card,item(k)+"     /     "+cost(W.PLANS[k]),func(): build=k; resume())

func inventory():
 page("pack",tr2("Рюкзак","Pack"),735)
 var p=me()
 var t=net.sim.target(p)
 var chest=t.size()>0 and t[2].k=="box"
 back()
 label(card,tr2("ИЗГОТОВИТЬ","CRAFT"),15,MINT)
 for k in W.CRAFT:
  button(card,item(k)+"    /    "+cost(W.CRAFT[k]),func(): net.action("craft",k); refresh_pack())
 var search=field(card,"")
 search.placeholder_text=tr2("Поиск по рюкзаку","Search pack")
 var group=VBoxContainer.new()
 card.add_child(group)
 var keys=p.bag.keys()
 keys.sort()
 for k in keys:
  var h=row(group)
  var tag=label(h,item(k)+"  ×"+str(int(p.bag[k])),17,GOLD)
  tag.custom_minimum_size.x=168
  if k in ["water","meal","fruit","herb"]: button(h,tr2("Применить","Use"),func(): net.action("eat",k); refresh_pack())
  if chest: button(h,tr2("Положить","Store"),func(): net.action("store",k); refresh_pack())
  if net.sim.active.size()>1: button(h,tr2("Передать","Give"),func(): net.action("give",k); refresh_pack())
 search.text_changed.connect(func(txt):
  for h in group.get_children(): h.visible=txt.to_lower() in h.get_child(0).text.to_lower())
 if chest:
  label(card,tr2("СУНДУК","CHEST"),16,MINT)
  for k in t[2].store: button(card,item(k)+"  ×"+str(int(t[2].store[k]))+"    ↑",func(): net.action("fetch",k); refresh_pack())

func refresh_pack():
 if net.role=="client": await get_tree().create_timer(0.42).timeout
 if current=="pack": inventory()

func chart():
 page("chart",tr2("Морская карта","Nautical chart"),570)
 var map=preload("res://chart.gd").new()
 map.sim=net.sim
 map.player=me()
 map.custom_minimum_size=Vector2(490,490)
 map.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 card.add_child(map)
 label(card,tr2("Север вверху  ·  Сетка 1 км  ·  Круг — плот","North up  ·  Grid 1 km  ·  Ring is raft"),15,MINT)
 button(card,tr2("Отметить своё положение","Mark position"),func(): net.action("mark"); resume())
 back()

func notify(code):
 var msg={
 "intro":["Найдите радиобуй на севере  ·  H курс  ·  G якорь  ·  B стройка","Find the buoy north of here  ·  H steer  ·  G anchor  ·  B build"],
 "place":["Здесь нельзя строить или разбирать","Cannot build or dismantle here"],
 "tech":["Изучите радиобуй","Study a radio buoy first"],"ok":["Готово","Done"],
 "raft":["Вернитесь на плот","Return to the raft"],"lack":["Не хватает ресурсов или ремонт не нужен","Missing resources or no repair needed"],
 "wait":["Ещё не готово","Not ready yet"],"near":["Подойдите ближе","Get closer"],
 "rod":["Нужна удочка и вода рядом","Craft a rod and stand near water"],
 "spear":["Смастерите острогу","Craft a spear first"],"late":["Сорвалась! Попробуйте ещё раз","It got away! Try again"],
 "trade":["Мира: принеси рыбу — дам воду и металл","Mira: bring fish for water and metal"],
 "deal":["Мира: улов принят! Доверие выросло","Mira: thanks for the catch! Trust increased"],
 "sleep":["Все должны лечь в течение 30 секунд","All players must rest within 30 seconds"],
 "box":["Нажмите I для обмена с сундуком","Press I to transfer items"],
 "saved":["Мир сохранён","World saved"],"savefail":["Ошибка записи или чтения мира","World save or load failed"],
 "lost":["Связь прервана или адрес недоступен","Disconnected or unreachable"],
 "denied":["Проверьте пароль и свободные места","Check password and available slots"],
 "version":["Другая версия игры","Incompatible version"],
 "log1":["01   «Скат» исчез в тумане. Второй сигнал на 375, −405. Мотор изучен.","01   Skate vanished in fog. Signal at 375, −405. Motor unlocked."],
 "log2":["02   Они слушали дно. Последний буй на −490, −640.","02   They listened to the seabed. Final buoy at −490, −640."],
 "log3":["03   Мы слышим «Скат»! Люди живы. Координаты переданы спасателям.","03   Skate is alive! Coordinates sent to rescue. Keep exploring."]}
 banner.text=msg.get(code,[code,code])[int(opt.lang)]
 banner.show()
 msg_time=5 if code.begins_with("log") or code=="intro" else 2.4
 if sound: sound.click.play()

func _input(e):
 if not playing: return
 if current=="" and e is InputEventMouseMotion:
  yaw=wrapf(yaw+e.relative.x*opt.mouse,-PI,PI)
  pitch=clampf(pitch+e.relative.y*opt.mouse*(1 if opt.invert else -1),-1.42,1.42)
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_ESCAPE:
   if current=="": pause()
   elif current=="options": apply(); resume()
   else: resume()
   get_viewport().set_input_as_handled()
   return
  if current!="":
   if (current=="chart" and e.physical_keycode==KEY_M) or (current=="build" and e.physical_keycode==KEY_B): resume()
   return
  match e.physical_keycode:
   KEY_I,KEY_TAB: inventory()
   KEY_B: plans()
   KEY_M: chart()
   KEY_G: net.action("anchor")
   KEY_H: net.action("helm")
   KEY_R: rot=(rot+1)%4
   KEY_E: net.action("use")
   KEY_X: net.action("remove")
   KEY_T: net.action("repair")
   KEY_F: net.action("fish")
   KEY_1: net.action("eat","water")
   KEY_2: net.action("eat","fruit")
   KEY_3: net.action("eat","meal")
   KEY_4: net.action("eat","herb")
   KEY_V: view.third=not view.third
   KEY_F5: save_now()
   KEY_ENTER:
    page("chat",tr2("Связь","Radio"))
    chatbox=field(card,"",150)
    chatbox.grab_focus()
    chatbox.text_submitted.connect(func(v):
     if v.strip_edges()!="": net.say(v)
     resume())
    back()
    get_viewport().set_input_as_handled()
 if current=="": 
  if e is InputEventMouseButton and e.pressed:
   if e.button_index==MOUSE_BUTTON_RIGHT: build=""
   if e.button_index==MOUSE_BUTTON_LEFT:
    if build!="": net.action("build",build,rot)
    else: net.action("use")
  if e is InputEventJoypadButton and e.pressed:
   match e.button_index:
    JOY_BUTTON_X: net.action("use")
    JOY_BUTTON_START: pause()
    JOY_BUTTON_Y: inventory()

func axis(i):
 var v=Input.get_joy_axis(0,i)
 return v if abs(v)>0.18 else 0.0
func key(k): return Input.is_physical_key_pressed(k)
func _physics_process(dt):
 if not playing or not net.sim.active.has(net.local): return
 var x=0.0
 var z=0.0
 if current=="":
  x=float(key(KEY_D))-float(key(KEY_A))+axis(JOY_AXIS_LEFT_X)
  z=float(key(KEY_W))-float(key(KEY_S))-axis(JOY_AXIS_LEFT_Y)
  yaw+=axis(JOY_AXIS_RIGHT_X)*dt*2.7
  pitch=clampf(pitch-axis(JOY_AXIS_RIGHT_Y)*dt*2.0,-1.42,1.42)
 net.control([x,z,yaw,current=="" and key(KEY_SHIFT),current=="" and (key(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_A)),current=="" and key(KEY_CTRL)])

func _process(dt):
 if dedicated or not view: return
 if benchmark>0:
  benchmark-=dt
  frames+=1
  if benchmark<=0: notify("%.1f FPS  /  %.2f ms"%[frames/10.0,10000.0/frames])
 msg_time-=dt
 if msg_time<=0: banner.hide()
 if not playing:
  title_world.w.time+=dt
  title_world.w.sun=15.4+sin(title_world.w.time*0.043)*2.1
  view.draw_world(dt,"",0,0,"",0,67)
  sound.mix(opt,0,false)
  return
 if not net.sim.active.has(net.local): return
 var p=me()
 var s=net.sim
 var w=s.w
 view.draw_world(dt,net.local,yaw,pitch,build,rot,23 if key(KEY_Z) and p.bag.has("lens") else opt.fov)
 sound.mix(opt,w.weather,view.under)
 sound.step(dt,p,s.part_at(s.pos(p),true)!="")
 timer-=dt
 chat_time-=dt
 if timer>0: return
 timer=0.14
 var compass=["N","NE","E","SE","S","SW","W","NW"][posmod(roundi(yaw*4/PI),8)]
 var weather=[tr2("Ясно","Clear"),tr2("Дождь","Rain"),tr2("Шторм","Storm"),tr2("Туман","Fog")][int(w.weather)]
 var anchor=tr2("На якоре","Anchored") if w.raft.anchor else tr2("В пути","Under sail")
 status.text="%s   %03d°    /    %d, %d    /    %02d:%02d    ·    %s\n%s    ·    %d m    /    %d FPS"%[compass,posmod(roundi(rad_to_deg(yaw)),360),p.x,p.z,int(w.sun),int(w.sun*60)%60,weather,anchor,s.pos(p).distance_to(s.pos(w.raft)),Engine.get_frames_per_second()]
 goal.text=tr2("ЭХО «СКАТА»","SKATE ECHO")+"     %d / 3    ·    "%mini(w.quests.size(),3)+tr2("Острова","Islands")+"  %d / 20"%p.seen.size()+"\n"+["0, −82   N","375, −405   NE","−490, −640   NW",tr2("Свободное плавание","Free voyage")][mini(3,w.quests.size())]
 vitals.text=(tr2("Здоровье %d    Еда %d    Вода %d    O₂ %d    Силы %d    Сон %d    %.1f°C","Health %d    Food %d    Water %d    O₂ %d    Energy %d    Rest %d    %.1f°C")%[p.hp,p.food,p.drink,p.air,p.energy,p.rest,p.temp])+"\n"+tr2("1 Вода   2 Манго   3 Жаркое   4 Алоэ      I Рюкзак   B Стройка   F Рыбалка   M Карта   V Вид   H Курс   G Якорь","1 Water   2 Mango   3 Roast   4 Aloe      I Pack   B Build   F Fish   M Chart   V View   H Steer   G Anchor")
 var t=s.target(p)
 prompt.text=""
 if build!="": prompt.text=item(build)+"   /   R   ↻  "+str(rot*90)+"°   ·   "+tr2("ЛКМ построить","Click to build")
 elif p.cast>0: prompt.text=tr2("F  Подсечь","F  Reel in") if w.time>=p.cast else "F    %.1f s"%(p.cast-w.time)
 elif not t.is_empty():
  prompt.text="E   /   "+item(t[2].k)
  if t[0]=="parts" and t[2].k in ["net","crop","still"]: prompt.text+="   %d s"%maxi(0,ceil(t[2].ready-w.time))
 prompt.visible=prompt.text!=""
 feed.text="\n".join(messages)
 feed.visible=chat_time>0

func probe():
 net.secret=Crypto.new().generate_random_bytes(32).hex_encode()
 net.nick="Probe"
 net.password=OS.get_environment("PLOTIK_PASSWORD")
 net.dropped.connect(func(_r): get_tree().quit(4))
 if not net.connect_to("127.0.0.1"):
  get_tree().quit(5)
  return
 await net.entered
 net.action("craft","rod")
 await get_tree().create_timer(1.0).timeout
 if not me().bag.has("rod"):
  get_tree().quit(6)
  return
 net.stop()
 await get_tree().create_timer(1.0).timeout
 net.connect_to("127.0.0.1")
 await net.entered
 if not me().bag.has("rod"):
  get_tree().quit(7)
  return
 print("NATIVE_REJOIN_OK")
 shutdown()
