extends Node3D
var game
var time := 0.0
var hour := 9.0
var people := []
var red := StandardMaterial3D.new()
var rain := CPUParticles3D.new()

func green() -> bool:
	return fmod(time, 16.0) < 10.0

func _ready():
	for x in range(-2, 3):
		for z in range(-2, 3):
			var m := MeshInstance3D.new()
			m.mesh = BoxMesh.new()
			m.mesh.size = Vector3(.8, .8, .8)
			m.mesh.material = red
			m.position = Vector3(x * 60 + 7, 5, z * 60 + 7)
			add_child(m)
			game._mesh(self, BoxMesh.new(), Vector3(.2, 5, .2), Color.DIM_GRAY, m.position - Vector3(0, 2.5, 0))
	for i in 30:
		var p := Node3D.new()
		p.position = Vector3((i % 5 - 2) * 60 + (8 if i % 2 else -8), 0, randf_range(-150, 150))
		p.set_meta("dir", 1 if i % 3 else -1)
		game._mesh(p, BoxMesh.new(), Vector3(.5, 1.1, .4), Color.from_hsv(randf(), .7, .8), Vector3(0, .9, 0))
		game._mesh(p, SphereMesh.new(), Vector3(.4, .4, .4), Color.TAN, Vector3(0, 1.65, 0))
		add_child(p)
		people.append(p)
	rain.amount = 300
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(30, 1, 30)
	rain.direction = Vector3.DOWN
	rain.initial_velocity_min = 25
	rain.initial_velocity_max = 30
	rain.mesh = BoxMesh.new()
	rain.mesh.size = Vector3(.03, .6, .03)
	rain.emitting = false
	add_child(rain)

func _physics_process(delta):
	time += delta
	red.albedo_color = Color.GREEN if green() else Color.RED
	# one game day lasts 8 minutes
	hour = fmod(hour + delta / 20.0, 24.0)
	rain.position = game.cam.position + Vector3(0, 12, 0)
	for p in people:
		var d: int = p.get_meta("dir")
		# wait at the kerb while cars have the green light
		var gap := fposmod(-p.position.z * d - 7.0, 60.0)
		if p.position.distance_to(game.car.position) > 4 and not (green() and gap < 1.0):
			p.position.z = wrapf(p.position.z + d * 1.5 * delta, -300.0, 300.0)
