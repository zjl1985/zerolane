extends SceneTree

const Ledger = preload("res://src/sim/ledger.gd")
const Pilot = preload("res://src/flight/pilot.gd")

func _initialize() -> void:
	var logbook := Ledger.new()
	logbook.path="user://test-%s.json"%Time.get_ticks_usec()
	var initial := logbook.credits
	assert(not logbook.load_order(2,[true,true,false]).is_empty())
	assert(logbook.credits==initial and logbook.order==-1)
	for i in 12:
		var module := [bool(i%2),true,true]
		var gain := logbook.profit(i%3)
		assert(logbook.load_order(i%3,module)=="")
		assert(logbook.load_order(0,module)!="")
		var reload := Ledger.new()
		reload.path=logbook.path
		assert(reload.restore() and reload.order==i%3 and reload.equipment==module)
		assert(reload.settle(true) and not reload.settle(true))
		initial+=gain
		assert(logbook.restore() and logbook.port==(i+1)%2 and logbook.credits==initial and logbook.trips==i+1)
	assert(logbook.load_order(0,[false,false,false])=="")
	assert(logbook.settle(false) and logbook.credits==initial)
	assert(logbook.upgrade([true,true,true]).contains("成功"))
	assert(logbook.restore() and logbook.drive_level==1 and logbook.credits==initial-2700)
	var vehicle := Pilot.new()
	vehicle.speed=10
	assert(vehicle.hit_rock([Vector4(0,0,2,4)]) and vehicle.speed==0)
	assert(not vehicle.hit_rock([Vector4(0,0,2,4)]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(logbook.path))
	for origin in 2:
		for speed in [30,44,48,62,74]:
			for agility in [.65,1.0,1.4]:
				var p := Pilot.new()
				p.route(origin)
				p.limit=speed
				p.agility=agility
				assert(not p.can_dock())
				for i in 2100:
					p.assist(1.0/60)
				if not p.can_dock():
					printerr(origin," ",speed," ",agility," ",p.pos," ",p.speed)
					quit(1)
					return
	var missed := Pilot.new()
	missed.route(0)
	missed.pos=Vector3(22,0,98)
	for i in 2400: missed.assist(1.0/60)
	assert(missed.can_dock())
	print("12 saved deliveries, refund and 30 docking approaches passed")
	quit()
