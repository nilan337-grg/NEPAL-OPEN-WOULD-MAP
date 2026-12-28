extends Node3D
# Town positions are approximate lat/lon. Roads are straight lines between real
# highway junctions: connectivity is real, road shape is NOT geographically exact.
var game
const CITIES = ["Kathmandu","Lalitpur","Bhaktapur","Pokhara","Chitwan","Butwal","Dharan","Biratnagar","Nepalgunj","Janakpur","Hetauda","Dhangadhi"]
const LL = {"Pokhara":[28.21,83.986],"Chitwan":[27.683,84.433],"Butwal":[27.701,83.448],"Dharan":[26.812,87.284],"Biratnagar":[26.453,87.272],"Nepalgunj":[28.05,81.617],"Janakpur":[26.729,85.927],"Hetauda":[27.428,85.032],"Dhangadhi":[28.694,80.593],
"Naubise":[27.73,85.12],"Mugling":[27.855,84.558],"Pathlaiya":[27.15,85.0],"Dhalkebar":[26.94,85.97],"Itahari":[26.665,87.27],"Kohalpur":[28.2,81.69],"Attariya":[28.81,80.57],"Tansen":[27.867,83.547]}
const FIXED = {"Kathmandu":Vector3.ZERO,"Lalitpur":Vector3(0,0,210),"Bhaktapur":Vector3(210,0,0),"KTM West":Vector3(-360,0,0)}
const ROADS = [["Kathmandu","Lalitpur"],["Kathmandu","Bhaktapur"],["Kathmandu","KTM West"],["KTM West","Naubise"],["Naubise","Mugling"],["Mugling","Pokhara"],["Mugling","Chitwan"],["Naubise","Hetauda"],["Hetauda","Chitwan"],["Hetauda","Pathlaiya"],["Pathlaiya","Dhalkebar"],["Dhalkebar","Janakpur"],["Dhalkebar","Itahari"],["Itahari","Dharan"],["Itahari","Biratnagar"],["Chitwan","Butwal"],["Butwal","Tansen"],["Tansen","Pokhara"],["Butwal","Kohalpur"],["Kohalpur","Nepalgunj"],["Kohalpur","Attariya"],["Attariya","Dhangadhi"]]
# name, offset from Pokhara (schematic layout)
const SIGHTS = [["Phewa Lake",Vector3(-140,0,80)],["Lakeside",Vector3(-60,0,60)],["Sarangkot",Vector3(-220,0,-160)],["World Peace Pagoda",Vector3(-170,0,230)],["Davis Falls",Vector3(-30,0,190)],["Mahendra Cave",Vector3(70,0,-210)]]
var chunks := []
var found := []
var goal := ""
var route := PackedVector3Array()
var peaks := Node3D.new()

static func pos(n: String) -> Vector3:
	if FIXED.has(n):
		return FIXED[n]
	return Vector3((LL[n][1] - 85.324) * 1960, 0, (27.7172 - LL[n][0]) * 2220)

static func near_road(p: Vector3, d: float) -> bool:
	for r in ROADS:
		var q := Geometry3D.get_closest_point_to_segment(p, pos(r[0]), pos(r[1]))
		if Vector2(q.x - p.x, q.z - p.z).length() < d:
			return true
	return false

func _ready():
	game._solid(Vector3(-2700, -0.55, 300), Vector3(16000, 1, 8000), Color(0.35, 0.5, 0.3))
	for r in ROADS:
		var a := pos(r[0])
		var b := pos(r[1])
		var n := int(ceil(a.distance_to(b) / 200.0))
		for i in n:
			var s := a.lerp(b, float(i) / n)
			var e := a.lerp(b, float(i + 1) / n)
			chunks.append({"at": (s + e) / 2, "a": s, "b": e, "i": i, "node": null})
	for c in CITIES.slice(3):
		chunks.append({"at": pos(c), "city": c, "node": null})
	for i in 14:
		var h := 300.0 + (i * 97) % 220
		var x := (i - 7) * 260.0
		_add(peaks, _cyl(220, h), Vector3(x, h / 2, 0), Color(0.45, 0.52, 0.65))
		_add(peaks, _cyl(77, h * .35), Vector3(x, h * .83, 0), Color.WHITE)
	add_child(peaks)
	var f := ConfigFile.new()
	if f.load("user://world.cfg") == OK:
		found = f.get_value("w", "found", [])

