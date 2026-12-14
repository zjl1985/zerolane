extends SceneTree

func _initialize() -> void:
	call_deferred("check_dock")

func check_dock() -> void:
	var dock := preload("res://src/view/dock.gd").new()
	dock.ledger.path="user://isolated-%s.json"%Time.get_ticks_usec()
	root.add_child(dock)
	var seen := {}
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	for i in [-1,0,1,0,2,0,1,0]:
		if i>=0:
			click.position = Vector2(1100,240+i*95)
			dock._input(click)
		seen[str(dock.config)] = true
		if dock.ship.get_child_count() == 0:
			quit(1)
			return
	click.position = Vector2(1100,700)
	dock._input(click)
	print("Dock configurations: ",seen.size())
	quit(0 if seen.size()==8 and dock.config==[true,true,true] else 1)
