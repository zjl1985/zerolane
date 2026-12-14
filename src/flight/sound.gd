extends AudioStreamPlayer

# A one-second loop of low turbine harmonics and filtered exhaust.
func _ready() -> void:
	if DisplayServer.get_name()=="headless" or "--shots" in OS.get_cmdline_user_args(): return
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=24000
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=24000
	var data := PackedByteArray()
	data.resize(48000)
	var rng := RandomNumberGenerator.new()
	rng.seed=11
	var rumble := 0.0
	for i in 24000:
		var t := TAU*i/24000
		rumble=lerpf(rumble,rng.randf_range(-1,1),.073)
		data.encode_s16(i*2,int(4250*sin(49*t)+2200*sin(98*t)+960*sin(147*t)+440*sin(247*t)+9500*rumble))
	wav.data=data
	stream=wav
	volume_db=-17
	play()
