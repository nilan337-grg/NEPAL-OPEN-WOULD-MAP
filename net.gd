extends CanvasLayer
var game
var ws: WebSocketPeer
var me := ""
var auth := {}
var others := {}
var muted := {}
var tick := 0.0
var retry := 0.0
var panel := VBoxContainer.new()
var chat := RichTextLabel.new()
var url: LineEdit
var user: LineEdit
var pw: LineEdit
var line: LineEdit

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 3
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, .9)
	bg.size = Vector2(760, 640)
	bg.position = Vector2(260, 20)
	add_child(bg)
	bg.add_child(panel)
	panel.size = bg.size
	url = _field("wss://your-server-address")
	user = _field("username")
	pw = _field("password (8+ characters)")
	pw.secret = true
	_button("LOGIN", func(): _connect("login"))
	_button("REGISTER", func(): _connect("register"))
	chat.custom_minimum_size = Vector2(760, 230)
	chat.scroll_following = true
	panel.add_child(chat)
	line = _field("message or /help")
	line.text_submitted.connect(_command)
	_button("CLOSE", func(): visible = false)
	var f := ConfigFile.new()
	if f.load("user://net.cfg") == OK:
		url.text = f.get_value("n", "url", "")
		user.text = f.get_value("n", "user", "")

func _field(hint: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.custom_minimum_size.y = 52
	panel.add_child(e)
	return e

func _button(text: String, action: Callable):
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 52
	b.pressed.connect(action)
	panel.add_child(b)

func _say(text: String):
	chat.add_text(text + "\n")

func _connect(kind: String):
	auth = {"t": kind, "name": user.text, "pw": pw.text}
	var f := ConfigFile.new()
	f.set_value("n", "url", url.text)
	f.set_value("n", "user", user.text)
	f.save("user://net.cfg")
	_open()

func _open():
	ws = WebSocketPeer.new()
	me = ""
	retry = 0.0
	for n in others.keys():
		_drop(n)
	if ws.connect_to_url(url.text) != OK:
		_say("Bad server address")

func _send(m: Dictionary):
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(m))

func _command(text: String):
	line.clear()
	if not text.begins_with("/"):
		_send({"t": "chat", "text": text})
		return
	var a := text.substr(1).split(" ", false)
	if a.is_empty():
		return
	var to := a[1] if a.size() > 1 else ""
	var rest := " ".join(a.slice(2))
	match a[0]:
		"list", "private", "race", "profile": _send({"t": a[0]})
		"join", "code": _send({"t": a[0], "room": to})
		"friends": _send({"t": "friend", "op": "list"})
		"add", "accept", "remove": _send({"t": "friend", "op": a[0], "to": to})
		"invite", "joinf", "block": _send({"t": a[0], "to": to})
		"report": _send({"t": "report", "to": to, "text": rest})
		"msg": _send({"t": "chat", "to": to, "text": rest})
		"mute": muted[to.to_lower()] = true
		_: _say("/list /join room /private /code X /friends /add /accept /remove /invite /joinf name, /msg name text, /mute /block /report name, /race /profile")

func _drop(n: String):
	if others.has(n):
		others[n].node.queue_free()
		others.erase(n)

func _avatar(n: String, car: int) -> Node3D:
	var node := Node3D.new()
	if car < 0:
		game._mesh(node, BoxMesh.new(), Vector3(.7, 1.8, .4), Color.ORANGE, Vector3.ZERO)
	else:
		var s = game.garage.LIST[clampi(car, 0, game.garage.LIST.size() - 1)]
		game._mesh(node, BoxMesh.new(), Vector3(s[1], s[2] + .5, s[3]), Color.ORANGE, Vector3.ZERO)
	var tag := Label3D.new()
	tag.text = n
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 96
	tag.position.y = 2.5
	node.add_child(tag)
	game.add_child(node)
	return node

func _receive(m: Dictionary):
	match m.t:
		"ok":
			me = m.name
			auth.t = "login"
			_say("Signed in as " + me)
		"sys": _say(m.text)
		"chat":
			if not muted.has(m.name):
				_say(("(private) " if m.has("pm") else "") + m.name + ": " + m.text)
		"left": _drop(m.name)
		"fix":
			var body: Node3D = game.car if game.driving else game.player
			body.position = Vector3(m.p[0], m.p[1], m.p[2])
		"state":
			var car := int(m.car)
			var pos := Vector3(m.p[0], m.p[1], m.p[2])
			if others.has(m.name) and others[m.name].car != car:
				_drop(m.name)
			if not others.has(m.name):
				others[m.name] = {"node": _avatar(m.name, car), "car": car}
				others[m.name].node.position = pos
			others[m.name].pos = pos
			others[m.name].rot = float(m.r)

func _process(delta):
	for o in others.values():
		var k: float = min(1.0, delta * 10)
		o.node.position = o.node.position.lerp(o.pos, k)
		o.node.rotation.y = lerp_angle(o.node.rotation.y, o.rot, k)
	if ws == null:
		return
	ws.poll()
	var state := ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not auth.is_empty() and me == "" and retry == 0.0:
			_send(auth)
			retry = -1.0
		while ws.get_available_packet_count() > 0:
			var m = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if m is Dictionary:
				_receive(m)
		tick += delta
		if me != "" and tick > .1:
			tick = 0.0
			var b: Node3D = game.car if game.driving else game.player
			_send({"t": "state", "p": [b.position.x, b.position.y, b.position.z], "r": b.rotation.y, "car": game.garage.index if game.driving else -1})
	elif state == WebSocketPeer.STATE_CLOSED and auth.get("t") == "login":
		retry = max(retry, 0.0) + delta
		if retry > 3.0:
			_say("Reconnecting...")
			_open()
