class_name OptionsScreen
extends UiScreen

## T05: opções e controles. Tudo vale e é gravado na hora. Abre do menu ou, com
## `data.from`, de outra tela (a pausa), para onde o Voltar leva.

const LANGUAGE_ITEMS: Array = [["pt_BR", "Português"], ["en", "English"]]
const SIZE_ITEMS: Array = [[1.0, "100%"], [1.25, "125%"], [1.5, "150%"]]
const SWITCH_ITEMS: Array = [[true, "COMMON_ON"], [false, "COMMON_OFF"]]
const MODE_ITEMS: Array = [[false, "OPT_HOLD"], [true, "OPT_TOGGLE"]]
const VOLUMES: Dictionary[StringName, String] = {
	&"volume_master": "OPT_VOL_ALL",
	&"volume_sfx": "OPT_VOL_FX",
	&"volume_music": "OPT_VOL_MUSIC",
}
## Na ordem das linhas, em duas colunas.
const ACTIONS: Dictionary[StringName, String] = {
	&"up": "ACTION_UP",
	&"down": "ACTION_DOWN",
	&"left": "ACTION_LEFT",
	&"right": "ACTION_RIGHT",
	&"jump": "ACTION_JUMP",
	&"act": "ACTION_ACT",
	&"crouch": "ACTION_CROUCH",
	&"turn_left": "ACTION_TURN_LEFT",
	&"turn_right": "ACTION_TURN_RIGHT",
	&"point": "ACTION_POINT",
	&"pause": "ACTION_PAUSE",
}

var tabs: Segmented
var back_button: Button
var restore_button: Button
var swap_button: Button
var cancel_button: Button
## Botão da linha de cada ação, na aba de teclas.
var keys: Dictionary[StringName, Button] = {}
var notice: Notice
## Ação esperando a tecla nova; vazio quando não está ouvindo.
var listening: StringName = &""
## Ação que já usa a entrada escolhida; vazio sem conflito.
var conflict: StringName = &""

var _inside: VBoxContainer
var _scroll: ScrollContainer = ScrollContainer.new()
var _body: VBoxContainer = UiKit.column()
var _notices: VBoxContainer = UiKit.column()
var _stick: HBoxContainer
## Se as linhas mostram o controle. Fica parado enquanto há escuta ou conflito.
var _pad: bool = false
var _edited: StringName = &""
var _chosen: InputEvent
## Entrada já usada pela escuta e ainda segurada: a repetição dela não navega.
var _held: String = ""


