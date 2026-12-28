extends Node3D

var player: CharacterBody3D
var car: CharacterBody3D
var cam := Camera3D.new()
var info := Label.new()
var driving := false
var first_person := false
var speed := 0.0
var env := Environment.new()
var garage
var life
var missions
var shirt: MeshInstance3D
var mats := {}
var sun := DirectionalLight3D.new()
var hud: CanvasLayer
var traffic: Node3D
var net
var world
var worldmap
var fx
var cam_mode := 0

func _ready():
	_inputs()
	_world()
	player = _body(Vector3(0, 1, 8), Vector3(0.7, 1.8, 0.7))
	_mesh(player, BoxMesh.new(), Vector3(0.7, 1.1, 0.4), Color.CRIMSON, Vector3(0, 0, 0))
	_mesh(player, SphereMesh.new(), Vector3(0.45, 0.45, 0.45), Color.TAN, Vector3(0, 0.75, 0))
	_mesh(player, BoxMesh.new(), Vector3(0.6, 0.7, 0.3), Color.DARK_BLUE, Vector3(0, -0.55, 0))
	car = _body(Vector3(4, 1, 2), Vector3(2, 1.2, 4))
	_mesh(car, BoxMesh.new(), Vector3(2, 0.7, 4), Color.DARK_RED, Vector3(0, -0.1, 0))
	_mesh(car, BoxMesh.new(), Vector3(1.8, 0.7, 2), Color.LIGHT_BLUE, Vector3(0, 0.55, 0.3))
	for x in [-1.0, 1.0]:
		for z in [-1.3, 1.3]:
			_mesh(car, SphereMesh.new(), Vector3(0.4, 0.8, 0.8), Color.BLACK, Vector3(x, -0.2, z))
	shirt = player.get_child(1)
	garage = preload("res://scripts/vehicles.gd").new()
	garage.game = self
	add_child(garage)
	life = preload("res://scripts/life.gd").new()
	life.game = self
	add_child(life)
	missions = preload("res://scripts/missions.gd").new()
	missions.game = self
	add_child(missions)
	add_child(cam)
	cam.far = 2500
	traffic = preload("res://scripts/traffic.gd").new()
	traffic.game = self
	add_child(traffic)
	_ui()
	var map = preload("res://scripts/minimap.gd").new()
	map.game = self
	map.position = Vector2(get_viewport().get_visible_rect().size.x - 250, 20)
	hud.add_child(map)
	net = preload("res://scripts/net.gd").new()
	net.game = self
	add_child(net)
	world = preload("res://scripts/world.gd").new()
	world.game = self
	add_child(world)
	worldmap = preload("res://scripts/worldmap.gd").new()
	worldmap.game = self
	add_child(worldmap)
	fx = preload("res://scripts/fx.gd").new()
	fx.game = self
	add_child(fx)
	var menu = preload("res://scripts/menu.gd").new()
	menu.game = self
	add_child(menu)

func _inputs():
	var keys = {"up": KEY_W, "down": KEY_S, "left": KEY_A, "right": KEY_D, "run": KEY_SHIFT, "jump": KEY_SPACE, "use": KEY_E, "cam": KEY_C, "menu": KEY_ESCAPE, "horn": KEY_H, "light": KEY_L, "sig": KEY_Q}
	for a in keys:
		InputMap.add_action(a)
		var e := InputEventKey.new()
		e.physical_keycode = keys[a]
		InputMap.action_add_event(a, e)

func _mat(c: Color) -> StandardMaterial3D:
	if not mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		mats[c] = m
		if fx:
			fx._texture(m)
	return mats[c]

func _mesh(parent: Node, mesh: PrimitiveMesh, size: Vector3, c: Color, pos: Vector3):
	var mi := MeshInstance3D.new()
	mesh.material = _mat(c)
	if mesh is BoxMesh:
		mesh.size = size
	else:
		mi.scale = size
		if mesh is SphereMesh:
			mesh.radius = 0.5
			mesh.height = 1.0
	mi.mesh = mesh
	mi.position = pos
	mi.visibility_range_end = 0.0 if size.y > 20 or size.x > 50 else 250.0
	parent.add_child(mi)

func _solid(pos: Vector3, size: Vector3, c: Color):
	var b := StaticBody3D.new()
	b.position = pos
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	s.shape.size = size
	b.add_child(s)
	_mesh(b, BoxMesh.new(), size, c, Vector3.ZERO)
	add_child(b)

func _body(pos: Vector3, size: Vector3) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	b.position = pos
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	s.shape.size = size
	b.add_child(s)
	add_child(b)
	return b

func _cone(pos: Vector3, bottom: float, top: float, h: float, c: Color):
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = h
	_mesh(self, m, Vector3.ONE, c, pos)

