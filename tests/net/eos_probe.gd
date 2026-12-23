extends SceneTree

## Prova à mão da sala na Epic, com as chaves no ambiente. Não é teste da suíte.
##   godot --headless --path . -s res://tests/net/eos_probe.gd -- host [relay] [lock] [slots=N]
##   godot --headless --path . -s res://tests/net/eos_probe.gd -- join=CODIGO [relay]
## O host devolve cada pacote; o convidado imprime a ida e volta. `leave=SEGUNDOS`
## sai da sala direito (o host a apaga); Ctrl+C faz as vezes de uma queda.

## Marca e tamanho próprios: o netfox também manda pacotes crus.
const MARK: String = "eosp"
const SIZE: int = 12

var _session: Session = Session.new()
var _room: EosRoom = EosRoom.new(_session)


func _initialize() -> void:
	root.add_child.call_deferred(_session)
	root.add_child.call_deferred(_room)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var api: SceneMultiplayer = root.multiplayer as SceneMultiplayer
	_session.peer_joined.connect(func(id: int) -> void: print("entrou ", id))
	_session.peer_left.connect(func(id: int) -> void: print("saiu ", id))
	_session.ended.connect(
		func(reason: Session.Reason) -> void: print("fim ", Session.Reason.find_key(reason))
	)
	api.peer_packet.connect(
		func(id: int, packet: PackedByteArray) -> void:
			if packet.size() != SIZE or packet.slice(0, 4) != MARK.to_ascii_buffer():
				return
			if api.is_server():
				api.send_bytes(packet, id, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE)
			else:
				print("ida e volta %d ms" % (Time.get_ticks_msec() - packet.decode_u64(4)))
	)
	var relay: bool = args.has("relay")
	var failure: EosRoom.Failure
	if args.has("host"):
		var slots: int = _value(args, "slots=").to_int()
		if slots > 0:
			_room.max_players = slots
		failure = await _room.host(relay)
		_session.locked = args.has("lock")
		if failure == EosRoom.Failure.NONE:
			print("código ", _room.code)
	else:
		failure = await _room.join(_value(args, "join="), relay)
	print("resultado ", EosRoom.Failure.find_key(failure))
	if failure != EosRoom.Failure.NONE:
		quit(1)
		return
	var seconds: int = _value(args, "leave=").to_int()
	if seconds > 0:
		create_timer(seconds).timeout.connect(_leave)
	while true:
		await create_timer(1.0).timeout
		if _session.is_open() and not api.is_server() and api.get_peers().has(1):
			var packet: PackedByteArray = MARK.to_ascii_buffer()
			packet.resize(SIZE)
			packet.encode_u64(4, Time.get_ticks_msec())
			api.send_bytes(packet, 1, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE)


func _leave() -> void:
	_room.leave()
	print("saiu da sala")
	# Tempo de o pedido chegar à Epic.
	await create_timer(3.0).timeout
	quit()


func _value(args: PackedStringArray, key: String) -> String:
	for arg: String in args:
		if arg.begins_with(key):
			return arg.trim_prefix(key)
	return ""
