extends SceneTree

## Imprime a licença da Godot e a dos componentes que ela inclui, para o pacote
## do playtest: `godot --headless --path . -s tests/notices.gd`.


func _init() -> void:
	print("BEGIN NOTICES")
	print("GODOT ENGINE\n\n", Engine.get_license_text())
	for component: Dictionary in Engine.get_copyright_info():
		print("\n", component["name"])
		for part: Dictionary in component["parts"]:
			for line: String in part["copyright"]:
				print("Copyright (c) ", line)
			print("License: ", part["license"])
	var licenses: Dictionary = Engine.get_license_info()
	for title: String in licenses:
		print("\nLICENSE: ", title, "\n\n", licenses[title])
	print("END NOTICES")
	quit()