func _world():
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = self.env
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.75, 0.95)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(env)
	_solid(Vector3(0, -0.5, 0), Vector3(800, 1, 800), Color(0.35, 0.5, 0.3))
	for i in range(-5, 6):
		_mesh(self, BoxMesh.new(), Vector3(12, 0.1, 660), Color(0.2, 0.2, 0.2), Vector3(i * 60, 0.02, 0))
		_mesh(self, BoxMesh.new(), Vector3(660, 0.1, 12), Color(0.2, 0.2, 0.2), Vector3(0, 0.03, i * 60))
	seed(7)
	var colors = [Color.FIREBRICK, Color.SANDY_BROWN, Color.BEIGE, Color.STEEL_BLUE, Color.SEA_GREEN]
	for x in range(-310, 311, 20):
		for z in range(-310, 311, 20):
			# keep roads clear and leave room for landmarks
			if posmod(x, 60) == 0 or posmod(z, 60) == 0 or (abs(x) < 60 and z < 0 and z > -60) or Vector2(x, z - 210).length() < 30 or Vector2(x - 210, z).length() < 30:
				continue
			var h := randf_range(5, 14)
			_solid(Vector3(x, h / 2, z), Vector3(12, h, 12), Color.SIENNA if x > 150 else Color.TAN if z > 150 else colors.pick_random())
			_solid(Vector3(x, h + 0.2, z), Vector3(13, 0.4, 13), Color.SADDLE_BROWN)
			_mesh(self, BoxMesh.new(), Vector3(12.1, .7, 12.1), Color(1, .85, .4), Vector3(x, h * .6, z))
	for x in range(-270, 271, 60):
		for z in range(-240, 241, 60):
			_mesh(self, BoxMesh.new(), Vector3(.2, 5, .2), Color.DIM_GRAY, Vector3(x + 7, 2.5, z - 8))
			_mesh(self, BoxMesh.new(), Vector3(.7, .3, .7), Color(1, .93, .7), Vector3(x + 7, 5, z - 8))
	# Boudha-style stupa
	_solid(Vector3(-30, 2, -30), Vector3(24, 4, 24), Color.WHITE_SMOKE)
	var dome := SphereMesh.new()
	_mesh(self, dome, Vector3(20, 14, 20), Color.WHITE, Vector3(-30, 4, -30))
	_solid(Vector3(-30, 12, -30), Vector3(5, 4, 5), Color.GOLD)
	_cone(Vector3(-30, 18, -30), 2.5, 0.2, 8, Color.GOLD)
	# Pagoda temple
	for i in 3:
		_solid(Vector3(30, 2 + i * 5, -30), Vector3(10 - i * 2, 4, 10 - i * 2), Color.BROWN)
		_cone(Vector3(30, 4.5 + i * 5, -30), 11 - i * 2, 3, 1.5, Color.DARK_RED)
	# Patan (Lalitpur) and Nyatapola-style (Bhaktapur) temples
	for site in [[Vector3(0, 0, 210), 3], [Vector3(210, 0, 0), 5]]:
		for i in site[1]:
			_solid(site[0] + Vector3(0, 2 + i * 5, 0), Vector3(14 - i * 2, 4, 14 - i * 2), Color.SIENNA)
			_cone(site[0] + Vector3(0, 4.5 + i * 5, 0), 14 - i * 2, 4, 1.5, Color.MAROON)
	# Dharahara-style tower
	_cone(Vector3(30, 20, 30), 3, 2.2, 40, Color.WHITE)
	_cone(Vector3(30, 42, 30), 3, 0.1, 4, Color.GOLD)
	for i in 14:
		var a := TAU * i / 14.0
		var p := Vector3(cos(a), 0, sin(a)) * 750
		var h := randf_range(100, 200)
		if preload("res://scripts/world.gd").near_road(p, 150):
			continue
		_cone(p + Vector3(0, h / 2, 0), 130, 0, h, Color(0.3, 0.4, 0.5))
		_cone(p + Vector3(0, h * 0.85, 0), 40, 0, h * 0.31, Color.WHITE)

func _ui():
	var layer := CanvasLayer.new()
	hud = layer
	add_child(layer)
	info.position = Vector2(20, 20)
	info.add_theme_font_size_override("font_size", 26)
	layer.add_child(info)
	var s := get_viewport().get_visible_rect().size
	var buttons = [["left", "<", 40, 180], ["right", ">", 300, 180], ["up", "GO", 170, 300], ["down", "BACK", 170, 160],
		["run", "RUN", s.x - 160, 180], ["jump", "JUMP\nBRAKE", s.x - 300, 180], ["use", "CAR", s.x - 160, 330], ["cam", "CAM", s.x / 2 - 130, 700], ["menu", "MENU", s.x / 2 + 10, 700], ["horn", "HORN", s.x - 300, 330], ["light", "LIGHT", s.x - 440, 180], ["sig", "SIGNAL", s.x - 440, 330]]
	for d in buttons:
		var img := Image.create(120, 120, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0.4))
		var b := TouchScreenButton.new()
		b.texture_normal = ImageTexture.create_from_image(img)
		b.action = d[0]
		b.position = Vector2(d[2], s.y - d[3])
		var t := Label.new()
		t.text = d[1]
		t.size = Vector2(120, 120)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.add_theme_font_size_override("font_size", 28)
		b.add_child(t)
		layer.add_child(b)

