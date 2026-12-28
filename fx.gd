extends CanvasLayer
# weather, sky, audio and graphics settings
var game
const WEATHER = ["Auto","Clear","Cloudy","Light rain","Heavy rain","Storm","Fog"]
const OPT = {"quality":["Low","Medium","High","Ultra","Custom"],"resolution":[0.5,0.7,0.85,1.0],"fps":[30,60],"shadows":["Off","Near","Far"],"textures":["Off","On"],"effects":["Low","High"],"adaptive":["Off","On"],"camera":[7,9,13],"weather":[0,1,2,3,4,5,6]}
# resolution, fps, shadows, textures, effects (indexes into OPT)
const PRESETS = [[0,0,0,0,0],[1,1,1,1,0],[2,1,1,1,1],[3,1,2,1,1]]
var set_ := {"quality":2,"resolution":2,"fps":1,"shadows":1,"textures":1,"effects":1,"adaptive":1,"camera":1,"weather":0}
var sky := ProceduralSkyMaterial.new()
var noise := NoiseTexture2D.new()
var buttons := {}
var wet := 0.0
var cloud := 0.0
var fog := 0.0
var scale_now := 1.0
var tick := 0.0
var slow := 0.0
var flash := 0.0
var engine: AudioStreamPlayer
var rain_snd: AudioStreamPlayer
var wind: AudioStreamPlayer
var thunder: AudioStreamPlayer
var birds: AudioStreamPlayer
var music: AudioStreamPlayer

