extends Node
# name, width, height, length, top m/s, accel, turn
const LIST = [["Hatchback",1.8,.7,3.5,28,12,1.9],["Sedan",2,.7,4.2,32,12,1.8],["Taxi",1.7,.7,3.3,27,11,2],["SUV",2.2,1,4.5,30,11,1.6],["Jeep",2.1,1,4,27,10,1.7],["Pickup",2.1,.9,5,27,9,1.5],["Sports",2.1,.5,4.3,50,22,2],["Supercar",2.2,.45,4.4,60,26,2.1],["Vintage",1.9,.8,4,22,7,1.6],["Van",2.1,1.4,4.6,24,8,1.5],["Microbus",2.2,1.6,5,23,8,1.4],["City Bus",2.8,2,9,20,5,.9],["Tourist Bus",2.8,2.3,10,24,5,.9],["Mini Truck",2.2,1.2,5,22,7,1.4],["Truck",2.8,2,8,20,4,1],["Tanker",2.8,1.8,9,18,4,.9],["Ambulance",2.2,1.5,5,30,10,1.5],["Fire Engine",2.8,1.9,8,24,7,1.1],["Police",2,.8,4.3,38,15,1.9],["Motorbike",.6,.6,2,36,18,2.4],["Scooter",.6,.7,1.7,20,10,2.6],["Bullet Bike",.7,.6,2.2,32,14,2.2],["Tempo",1.5,1.3,2.8,16,6,2.2],["Helicopter",2.2,1.6,5,55,14,1.6]]
const PAINT = [Color.DARK_RED, Color.ROYAL_BLUE, Color.BLACK, Color.WHITE, Color.GOLD, Color.DARK_GREEN]
var game
var index := 0
var paint := 0
var lamps := []
var blinkers := []
var signal_side := 0
var horn := AudioStreamPlayer.new()
var t := 0.0

func _ready():
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = 8000
	var data := PackedByteArray()
	for i in 4000:
		data.append(40 if (i / 10) % 2 == 0 else 216)
	w.data = data
	horn.stream = w
	horn.volume_db = -10
	add_child(horn)
	build()

func spec() -> Array:
	return LIST[index]

func build():
	var car: Node3D = game.car
	for c in car.get_children().slice(1):
		car.remove_child(c)
		c.queue_free()
	var s = spec()
	var w: float = s[1]
	var h: float = s[2]
	var l: float = s[3]
	car.get_child(0).shape.size = Vector3(w, 1.2, l)
	car.position.y += 0.3
	game._mesh(car, BoxMesh.new(), Vector3(w, h, l), PAINT[paint], Vector3(0, h / 2 - .4, 0))
	game._mesh(car, BoxMesh.new(), Vector3(w * .9, .6, l * .45), Color.LIGHT_BLUE, Vector3(0, h - .1, l * .05))
	for x in ([0.0] if w < 1 else [-w / 2, w / 2]):
		for z in [-l * .33, l * .33]:
			game._mesh(car, SphereMesh.new(), Vector3(.35, .8, .8), Color.BLACK, Vector3(x, -.2, z))
	if s[0] == "Helicopter":
		game._mesh(car, BoxMesh.new(), Vector3(11, .1, .5), Color.BLACK, Vector3(0, 2.1, 0))
		game._mesh(car, BoxMesh.new(), Vector3(.4, .4, 4), PAINT[paint], Vector3(0, .8, 4))
	lamps = []
	blinkers = []
	for side in [-1, 1]:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(side * w * .35, .2, -l / 2 - .1)
		lamp.spot_range = 35
		lamp.light_energy = 4
		lamp.visible = false
		car.add_child(lamp)
		lamps.append(lamp)
		game._mesh(car, BoxMesh.new(), Vector3(.2, .2, l + .1), Color.ORANGE, Vector3(side * w * .5, .1, 0))
		blinkers.append(car.get_child(car.get_child_count() - 1))
		blinkers[-1].visible = false

func _process(delta):
	t += delta
	if Input.is_action_just_pressed("horn"):
		horn.play()
	if Input.is_action_just_pressed("light"):
		for l in lamps:
			l.visible = not l.visible
	if Input.is_action_just_pressed("sig"):
		signal_side = (signal_side + 1) % 3
	for i in 2:
		blinkers[i].visible = signal_side == i + 1 and fmod(t, .8) < .4
