extends Control
const API="https://api.github.com/repos/TechNoLimitDEV/PLOTIK/releases?per_page=20"
const BASE="https://github.com/TechNoLimitDEV/PLOTIK/releases/download/"
var folder=OS.get_user_data_dir()+"/Games"
var lang=0
var platform="Windows-x64" if OS.get_name()=="Windows" else ("macOS-ARM64" if Engine.get_architecture_name()=="arm64" else "macOS-Intel")
var running=""
var release={}
var old={}
var state="idle"
var paused=false
var automatic=true
var safe=false
var http=HTTPRequest.new()
var file=HTTPRequest.new()
var header
var message
var stats
var pathtext
var news
var progress
var primary
var pause
var verify
var choose
var notes
var safecheck
var autocheck
var logs
var stage
var offset=0
var started=0
var base_url=""
var update_pending=false
var smoke=false
var test_local=false
var archive_name
var host_input
var name_input
var room_input

func l(a,b): return a if lang==0 else b
func style(color,pad=14):
 var bg=StyleBoxFlat.new()
 bg.bg_color=Color(color)
 bg.set_corner_radius_all(10)
 bg.content_margin_left=pad
 bg.content_margin_right=pad
 bg.content_margin_top=9
 bg.content_margin_bottom=9
 return bg
func txt(parent,value,size=16,col="e6f4f3"):
 var n=Label.new()
 parent.add_child(n)
 n.text=value
 n.add_theme_font_size_override("font_size",size)
 n.add_theme_color_override("font_color",Color(col))
 return n
func btn(parent,name_,cb,highlight=false):
 var b=Button.new()
 b.text=name_
 b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_stylebox_override("normal",style("73e7c7" if highlight else "244753"))
 b.add_theme_stylebox_override("hover",style("35737c"))
 b.add_theme_color_override("font_color",Color("092d39" if highlight else "ffffff"))
 b.pressed.connect(cb)
 parent.add_child(b)
 return b
func row(parent):
 var h=HBoxContainer.new()
 parent.add_child(h)
 return h
func _ready():
 smoke="--smoke" in OS.get_cmdline_user_args()
 var cfg=ConfigFile.new()
 if cfg.load("user://settings.cfg")==OK:
  folder=cfg.get_value("boot","folder",folder)
  lang=cfg.get_value("boot","lang",0)
  automatic=cfg.get_value("boot","auto",true)
  safe=cfg.get_value("boot","safe",false)
 add_child(http)
 add_child(file)
 http.timeout=22
 http.body_size_limit=4194304
 file.use_threads=true
 http.request_completed.connect(metadata)
 file.request_completed.connect(downloaded)
 var bg=ColorRect.new()
 bg.material=ShaderMaterial.new()
 bg.material.shader=preload("res://background.gdshader")
 add_child(bg)
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var outer=PanelContainer.new()
 outer.add_theme_stylebox_override("panel",style("061c2cf4",26))
 add_child(outer)
 outer.position=Vector2(29,23)
 outer.size=Vector2(520,552)
 var v=VBoxContainer.new()
 v.add_theme_constant_override("separation",7)
 outer.add_child(v)
 var top=row(v)
 txt(top,"◈   P L O T I K    /    "+platform+"        ",15,"7ce6ce")
 btn(top,"RU / EN",func(): lang=1-lang; save(); refresh())
 header=txt(v,"ПЛОТИК",42)
 message=txt(v,"",16,"ffbf78")
 message.clip_text=true
 stats=txt(v,"",15)
 progress=ProgressBar.new()
 v.add_child(progress)
 var h=row(v)
 primary=btn(h,"",do_primary,true)
 pause=btn(h,"",toggle)
 verify=btn(h,"",repair)
 var line=row(v)
 pathtext=txt(line,"",14)
 pathtext.clip_text=true
 pathtext.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 choose=btn(line,"",pick)
 var checks=row(v)
 safecheck=CheckButton.new()
 safecheck.button_pressed=safe
 safecheck.toggled.connect(func(x): safe=x; save())
 checks.add_child(safecheck)
 autocheck=CheckButton.new()
 autocheck.button_pressed=automatic
 autocheck.toggled.connect(func(x): automatic=x; save())
 checks.add_child(autocheck)
 var crew=row(v)
 for i in 3:
  var edit=LineEdit.new()
  edit.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  edit.max_length=[24,120,48][i]
  crew.add_child(edit)
  if i==0: name_input=edit
  if i==1: host_input=edit
  if i==2: room_input=edit
 room_input.secret=true
 name_input.text=cfg.get_value("boot","nick","Skipper")
 host_input.text=cfg.get_value("boot","address","127.0.0.1")
 news=txt(v,"",15,"7ce6ce")
 notes=TextEdit.new()
 notes.editable=false
 notes.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
 notes.size_flags_vertical=Control.SIZE_EXPAND_FILL
 notes.custom_minimum_size.y=95
 v.add_child(notes)
 logs=btn(v,"",func(): OS.shell_open(ProjectSettings.globalize_path("user://logs")))
 var mark=txt(self,"◢  ◣",43,"ffedc8")
 mark.position=Vector2(694,195)
 read_current()
 refresh()
 if test_local: return
 if smoke:
  print("LAUNCHER_OK")
  get_tree().quit()
  return
 state="index"
 message.text=l("Проверка обновлений…","Checking for updates…")
 request(API)

