class_name Tastatur
extends CanvasLayer
## Menüs mit der Tastatur bedienen: Pfeile (oder WASD) und Tab wandern, Enter oder Leertaste drückt, Pfeile links und rechts stellen Regler.
## Findet alle sichtbaren Knöpfe und Regler im offenen Bereich von selbst, neue Menüs müssen dafür nichts tun.
## Der gewählte Knopf bekommt einen Rahmen und meldet mouse_entered und mouse_exited, als läge die Maus darauf.
## Sobald sich die Maus bewegt, ist der Rahmen weg.

const WEIT := 5.0 # Abstand des Rahmens
const TASTEN := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN,
	KEY_A: Vector2.LEFT, KEY_D: Vector2.RIGHT, KEY_W: Vector2.UP, KEY_S: Vector2.DOWN}

static var aktiv := false # gerade wird mit der Tastatur gewählt

var bereich: Callable # liefert die offenen Bereiche als Array[Control], leer: gerade ist nichts zu wählen
var name_: Callable # Name des Menüs, etwa "kino:relikte". Unter ihm merkt sich die Tastatur die letzte Stelle
var anfang: Callable # liefert den Knopf, bei dem es losgeht, oder null
var grau: Callable # true: noch ist keine Farbe im Run, dann auch hier nicht
var wahl: Control
var zuletzt := {} # Menü -> Platz der letzten Wahl, denn viele Menüs bauen sich nach jedem Klick neu auf
var jetzt := "" # Name des offenen Menüs
var haelt := false # eine Maustaste ist gerade unten
var rahmen := Rahmen.new()

class Rahmen extends Control:
	var r := Rect2()
	var farbe := Color("ffc93a")
	var t := 0.0
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		set_anchors_preset(PRESET_FULL_RECT)
	func _draw() -> void:
		var s := int(t * 8.0)
		var weit := WEIT + (1.5 if s % 4 < 2 else 0.0) # atmet auf acht Zeichnungen je Sekunde, wie alles hier
		var p := Requisite.versetzt(Requisite.eckig(r.grow(weit), minf(12.0, r.size.y * 0.3)), 0.0, 1.0, s % 3)
		Requisite.linie(p, Ui.INK, 9.0, true)
		Requisite.linie(p, farbe, 4.5, true)
		Requisite.raus(self)

func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(rahmen)
	rahmen.hide()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		haelt = e.pressed
	if e is InputEventMouseButton and e.pressed or e is InputEventMouseMotion and e.relative.length() > 2.0:
		_aus()
		return
	var k := e as InputEventKey
	if k == null or not k.pressed or k.alt_pressed or k.ctrl_pressed or k.meta_pressed:
		return
	var offen := _offen()
	if offen.is_empty():
		_aus()
		return
	if TASTEN.has(k.keycode) or k.keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
		if not aktiv or not _gilt(wahl, offen): # der erste Druck zeigt nur, wo man steht
			aktiv = true
			_finde(offen)
		elif k.keycode == KEY_TAB:
			_reihum(offen, -1 if k.shift_pressed else 1)
		else:
			_geh(offen, TASTEN[k.keycode])
	elif e.is_action("ui_accept") and not _gilt(wahl, offen):
		get_viewport().set_input_as_handled()
		if not k.echo:
			aktiv = true
			_finde(offen)
	elif e.is_action("ui_accept") and k.echo: # gedrückt halten soll nicht zweimal kaufen
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not aktiv:
		var f := get_viewport().gui_get_focus_owner() # ein Klick mit der Maus soll nichts auswählen, sonst drückt die Leertaste später diesen Knopf
		if (f is BaseButton or f is Slider) and not haelt: # erst nach dem Loslassen: ein Knopf, der mitten im Klick den Fokus verliert, löst nicht aus
			f.release_focus()
		return
	var offen := _offen()
	if offen.is_empty(): # es läuft eine Blende oder der Kampf
		_nimm(null)
		jetzt = ""
		return
	if name_.call() != jetzt or not _gilt(wahl, offen):
		_finde(offen)
	rahmen.visible = wahl != null
	if wahl == null:
		return
	rahmen.t += delta
	rahmen.r = platz(wahl)
	rahmen.farbe = Color("f6ebd2") if grau.is_valid() and grau.call() else Color("ffc93a")
	rahmen.queue_redraw()
	zuletzt[jetzt] = rahmen.r.get_center()

func _offen() -> Array[Control]:
	var out: Array[Control] = []
	for c: Control in bereich.call():
		if is_instance_valid(c) and c.is_visible_in_tree():
			out.append(c)
	return out

func _aus() -> void:
	if aktiv:
		_nimm(null)
		aktiv = false
		jetzt = ""

