extends SceneTree
const Sector = preload("res://src/sim/sector.gd")
const Ledger = preload("res://src/sim/ledger.gd")
const MODULES := [true, true, true]


func _initialize() -> void:
	freedom()
	custom_navigation()
	settings()
	damage_and_cover()
	mixed_trade()
	for port in 2:
		for frame in 2:
			travel(port, frame)
	for slot in 3:
		expedition(slot)
	print(
		"Sector flight, power profiles, damage, cover, 4 salvage trips, 3 full campaigns and payment retry passed"
	)
	quit()


func freedom() -> void:
	var s := Sector.new()
	var cmd := Sector.Controls.new()
	cmd.brake = true
	cmd.steer = Vector2.RIGHT
	for i in 131:
		s.advance(cmd)
	assert(s.orientation.z.z < -.95)
	cmd.steer = Vector2(0., 1.)
	for i in 64:
		s.advance(cmd)
	assert(s.orientation.z.y > .965)
	cmd.steer = Vector2.ZERO
	cmd.brake = false
	cmd.throttle = 1.
	cmd.roll = .78
	for i in 250:
		s.advance(cmd)
	assert(s.player.y > 120. and absf(s.orientation.determinant() - 1.) < .0001)
	assert(is_equal_approx(s.speed, s.cruise) and s.motion.is_finite())
	cmd.throttle = 0.
	cmd.boost = true
	for i in 60:
		s.advance(cmd)
	assert(s.speed > s.cruise and s.boost < Sector.BOOST_MAX)
	s.guide_to(Sector.NodeId.RELAY)
	s.advance(cmd)
	assert(not s.guidance)
	cmd.boost = false
	cmd.roll = 0.
	cmd.brake = true
	for i in 420:
		s.advance(cmd)
	assert(s.speed == 0. and s.boost == Sector.BOOST_MAX)
	assert(s.contacts.size() == 8 and not s.ended() and s.bounty == 0)
	# The major outposts are persistent. Leaving the fighting area ends pursuit.
	s.player = Sector.LOCATIONS[Sector.NodeId.RELAY]
	s.advance(cmd)
	assert(s.engaged.has(Sector.NodeId.RELAY))
	s.player = Vector3(0., 560., 0.)
	s.advance(cmd)
	assert(s.engaged.is_empty())


func custom_navigation() -> void:
	var s := Sector.new()
	s.guide_to(Sector.NodeId.PIN)
	assert(not s.guidance and s.location == Sector.NodeId.RELAY)
	var rock := s.rocks[0]
	assert(not s.pin_available(Vector3(rock.x, rock.y, rock.z)))
	# The direct path crosses the station. Guidance should take the ship
	# around its ring and bring it to a stop at the chosen altitude.
	s.pin = Vector3(-304., 20., 90.)
	s.guide_to(Sector.NodeId.PIN)
	assert(s.guidance and s.navigator.via)
	var cmd := Sector.Controls.new()
	for i in 1200:
		s.advance(cmd)
		if not s.guidance:
			break
	assert(not s.guidance and s.scraped == 0 and s.player.distance_to(s.pin) < 10.)
	assert(s.motion.length() <= Sector.DOCK_SPEED and s.hull == 100)
	assert(s.payout() == 0 and not s.can_dock() and not s.ended())


func settings() -> void:
	var s := Sector.new()
	var stock := s.cruise
	s.shield = 0.
	s.distribute(Sector.Power.ATTACK)
	s.fire(-1, Vector3.BACK * 90.)
	assert(is_equal_approx(s.heat, Sector.Arsenal.VOLUMES[0] * .7))
	for i in 60:
		s.update_systems(true)
	assert(s.shield == 0.)
	s.distribute(Sector.Power.DEFENSE)
	s.parry()
	for i in 60:
		s.update_systems(false)
	assert(is_equal_approx(s.shield, 6.2 * 1.8) and is_equal_approx(s.cooldown, s.cooldown_max - 1.4))
	assert(s.cruise == stock * .75)
	s.distribute(Sector.Power.FLIGHT)
	assert(s.cruise == stock * 1.25)
	s.distribute(Sector.Power.BALANCED)
	assert(s.cruise == stock and s.thermal_gain == 1. and s.guard_rate == 1.)


func damage_and_cover() -> void:
	var s := Sector.new()
	var cmd := Sector.Controls.new()
	var rock := s.rocks[0]
	var origin := Vector3(rock.x, rock.y, rock.z)
	var a := origin - Vector3.BACK * (rock.w + 24.)
	var b := origin + Vector3.BACK * (rock.w + 24.)
	assert(not s.clear_path(a, b))
	s.player = a
	s.initialise_rack([1, 1, 1], 1)
	s.contacts[0].pos = b
	s.fire(1, b)
	assert(s.hits == 0 and s.arcs[0].end.distance_to(a) < 27.)
	s.player = origin - Vector3.BACK * (rock.w + 2.52)
	s.motion = Vector3.BACK * 42.
	s.speed = 42.
	s.advance(cmd)
	assert(s.scraped == 1 and s.shield < s.max_shield and not s.blocked_at(s.player))
	var lost := Sector.new()
	lost.guide_to(Sector.NodeId.RIFT)
	for i in 2550:
		lost.advance(cmd)
		if lost.ended():
			break
	assert(lost.phase == Sector.Phase.LOST and lost.payout() == 0)
	var book := Ledger.new()
	assert(not book.dock_sector(lost, MODULES))
	assert(book.credits == 2400)