func save():
 var cfg=ConfigFile.new()
 for pair in [["folder",folder],["lang",lang],["safe",safe],["auto",automatic]]: cfg.set_value("boot",pair[0],pair[1])
 if name_input:
  cfg.set_value("boot","nick",name_input.text)
  cfg.set_value("boot","address",host_input.text)
 cfg.save("user://settings.cfg")

func read_current():
 old={}
 var local=folder+"/plotik-install.json"
 if FileAccess.file_exists(local):
  var data=JSON.parse_string(FileAccess.get_file_as_string(local))
  if data is Dictionary and data.has_all(["dir","version","files","exe"]) and valid(data.dir) and valid(data.exe) and FileAccess.file_exists(folder+"/"+data.dir+"/"+data.exe): old=data
func refresh():
 var busy=state in ["fetch","extract","check"]
 header.text=l("ПЛОТИК","PLOTIK")
 name_input.placeholder_text=l("Имя","Name")
 host_input.placeholder_text=l("IP друга","Host IP")
 room_input.placeholder_text=l("Пароль игры","Room password")
 name_input.tooltip_text=name_input.placeholder_text
 host_input.tooltip_text=host_input.placeholder_text
 pathtext.text=folder
 pathtext.tooltip_text=folder
 choose.text=l("Папка","Folder")
 safecheck.text=l("Безопасный режим","Safe mode")
 autocheck.text=l("Автообновление","Auto-update")
 primary.text=l("Установить","Install") if old.is_empty() else l("Играть","Play")
 primary.disabled=busy or paused or (old.is_empty() and release.is_empty())
 verify.text=l("Восстановить","Repair")
 verify.disabled=busy or paused or release.is_empty()
 pause.text=l("Продолжить","Resume") if paused else l("Пауза","Pause")
 pause.disabled=state!="fetch" and not paused
 choose.disabled=busy or paused
 news.text=l("НОВОСТИ   /   ИСТОРИЯ ВЕРСИЙ","NEWS   /   RELEASE HISTORY")
 logs.text=l("Папка журналов","Log folder")
 if not busy and not paused:
  stats.text=old.get("version","—")+"    /    "+release.get("version","—")+"    ·    %.1f MB"%(float(release.get("size",0))/1048576)

func pick():
 var d=FileDialog.new()
 add_child(d)
 d.access=FileDialog.ACCESS_FILESYSTEM
 d.file_mode=FileDialog.FILE_MODE_OPEN_DIR
 d.dir_selected.connect(func(path):
  folder=path.path_join("PLOTIK")
  save()
  read_current()
  refresh())
 d.popup_centered_ratio(0.75)
func request(url):
 if http.request(url,["User-Agent: PLOTIK-Launcher","Accept: application/json"])!=OK: fail("HTTP")
