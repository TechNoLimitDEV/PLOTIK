extends SceneTree
var app=preload("res://main.gd").new()
func _initialize():
 call_deferred("exercise")

func exercise():
 # Skip production discovery so this test never contacts a live release.
 app.test_local=true
 root.add_child(app)
 app.folder=OS.get_user_data_dir()+"/sandbox"
 app.platform="macOS-Intel"
 app.base_url="http://127.0.0.1:31842/"
 app.state="manifest"
 app.request(app.base_url+"manifest.json")
 while app.release.is_empty(): await process_frame
 app.install()
 while app.offset==0: await process_frame
 app.toggle()
 assert(app.paused)
 await create_timer(0.1).timeout
 app.toggle()
 while app.old.is_empty(): await process_frame
 var first=app.old.dir
 var exe=app.folder+"/"+first+"/"+app.old.exe
 assert(FileAccess.get_sha256(exe)==app.release.files[app.old.exe])
 var f=FileAccess.open(exe,FileAccess.WRITE)
 f.store_string("damaged")
 f.close()
 app.repair()
 while app.old.dir==first: await process_frame
 assert(app.intact(app.folder+"/"+app.old.dir,app.old))
 var good=app.old.dir
 app.release.sha256="0".repeat(64)
 app.install()
 while app.state!="idle": await process_frame
 app.read_current()
 assert(app.old.dir==good and app.intact(app.folder+"/"+good,app.old))
 print("INSTALL_RESUME_REPAIR_ROLLBACK_OK")
 quit()
