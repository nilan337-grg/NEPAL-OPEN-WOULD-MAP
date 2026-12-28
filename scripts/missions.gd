extends Node
var game
# name, points, seconds, reward, needs vehicle
const LIST = [["Taxi ride",[Vector3(0,0,-60),Vector3(120,0,60)],90,300,true],["Momo delivery",[Vector3(-60,0,180)],60,200,true],["Ring race",[Vector3(120,0,0),Vector3(120,0,120),Vector3(0,0,120),Vector3(0,0,0)],70,600,true],["Explore three cities",[Vector3(-30,0,-10),Vector3(0,0,240),Vector3(240,0,0)],240,500,false],["Checkpoints",[Vector3(-60,0,0),Vector3(-60,0,-120),Vector3(60,0,-120)],80,400,true]]
var active := -1
var step := 0
var left := 0.0
var money := 0
var done := 0
var message := "Choose a mission in MENU"

func _ready():
	var f := ConfigFile.new()
	if f.load("user://profile.cfg") == OK:
		money = f.get_value("p", "money", 0)
		done = f.get_value("p", "done", 0)

func start(i: int):
	active = i
	step = 0
	left = LIST[i][2]

func target() -> Vector3:
	return LIST[active][1][step]

func rank() -> String:
	return "Legend" if done >= 15 else "Pro Driver" if done >= 5 else "First Fare" if done >= 1 else "Newcomer"

func _physics_process(delta):
	if active < 0:
		return
	var m = LIST[active]
	left -= delta
	if left <= 0:
		message = m[0] + " failed: out of time"
		active = -1
		return
	message = "%s %d/%d  %ds" % [m[0], step + 1, m[1].size(), int(left)]
	var who: Node3D = game.car if game.driving else game.player
	var flat := Vector2(who.position.x - target().x, who.position.z - target().z)
	if flat.length() < 7 and (game.driving or not m[4]):
		step += 1
		if step == m[1].size():
			money += m[3]
			done += 1
			message = "%s complete! +NPR %d" % [m[0], m[3]]
			active = -1
			var f := ConfigFile.new()
			f.set_value("p", "money", money)
			f.set_value("p", "done", done)
			f.save("user://profile.cfg")