func fail(reason):
 print("Launcher: ",reason)
 state="idle"
 paused=false
 message.text=l("Ошибка  ·  ","Error  ·  ")+str(reason)
 refresh()

func metadata(result,code,_headers,body):
 if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
  fail("HTTP "+str(code))
  return
 var value=JSON.parse_string(body.get_string_from_utf8())
 if state=="index":
  if not value is Array:
   fail("Index")
   return
  var history=[]
  for r in value:
   if r.draft: continue
   history.append(r.tag_name+"\n"+str(r.body).left(650))
   if base_url=="" and valid(r.tag_name) and not "/" in r.tag_name:
    for asset in r.assets:
     if asset.name=="manifest.json": base_url=BASE+r.tag_name+"/"
  notes.text="\n\n".join(history)
  if base_url=="":
   fail(l("Нет доступной версии","No build available"))
   return
  state="manifest"
  request(base_url+"manifest.json")
  return
 if not value is Dictionary or not value.get("platforms",{}).has(platform):
  fail("Manifest")
  return
 release=value.platforms[platform]
 if not release.has_all(["name","size","sha256","version","files","exe"]) or release.name!="PLOTIK-Game-"+platform+".zip" or not valid(release.exe) or release.size<1 or release.size>2147483648 or not release.files.has(release.exe) or not valid(release.version) or "/" in release.version:
  release={}
  fail("Manifest")
  return
 state="idle"
 message.text=l("Версия доступна","Release available")
 refresh()
 if not old.is_empty() and automatic and old.version!=release.version: install()

func valid(path):
 return path is String and not path.is_empty() and not path.is_absolute_path() and not "\\" in path and not ":" in path and not ".." in path and not path.begins_with(".")

func do_primary():
 if old.is_empty(): install()
 else:
  var exe=folder+"/"+old.dir+"/"+old.exe
  if safe:
   for candidate in ["PlotikRules.exe","PLOTIK.app/Contents/MacOS/PlotikRules"]:
    if old.files.has(candidate): exe=folder+"/"+old.dir+"/"+candidate
  if not intact(folder+"/"+old.dir,old):
   fail("SHA-256")
   return
  var args=["--","--ru" if lang==0 else "--en"]
  if safe: args=["--rendering-method","gl_compatibility","--","--safe","--ru" if lang==0 else "--en"]
  save()
  OS.set_environment("PLOTIK_NICK",name_input.text)
  OS.set_environment("PLOTIK_IP",host_input.text.strip_edges())
  OS.set_environment("PLOTIK_PASSWORD",room_input.text)
  var pid=OS.create_process(exe,args)
  OS.unset_environment("PLOTIK_PASSWORD")
  if pid<0: fail("Launch")
  else: message.text=l("Игра запущена","Running")

func intact(path,info):
 for k in info.files:
  if not valid(k) or not FileAccess.file_exists(path+"/"+k) or FileAccess.get_sha256(path+"/"+k)!=info.files[k]: return false
 return true
func repair():
 if state!="idle": return
 if not old.is_empty() and old.version==release.version and intact(folder+"/"+old.dir,release):
  message.text=l("Файлы проверены","Files verified")
 else: install()

func install():
 if state!="idle" or release.is_empty(): return
 if DirAccess.make_dir_recursive_absolute(folder)!=OK:
  fail("Folder")
  return
 archive_name=folder+"/plotik-"+release.sha256.left(16)+".part"
 paused=false
 state="fetch"
 refresh()
 chunk()

func chunk():
 if paused or state!="fetch": return
 offset=0
 if FileAccess.file_exists(archive_name):
  var f=FileAccess.open(archive_name,FileAccess.READ)
  if not f:
   fail("Read")
   return
  offset=f.get_length()
  f.close()
 if offset>=release.size:
  unpack()
  return
 if paused: return
 started=Time.get_ticks_msec()
 message.text=l("Загрузка…","Downloading…")
 file.download_file=archive_name+".chunk"
 var headers=["User-Agent: PLOTIK-Launcher","Accept-Encoding: identity","Range: bytes=%d-%d"%[offset,mini(offset+4194303,int(release.size)-1)]]
 file.accept_gzip=false
 file.body_size_limit=int(release.size)
 if file.request(base_url+release.name,headers)!=OK: fail("Download")

