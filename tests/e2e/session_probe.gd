extends SceneTree

## Uma ponta da sala em um processo próprio, para `session_drop.py`:
## godot --headless --path . -s res://tests/e2e/session_probe.gd -- host|join <porta>


func _initialize() -> void:
	Engine.max_fps = 60
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var session: Variant = (load("res://net/session.gd") as GDScript).new()
	session.peer_joined.connect(func(id: int) -> void: print("EVENT joined ", id))
	session.peer_left.connect(func(id: int) -> void: print("EVENT left ", id))
	session.ended.connect(func(reason: int) -> void: print("EVENT ended ", reason))
	root.add_child(session)
	var port: int = int(args[1])
	var error: int = session.host(port) if args[0] == "host" else session.join("127.0.0.1", port)
	print("EVENT ready ", OS.get_process_id(), " ", error)
