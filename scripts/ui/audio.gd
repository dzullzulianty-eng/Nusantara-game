extends Node
const S = preload("res://scripts/settings.gd")
var game := {}
var players := {}
var cool := {}
var wait := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Musik", "Efek"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	for n in ["musik","alam","warga","bangun","tempur","kapal","klik"]:
		var path := "res://audio/%s.ogg" % ("tenang" if n == "musik" else n)
		if not ResourceLoader.exists(path):
			continue
		var a := AudioStreamPlayer.new()
		var stream: AudioStream = load(path)
		a.bus = "Musik" if n == "musik" else "Efek"
		if n in ["musik", "alam"]:
			if stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = true
			elif stream is AudioStreamWAV:
				(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			a.autoplay = true
		a.stream = stream
		add_child(a)
		players[n] = a
	S.load_file()
	S.apply(get_tree())
	get_tree().node_added.connect(_hook)

func _hook(n: Node) -> void:
	if n is BaseButton:
		n.pressed.connect(play.bind("klik"))

func play(n: String, gap := 0.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if players.has(n) and now >= cool.get(n, 0.0):
		cool[n] = now + gap
		players[n].play()

func _process(d: float) -> void:
	wait -= d
	if wait > 0.0 or game.is_empty() or get_tree().paused:
		return
	wait = 0.3
	if game.eco.units.any(func(u): return u.state == "Bekerja"):
		play("bangun", 1.1)
	if randf() < 0.05:
		play("warga", 6.0)
	for s in game.army.list:
		if s.type != "bangunan":
			if s.swing > 0.0:
				play("tempur", 0.5)
			if s.ship() and s.order != "idle":
				play("kapal", 2.0)