func toggle():
 if state!="fetch": return
 if paused:
  paused=false
  state="fetch"
  refresh()
  chunk()
 else:
  paused=true
  file.request_completed.disconnect(downloaded)
  file.cancel_request()
  file.queue_free()
  file=HTTPRequest.new()
  add_child(file)
  file.use_threads=true
  file.request_completed.connect(downloaded)
  message.text=l("Пауза","Paused")
  refresh()

func downloaded(result,code,headers,_body):
 if paused: return
 if result!=HTTPRequest.RESULT_SUCCESS or not code in [200,206]:
  fail("HTTP "+str(code))
  return
 if code==206:
  var ok=false
  for h in headers:
   if h.to_lower().begins_with("content-range: bytes %d-"%offset): ok=true
  if not ok:
   fail("Range")
   return
 var src=FileAccess.open(archive_name+".chunk",FileAccess.READ)
 var dst=FileAccess.open(archive_name,FileAccess.WRITE if offset==0 or code==200 else FileAccess.READ_WRITE)
 if not src or not dst or src.get_length()==0:
  fail("Disk")
  return
 dst.seek_end()
 while src.get_position()<src.get_length(): dst.store_buffer(src.get_buffer(mini(1048576,src.get_length()-src.get_position())))
 dst.flush()
 var ok=dst.get_error()==OK
 src.close()
 dst.close()
 DirAccess.remove_absolute(archive_name+".chunk")
 if not ok: fail("Disk")
 else: chunk()

func unpack():
 state="extract"
 message.text=l("Проверка SHA-256…","Verifying SHA-256…")
 progress.value=100
 refresh()
 await get_tree().process_frame
 if FileAccess.get_sha256(archive_name)!=release.sha256:
  DirAccess.remove_absolute(archive_name)
  fail("SHA-256")
  return
 var zip=ZIPReader.new()
 if zip.open(archive_name)!=OK:
  fail("ZIP")
  return
 var sub="build-"+release.version+"-"+Crypto.new().generate_random_bytes(6).hex_encode()
 var dest=folder+"/"+sub
 if DirAccess.make_dir_absolute(dest)!=OK:
  fail("Directory")
  return
 for k in release.files:
  if not valid(k) or not zip.file_exists(k):
   fail("Archive entry")
   return
  var path=dest+"/"+k
  DirAccess.make_dir_recursive_absolute(path.get_base_dir())
  var f=FileAccess.open(path,FileAccess.WRITE)
  if not f:
   fail("Write")
   return
  f.store_buffer(zip.read_file(k))
  f.close()
 zip.close()
 if not intact(dest,release):
  fail("Integrity")
  return
 if OS.get_name()!="Windows":
  for k in release.files:
   if k==release.exe or k.ends_with("/PlotikRules") or k.ends_with(".dylib"):
    if OS.execute("/bin/chmod",["755",dest+"/"+k])!=0:
     fail("chmod")
     return
 var target=folder+"/plotik-install.json"
 var pointer=FileAccess.open(target+".tmp",FileAccess.WRITE)
 if not pointer:
  fail("Pointer")
  return
 var data=release.duplicate(true)
 data.dir=sub
 pointer.store_string(JSON.stringify(data))
 pointer.flush()
 var good=pointer.get_error()==OK
 pointer.close()
 if not good or DirAccess.rename_absolute(target+".tmp",target)!=OK:
  fail("Commit")
  return
 DirAccess.remove_absolute(archive_name)
 read_current()
 state="idle"
 message.text=l("Установка завершена","Ready to play")
 refresh()

func _process(_dt):
 if state!="fetch" or paused: return
 var got=file.get_downloaded_bytes()
 var speed=got/maxf(0.001,(Time.get_ticks_msec()-started)*0.001)
 progress.value=(offset+got)*100.0/release.size
 stats.text="%.1f / %.1f MB     %.2f MB/s     ~%d s"%[(offset+got)/1048576.0,release.size/1048576.0,speed/1048576.0,(release.size-offset-got)/maxf(1,speed)]