func build() -> void:
	var options: Options = Options.current
	# Quem pôs em tela cheia pelo sistema não pode ser tirado de lá por um volume.
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	options.fullscreen = (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	_inside = UiKit.panel(self, UiKit.WIDE_WIDTH)
	var head: HBoxContainer = HBoxContainer.new()
	_inside.add_child(head)
	head.add_child(_left(UiLabel.new("OPT_OPTIONS", [], &"TitleLabel")))
	tabs = _segmented(
		[["sound", "OPT_TAB_SOUND"], ["game", "OPT_TAB_GAME"], ["keys", "OPT_TAB_KEYS"]],
		data.get("tab", "sound")
	)
	tabs.chosen.connect(show_tab)
	head.add_child(tabs)
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_inside.add_child(_scroll)
	var room: MarginContainer = MarginContainer.new()
	room.theme_type_variation = &"FocusMargin"
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(room)
	room.add_child(_body)
	_inside.add_child(_notices)
	_add_buttons()
	LastDevice.changed.connect(_on_device_changed.unbind(1))
	_inside.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	room.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	resized.connect(_fit, CONNECT_DEFERRED)
	show_tab(tabs.value)


func main_focus() -> Control:
	return back_button


func back() -> bool:
	if conflict != &"":
		cancel_conflict()
	else:
		leave()
	return true


func leave() -> void:
	if not ui.go(data.get("from", &"menu"), data.get("from_data", {})):
		ui.close()


func show_tab(tab: String) -> void:
	_end_listening()
	for child: Node in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	keys.clear()
	_scroll.scroll_vertical = 0
	match tab:
		"sound":
			_build_sound()
		"game":
			_build_game()
		_:
			_build_keys()
	_refresh()


func listen(action: StringName) -> void:
	_end_listening()
	listening = action
	_edited = action
	_refresh()


func swap_conflict() -> void:
	if Controls.rebind(_edited, _chosen, true) == &"":
		conflict = &""
		_commit()
		_after_conflict()


func cancel_conflict() -> void:
	conflict = &""
	_after_conflict()


## Só o lado que está na tela: o outro fica como o jogador deixou.
func restore() -> void:
	_end_listening()
	for action: StringName in Controls.KEYS:
		Controls.assign(action, _pad, Controls.default_codes(action, _pad))
	_commit()
	_refresh()
	_show_notice(Notice.Kind.INFO, "OPT_RESTORED")


## Ouvindo, nada passa adiante: a tecla apertada não navega nem fecha a tela.
## Roda antes da `Interface`, dos botões e do `LastDevice`.
func _input(event: InputEvent) -> void:
	var code: String = Controls.code_of(event)
	if _held != "" and code == _held:
		if not event.is_pressed():
			_held = ""
		get_viewport().set_input_as_handled()
		return
	if listening == &"":
		return
	if not (
		event is InputEventKey
		or event is InputEventMouseButton
		or event is InputEventJoypadButton
		or event is InputEventJoypadMotion
	):
		return
	get_viewport().set_input_as_handled()
	# Só o apertar escolhe: soltar o botão que abriu a escuta não conta.
	if event is InputEventJoypadMotion or not event.is_pressed() or event.is_echo():
		return
	if _cancels(event):
		_held = code
		_end_listening()
		_refresh()
	elif (event is InputEventJoypadButton) == _pad and Controls.event_of(code) != null:
		_held = code
		_choose(event)


## Esc sempre; no controle, Start (e B quando se espera uma tecla).
func _cancels(event: InputEvent) -> bool:
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button != null:
		return (
			button.button_index == JOY_BUTTON_START
			or (not _pad and button.button_index == JOY_BUTTON_B)
		)
	return Controls.code_of(event) == "key:%d" % KEY_ESCAPE


func _choose(event: InputEvent) -> void:
	_chosen = event
	listening = &""
	conflict = Controls.rebind(_edited, event)
	if conflict == &"":
		_commit()
	_refresh()


func _end_listening() -> void:
	listening = &""
	conflict = &""


func _after_conflict() -> void:
	# O aparelho pode ter mudado enquanto o conflito segurava as linhas.
	_refresh()
	# Andar não tem linha no controle.
	var row: Control = keys[_edited]
	_focus(row if row.is_visible_in_tree() else back_button)


## Aplica, grava e avisa quem desenha a tecla (`Prompt` e a `Interface`).
func _commit() -> void:
	Options.current.apply()
	Options.current.save()


func _set_option(value: Variant, option: StringName) -> void:
	Options.current.set(option, value)
	_commit()


func _on_device_changed() -> void:
	if not keys.is_empty() and listening == &"" and conflict == &"":
		_refresh()


func _add_buttons() -> void:
	var line: HFlowContainer = UiKit.row()
	_inside.add_child(line)
	back_button = UiKit.button("COMMON_BACK", leave, &"PrimaryButton")
	restore_button = UiKit.button("OPT_RESTORE", restore)
	swap_button = UiKit.button("OPT_SWAP", swap_conflict)
	cancel_button = UiKit.button("COMMON_CANCEL", cancel_conflict)
	for made: Button in [back_button, restore_button, swap_button, cancel_button]:
		line.add_child(made)


func _build_sound() -> void:
	for option: StringName in VOLUMES:
		_add_volume(option, VOLUMES[option])
	_add_choice("OPT_CAPTIONS", &"captions", SWITCH_ITEMS)


func _build_game() -> void:
	var options: Options = Options.current
	var locale: String = Options.locale_for(options.language, OS.get_locale())
	_add_choice("OPT_LANGUAGE", &"language", LANGUAGE_ITEMS, locale)
	_add_choice("OPT_TEXT_SIZE", &"text_scale", SIZE_ITEMS)
	_add_choice("OPT_REDUCE", &"reduce_motion", SWITCH_ITEMS)
	_add_choice("OPT_FULL", &"fullscreen", SWITCH_ITEMS)
	_add_choice("OPT_CROUCH_MODE", &"toggle_crouch", MODE_ITEMS)
	_add_choice("OPT_PUSH_MODE", &"toggle_push", MODE_ITEMS)


func _build_keys() -> void:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.theme_type_variation = &"KeyGrid"
	_body.add_child(grid)
	for action: StringName in ACTIONS:
		var line: HBoxContainer = _add_line(grid, ACTIONS[action])
		var made: Button = UiKit.button("", listen.bind(action))
		# Só com o ícone o botão não teria altura de linha.
		made.custom_minimum_size = Vector2(UiKit.KEY_WIDTH, UiKit.KEY_HEIGHT)
		line.add_child(made)
		var prompt: Prompt = Prompt.new(action, UiKit.ICON_LARGE, true)
		prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
		prompt.grow_vertical = Control.GROW_DIRECTION_BOTH
		made.add_child(prompt)
		keys[action] = made
	_stick = HBoxContainer.new()
	_stick.add_child(Prompt.new(&"left", UiKit.ICON, true))
	_stick.add_child(_left(UiLabel.new("OPT_STICK_MOVES")))
	_body.add_child(_stick)


func _add_line(parent: Control, key: String) -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_left(UiLabel.new(key)))
	parent.add_child(line)
	return line


