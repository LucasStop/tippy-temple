class_name LeaveDialog
extends RefCounted

## Confirmar a saída da partida (T03 e T04), com o que acontece com os outros.


static func open(ui: Interface, stay: Callable = Callable()) -> void:
	var me: GameLobby.Member = ui.main.lobby.me()
	var hosting: bool = me == null or me.id == 1
	var body: String = "HUD_LEAVE_HOST" if hosting else "HUD_LEAVE_GUEST"
	var box: UiDialog = UiDialog.new("HUD_LEAVE_ASK", body, [], Notice.Kind.WARNING)
	box.add_action("HUD_STAY", stay, &"PrimaryButton")
	box.add_action("HUD_LEAVE_MATCH", _leave.bind(ui), &"DangerButton")
	box.on_back = stay
	ui.show_dialog(box)


static func _leave(ui: Interface) -> void:
	ui.main.call(&"open_menu")
	ui.go(&"menu")
