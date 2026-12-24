extends SceneTree
## Film von den kleinen Szenen der Kartenwahl: austeilen, vormerken, neu ziehen, wählen, auslassen. Aufruf: tools/kartenfilm.sh <Datei.mp4> [Startoptionen wie bei kartenwahl.sh]
## Klickt mit echter Maus, prüft also nebenbei, ob alles anspringt.
var m: Node
var maus := Vector2(640, 40)

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await create_timer(1.6).timeout
	m.sim.player_level = 9
	m.hud.shop.hide()
	m.hud.open_shop()
	await create_timer(1.3).timeout
	await _klick(m.hud.card_row.get_child(1).get_node("Nadel"))
	print("vorgemerkt: ", m.sim.pinned != "")
	await create_timer(0.9).timeout
	var vorher := str(m.sim.offer)
	await _klick(m.hud.redeal_btn)
	print("neu gezogen: ", vorher != str(m.sim.offer))
	await create_timer(1.2).timeout
	await _klick(m.hud.card_row.get_child(2), Vector2(0, 60))
	print("genommen: ", not m.sim.paused)
	await create_timer(1.4).timeout
	m.sim.earned = m.sim.next_at
	while not m.sim.paused:
		await process_frame
	await create_timer(1.3).timeout
	var xp: float = m.sim.xp_bonus
	await _klick(m.hud.keep_btn)
	print("ausgelassen: ", m.sim.xp_bonus > xp)
	await create_timer(1.3).timeout
	quit()

func _klick(c: Control, versatz := Vector2.ZERO) -> void:
	var ziel := c.get_global_rect().get_center() + versatz
	var von := maus
	for i in 8:
		maus = von.lerp(ziel, smoothstep(0.0, 1.0, (i + 1) / 8.0))
		var e := InputEventMouseMotion.new()
		e.position = maus
		e.global_position = maus
		root.push_input(e)
		await process_frame
	await create_timer(0.25).timeout
	for an: bool in [true, false]:
		var k := InputEventMouseButton.new()
		k.button_index = MOUSE_BUTTON_LEFT
		k.pressed = an
		k.position = ziel
		k.global_position = ziel
		root.push_input(k)
		await create_timer(0.08).timeout