func travel(port: int, frame: int) -> void:
	var s := Sector.new([true, true, frame == 0], frame * 3, frame, port)
	var cmd := Sector.Controls.new()
	cmd.dock = true
	s.advance(cmd)
	assert(not s.ended())
	cmd.dock = false
	s.guide_to(Sector.NodeId.WRECK)
	for i in 1900:
		s.advance(cmd)
		if s.caches == 4:
			break
	assert(s.caches == 4 and s.fired == 0 and s.hull == 100 and s.kills == 0 and s.scraped == 0)
	s.guide_to(1 - port)
	for i in 1800:
		cmd.dock = s.can_dock()
		s.advance(cmd)
		if s.ended():
			break
	assert(s.landed == 1 - port and s.payout() == Sector.WRECK_PRICE * 4 and s.scraped == 0)


func expedition(slot: int) -> void:
	# Supply input only. Never change a transform, HP or the encounter state.
	var s := Sector.new()
	s.initialise_rack([1, 1, 1], slot)
	for site in [
		Sector.NodeId.RELAY, Sector.NodeId.RIFT, Sector.NodeId.CROWN, Sector.NodeId.WRECK, Sector.NodeId.CAPE
	]:
		var cmd := Sector.Controls.new()
		s.guide_to(site)
		for i in 3200:
			var foe := s.contact(s.lock_id)
			cmd.tracking = foe != null and s.areas[foe.id] == site and s.player.distance_to(foe.pos) < 275.
			cmd.lateral = cos(i * .028) if cmd.tracking and foe.pos.distance_to(s.player) < 146. else 0.
			cmd.guard = false
			for p in s.pulses:
				if p.hostile and s.imminent(p) and p.pos.distance_to(s.player) < 24.:
					cmd.guard = true
			cmd.dock = s.can_dock() and site == Sector.NodeId.CAPE
			s.advance(cmd)
			if s.ended() or (site >= 2 and s.remaining(site) == 0):
				break
		assert(s.remaining(site) == 0 and s.hull > 0 and s.scraped == 0)
	assert(s.kills == 8 and s.landed == 1 and s.caches >= 4)
	assert(s.payout() == s.bounty + s.recovered and s.bounty == 2525)
	assert(s.payout() >= 3225 and s.elapsed < 130.)
	var record := s.ticks
	s.advance(Sector.Controls.new())
	assert(s.ticks == record)
	var book := Ledger.new()
	book.path = "user://nonexistent-ledger-folder/sector.json"
	assert(not book.dock_sector(s, MODULES))
	assert(book.credits == 2400 and not s.accepted and book.patrols == 0 and book.port == 0)
	book.path = "user://sector-%d.json" % Time.get_ticks_usec()
	assert(not book.deliver(s, MODULES))
	assert(book.dock_sector(s, MODULES) and not book.dock_sector(s, MODULES))
	var saved := Ledger.new()
	saved.path = book.path
	assert(saved.restore() and saved.credits == 2400 + s.payout() and saved.port == 1)
	assert(saved.patrols == 1 and saved.best_sector == s.payout() and saved.takedowns == 8)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(book.path))
	print(
		(
			"Full sortie %d   %.1f s   %d CR   %d hits / %d shots"
			% [slot, s.elapsed, s.payout(), s.hits, s.fired]
		)
	)


func mixed_trade() -> void:
	var book := Ledger.new()
	var path := "user://sector-freight-%d.json" % Time.get_ticks_usec()
	book.path = path
	assert(book.load_order(2, MODULES) == "")
	var prepaid := book.credits
	var margin := book.profit(2)
	assert(prepaid == 540 and book.quantity() == 30)
	var flight := Sector.new()
	book.manifest(flight)
	assert(flight.location == Sector.NodeId.CAPE and flight.order == 2)
	var cmd := Sector.Controls.new()
	cmd.brake = true
	for i in 65:
		flight.advance(cmd)
	cmd.dock = true
	flight.advance(cmd)
	assert(flight.can_dock() and flight.phase == Sector.Phase.CLEARED and not flight.delivered())
	assert(book.dock_sector(flight, MODULES) and book.order == 2 and book.credits == prepaid)
	var tour := Sector.new()
	book.manifest(tour)
	cmd = Sector.Controls.new()
	tour.guide_to(Sector.NodeId.WRECK)
	for i in 2000:
		tour.advance(cmd)
		if tour.caches == 4:
			break
	tour.guide_to(Sector.NodeId.CAPE)
	for i in 1800:
		cmd.dock = tour.can_dock()
		tour.advance(cmd)
		if tour.ended():
			break
	assert(tour.delivered() and tour.caches == 4 and tour.payout() == margin + 700)
	book.path = "user://nonexistent-ledger-folder/freight.json"
	assert(not book.dock_sector(tour, MODULES))
	assert(book.order == 2 and book.trips == 0 and book.credits == prepaid and book.port == 0)
	assert(not tour.accepted and book.patrols == 1 and book.best_sector == 0)
	book.path = path
	assert(not book.dock_sector(tour, [true, true, false]))
	assert(book.dock_sector(tour, MODULES) and not book.dock_sector(tour, MODULES))
	assert(book.credits == 2400 + margin + 700 and book.trips == 1 and book.order == -1)
	var loaded := Ledger.new()
	loaded.path = path
	assert(loaded.restore() and loaded.credits == book.credits and loaded.patrols == 2 and loaded.port == 1)
	# One initial 30 t order with salvage is enough to buy the other ship.
	assert(loaded.credits == 4120 and loaded.change_ship(MODULES).is_empty())
	assert(loaded.credits == 1120 and loaded.frame == 1 and loaded.order == -1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