func _cyl(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = 0.0
	m.height = h
	return m

func _add(parent: Node, mesh: PrimitiveMesh, at: Vector3, c: Color, far := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mesh.material = game._mat(c)
	mi.mesh = mesh
	mi.position = at
	mi.visibility_range_end = far
	parent.add_child(mi)
	return mi

func _box(parent: Node, size: Vector3, at: Vector3, c: Color, far := 500.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _add(parent, m, at, c, far)

func _wall(parent: Node, size: Vector3, at: Vector3, c: Color):
	var b := StaticBody3D.new()
	b.position = at
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	s.shape.size = size
	b.add_child(s)
	_box(b, size, Vector3.ZERO, c)
	parent.add_child(b)

func _text(parent: Node, t: String, at: Vector3):
	var l := Label3D.new()
	l.text = t
	l.font_size = 200
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = at
	parent.add_child(l)

func _road(n: Node3D, c: Dictionary):
	var a: Vector3 = c.a
	var b: Vector3 = c.b
	var mid: Vector3 = c.at
	var yaw := atan2(b.x - a.x, b.z - a.z)
	_box(n, Vector3(12, .1, a.distance_to(b) + 4), mid + Vector3(0, .05, 0), Color(.2, .2, .2), 1200.0).rotation.y = yaw
	if mid.length() < 450:
		return
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	for k in [-1, 1]:
		var p: Vector3 = mid + side * k * 28
		if near_road(p, 18):
			continue
		_box(n, Vector3(30, .05, 40), mid + side * k * 60 + Vector3(0, .03, 0), Color.OLIVE_DRAB if k > 0 else Color.DARK_KHAKI)
		for j in 4:
			_add(n, _cyl(3, 9), p + (b - a).normalized() * (j * 14 - 21) + Vector3(0, 4.5, 0), Color.DARK_GREEN, 400.0)
		_box(n, Vector3(.3, 6, .3), mid + side * k * 8 + Vector3(0, 3, 0), Color.DIM_GRAY, 250.0)
		_box(n, Vector3(.7, .3, .7), mid + side * k * 8 + Vector3(0, 6, 0), Color(1, .93, .7), 500.0)
	var p: Vector3 = mid + side * 45
	if near_road(p, 22):
		return
	if c.i % 5 == 2:
		_wall(n, Vector3(10, 4, 8), p + Vector3(0, 2, 0), Color.FIREBRICK)
		_text(n, "PETROL", p + Vector3(0, 7, 0))
	elif c.i % 3 == 1:
		_wall(n, Vector3(8, 4, 8), p + Vector3(0, 2, 0), Color.SANDY_BROWN)
		_box(n, Vector3(9, 1, 9), p + Vector3(0, 4.5, 0), Color.MAROON)
	elif c.i % 3 == 0:
		_text(n, "BUS STOP", p + Vector3(0, 5, 0))

func _city(n: Node3D, c: String):
	var o := pos(c)
	_text(n, c.to_upper(), o + Vector3(0, 14, 0))
	var colors = [Color.BEIGE, Color.TAN, Color.STEEL_BLUE, Color.SEA_GREEN, Color.SIENNA]
	for x in range(-4, 5):
		for z in range(-4, 5):
			var off := Vector3(x * 24 + 12, 0, z * 24 + 12)
			if near_road(o + off, 18):
				continue
			if c == "Pokhara" and SIGHTS.any(func(s): return off.distance_to(s[1]) < (90.0 if s[0] == "Phewa Lake" else 26.0)):
				continue
			var h := 5.0 + posmod(x * 7 + z * 3, 8)
			_wall(n, Vector3(11, h, 11), o + off + Vector3(0, h / 2, 0), colors[posmod(x + z * 2, 5)])
			_box(n, Vector3(11.1, .7, 11.1), o + off + Vector3(0, h * .6, 0), Color(1, .85, .4), 400.0)
			if posmod(x + z, 5) == 0:
				_box(n, Vector3(12, .5, 3), o + off + Vector3(0, 3, 7), Color.CRIMSON, 200.0)
				_text(n, "HOTEL" if x < 0 else "SHOP", o + off + Vector3(0, h + 2, 0))
	for i in 3:
		_add(n, _cyl(9 - i * 2, 3), o + Vector3(30, 3 + i * 4, -30), Color.DARK_RED, 600.0)
	if c != "Pokhara":
		return
	var lake := CylinderMesh.new()
	lake.top_radius = 85
	lake.bottom_radius = 85
	lake.height = .1
	_add(n, lake, o + SIGHTS[0][1] + Vector3(0, .02, 0), Color(.1, .4, .6))
	for s in SIGHTS:
		_text(n, s[0], o + s[1] + Vector3(0, 8, 0))
	for s in [[2, 80.0], [3, 45.0]]:
		var at: Vector3 = o + SIGHTS[s[0]][1]
		var h: float = s[1]
		_add(n, _cyl(70, h), at + Vector3(0, h / 2, 0), Color.DARK_OLIVE_GREEN)
		_wall(n, Vector3(24, 2, 24), at + Vector3(0, h * .8, 0), Color.GRAY)
	var dome := SphereMesh.new()
	dome.radius = 8
	dome.height = 16
	_add(n, dome, o + SIGHTS[3][1] + Vector3(0, 42, 0), Color.WHITE)
	_box(n, Vector3(6, 20, 2), o + SIGHTS[4][1] + Vector3(0, 10, -8), Color.LIGHT_CYAN)
	_wall(n, Vector3(20, 9, 8), o + SIGHTS[5][1] + Vector3(0, 4.5, -10), Color.DIM_GRAY)

func here() -> Node3D:
	return game.car if game.driving else game.player

func nearest(p: Vector3) -> String:
	var best := "Kathmandu"
	for c in CITIES:
		if p.distance_to(pos(c)) < p.distance_to(pos(best)):
			best = c
	return best

func navigate(to: String):
	goal = to
	var a := AStar3D.new()
	var ids := {}
	for r in ROADS:
		for n in r:
			if not ids.has(n):
				ids[n] = ids.size()
				a.add_point(ids[n], pos(n))
		a.connect_points(ids[r[0]], ids[r[1]])
	route = a.get_point_path(a.get_closest_point(here().position), ids[to])

func travel(c: String):
	var p := pos(c) + Vector3(0, 1, 20)
	game.driving = false
	game.speed = 0.0
	game.player.get_child(0).disabled = false
	game.player.position = p
	game.player.velocity = Vector3.ZERO
	game.car.position = p + Vector3(4, .5, 0)
	game.car.velocity = Vector3.ZERO
	game.net._send({"t": "travel", "city": c})

func _process(_d):
	var p := here().position
	var built := false
	for c in chunks:
		var d: float = Vector2(c.at.x - p.x, c.at.z - p.z).length()
		if c.node == null and d < 900 and not built:
			built = true
			c.node = Node3D.new()
			add_child(c.node)
			if c.has("city"):
				_city(c.node, c.city)
			else:
				_road(c.node, c)
		elif c.node != null and d > 1100:
			c.node.queue_free()
			c.node = null
	peaks.position = Vector3(p.x, 0, p.z - 1700)
	for s in SIGHTS:
		var at: Vector3 = pos("Pokhara") + s[1]
		if not s[0] in found and Vector2(p.x - at.x, p.z - at.z).length() < (95.0 if s[0] == "Phewa Lake" else 30.0):
			found.append(s[0])
			game.missions.money += 100
			game.missions.message = "Discovered " + s[0] + " +NPR 100"
			var f := ConfigFile.new()
			f.set_value("w", "found", found)
			f.save("user://world.cfg")
	if goal != "" and p.distance_to(pos(goal)) < 40:
		game.missions.message = "Arrived at " + goal
		goal = ""
		route = PackedVector3Array()
