extends GdUnitTestSuite

## `PlayerInput.blocked`: menu aberto por cima da partida.

var _input: PlayerInput


func before_test() -> void:
	Controls.register()
	_input = auto_free(PlayerInput.new())
	add_child(_input)


func after_test() -> void:
	PlayerInput.blocked = false
	Options.current.toggle_crouch = false
	for action: StringName in [&"right", &"jump", &"act", &"crouch"]:
		Input.action_release(action)


func _step() -> void:
	_input._process(0.0)
	_input.gather()


func test_nothing_reaches_the_character_while_blocked() -> void:
	for action: StringName in [&"right", &"jump", &"act", &"crouch"]:
		Input.action_press(action)
	PlayerInput.blocked = true
	_step()
	assert_vector(_input.move).is_equal(Vector2.ZERO)
	assert_bool(_input.jump or _input.act or _input.crouch).is_false()


func test_the_button_that_closed_the_menu_does_not_jump() -> void:
	PlayerInput.blocked = true
	_step()
	Input.action_press(&"jump")
	PlayerInput.blocked = false
	_step()
	assert_bool(_input.jump).is_false()
	# O toque vale pelo quadro inteiro em que aconteceu; solta-se depois dele.
	for frame: int in 2:
		await get_tree().process_frame
	Input.action_release(&"jump")
	_step()
	assert_bool(_input.jump).is_false()
	Input.action_press(&"jump")
	_step()
	assert_bool(_input.jump).is_true()


func test_toggled_crouch_survives_the_menu() -> void:
	Options.current.toggle_crouch = true
	Input.action_press(&"crouch")
	_step()
	assert_bool(_input.crouch).is_true()
	Input.action_release(&"crouch")
	PlayerInput.blocked = true
	_step()
	assert_bool(_input.crouch).is_true()


func test_the_button_that_started_the_match_does_not_jump() -> void:
	Input.action_press(&"jump")
	var born: PlayerInput = auto_free(PlayerInput.new())
	add_child(born)
	born._process(0.0)
	born.gather()
	assert_bool(born.jump).is_false()
