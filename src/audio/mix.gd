extends Node

const Escort = preload("res://src/sim/escort.gd")
const DOCK = preload("res://art/audio/harbor.ogg")
const BATTLE = preload("res://art/audio/eclipse.ogg")
const SOUNDS := {
	"arc": preload("res://art/audio/arc.ogg"),
	"inbound": preload("res://art/audio/inbound.ogg"),
	"hit": preload("res://art/audio/spark.ogg"),
	"lost": preload("res://art/audio/lost.ogg"),
	"safe": preload("res://art/audio/safe.ogg"),
	"boom": preload("res://art/audio/rupture.ogg"),
	"damage": preload("res://art/audio/knock.ogg"),
	"shield": preload("res://art/audio/shield.ogg"),
	"supply": preload("res://art/audio/cache.ogg"),
	"alarm": preload("res://art/audio/warning.ogg"),
	"notify": preload("res://art/audio/radio.ogg"),
	"switch": preload("res://art/audio/select.ogg"),
	"hatch": preload("res://art/audio/hatch.ogg")
}
var music := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var radio := -1
var cooldown := 0.
var cursor := 0


func _ready() -> void:
	add_child(music)
	if DisplayServer.get_name() == "headless" or "--shots" in OS.get_cmdline_user_args():
		return
	for i in 12:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)


func score(combat: bool) -> void:
	if voices.is_empty():
		return
	music.stream = BATTLE if combat else DOCK
	music.volume_db = -10.5 if combat else -18.5
	music.play()
	radio = -1
	cooldown = 0.


func silence() -> void:
	music.stop()
	for voice in voices:
		voice.stop()


func hold(value: bool) -> void:
	music.stream_paused = value
	for voice in voices:
		if voice.playing:
			voice.stream_paused = value


func play(sound: String, db: float = -13., pitch: float = 1.) -> void:
	if voices.is_empty():
		return
	var voice := voices[cursor]
	cursor = (cursor + 1) % voices.size()
	voice.stream = SOUNDS[sound]
	voice.pitch_scale = pitch
	voice.volume_db = db
	voice.play()


func cues(run: Escort, comms: int) -> void:
	if voices.is_empty():
		return
	cooldown = maxf(0., cooldown - Escort.STEP)
	if radio != comms:
		radio = comms
		if comms >= 0:
			play("notify", -18.5)
	for e in run.events:
		match e.kind:
			Escort.Cue.FIRE:
				if e.value == 0:
					match run.rack.selected:
						Escort.Arsenal.Slot.PRISM:
							play("arc", -16., 1.55)
							play("shield", -23., 1.86)
						Escort.Arsenal.Slot.NOVA:
							play("arc", -11., .58)
							play("hatch", -15., .72)
						_:
							play("arc", -16.1, 1. + .033 * sin(run.fired * 13.))
				else:
					play("inbound", -12., .67 if e.value < 0 else 1.)
			Escort.Cue.HIT:
				play("hit", -23., 1. + .156 * sin(run.hits * 2.37))
			Escort.Cue.CRUSH:
				play("damage", -6.6, .78 if e.value < 0 else 1.)
			Escort.Cue.BLAST:
				if e.value == 0:
					play("boom", -14., 1.5)
					continue
				play("boom", -4.2 if e.value > 1 else -8., .71 if e.value > 1 else 1.)
			Escort.Cue.HEAT:
				play("alarm", -12.4, .75)
			Escort.Cue.SHIELD:
				play("shield", -6.2)
			Escort.Cue.RECOVER:
				play("supply", -9.)
			Escort.Cue.BARRIER:
				play("shield", -14.7, .77)
			Escort.Cue.EXIT:
				play("safe", -6.)
	for shot in run.pulses:
		if shot.hostile and run.imminent(shot) and cooldown <= 0. and run.guard <= 0.:
			play("alarm", -16.8)
			cooldown = 2.3
			break
	if run.ended():
		music.volume_db = -23.
		if run.phase == Escort.Phase.LOST:
			play("lost", -6.)
