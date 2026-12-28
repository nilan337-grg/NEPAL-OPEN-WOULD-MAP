extends CanvasLayer
var game
var play: Button

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 2
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.07, 0.12, 0.85)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	center.add_child(box)
	var title := Label.new()
	title.text = "NEPAL OPEN WORLD"
	title.add_theme_font_size_override("font_size", 56)
	box.add_child(title)
	play = _button(box, "PLAY", func(): open(false))
	_button(box, "SETTINGS", func(): game.fx.visible = true)
	_cycle(box, func(): return "VEHICLE: " + game.garage.spec()[0], func():
		game.driving = false
		game.speed = 0.0
		game.player.get_child(0).disabled = false
		game.garage.index = (game.garage.index + 1) % game.garage.LIST.size()
		game.garage.build())
	_cycle(box, func(): return "PAINT: %d" % (game.garage.paint + 1), func():
		game.garage.paint = (game.garage.paint + 1) % game.garage.PAINT.size()
		game.garage.build())
	_cycle(box, func(): return "CHANGE OUTFIT", func():
		game.shirt.material_override = game._mat(Color.from_hsv(randf(), 0.8, 0.8)))
	_cycle(box, func(): return "MISSION: " + ("none" if game.missions.active < 0 else game.missions.LIST[game.missions.active][0]), func():
		game.missions.start((game.missions.active + 1) % game.missions.LIST.size()))
	_button(box, "ONLINE / CHAT", func():
		open(false)
		game.net.visible = true)
	_button(box, "WORLD MAP / GPS", func():
		open(false)
		game.worldmap.open())
	_button(box, "QUIT", func(): get_tree().quit())
	open(true)

func _button(box, text, action) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(520, 54)
	b.add_theme_font_size_override("font_size", 32)
	b.pressed.connect(action)
	box.add_child(b)
	return b

func _cycle(box, text: Callable, action: Callable):
	var b := _button(box, text.call(), action)
	b.pressed.connect(func(): b.text = text.call())

func open(on: bool):
	visible = on
	game.hud.visible = not on
	get_tree().paused = on

func _process(_d):
	if not visible and Input.is_action_just_pressed("menu"):
		play.text = "RESUME"
		open(true)

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		open(true)
