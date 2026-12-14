extends RefCounted
## Reproducible input for playtests, native screenshots and the continuous
## 18-second clip. Use the same switches and controls as the player.
const Sector = preload("res://src/sim/sector.gd")
const MODULES := [true, true, false]
const RANKS := [1, 2, 2]
const FRAME := 1
const LEVEL := 1
var departed := -1
var changed := false
var heavy := false


func controls(run: Sector) -> Sector.Controls:
	var cmd := Sector.Controls.new()
	var tick := run.ticks
	if run.kills < 2:
		if tick < 149:
			cmd.throttle = 1.
			cmd.lateral = .5 * sin(tick * .039)
		else:
			cmd.tracking = true
			cmd.lateral = .76 * sin((tick - 121.) * .03)
			if tick == 195:
				cmd.guard = true
			if tick == 228:
				run.select_weapon(2)
	else:
		if departed < 0:
			departed = tick
			run.guide_to(Sector.NodeId.RIFT)
			run.distribute(Sector.Power.FLIGHT)
		var foe := run.contact(run.lock_id)
		if foe and run.player.distance_to(foe.pos) < 190.:
			if not changed:
				changed = true
				run.distribute(Sector.Power.ATTACK)
				run.select_weapon(1)
			cmd.tracking = true
			cmd.lateral = .93 * sin(tick * .029)
			if not heavy and run.kills >= 4:
				heavy = true
				run.select_weapon(2)
			for p in run.pulses:
				if p.hostile and run.imminent(p) and p.pos.distance_to(run.player) < 38.:
					cmd.guard = true
	return cmd
