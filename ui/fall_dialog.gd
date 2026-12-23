class_name FallDialog
extends RefCounted

## Os diálogos de queda sobre o menu (T01).


static func kind_of(failure: EosRoom.Failure, reason: Session.Reason) -> Interface.Fall:
	if failure == EosRoom.Failure.NO_ADDON:
		return Interface.Fall.NO_ADDON
	if failure == EosRoom.Failure.NO_CREDENTIALS:
		return Interface.Fall.NO_CREDENTIALS
	if failure == EosRoom.Failure.ROOM_FULL or reason == Session.Reason.REFUSED:
		return Interface.Fall.REFUSED
	if reason == Session.Reason.HOST_LEFT:
		return Interface.Fall.HOST_LEFT
	return Interface.Fall.CONNECT


static func create(ui: Interface, kind: Interface.Fall, gold: int) -> UiDialog:
	var retry: Callable = ui.go.bind(&"join")
	match kind:
		Interface.Fall.HOST_LEFT:
			var body: String = "DLG_HOST_LEFT_TEXT" if gold >= 0 else "DLG_HOST_LEFT_NO_GOLD_TEXT"
			return _made("DLG_HOST_LEFT", body, [gold])
		Interface.Fall.CONNECT:
			return _made("DLG_CONNECT", "DLG_CONNECT_TEXT", [], "DLG_RETRY", retry)
		Interface.Fall.REFUSED:
			return _made("DLG_FULL", "DLG_FULL_TEXT", [], "DLG_RETRY", retry)
		Interface.Fall.DROPPED:
			var again: Callable = ui.go.bind(&"create")
			return _made("DLG_DROPPED", "DLG_DROPPED_TEXT", [], "DLG_OPEN_ANOTHER", again)
		Interface.Fall.NO_ADDON:
			return _made("DLG_ADDON", "DLG_ADDON_TEXT")
		_:
			return _made("DLG_ADDON", "DLG_KEYS_TEXT")


static func _made(
	title: String,
	body: String,
	args: Array = [],
	action_key: String = "",
	action: Callable = Callable()
) -> UiDialog:
	var box: UiDialog = UiDialog.new(title, body, args)
	if action_key == "":
		box.add_action("DLG_BACK_MENU", Callable(), &"PrimaryButton")
	else:
		box.add_action(action_key, action, &"PrimaryButton")
		box.add_action("DLG_BACK_MENU")
	return box
