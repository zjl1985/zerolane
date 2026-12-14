extends SceneTree
## Exercise the flight controller in isolation, without combat or rendering.
const Sector = preload("res://src/sim/sector.gd")


func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 438521
	var reached := 0
	var detours := 0
	var rejected := 0
	for i in 230:
		var fast := i % 4 < 2
		var s := Sector.new([true, true, not fast], 3 if fast else 0, 1 if fast else 0, i % 2)
		if fast:
			s.distribute(Sector.Power.FLIGHT)
		s.pin = Vector3(
			rng.randf_range(-728., 713.), rng.randf_range(-68., 99.), rng.randf_range(-20., 1098.)
		)
		s.guide_to(Sector.NodeId.PIN)
		if not s.pin_available(s.pin):
			assert(s.location != Sector.NodeId.PIN and not s.guidance)
			rejected += 1
			continue
		assert(s.guidance and s.location == Sector.NodeId.PIN)
		if s.navigator.via:
			detours += 1
		# A short trip around a station should never send us across the map.
		var origin := s.player
		var length := 0.
		for bend in s.navigator.bends:
			length += origin.distance_to(bend)
			origin = bend
		length += origin.distance_to(s.pin)
		assert(length < s.player.distance_to(s.pin) * 1.55, "Long detour on route %d" % i)
		var cmd := Sector.Controls.new()
		for tick in 3000:
			s.fly(cmd)
			if not s.guidance:
				break
		assert(not s.guidance and s.scraped == 0, "Collision or timeout on route %d" % i)
		assert(s.player.distance_to(s.pin) < 10. and s.motion.length() <= Sector.DOCK_SPEED)
		reached += 1
	assert(reached > 200 and detours > 80 and rejected > 0)
	print(
		(
			"%d custom destinations reached, %d detours, %d obstructed endpoints rejected"
			% [reached, detours, rejected]
		)
	)
	quit()
