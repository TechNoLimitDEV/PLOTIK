extends SceneTree
# CI-only test; excluded from launcher exports.
var app=preload("res://main.gd").new()
func _initialize():
 call_deferred("test")
func test():
 app.platform="Windows-x64"
 root.add_child(app)
 while app.state!="idle": await process_frame
 if app.release.is_empty():
  quit(1)
  return
 app.install()
 while app.state!="idle": await process_frame
 if app.old.is_empty() or not app.intact(app.folder+"/"+app.old.dir,app.old):
  quit(1)
  return
 print("LIVE_INSTALL_OK ",app.old.version)
 quit()
