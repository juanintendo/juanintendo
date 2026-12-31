extends Node

const FILES := ["sierra", "fundicion", "sal", "lunar"]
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

func _ready():
	for i in 8:
		var channel := AudioStreamPlayer.new()
		add_child(channel)
		channels.append(channel)
	add_child(music)
	music.volume_db = -5
	# Short, non-musical cues. No backing track is synthesized.
	cue("click", .07, 850, 370, .09)
	cue("fruit", .18, 660, 1770, .04)
	cue("tick", .12, 550, 525, .02)
	cue("go", .30, 980, 1020, .04)
	cue("jump", .14, 220, 840, .13)
	cue("spring", .24, 145, 1280, .09)
	cue("counter",.34,290,1880,.24)
	cue("trick", .095, 740, 1520, .18)
	cue("land", .09, 168, 45, .55)
	cue("crash", .31, 155, 32, .94)
	cue("boost", .39, 78, 620, .43)
	cue("jet", .48, 120, 1440, .35)
	cue("return", .23, 365, 1010, .12)
	cue("slow", .32, 500, 60, .34)
	cue("finish", .55, 295, 1540, .19)

func cue(id: String, secs: float, start: float, end: float, noise: float):
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var count := int(secs * wav.mix_rate)
	var data := PackedByteArray()
	data.resize(count*2)
	var phase := 0.0
	for i in count:
		var t := float(i)/count
		phase += lerpf(start,end,t)*TAU/wav.mix_rate
		var wave := lerpf(sin(phase) + .21*sin(phase*2),randf_range(-1,1),noise)
		data.encode_s16(i*2, int(wave*minf(1, t*42)*(1-t)*8700))
	wav.data = data
	samples[id] = wav

func play(id: String):
	if muted:
		return
	channels[slot].stream = samples[id]
	channels[slot].play()
	slot = (slot+1)%channels.size()

func toggle():
	muted = not muted
	music.stream_paused = muted
	if not muted:
		play("click")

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
	music.stream_paused = muted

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
	var soundtrack: String = FILES[stage%2]
	for ext in ["ogg","mp3"]:
		var rel := "res://audio/%s.%s" % [soundtrack,ext]
		if ResourceLoader.exists(rel):
			start_music(load(rel))
			var data := "res://audio/%s.pulse" % soundtrack
			if FileAccess.file_exists(data):
				envelope = FileAccess.get_file_as_bytes(data)
			return