func _wave(sec: float, f: Callable, loop := true) -> AudioStreamWAV:
	var n := int(11025 * sec)
	var d := PackedByteArray()
	d.resize(n * 2)
	for i in n:
		d.encode_s16(i * 2, int(clampf(f.call(i / 11025.0), -1, 1) * 12000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 11025
	w.data = d
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w

func _player(s: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -60
	add_child(p)
	p.play()
	return p

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	visible = false
	var motor := _wave(1.0, func(t): return sin(TAU * 55 * t) * .6 + sin(TAU * 110 * t) * .3 + randf() * .1)
	engine = _player(motor)
	rain_snd = _player(_wave(2.0, func(_t): return randf_range(-.6, .6)))
	wind = _player(_wave(4.0, func(t): return randf_range(-1, 1) * (.25 + .2 * sin(TAU * .25 * t))))
	birds = _player(_wave(4.0, func(t): return sin(TAU * (2500 + 600 * sin(TAU * 9 * t)) * t) * .3 if fmod(t, 1.7) < .15 else 0.0))
	# original pentatonic loop
	music = _player(_wave(8.0, func(t): return sin(TAU * [262, 294, 330, 392, 440, 392, 330, 294][int(t)] * t) * .25 * (1.0 - fmod(t, 1.0))))
	thunder = _player(_wave(2.5, func(t): return randf_range(-1, 1) * exp(-t * 1.5), false))
	thunder.stop()
	thunder.volume_db = -4
	for i in range(0, 12, 2):
		var a := AudioStreamPlayer3D.new()
		a.stream = motor
		a.volume_db = -14
		a.max_distance = 40
		a.autoplay = true
		game.traffic.get_child(i).add_child(a)
	var s := Sky.new()
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_32
	game.env.sky = s
	game.env.background_mode = Environment.BG_SKY
	game.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	noise.noise = FastNoiseLite.new()
	noise.seamless = true
	var g := Gradient.new()
	g.set_color(0, Color(.75, .75, .75))
	g.set_color(1, Color.WHITE)
	noise.color_ramp = g
	var bg := ColorRect.new()
	bg.color = Color(.05, .07, .12, .97)
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(380, 30)
	bg.add_child(box)
	for k in OPT:
		buttons[k] = _button(box, func(): _change(k))
	_button(box, func(): visible = false).text = "CLOSE"
	var f := ConfigFile.new()
	if f.load("user://settings.cfg") == OK:
		set_.merge(f.get_value("s", "v", {}), true)
	apply()

func _button(box: Node, action: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(520, 58)
	b.pressed.connect(action)
	box.add_child(b)
	return b

func _change(k: String):
	set_[k] = (set_[k] + 1) % OPT[k].size()
	if k == "quality" and set_[k] < 4:
		var keys := ["resolution", "fps", "shadows", "textures", "effects"]
		for i in 5:
			set_[keys[i]] = PRESETS[set_[k]][i]
	elif k in ["resolution", "fps", "shadows", "textures", "effects"]:
		set_.quality = 4
	apply()
	var f := ConfigFile.new()
	f.set_value("s", "v", set_)
	f.save("user://settings.cfg")

func apply():
	scale_now = OPT.resolution[set_.resolution]
	get_viewport().scaling_3d_scale = scale_now
	Engine.max_fps = OPT.fps[set_.fps]
	game.sun.shadow_enabled = set_.shadows > 0
	game.sun.directional_shadow_max_distance = 40.0 if set_.shadows == 1 else 120.0
	game.env.glow_enabled = set_.effects == 1
	game.life.rain.amount = 700 if set_.effects == 1 else 200
	for m in game.mats.values():
		_texture(m)
	for k in buttons:
		var v = WEATHER[set_[k]] if k == "weather" else OPT[k][set_[k]]
		buttons[k].text = "%s: %s" % [k.to_upper(), str(v)]

func _texture(m: StandardMaterial3D):
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * .25
	m.albedo_texture = noise if set_.textures == 1 else null

func weather() -> String:
	if set_.weather > 0:
		return WEATHER[set_.weather]
	# derived from the clock so online players see the same sky
	return WEATHER[1 + hash(int(Time.get_unix_time_from_system() / 120)) % 6]

func _process(delta):
	var w := weather()
	var rain: float = {"Light rain": .4, "Heavy rain": 1.0, "Storm": 1.0}.get(w, 0.0)
	wet = move_toward(wet, rain, delta * .08)
	cloud = move_toward(cloud, 0.0 if w == "Clear" else .5 if w == "Cloudy" else .8, delta * .1)
	fog = move_toward(fog, .02 if w == "Fog" else .004 * rain, delta * .004)
	var hour: float = fmod(Time.get_unix_time_from_system() / 20.0, 24.0)
	game.life.hour = hour
	var height := sin((hour - 6) / 12.0 * PI)
	var day := clampf(height + .2, 0, 1)
	var dusk := clampf(1.0 - absf(height) * 3.0, 0, 1) * (1.0 - cloud)
	flash = max(0.0, flash - delta * 4)
	if w == "Storm" and randf() < delta * .12:
		flash = 1.0
		thunder.play()
	game.sun.rotation_degrees = Vector3(-8 - 60 * maxf(height, 0), 90 - (hour - 6) * 15, 0)
	game.sun.light_color = Color.WHITE.lerp(Color(1, .5, .25), dusk)
	game.sun.light_energy = day * (1.0 - cloud * .7) + flash * 2
	game.env.ambient_light_color = Color(.15, .17, .25).lerp(Color(.6, .6, .65), day)
	game.env.fog_enabled = fog > 0.0001
	game.env.fog_density = fog
	game.env.fog_light_color = Color(.04, .05, .08).lerp(Color(.65, .67, .7), day)
	tick += delta
	if tick > .25:
		tick = 0.0
		var top := Color(.01, .02, .06).lerp(Color(.2, .45, .85), day).lerp(Color(.35, .37, .4) * day, cloud)
		var low := Color(.04, .05, .1).lerp(Color(.65, .78, .95), day).lerp(Color(1, .5, .3), dusk).lerp(Color(.5, .52, .55) * day, cloud)
		sky.sky_top_color = top
		sky.sky_horizon_color = low
		sky.ground_horizon_color = low
	var high: bool = game.cam.position.y > 60
	var drops: CPUParticles3D = game.life.rain
	drops.emitting = rain > 0
	drops.initial_velocity_min = 3 if high else 25
	drops.initial_velocity_max = 5 if high else 30
	drops.mesh.size = Vector3(.12, .12, .12) if high else Vector3(.03, .6, .03)
	var road: StandardMaterial3D = game._mat(Color(0.2, 0.2, 0.2))
	road.roughness = lerpf(.95, .1, wet)
	road.metallic = wet * .4
	for c in [Color(1, .93, .7), Color(1, .85, .4)]:
		var m: StandardMaterial3D = game._mat(c)
		m.albedo_color = Color(.15, .17, .2).lerp(c, 1.0 - day)
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = (1.0 - day) * 1.5
	var water: StandardMaterial3D = game._mat(Color(.1, .4, .6))
	water.roughness = .08
	water.metallic = .5
	var on: bool = not get_tree().paused
	engine.volume_db = -14 if on and game.driving else -60
	engine.pitch_scale = .8 + fmod(absf(game.speed), 14.0) / 14.0 + absf(game.speed) / 60.0
	rain_snd.volume_db = -28 + 14 * rain if on and rain > 0 else -60
	wind.volume_db = -22 if on and (w == "Storm" or high) else -34
	birds.volume_db = -22 if on and day > .5 and rain == 0 else -60
	music.volume_db = -24
	if set_.adaptive == 1 and on:
		slow = slow + delta if Engine.get_frames_per_second() < OPT.fps[set_.fps] * .8 else 0.0
		if slow > 3.0:
			slow = 0.0
			scale_now = maxf(.5, scale_now - .1)
			get_viewport().scaling_3d_scale = scale_now
