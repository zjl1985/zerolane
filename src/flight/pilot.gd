extends RefCounted

# Five metres per scene unit. The ship faces local +Z.
const GATES := [Vector3(0,0,75), Vector3(42,11,224), Vector3(-19,-4,405)]
var pos := Vector3.ZERO
var yaw := 0.0
var elevation := 0.0
var bank := 0.0
var speed := 0.0
var elapsed := 0.0
var next := 0
var limit := 48.0
var agility := 1.0

func forward() -> Vector3:
	return Vector3(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))

func guidance() -> Vector2:
	if next==GATES.size():
		return Vector2(.38,.15)
	var delta:Vector3=GATES[next]-pos
	var heading := wrapf(atan2(delta.x,delta.z)-yaw,-PI,PI)
	return Vector2(heading,asin(delta.normalized().y)-elevation)*3.2

func step(dt:float, steering:Vector2, throttle:float, brake:bool) -> void:
	var turn := clampf(steering.x,-1,1)
	yaw+=turn*.77*agility*dt
	elevation=clampf(elevation+clampf(steering.y,-1,1)*.57*dt,-1.22,1.22)
	bank=lerpf(bank,turn*.87,1-exp(-4.0*dt))
	speed=move_toward(speed,0,dt*32) if brake else clampf(speed+dt*throttle*14,0,limit)
	pos+=forward()*dt*speed
	if next<GATES.size():
		elapsed+=dt
		var d:Vector3=pos-GATES[next]
		if absf(d.z)<.55 and Vector2(d.x,d.y).length()<13:
			next+=1
