extends GdUnitTestSuite

## US-11: a dica de botão segue o último aparelho e a tecla atual.


func before_test() -> void:
	Controls.register()
	LastDevice.last_used = InputDevice.Kind.KEYBOARD


func after_test() -> void:
	for action: StringName in Controls.KEYS:
		Controls.reset(action)
	LastDevice.last_used = InputDevice.Kind.KEYBOARD


func test_each_family_maps_the_button_by_position() -> void:
	var expected: Dictionary[InputDevice.Kind, Array] = {
		InputDevice.Kind.XBOX: ["xbox_a", "xbox_b", "xbox_x", "xbox_y"],
		InputDevice.Kind.PLAYSTATION: ["ps_cross", "ps_circle", "ps_square", "ps_triangle"],
		InputDevice.Kind.SWITCH: ["switch_b", "switch_a", "switch_y", "switch_x"],
		InputDevice.Kind.GENERIC: ["xbox_a", "xbox_b", "xbox_x", "xbox_y"],
	}
	for kind: InputDevice.Kind in expected:
		for button: int in 4:
			assert_str(Prompt.icon_for("button:%d" % button, kind)).is_equal(expected[kind][button])


func test_every_icon_it_can_name_exists() -> void:
	var names: Array = Prompt.KEY_ICONS.values() + Prompt.DPAD.values()
	for family: Array in Prompt.PADS.values():
		names += family
	for icon: String in names + ["mouse_middle", "key_blank", "pad_stick"]:
		var path: String = "res://assets/ui/icons/%s.png" % icon
		assert_bool(ResourceLoader.exists(path)).override_failure_message(path).is_true()


func test_it_changes_live_with_the_device_and_the_binding() -> void:
	var prompt: Prompt = auto_free(Prompt.new(&"jump"))
	add_child(prompt)
	assert_str(prompt.icon).is_equal("key_space")
	_use(InputDevice.Kind.PLAYSTATION)
	assert_str(prompt.icon).is_equal("ps_cross")
	_use(InputDevice.Kind.KEYBOARD)
	Controls.assign(&"jump", false, ["key:%d" % KEY_J])
	Options.current.changed.emit()
	assert_str(prompt.icon).is_equal("key_blank")
	assert_str(prompt.letter).is_equal("J")


func test_inputs_without_an_icon_are_written_out() -> void:
	var prompt: Prompt = auto_free(Prompt.new(&"jump"))
	add_child(prompt)
	Controls.assign(&"jump", false, ["mouse:1"])
	prompt.refresh()
	assert_str(prompt.icon).is_empty()
	assert_str(prompt.caption).is_equal("INPUT_MOUSE_LEFT")
	assert_float(prompt.custom_minimum_size.x).is_greater(UiKit.ICON_LARGE)


func test_walking_on_the_pad_is_the_stick() -> void:
	var prompt: Prompt = auto_free(Prompt.new(&"left", UiKit.ICON, true))
	add_child(prompt)
	assert_str(prompt.icon).is_equal("pad_stick")


func _use(kind: InputDevice.Kind) -> void:
	LastDevice.last_used = kind
	LastDevice.changed.emit(kind)


func test_pad_icons_keep_the_brand_after_a_key() -> void:
	LastDevice.last_used = InputDevice.Kind.SWITCH
	LastDevice.last_used = InputDevice.Kind.KEYBOARD
	var hint: Prompt = auto_free(Prompt.new(&"jump", UiKit.ICON, true))
	add_child(hint)
	assert_str(hint.icon).is_equal("switch_b")
