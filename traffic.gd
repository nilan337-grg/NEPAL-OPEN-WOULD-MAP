extends Node3D
var game

func _ready():
	var colors = [Color.YELLOW, Color.WHITE, Color.ROYAL_BLUE, Color.ORANGE]
	for i in 22:
		var c := AnimatableBody3D.new()
		var dir := 1 if i % 2 == 0 else -1
		var road := (i % 11 - 5) * 60
		c.position = Vector3(road - dir * 3, 0.8, -280 + i * 26)
		c.set_meta("dir", dir)
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		s.shape.size = Vector3(2, 1.4, 4)
		c.add_child(s)
		game._mesh(c, BoxMesh.new(), Vector3(2, 0.8, 4), colors[i % 4], Vector3(0, -0.1, 0))
		game._mesh(c, BoxMesh.new(), Vector3(1.8, 0.6, 2), Color.LIGHT_BLUE, Vector3(0, 0.6, 0))
		add_child(c)

func _physics_process(delta):
	for c in get_children():
		var dir: int = c.get_meta("dir")
		var blocked := false
		for o in [game.car, game.player]:
			var d: Vector3 = o.position - c.position
			if abs(d.x) < 2.5 and d.z * dir > 0 and d.z * dir < 9:
				blocked = true
		for o in get_children():
			var gap: float = (o.position.z - c.position.z) * dir
			if o != c and absf(o.position.x - c.position.x) < 2 and gap > 0 and gap < 8:
				blocked = true
		# stop before a red light
		var ahead := fposmod(-c.position.z * dir - 9.0, 60.0)
		if not game.life.green() and ahead < 1.0 and abs(c.position.z) < 130:
			blocked = true
		if not blocked:
			c.position.z = wrapf(c.position.z + dir * 9 * delta, -320.0, 320.0)
