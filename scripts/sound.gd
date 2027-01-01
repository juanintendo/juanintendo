extends Node

const FILES := ["sierra", "fundicion", "sal", "lunar", "cola", "rails"]
var samples := {}
var channels: Array[AudioStreamPlayer] = []
var slot := 0
var music := AudioStreamPlayer.new()
var muted := false
var playing := -1
var envelope := PackedByteArray()

func kick() -> float:
	if muted or not music.playing or envelope.is_empty(): return 0
	var frame := int(music.get_playback_position()*60)
	return float(envelope[clampi(frame,0,envelope.size()-1)])/255.

const FX := ["click","fruit","tick","go","jump","spring","counter","trick","land",
	"crash","boost","jet","return","slow","finish","sonic"]
var layers := {}
var last := {}
var audio_time := 0.
var peak := false
var running := false

func _ready():
	# One shared safety ceiling for music, continuous noise and simultaneous impacts.
	if AudioServer.get_bus_effect_count(0)==0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.5
		AudioServer.add_bus_effect(0,limiter)
	for i in 12:
		var channel := AudioStreamPlayer.new()
		add_child(channel)
		channels.append(channel)
	add_child(music)
	music.volume_db = -6
	for id in FX:
		samples[id] = load("res://effects/"+id+".wav")
	for id in ["wind","road","rail"]:
		var voice := AudioStreamPlayer.new()
		voice.stream = load("res://effects/"+id+".wav")
		voice.volume_db = -80
		add_child(voice)
		layers[id] = voice

func play(id: String):
	if muted or not samples.has(id): return
	# Collapse coincident local events into one impact.
	if audio_time-last.get(id,-1.)<.059: return
	last[id] = audio_time
	var voice: AudioStreamPlayer = channels[slot]
	voice.stream = samples[id]
	voice.pitch_scale = randf_range(.96,1.04) if id in ["jet","land","trick","jump","fruit"] else 1.
	voice.volume_db = -3. if id in ["jet","boost","land"] else -1.
	voice.play()
	slot = (slot+1)%channels.size()

var power := 0.
var wheel := false
var twist := false

func mix_drive(dt: float, speed: float, grounded: bool, on_rail: bool):
	audio_time += dt
	power = clampf(speed,0.,1.)
	wheel = grounded
	twist = on_rail and grounded
	if power>=.999 and not peak: play("sonic")
	peak = power>=.999 or (peak and power>.92)

# Update the three continuous voices once per picture, even on physics catch-up.
func _process(dt: float):
	if muted or power<=0:
		if running:
			for voice in layers.values(): voice.stop()
		running = false
		return
	if not running:
		for voice in layers.values():
			voice.volume_db = -80
			voice.play()
		running = true
	layer("wind",.31*power*power,.76+.55*power,dt)
	layer("road",.27*power if wheel else 0.,.48+1.12*power,dt)
	layer("rail",.34 if twist else 0.,.88+.67*power+.09*sin(audio_time*17),dt)

func layer(id: String, level: float, pitch: float, dt: float):
	var voice: AudioStreamPlayer = layers[id]
	voice.pitch_scale = pitch
	var amp := lerpf(db_to_linear(voice.volume_db),level,1.-exp(-16*dt))
	voice.volume_db = linear_to_db(maxf(.0001,amp))

func toggle():
	muted = not muted
	music.volume_db = -80 if muted else -6
	if muted:
		for voice in channels: voice.stop()
		mix_drive(0,0,false,false)
	else: play("click")

var notice_time := 0.0
var notice := ""

func announce(text: String):
	notice_time = 3.0
	notice = text

func decode(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"ogg": return AudioStreamOggVorbis.load_from_file(path)
		"mp3": return AudioStreamMP3.load_from_file(path)
	return null

func start_music(stream: AudioStream):
	envelope.clear()
	stream.set("loop",true)
	music.stream = stream
	music.play()
	music.volume_db = -80 if muted else -6

func import_song(path: String, stage: int):
	var ext := path.get_extension().to_lower()
	if ext not in ["mp3","ogg"]:
		announce("USA MP3 U OGG VORBIS")
		return
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() > 32000000:
		announce("NO SE PUDO LEER. MÁXIMO 32 MB.")
		return
	var stream := decode(path)
	if not stream or stream.get_length() <= 0:
		announce("AUDIO NO VÁLIDO")
		return
	start_music(stream)
	var dest: String = "user://"+FILES[stage]+"."
	var out := FileAccess.open(dest+ext,FileAccess.WRITE)
	if not out:
		announce("TEMA ACTIVO SOLO EN ESTA SESIÓN")
		return
	out.store_buffer(file.get_buffer(file.get_length()))
	out.close()
	var other := dest+("mp3" if ext=="ogg" else "ogg")
	if FileAccess.file_exists(other):
		DirAccess.remove_absolute(other)
	announce("TEMA CARGADO   /   M PARA ACTIVAR" if muted else "TEMA CARGADO   /   "+FILES[stage].to_upper())

func song(stage: int):
	if playing == stage:
		return
	notice_time = 0
	envelope.clear()
	music.stop()
	music.stream = null
	playing = stage
	var dirs := ["user://"]
	if not OS.has_feature("web"):
		dirs.append(OS.get_executable_path().get_base_dir().path_join("audio"))
	for folder in dirs:
		for ext in ["ogg","mp3"]:
			var path: String = folder.path_join("%s.%s" % [FILES[stage],ext])
			if FileAccess.file_exists(path):
				var stream := decode(path)
				if stream:
					start_music(stream)
					return
	var soundtrack: String = FILES[stage if stage>=4 else stage%2]
	for ext in ["ogg","mp3"]:
		var rel := "res://audio/%s.%s" % [soundtrack,ext]
		if ResourceLoader.exists(rel):
			start_music(load(rel))
			var data := "res://audio/%s.pulse" % soundtrack
			if FileAccess.file_exists(data):
				envelope = FileAccess.get_file_as_bytes(data)
			return


# Start on GO. The visual transport follows race time, never an input device.
func cue_grid(stage: int):
	song(stage)
	if not music.stream: return
	if stage>=4: music.stop()
	else: music.seek(0)

func sync_grid(seconds: float, frozen: bool):
	if playing<4 or not music.stream: return
	if frozen:
		music.stream_paused = true
		return
	music.stream_paused = false
	var expected := fposmod(seconds,music.stream.get_length())
	if not music.playing: music.play(expected)
	elif absf(music.get_playback_position()-expected)>.18: music.seek(expected)

func leave_grid():
	if playing<4 or not music.stream: return
	music.stream_paused = false
	if not music.playing: music.play()
