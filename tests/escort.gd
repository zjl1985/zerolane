extends SceneTree

const Escort = preload("res://src/sim/escort.gd")
const Checkride = preload("res://src/mission/checkride.gd")
const Ledger = preload("res://src/sim/ledger.gd")


func _initialize() -> void:
	for bits in 8:
		var config := [bool(bits & 1), bool(bits & 2), bool(bits & 4)]
		var s := Escort.new(config, bits % 4)
		var pilot := Checkride.new()
		var stages := {}
		var previous := 0.
		while not s.ended() and s.ticks < 7200:
			stages[s.phase] = true
			pilot.controls(s)
			s.step(pilot.stick, pilot.trigger, pilot.target, pilot.deflect)
			assert(s.distance >= previous)
			assert(s.hull >= 0 and s.convoy >= 0 and s.shield <= s.max_shield)
			previous = s.distance
		assert(stages.size() == 6 and s.phase == Escort.Phase.CLEARED)
		assert(s.kills == 17 and s.hits <= s.fired and s.contacts.is_empty())
		assert(s.blocked > 0 and s.caches == 3 and s.scraped == 0)
		assert(s.payout() > 0 and s.player.length() < .01)
		var ticks := s.ticks
		s.step(Vector2.LEFT, true, -1, false)
		assert(s.ticks == ticks and s.events.is_empty())
		if bits == 7:
			verify_ledger(s, config)
	for wait in [true, false]:
		var failed := Escort.new()
		var pilot := Checkride.new()
		for i in 4200:
			pilot.controls(failed)
			failed.step(Vector2.ZERO if wait else pilot.stick, false, -1, false)
			if failed.ended():
				break
		assert(failed.phase == Escort.Phase.LOST and failed.payout() == 0)
		assert(failed.lost_ship == wait)
	var crash := Escort.new()
	var pilot := Checkride.new()
	while crash.route_time < 36. and not crash.ended() and crash.ticks < 3600:
		pilot.controls(crash)
		crash.step(Vector2.ZERO, pilot.trigger, pilot.target, false)
	assert(crash.scraped == 3 and crash.caches == 0 and crash.hull < 100)
	print(
		"8 escort configurations cleared, both loss conditions, collision, blocking and save retries passed"
	)
	quit()


func verify_ledger(s: Escort, config: Array) -> void:
	var ledger := Ledger.new()
	var prior := ledger.credits
	ledger.path = "user://no-such-folder/no-write.json"
	assert(not ledger.deliver(s, config))
	assert(ledger.credits == prior and ledger.escorts == 0 and ledger.port == 0 and not s.accepted)
	ledger.path = "user://escort-test-%s.json" % Time.get_ticks_usec()
	assert(ledger.load_order(0, config) == "")
	assert(not ledger.deliver(s, config) and ledger.settle(false))
	assert(ledger.deliver(s, config))
	assert(not ledger.deliver(s, config))
	var fresh := Ledger.new()
	fresh.path = ledger.path
	assert(fresh.restore() and fresh.credits == prior + s.payout())
	assert(fresh.port == 1 and fresh.escorts == 1 and fresh.best == s.payout())
	assert(fresh.equipment == config)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fresh.path))
