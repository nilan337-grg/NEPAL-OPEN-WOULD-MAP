extends Control
var game
var span := 100.0

func _ready():
	size = Vector2(230, 230)
	clip_contents = true

func _gui_input(e):
	if e is InputEventMouseButton and e.pressed:
		span = 200.0 if span == 100.0 else 100.0

func _process(_d):
	queue_redraw()

func _p(v: Vector3) -> Vector2:
	var c: Vector3 = (game.car if game.driving else game.player).position
	return size / 2 + Vector2(v.x - c.x, v.z - c.z) * (size.x / 2 / span)

func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.15, 0.3, 0.15, 0.85))
	for i in range(-5, 6):
		draw_line(_p(Vector3(i * 60, 0, -320)), _p(Vector3(i * 60, 0, 320)), Color.GRAY, 6)
		draw_line(_p(Vector3(-320, 0, i * 60)), _p(Vector3(320, 0, i * 60)), Color.GRAY, 6)
	for m in [[Vector3(-30, 0, -30), "Stupa"], [Vector3(30, 0, -30), "Temple"], [Vector3(30, 0, 30), "Tower"], [Vector3(0, 0, 210), "Patan"], [Vector3(210, 0, 0), "Bhaktapur"]]:
		draw_circle(_p(m[0]), 5, Color.GOLD)
		draw_string(ThemeDB.fallback_font, _p(m[0]) + Vector2(6, 4), m[1])
	for c in game.traffic.get_children():
		draw_circle(_p(c.position), 3, Color.WHITE)
	if game.missions.active >= 0:
		var a: Vector3 = (game.car if game.driving else game.player).position
		var b: Vector3 = game.missions.target()
		var road: float = round(a.x / 60.0) * 60.0
		draw_polyline(PackedVector2Array([_p(a), _p(Vector3(road, 0, a.z)), _p(Vector3(road, 0, b.z)), _p(b)]), Color.MAGENTA, 3)
		draw_circle(_p(b).clamp(Vector2.ZERO, size), 7, Color.MAGENTA)
	for r in game.world.ROADS:
		draw_line(_p(game.world.pos(r[0])), _p(game.world.pos(r[1])), Color.GRAY, 4)
	for i in range(1, game.world.route.size()):
		draw_line(_p(game.world.route[i - 1]), _p(game.world.route[i]), Color.MAGENTA, 3)
	for n in game.net.others:
		var q := _p(game.net.others[n].pos).clamp(Vector2.ZERO, size)
		draw_circle(q, 5, Color.ORANGE)
		draw_string(ThemeDB.fallback_font, q, n)
	draw_circle(_p(game.car.position), 6, Color.RED)
	draw_circle(_p((game.car if game.driving else game.player).position), 4, Color.CYAN)
