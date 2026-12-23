extends GdUnitTestSuite

## `--players=N` é teto: a sala recusa o que passa dele mesmo destrancada, porque
## a tranca do `main.gd` só liga depois de alguém já ter entrado.

const WAIT_MS: int = 10000

var _branches: Array[Node] = []


func after_test() -> void:
	for branch: Node in _branches:
		var path: NodePath = branch.get_path()
		branch.free()
		get_tree().set_multiplayer(null, path)
	_branches.clear()


func test_arrivals_beyond_capacity_are_refused_while_unlocked() -> void:
	var probe: PacketPeerUDP = PacketPeerUDP.new()
	probe.bind(0)
	var port: int = probe.get_local_port()
	probe.close()
	var host: Session = _session("Host")
	host.capacity = 2
	assert_int(host.host(port)).is_equal(OK)
	var refused: Array[Session.Reason] = []
	for index: int in 3:
		var guest: Session = _session("Guest%d" % index)
		guest.ended.connect(func(reason: Session.Reason) -> void: refused.append(reason))
		assert_int(guest.join("127.0.0.1", port)).is_equal(OK)
	var limit: int = Time.get_ticks_msec() + WAIT_MS
	# O aceito leva mais idas e voltas para entrar do que os outros para sair.
	while refused.size() < 2 or host.multiplayer.get_peers().is_empty():
		if Time.get_ticks_msec() > limit:
			break
		await get_tree().process_frame
	assert_array(refused).is_equal([Session.Reason.REFUSED, Session.Reason.REFUSED])
	assert_array(host.multiplayer.get_peers()).has_size(1)


func _session(label: String) -> Session:
	var branch: Node = Node.new()
	branch.name = label
	add_child(branch)
	_branches.append(branch)
	get_tree().set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var session: Session = Session.new()
	branch.add_child(session)
	return session