func _nimm(c: Control) -> void:
	if c == null: # auch, wenn der gewählte Knopf schon gelöscht ist
		rahmen.hide()
	if c == wahl:
		return
	if is_instance_valid(wahl):
		wahl.mouse_exited.emit()
		if wahl.has_focus():
			wahl.release_focus()
	wahl = c
	rahmen.visible = c != null
	if c != null:
		c.grab_focus()
		c.mouse_entered.emit()

## Bild eines Knopfs auf dem Schirm
static func platz(c: Control) -> Rect2:
	return c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)

func _gilt(c: Variant, offen: Array[Control]) -> bool:
	return is_instance_valid(c) and not c.is_queued_for_deletion() and c.is_visible_in_tree() and _taugt(c) and offen.any(func(o: Control) -> bool: return o.is_ancestor_of(c))

static func _taugt(c: Node) -> bool:
	if not (c is BaseButton or c is Slider) or c.focus_mode == Control.FOCUS_NONE or c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	return not (c is BaseButton and c.disabled) and c.can_process()

func alle(offen: Array[Control]) -> Array[Control]:
	var out: Array[Control] = []
	for o in offen:
		_sammle(o, out)
	return out

func _sammle(n: Node, out: Array[Control]) -> void:
	if n is CanvasItem and not n.visible or n.is_queued_for_deletion():
		return
	if _taugt(n):
		out.append(n)
	for c in n.get_children():
		_sammle(c, out)

## Wo es losgeht: da, wo man in diesem Bereich zuletzt war, sonst beim vorgesehenen Knopf
func _finde(offen: Array[Control]) -> void:
	var neu: String = name_.call()
	if neu != jetzt:
		if neu.begins_with("pause") and not jetzt.begins_with("pause"): # frisch geöffnet, wieder von vorn
			for k: String in zuletzt.keys():
				if k.begins_with("pause"):
					zuletzt.erase(k)
		if neu == "pause:frage": # hier steht die Auswahl immer auf Nein
			zuletzt.erase(neu)
	jetzt = neu
	var liste := alle(offen)
	if liste.is_empty():
		_nimm(null)
		return
	var start: Control = anfang.call() if anfang.is_valid() else null
	var hier: Variant = zuletzt.get(jetzt)
	if start != null and liste.has(start) and hier == null:
		_nimm(start)
	elif hier == null:
		_nimm(liste[0])
	else:
		liste.sort_custom(func(a: Control, b: Control) -> bool: return platz(a).get_center().distance_squared_to(hier) < platz(b).get_center().distance_squared_to(hier))
		_nimm(liste[0])

## Einen bestimmten Knopf wählen
func geh_zu(c: Control) -> void:
	var offen := _offen()
	if not offen.is_empty():
		aktiv = true
		jetzt = name_.call()
		_nimm(c)

func _reihum(offen: Array[Control], schritt: int) -> void:
	var liste := alle(offen)
	_nimm(liste[posmod(liste.find(wahl) + schritt, liste.size())])

func _geh(offen: Array[Control], d: Vector2) -> void:
	if wahl is Slider and d.x != 0.0:
		(wahl as Slider).value += (wahl as Slider).step * d.x
		return
	var von := platz(wahl)
	var best: Control = null
	var wert := INF
	for c in alle(offen):
		if c == wahl:
			continue
		var r := platz(c)
		if (r.get_center() - von.get_center()).dot(d) < 4.0:
			continue
		if wahl.is_ancestor_of(c) or c.is_ancestor_of(wahl): # die Nadel auf einer Karte: nur nach unten und oben
			if d.x != 0.0:
				continue
		if d.x != 0.0 and _luft(von, r).y > _luft(von, r).x * 1.5: # am Ende einer Reihe nicht schräg nach oben oder unten springen
			continue
		var w := _abstand(von, r, d)
		if w < wert:
			wert = w
			best = c
	if best != null:
		_nimm(best)

## Lücke zwischen zwei Knöpfen, 0 wenn sie sich überlappen
static func _luft(a: Rect2, b: Rect2) -> Vector2:
	return Vector2(maxf(0.0, maxf(b.position.x - a.end.x, a.position.x - b.end.x)), maxf(0.0, maxf(b.position.y - a.end.y, a.position.y - b.end.y)))

## Weg in Richtung d, seitlich daneben zählt dreifach
static func _abstand(a: Rect2, b: Rect2, d: Vector2) -> float:
	var l := _luft(a, b)
	var m := (b.get_center() - a.get_center()).abs()
	return l.x + l.y * 3.0 + m.y * 0.1 + m.x * 0.02 if d.x != 0.0 else l.y + l.x * 3.0 + m.x * 0.1 + m.y * 0.02
