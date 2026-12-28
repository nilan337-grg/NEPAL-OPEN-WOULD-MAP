extends CanvasLayer
var game
var view := Control.new()

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 4
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(.08, .14, .1, .97)
	bg.size = Vector2(1280, 720)
	add_child(bg)
	bg.add_child(view)
	view.draw.connect(_draw_map)
	var w = game.world
	var names = w.CITIES
	for i in names.size():
		for k in 2:
			var b := Button.new()
			b.text = ("GPS " if k == 0 else "TRAVEL ") + names[i]
			b.position = Vector2(10 + (i % 6) * 211, 500 + (int(i / 6) + k * 2) * 52 + k * 6)
			b.size = Vector2(205, 48)
			var c: String = names[i]
			b.pressed.connect(func():
				if k == 0:
					w.navigate(c)
				else:
					w.travel(c)
					close()
				view.queue_redraw())
			bg.add_child(b)
	var x := Button.new()
	x.text = "CLOSE"
	x.position = Vector2(1140, 10)
	x.size = Vector2(130, 56)
	x.pressed.connect(close)
	bg.add_child(x)

func open():
	visible = true
	view.queue_redraw()

func close():
	visible = false

func _m(v: Vector3) -> Vector2:
	return Vector2(60 + (v.x + 9400) * .084, 90 + (v.z + 2400) * .068)

func _draw_map():
	var w = game.world
	var font := ThemeDB.fallback_font
	for r in w.ROADS:
		view.draw_line(_m(w.pos(r[0])), _m(w.pos(r[1])), Color.GRAY, 3)
	for i in range(1, w.route.size()):
		view.draw_line(_m(w.route[i - 1]), _m(w.route[i]), Color.MAGENTA, 4)
	for c in w.CITIES:
		if c != "Lalitpur" and c != "Bhaktapur":
			view.draw_circle(_m(w.pos(c)), 5, Color.GOLD)
			view.draw_string(font, _m(w.pos(c)) + Vector2(6, -6), c)
	view.draw_circle(_m(w.here().position), 6, Color.CYAN)
	for n in game.net.others:
		view.draw_circle(_m(game.net.others[n].pos), 5, Color.ORANGE)
