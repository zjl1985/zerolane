extends SceneTree
## Run with a graphics context. The game controller and the recording controller
## share the same 60 Hz simulation. This harness only skips intermediate draws.
const Dock = preload("res://src/view/dock.gd")
var home := Dock.new()


func _initialize() -> void:
	call_deferred("photos")


func snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_jpg("res://build/" + label + ".jpg", .969)
	assert(result == OK)
	print("Saved ", label)


func photos() -> void:
	home.replay = false
	home.ledger.path = "user://stills-%s.json" % Time.get_ticks_usec()
	root.add_child(home)
	home.set_physics_process(false)
	await snap("dock")
	home.select(home.Page.SHIPS)
	await snap("market")
	home.select(home.Page.CONTRACT)
	home.replay = true
	home.escort()
	var job := home.mission
	job.set_physics_process(false)
	job.set_process(false)
	var extra := "low-" if home.low else ""
	var stamps := [
		1.81,
		4.53,
		7.842,
		8.64,
		10.06,
		14.63,
		21.6,
		25.31,
		26.82,
		38.4,
		41.04,
		44.52,
		47.7,
		58.88,
		61.21,
		63.74,
		66.53,
		69.95,
		77.2,
		79.62,
		82.41,
		86.4,
		89.94,
		91.16
	]
	for stamp in stamps:
		var tick := roundi(stamp * 60.)
		while job.run.ticks < tick and not job.run.ended():
			job.simulate()
		if job.run.ended():
			for i in 33:
				job.simulate()
		job._process(.016)
		await snap("escort-" + extra + ("%04d" % roundi(stamp * 10.)))
	assert(job.run.kills == 17 and not job.run.accepted)
	assert(not FileAccess.file_exists(home.ledger.path))
	home.return_to_port()
	await process_frame
	quit()
