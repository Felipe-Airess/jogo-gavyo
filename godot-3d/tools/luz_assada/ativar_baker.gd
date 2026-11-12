extends SceneTree
func _initialize():
 var plugins: PackedStringArray=ProjectSettings.get_setting("editor_plugins/enabled",PackedStringArray())
 var path:="res://addons/luz_assada_baker/plugin.cfg"
 if not path in plugins:plugins.append(path)
 ProjectSettings.set_setting("editor_plugins/enabled",plugins)
 var err=ProjectSettings.save();print("BAKER_CONFIG ",err);quit(0 if err==OK else 1)
