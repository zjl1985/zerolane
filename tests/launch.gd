extends SceneTree

func _initialize() -> void:
	call_deferred("run_trial")

func run_trial() -> void:
	var dock := preload("res://src/view/dock.gd").new()
	dock.ledger.path="user://isolated-%s.json"%Time.get_ticks_usec()
	root.add_child(dock)
	await process_frame
	for i in 8:
		dock.config=[bool(i&1),bool(i&2),bool(i&4)]
		dock.refresh()
		var saved := dock.config.duplicate()
		var key := InputEventKey.new()
		key.pressed=true
		key.keycode=KEY_ENTER
		dock._input(key)
		if dock.flight==null or dock.flight.auto or not dock.flight.cam.current:
			quit(1)
			return
		dock.flight.pilot.speed=10
		await physics_frame
		await physics_frame
		if dock.flight.pilot.pos.z<=0:
			quit(1)
			return
		key.keycode=KEY_R
		dock._input(key)
		if dock.flight.pilot.pos!=Vector3.ZERO:
			quit(1)
			return
		key.keycode=KEY_ESCAPE
		dock._input(key)
		if dock.flight!=null or not dock.camera.current or dock.config!=saved or not dock.ship.visible:
			quit(1)
			return
		await process_frame
	print("8 launch, reset and hangar return checks passed")
	quit()
