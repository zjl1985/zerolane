extends SceneTree

const Pilot = preload("res://src/flight/pilot.gd")

func _initialize() -> void:
	var p := Pilot.new()
	var dt := 1.0/60
	p.step(dt,Vector2.ZERO,0,false)
	if p.pos!=Vector3.ZERO:
		quit(1)
		return
	for i in 300:
		p.step(dt,Vector2.ZERO,1,false)
	if p.speed!=p.limit or p.next!=1:
		quit(1)
		return
	for i in 130:
		p.step(dt,Vector2.ZERO,0,true)
	if p.speed!=0:
		quit(1)
		return
	for limit in [30,44,48,62]:
		for agility in [.65,1.0,1.4]:
			p=Pilot.new()
			p.limit=limit
			p.agility=agility
			for i in 1200:
				p.step(dt,p.guidance(),1,false)
				if p.next==3: break
			if p.next!=3:
				printerr("Route failed ",limit," ",agility)
				quit(1)
				return
	print("Acceleration, braking and 12 route trials passed")
	quit()
