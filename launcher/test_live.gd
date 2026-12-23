extends SceneTree
# CI-only test; excluded from launcher exports.
var app=preload("res://main.gd").new()
func _initialize():
 call_deferred("test")
func test():
 var args=OS.get_cmdline_user_args()
 app.platform=args[0] if not args.is_empty() else "Windows-x64"
 print("Platform ",app.platform)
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
