extends SceneTree

const Escort = preload("res://src/sim/escort.gd")
const Checkride = preload("res://src/mission/checkride.gd")
const Arsenal = preload("res://src/sim/arsenal.gd")
const Ledger = preload("res://src/sim/ledger.gd")
const MODULES := [true, true, true]


func _initialize() -> void:
	for slot in 3:
		for rank in [1, 2, 3]:
			check_escort(slot, rank)
			var model := shot_test(slot, rank)
			var first := model.contacts[0]
			var second := model.contacts[1]
			var base := Arsenal.strength(slot, rank)
			assert(first.hp == 100 - base)
			assert(second.hp == (100 if slot == 0 else 100 - ceili(base * .5)))
			assert(model.contacts[2].hp == 100)
			assert(model.fired == 1 and model.hits == 1)
			assert(model.heat == Arsenal.VOLUMES[slot])
		check_rate(slot)
	var prism := shot_test(1, 2, 8)
	assert(prism.contacts[0].ward == 0 and prism.contacts[0].hp == 98)
	assert(shot_test(0, 3, 8).contacts[0].ward == 4)
	assert(shot_test(2, 1, 8).contacts[0].hp == 93)
	var far := shot_test(1, 1, 0, 167.)
	assert(far.contacts[0].hp == 100 and far.hits == 0)
	var protected := shot_test(2, 3, 0, 65., true)
	assert(protected.hits == 0 and protected.contacts[1].hp == 100)
	var blocked := Escort.new()
	blocked.initialise_rack([1, 0, 1], 2)
	assert(not blocked.select_weapon(1))
	blocked.rack.cycle()
	assert(blocked.rack.selected == 0)
	blocked.rack.cycle(-1)
	assert(blocked.rack.selected == 2)
	blocked.fire(-1, Vector3.BACK * 20.)
	assert(blocked.select_weapon(0))
	blocked.fire(-1, Vector3.BACK * 20.)
	assert(blocked.fired == 1 and blocked.pulses[0].kind == 2)
	check_save()
	print("9 escort loadouts, shields, chaining, area, range, heat, swaps and purchase rollback passed")
	quit()


# Each unlocked weapon must remain viable for a full trip even without swapping.
func check_escort(slot: int, rank: int) -> void:
	var s := Escort.new(MODULES)
	s.initialise_rack([rank, rank, rank], slot)
	var pilot := Checkride.new()
	while not s.ended() and s.ticks < 7200:
		pilot.controls(s)
		s.step(pilot.stick, pilot.trigger, pilot.target, pilot.deflect)
	assert(s.phase == Escort.Phase.CLEARED and s.kills == 17)
	assert(s.rack.selected == slot and s.fired >= s.hits and s.hits > 0)


func shot_test(kind: int, level: int, ward: int = 0, z: float = 65., barrier: bool = false) -> Escort:
	var s := Escort.new()
	s.initialise_rack([level, level, level], kind)
	for i in 3:
		var foe := Escort.Contact.new(i + 1)
		foe.hp = 100
		foe.maximum = 100
		foe.pos = Vector3([0., 19., 40.][i], 0, z)
		if i == 0:
			foe.ward = ward
			foe.barrier = barrier
		s.contacts.append(foe)
	s.fire(1, s.contacts[0].pos)
	for frame in 125:
		s.projectiles()
	assert(s.pulses.is_empty())
	return s


func check_rate(slot: int) -> void:
	var s := Escort.new()
	s.initialise_rack([1, 1, 1], slot)
	var before := -1
	for t in 360:
		s.update_systems(true)
		var n := s.fired
		s.fire(-1, Vector3.BACK * 100.)
		if s.fired != n:
			if before >= 0:
				assert(t - before == Arsenal.INTERVALS[slot])
			before = t
		if s.overheated:
			break
	assert(s.overheated and s.fired == ceili(1. / Arsenal.VOLUMES[slot]))
	var count := s.fired
	s.rack.cycle()
	for t in 88:
		s.update_systems(true)
		s.fire(-1, Vector3.BACK * 100.)
	assert(s.fired == count and s.overheated)
	for t in 16:
		s.update_systems(false)
	assert(not s.overheated and s.heat <= .06)


func check_save() -> void:
	var book := Ledger.new()
	book.path = "user://arsenal-%d.json" % Time.get_ticks_usec()
	assert(book.fit(1, false, MODULES) == "")
	assert(book.credits == 1450 and book.weapon == 1 and book.ranks == [1, 1, 0])
	assert(book.fit(2, false, MODULES) != "" and book.credits == 1450)
	book.credits = 18000
	assert(book.fit(1, true, MODULES) == "" and book.fit(1, true, MODULES) == "")
	assert(book.fit(1, true, MODULES) != "" and book.ranks[1] == 3)
	assert(book.fit(2, false, MODULES) == "" and book.fit(0, false, MODULES) == "")
	assert(book.credits == 11750 and book.weapon == 0)
	var restored := Ledger.new()
	restored.path = book.path
	assert(restored.restore() and restored.ranks == [1, 3, 1] and restored.credits == 11750)
	var json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(book.path))
	for values in [[0, 1, 1], [1, -1, 0], [1, 2.1, 0], [1, 4, 0], [1, true, 0], [1], null, {}]:
		json.ranks = values
		var file := FileAccess.open(book.path, FileAccess.WRITE)
		file.store_string(JSON.stringify(json))
		file.close()
		assert(not restored.restore() and restored.ranks == [1, 3, 1])
	json.ranks = [1, 0, 0]
	json.weapon = 1
	var file := FileAccess.open(book.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(json))
	file.close()
	assert(not restored.restore())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(book.path))
	book.path = "user://test-absent-folder/arsenal.json"
	assert(book.fit(2, true, [false, false, false]) != "")
	assert(book.fit(1, false, [false, false, false]) != "")
	assert(
		book.credits == 11750 and book.weapon == 0 and book.equipment == MODULES and book.ranks == [1, 3, 1]
	)
