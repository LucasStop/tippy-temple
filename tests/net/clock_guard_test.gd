extends GdUnitTestSuite

## O relógio da partida é o do anfitrião, e nenhum convidado manda nele.


func test_only_the_host_sets_the_clock_and_only_with_a_number() -> void:
	ClockGuard.install()
	var now: PackedByteArray = var_to_bytes(12.5)
	# Sem rede, este lado é o anfitrião.
	assert_bool(ClockGuard.accepts_time(true, 1, now)).is_false()
	assert_bool(ClockGuard.accepts_time(true, 7, now)).is_false()
	assert_bool(ClockGuard.accepts_time(false, 7, now)).is_false()
	assert_bool(ClockGuard.accepts_time(false, 1, now)).is_true()
	for bad: Variant in [NAN, INF, -1.0, "x", null, [1.0]]:
		assert_bool(ClockGuard.accepts_time(false, 1, var_to_bytes(bad))).is_false()


func test_pongs_need_the_host_and_three_numbers() -> void:
	assert_bool(ClockGuard.accepts_pong(false, 1, var_to_bytes([3, 1.0, 1.1]))).is_true()
	assert_bool(ClockGuard.accepts_pong(false, 7, var_to_bytes([3, 1.0, 1.1]))).is_false()
	assert_bool(ClockGuard.accepts_pong(true, 1, var_to_bytes([3, 1.0, 1.1]))).is_false()
	for bad: Variant in [[3, NAN, 1.0], [3, 1.0], ["3", 1.0, 1.0], 5]:
		assert_bool(ClockGuard.accepts_pong(false, 1, var_to_bytes(bad))).is_false()


## Pela porta por onde a rede entra: o host fica com o próprio relógio.
func test_the_netfox_command_goes_through_the_guard() -> void:
	ClockGuard.install()
	var before: float = NetworkTimeSynchronizer.get_time()
	var command: int = NetworkTimeSynchronizer._cmd_set_time._idx
	NetworkCommandServer._handle_command(7, command, var_to_bytes(NAN))
	NetworkCommandServer._handle_command(7, command, var_to_bytes(before + 500.0))
	assert_float(NetworkTimeSynchronizer.get_time()).is_between(before, before + 5.0)