func _add_choice(key: String, option: StringName, items: Array, current: Variant = null) -> void:
	var value: Variant = Options.current.get(option) if current == null else current
	var choice: Segmented = _segmented(items, value)
	choice.name = option
	choice.chosen.connect(_set_option.bind(option))
	_add_line(_body, key).add_child(choice)


## Encostado à direita e largo o bastante para não empilhar os botões.
func _segmented(items: Array, current: Variant) -> Segmented:
	var choice: Segmented = Segmented.new(items, current)
	choice.alignment = FlowContainer.ALIGNMENT_END
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return choice


func _add_volume(option: StringName, key: String) -> void:
	var line: HBoxContainer = _add_line(_body, key)
	var slider: HSlider = HSlider.new()
	slider.name = option
	slider.step = 10
	slider.value = roundf(float(Options.current.get(option)) * 100.0)
	slider.custom_minimum_size.x = UiKit.SLIDER_WIDTH
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(slider)
	var shown: UiLabel = UiLabel.new("", ["%d%%" % slider.value])
	shown.autowrap_mode = TextServer.AUTOWRAP_OFF
	shown.custom_minimum_size.x = UiKit.PERCENT_WIDTH
	line.add_child(shown)
	slider.value_changed.connect(
		func(value: float) -> void:
			shown.show_text("", ["%d%%" % value])
			_set_option(value / 100.0, option)
	)
	# A Godot não desenha foco no controle deslizante.
	slider.focus_entered.connect(slider.queue_redraw)
	slider.focus_exited.connect(slider.queue_redraw)
	slider.draw.connect(
		func() -> void:
			if slider.has_focus():
				var ring: StyleBox = slider.get_theme_stylebox(&"focus", &"Button")
				slider.draw_style_box(ring, Rect2(Vector2.ZERO, slider.size))
	)


func _left(label: UiLabel) -> UiLabel:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## Põe na tela o estado da aba de teclas sem refazer as linhas, que têm o foco.
func _refresh() -> void:
	_clear_notice()
	var editing: bool = listening != &"" or conflict != &""
	if not editing:
		_pad = LastDevice.last_used != InputDevice.Kind.KEYBOARD
	for action: StringName in keys:
		_refresh_row(action)
	if not keys.is_empty():
		_stick.visible = _pad
	restore_button.visible = not keys.is_empty() and conflict == &""
	swap_button.visible = conflict != &""
	cancel_button.visible = conflict != &""
	if listening != &"":
		var help: String = "OPT_LISTEN_HELP_PAD" if _pad else "OPT_LISTEN_HELP"
		_show_notice(Notice.Kind.INFO, help, [Prompt.start_name(LastDevice.last_used)])
	elif conflict != &"":
		var other: String = tr(ACTIONS[conflict])
		if _pad:
			_show_notice(Notice.Kind.ERROR, "OPT_CONFLICT_PAD", [other])
		else:
			var key: String = tr(Prompt.name_for(Controls.code_of(_chosen)))
			_show_notice(Notice.Kind.ERROR, "OPT_CONFLICT", [key, other])


func _refresh_row(action: StringName) -> void:
	var button: Button = keys[action]
	var line: Control = button.get_parent()
	# Esconder solta o foco: perguntar antes.
	var had_focus: bool = button.has_focus()
	# No controle, andar é sempre o analógico: não há o que trocar.
	line.visible = not (_pad and Controls.STICK.has(action))
	if had_focus and not line.visible:
		_focus(keys[&"jump"])
	var clash: bool = conflict != &"" and (action == _edited or action == conflict)
	# A linha editada mostra o que o jogador pediu, ainda não gravado.
	var asked: String = Controls.code_of(_chosen) if clash and action == _edited else ""
	var prompt: Prompt = button.get_child(0)
	prompt.preview = asked
	prompt.visible = _pad and action != listening
	prompt.refresh()
	button.text = ""
	button.theme_type_variation = &"DangerButton" if clash else &""
	if action == listening:
		button.theme_type_variation = &"ListeningButton"
		button.text = "OPT_LISTENING_PAD" if _pad else "OPT_LISTENING"
	elif not _pad:
		button.text = Prompt.name_for(asked if asked else Controls.codes_of(action, false)[0])


func _focus(target: Control) -> void:
	if target.is_visible_in_tree():
		target.grab_focus()


func _show_notice(kind: Notice.Kind, key: String, args: Array = []) -> void:
	_clear_notice()
	notice = Notice.new(kind, key, args)
	_notices.add_child(notice)
	_notices.visible = true


func _clear_notice() -> void:
	if notice != null:
		_notices.remove_child(notice)
		notice.queue_free()
		notice = null
	_notices.visible = false


## A rolagem fica com a altura do conteúdo, até o que sobra da tela.
func _fit() -> void:
	var margin: Control = _inside.get_parent().get_parent().get_parent()
	var content: float = (_scroll.get_child(0) as Control).get_combined_minimum_size().y
	var chrome: float = margin.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = minf(content, maxf(size.y - chrome, 0.0))
