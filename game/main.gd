class_name Main
extends Node

## Protótipo cinza: uma pessoa sozinha no templo.

var view: PixelView = PixelView.new()
var arena: Arena


func _ready() -> void:
	Controls.register()
	add_child(UsbPad.new())
	add_child(view)
	arena = Arena.new([multiplayer.get_unique_id()])
	arena.name = "Arena"
	view.world.add_child(arena)
	NetworkTime.start()


func _exit_tree() -> void:
	NetworkTime.stop()


func _process(_delta: float) -> void:
	for player: Player in arena.players:
		player.input.view_yaw = view.yaw()