func _physics_process(delta):
	var throttle := Input.get_axis("down", "up")
	var turn := Input.get_axis("right", "left")
	if Input.is_action_just_pressed("cam"):
		cam_mode = (cam_mode + 1) % 3
		first_person = cam_mode == 1
	if Input.is_action_just_pressed("use"):
		_toggle_car()
	if driving:
		speed = move_toward(speed, throttle * (float(garage.spec()[4]) if throttle > 0 else 8.0), delta * (float(garage.spec()[5]) if throttle != 0 else 6.0))
		var heli: bool = garage.spec()[0] == "Helicopter"
		if Input.is_action_pressed("jump") and not heli:
			speed = move_toward(speed, 0, delta * 35 * _grip())
		car.rotation.y += turn * delta * float(garage.spec()[6]) * clamp(speed / 10.0, -1.0, 1.0)
		var v := -car.basis.z * speed
		var slide := Vector2(car.velocity.x, car.velocity.z).lerp(Vector2(v.x, v.z), minf(1.0, delta * 9 * _grip()))
		car.velocity = Vector3(slide.x, car.velocity.y - 20 * delta, slide.y)
		if heli:
			car.velocity.y = 14.0 * (int(Input.is_action_pressed("jump")) - int(Input.is_action_pressed("run")))
		car.move_and_slide()
		if car.is_on_wall():
			speed = car.get_real_velocity().dot(-car.basis.z)
	else:
		player.rotation.y += turn * delta * 2.5
		var v := -player.basis.z * throttle * (10.0 if Input.is_action_pressed("run") else 4.0)
		player.velocity = Vector3(v.x, player.velocity.y - 20 * delta, v.z)
		if player.is_on_floor() and Input.is_action_just_pressed("jump"):
			player.velocity.y = 8
		player.move_and_slide()
	var t := car if driving else player
	player.visible = not driving and not first_person
	var eye: Vector3 = t.global_position + Vector3(0, 1, 0)
	if first_person:
		var up: float = maxf(.6, garage.spec()[2]) if driving else .8
		cam.global_position = t.global_position + Vector3(0, up, 0) - t.basis.z * .4
		cam.rotation = Vector3(0, t.rotation.y, 0)
	else:
		var dist: float = fx.OPT.camera[fx.set_.camera]
		var want: Vector3 = t.global_position + t.basis.z * dist + Vector3(0, dist * .5, 0)
		if cam_mode == 2:
			var a := Time.get_ticks_msec() / 4000.0
			want = t.global_position + Vector3(sin(a) * dist, 3, cos(a) * dist)
		var ray := PhysicsRayQueryParameters3D.create(eye, want, 0xFFFFFFFF, [player.get_rid(), car.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if hit:
			want = hit.position.lerp(eye, .1)
		cam.global_position = cam.global_position.lerp(want, minf(1.0, delta * 6))
		cam.look_at(eye)
	var city: String = world.nearest(t.position).to_upper()
	if world.goal != "":
		city += "  >  %s %d m" % [world.goal, int(t.position.distance_to(world.pos(world.goal)))]
	info.text = "NPR %d  %s  %02d:00\n%s\n" % [missions.money, missions.rank(), int(life.hour), missions.message]
	info.text += city + "  |  "
	info.text += "%s  %d km/h" % [garage.spec()[0], int(abs(speed) * 3.6)] if driving else "Walk to your vehicle and tap CAR"

func _grip() -> float:
	var s = garage.spec()
	return clampf(1.3 - s[1] * s[2] * s[3] * .012, .5, 1.2) * (1.0 - fx.wet * .4)

func _toggle_car():
	if driving:
		driving = false
		speed = 0
		car.velocity = Vector3.ZERO
		player.position = car.position + car.basis.x * (garage.spec()[1] / 2.0 + 1.5) + Vector3(0, 0.5, 0)
		player.rotation.y = car.rotation.y
		player.process_mode = Node.PROCESS_MODE_INHERIT
		player.get_child(0).disabled = false
	elif player.position.distance_to(car.position) < 3.0 + garage.spec()[3] / 2.0:
		driving = true
		player.get_child(0).disabled = true
