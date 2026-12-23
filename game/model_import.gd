@tool
extends EditorScenePostImport

## Marca as animações que repetem: o glTF não guarda isso. Feito na importação,
## o `.import` de cada modelo continua curto.

const LOOPS: Array[String] = ["idle", "walk", "carry", "crouch", "fall", "push", "slide", "cheer"]


func _post_import(scene: Node) -> Object:
	for player: AnimationPlayer in scene.find_children("*", "AnimationPlayer", true, false):
		for animation: String in LOOPS:
			if player.has_animation(animation):
				player.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
			else:
				push_error("%s sem a animação %s" % [get_source_file(), animation])
	return scene
