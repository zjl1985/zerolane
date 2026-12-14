extends SceneTree

var dock := preload("res://src/view/dock.gd").new()

func _initialize() -> void:
	call_deferred("run")

func press(code:int) -> void:
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=code
	dock._input(key)

func capture(name:String) -> void:
	if not "--shots" in OS.get_cmdline_user_args(): return
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png("res://build/"+name+".png")
	assert(result==OK)

func run() -> void:
	dock.ledger=preload("res://src/sim/ledger.gd").new()
	dock.ledger.path="user://freight-test-%s.json"%Time.get_ticks_usec()
	root.add_child(dock)
	dock.config=[true,true,true]
	dock.selected=0
	dock.refresh()
	for route in 2:
		press(KEY_TAB)
		assert(dock.selected==1)
		press(KEY_T)
		assert(dock.ledger.quantity()==16)
		if route==0: await capture("contract")
		dock.toggle(2)
		assert(dock.config[2])
		press(KEY_ENTER)
		press(KEY_F)
		assert(dock.ledger.trips==route)
		var flight= dock.flight
		flight.set_physics_process(false)
		var event := InputEventKey.new()
		event.pressed=true
		event.keycode=KEY_G
		flight._input(event)
		for i in 1140:
			flight._physics_process(1.0/60)
			if route==0 and i in [84,250,432,788,1080]:
				await capture("approach"+str(i))
		assert(flight.pilot.can_dock())
		press(KEY_F)
		assert(dock.ledger.trips==route+1 and dock.flight==null)
		if route==0: await capture("outpost")
		await process_frame
	assert(dock.ledger.restore() and dock.ledger.port==0 and dock.ledger.credits>2400)
	await capture("settlement")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dock.ledger.path))
	print("Round trip passed, balance ",dock.ledger.credits)
	quit()
