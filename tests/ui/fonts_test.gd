extends GdUnitTestSuite

# Uma troca de arquivo de fonte não pode derrubar letras do português sem ninguém ver.
const CHARS: String = "áàâãäçéêíóôõöúüÁÀÂÃÄÇÉÊÍÓÔÕÖÚÜºª—–“”‘’…"


func test_fonts_have_every_portuguese_accent() -> void:
	for path: String in ["res://assets/fonts/Fredoka.ttf", "res://assets/fonts/Nunito.ttf"]:
		var font: FontFile = load(path)
		var missing: String = ""
		for letter: String in CHARS:
			if not font.has_char(letter.unicode_at(0)):
				missing += letter
		assert_str(missing).override_failure_message("%s sem: %s" % [path, missing]).is_empty()


func test_every_interface_image_has_the_expected_size() -> void:
	var sizes: Dictionary[String, Vector2i] = {
		"logo_pt.png": Vector2i(1600, 1040),
		"logo_en.png": Vector2i(1600, 1040),
		"app_icon.png": Vector2i(1024, 1024),
	}
	for file: String in DirAccess.get_files_at("res://assets/ui/icons"):
		if file.ends_with(".png"):
			sizes["icons/" + file] = Vector2i(16, 16)
	assert_int(sizes.size()).is_equal(57)
	for file: String in sizes:
		var image: Texture2D = load("res://assets/ui/" + file) as Texture2D
		var size: Vector2i = Vector2i(image.get_size()) if image != null else Vector2i.ZERO
		assert_vector(size).override_failure_message(file).is_equal(sizes[file])
