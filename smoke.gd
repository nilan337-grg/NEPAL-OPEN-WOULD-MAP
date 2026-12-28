extends SceneTree
var fails := 0

func check(ok: bool, what: String):
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func wait(n: int):
	for i in n:
		await physics_frame

func hold(a: String, n: int):
	Input.action_press(a)
	await wait(n)
	Input.action_release(a)
	await wait(2)

func _initialize():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(5)
	check(paused, "menu opens")
	for c in g.get_children():
		if c.has_method("open"):
			c.open(false)
	await wait(60)
	check(g.player.is_on_floor(), "player lands")
	var a: Vector3 = g.player.position
	await hold("up", 30)
	var walk: float = g.player.position.distance_to(a)
	a = g.player.position
	Input.action_press("run")
	await hold("up", 30)
	Input.action_release("run")
	check(walk > 1 and g.player.position.distance_to(a) > walk * 1.5, "walk and run")
	await hold("cam", 2)
	check(g.first_person, "camera switch")
	g.player.position = g.car.position + Vector3(2.5, 0, 0)
	await hold("use", 2)
	check(g.driving, "enter car")
	a = g.car.position
	await hold("up", 90)
	check(g.car.position.distance_to(a) > 5, "car drives")
	await hold("jump", 90)
	check(abs(g.speed) < 1, "car brakes")
	await hold("use", 2)
	check(not g.driving, "exit car")
	var sum := func(): return g.traffic.get_children().reduce(func(n, c): return n + c.position.z, 0.0)
	var z: float = sum.call()
	await wait(30)
	check(sum.call() != z, "traffic moves")
	check(g.garage.LIST.size() >= 20, "20+ vehicles")
	for i in g.garage.LIST.size():
		g.garage.index = i
		g.garage.build()
	g.garage.index = 0
	g.garage.build()
	await hold("light", 3)
	check(g.garage.lamps[0].visible, "headlights")
	for i in g.missions.LIST.size():
		var before: int = g.missions.money
		g.missions.start(i)
		g.driving = true
		for p in g.missions.LIST[i][1]:
			g.car.position = p + Vector3(0, 1, 0)
			g.speed = 0.0
			await wait(2)
		check(g.missions.money > before, "mission " + g.missions.LIST[i][0])
	for c in g.world.CITIES:
		g.world.travel(c)
		await wait(40)
		check(g.player.is_on_floor(), "arrive " + c)
		g.world.navigate("Kathmandu")
		check(g.world.route.size() > 0, "route from " + c)
	g.garage.index = g.garage.LIST.size() - 1
	g.garage.build()
	g.driving = true
	var y: float = g.car.position.y
	await hold("jump", 60)
	check(g.car.position.y > y + 5, "helicopter climbs")
	for i in 4:
		g.fx.set_.quality = i - 1
		g.fx._change("quality")
		await wait(5)
		check(g.fx.set_.quality == i, "graphics preset %d" % i)
	for i in range(1, 7):
		g.fx.set_.weather = i
		await wait(20)
		check(g.fx.weather() == g.fx.WEATHER[i], "weather " + g.fx.WEATHER[i])
	quit(fails)
