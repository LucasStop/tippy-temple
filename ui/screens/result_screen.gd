class_name ResultScreen
extends UiScreen

## T04: fim da partida. `data` traz `result`, `gold` (o ganho por este jogador) e
## `seconds` até a próxima, que começa sozinha.

const WIDTH: float = 1400.0
const ICON: float = 72.0
const LOOKS: Dictionary[MatchRules.Result, Array] = {
	MatchRules.Result.VICTORY: ["END_VICTORY", "ok", &"success"],
	MatchRules.Result.ESCAPE: ["END_ESCAPE", "warning", &"warning"],
	MatchRules.Result.DEFEAT: ["END_DEFEAT", "error", &"danger"],
}

var title: UiLabel
var countdown: UiLabel
var leave_button: Button

var _left: float = 0.0


func build() -> void:
	var look: Array = LOOKS[data["result"]]
	_left = data.get("seconds", 0.0)
	var arena: Arena = ui.main.arena
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	var head: HFlowContainer = UiKit.row()
	inside.add_child(head)
	head.add_child(PixelIcon.new(look[1], ICON))
	title = UiLabel.new(look[0], [], &"DisplayLabel")
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.add_theme_color_override(&"font_color", get_theme_color(look[2], &"Tokens"))
	head.add_child(title)
	inside.add_child(UiLabel.new(look[0] + "_TEXT"))
	var money: HFlowContainer = UiKit.row()
	inside.add_child(money)
	_add_fact(money, "END_WON", [data.get("gold", 0)])
	_add_fact(money, "MENU_SAVED_GOLD", [ui.saved_gold()])
	if arena != null:
		_add_relics(inside, arena)
		_add_cards(inside, arena)
	var wait: HFlowContainer = UiKit.row()
	inside.add_child(wait)
	wait.add_child(Spinner.new())
	countdown = UiLabel.new("END_NEXT", [_seconds()])
	countdown.autowrap_mode = TextServer.AUTOWRAP_OFF
	wait.add_child(countdown)
	leave_button = UiKit.button("ROOM_LEAVE_ROOM", LeaveDialog.open.bind(ui))
	leave_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inside.add_child(leave_button)


func main_focus() -> Control:
	return leave_button


func back() -> bool:
	LeaveDialog.open(ui)
	return true


func _process(delta: float) -> void:
	_left -= delta
	if countdown.args != [_seconds()]:
		countdown.show_text("END_NEXT", [_seconds()])


## O anfitrião pode esperar um pouco mais por quem acabou de entrar.
func _seconds() -> int:
	return maxi(1, ceili(_left))


func _add_fact(line: HFlowContainer, key: String, args: Array) -> void:
	var fact: UiLabel = UiLabel.new(key, args, &"HeadingLabel")
	fact.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(fact)


func _add_relics(inside: VBoxContainer, arena: Arena) -> void:
	var total: int = Arena.relics_in(arena.balance)
	var delivered: int = 0
	for item: Item in arena.items:
		delivered += int(item.state == Cargo.State.DELIVERED)
	var line: HFlowContainer = UiKit.row()
	inside.add_child(line)
	for index: int in total:
		line.add_child(PixelIcon.new("ok" if index < delivered else "free"))
	var text: UiLabel = UiLabel.new("HUD_RELICS", [delivered, total])
	text.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(text)


func _add_cards(inside: VBoxContainer, arena: Arena) -> void:
	var cards: HBoxContainer = HBoxContainer.new()
	inside.add_child(cards)
	for player: Player in arena.players:
		var member: GameLobby.Member = ui.main.lobby.find(player.id)
		var nickname: String = member.nickname if member != null else ""
		var card: PlayerCard = PlayerCard.new()
		cards.add_child(card)
		var mine: bool = player.id == multiplayer.get_unique_id()
		card.show_player(PlayerCard.State.NONE, nickname, player.look, mine, player.id == 1)
