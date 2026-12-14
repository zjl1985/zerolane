extends RefCounted

## A fixed set of ordinary controller inputs, for smoke tests and movie recording.
const Escort = preload("res://src/sim/escort.gd")
var stick := Vector2.ZERO
var target := -1
var trigger := false
var deflect := false


func controls(run: Escort) -> void:
	var t := run.elapsed
	var z := run.route_time
	var dest := Vector2(6.5 * sin(t * 1.14), 3.17 * sin(t * 1.59))
	for i in run.CACHES.size():
		var cache: Vector3 = run.CACHES[i]
		if z < cache.z - 3.81 or z > cache.z + .41:
			continue
		dest = Vector2(cache.x, cache.y)
		break
	stick = ((dest - Vector2(run.player.x, run.player.y)) * .32 - run.velocity * .022).limit_length()
	var foe := run.contact(target)
	if not foe or foe.barrier:
		target = run.priority()
		foe = run.contact(target)
	trigger = foe and foe.age > .89 and not run.overheated and fmod(t, 4.95) < 3.87
	deflect = false
	for shot in run.pulses:
		if shot.hostile and shot.ttl < .37 and (shot.target == 1 or shot.heavy):
			deflect = true
