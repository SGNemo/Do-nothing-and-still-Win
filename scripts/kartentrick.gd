class_name Kartentrick
extends Control
## Die kleinen Szenen der Kartenwahl: Austeilen, Neuziehen, Wählen, Auslassen, Vormerken.
## Nichts davon hält auf: Karten liegen für Maus und Tastatur sofort an ihrem Platz, bewegt wird nur, was man sieht (offset_transform).
## Ein Klick während des Austeilens legt alles gleich hin und nimmt noch keine Karte.
## Tropfen und Sterne zeichnet dieser eine Knoten zusammen in einem Netz.

const FLUG := 0.34 # so lange fliegt eine Karte
const TAKT := 0.055 # Abstand zwischen zwei Karten
const HOPS := 100.0 # so hoch fliegt sie im Bogen

var flieger: Array[Requisite.Karte] = [] # noch nicht gelandet
var teilchen: Array[Dictionary] = []
var neu_legen: Callable # Karten messen ihren Text aus, nach dem Umstellen der Schriftgröße werden sie deshalb neu gebaut

func neue_schrift() -> void:
	neu_legen.call_deferred()

## Rückseite, liegt über der ganzen Karte, solange sie verdeckt ist
class Ruecken extends Control:
	func _init() -> void:
		set_anchors_preset(PRESET_FULL_RECT)
		mouse_filter = MOUSE_FILTER_IGNORE
	func _ready() -> void:
		var ic := Icon.make("@topf-alt", 104)
		add_child(ic)
		ic.position = (size - Vector2(104, 104)) * 0.5
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Requisite.form(Requisite.eckig(r, 13.0, true), Requisite.PAPER, 3.0, 3, 0.1, 4.0)
		var feld := Requisite.eckig(r.grow(-11.0), 9.0, true)
		Requisite.flaeche(feld, Requisite.RED)
		Requisite.strahlen(feld, size * 0.5, Requisite.RED.darkened(0.16), 12, 0.13)
		Requisite.linie(feld, Requisite.INK, 2.4, true)
		Requisite.punkt(size * 0.5, 70.0, Requisite.INK)
		Requisite.punkt(size * 0.5, 67.0, Requisite.PAPER)
		for e: Vector2 in [Vector2(0.5, 0.12), Vector2(0.5, 0.88)]:
			Requisite.flaeche(Requisite.stern(size * e, 17.0, 8.0, 5), Requisite.INK)
			Requisite.flaeche(Requisite.stern(size * e, 14.0, 6.5, 5), Requisite.GOLD)
		Requisite.raus(self)

func _init() -> void:
	name = "Kartentrick"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	set_process(false)

# ---------------------------------------------------------------- Austeilen

## Die Karten springen verdeckt aus dem Kessel und drehen sich im Flug um.
func austeilen(karten: Array, aus: Vector2, warten := 0.0) -> void:
	for b: Requisite.Karte in karten:
		b.modulate.a = 0.0
		for m in b.get_children():
			if m is Requisite.Marke: # Aufkleber klatschen erst nach der Landung drauf
				m.hide()
		flieger.append(b)
	await get_tree().process_frame # erst jetzt hat jede Karte ihren Platz
	platsch(aus, Color("8fd46a"), 9)
	for i in karten.size():
		if is_instance_valid(karten[i]) and flieger.has(karten[i]):
			_fliegt(karten[i], aus, warten + TAKT * i)

func _fliegt(b: Requisite.Karte, aus: Vector2, warten: float) -> void:
	var ruecken := Ruecken.new()
	ruecken.name = "Ruecken"
	b.add_child(ruecken)
	b.offset_transform_enabled = true
	b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var weg := aus - b.get_global_transform_with_canvas() * (b.size * 0.5)
	var tw := b.create_tween()
	b.set_meta("flug", tw)
	tw.tween_interval(warten)
	tw.tween_method(func(p: float) -> void:
		var u := smoothstep(0.35, 0.95, p) # umdrehen
		b.modulate.a = 1.0
		ruecken.visible = u < 0.5
		b.offset_transform_position = weg * pow(1.0 - p, 1.6) + Vector2(0, -HOPS * sin(PI * p))
		b.offset_transform_rotation = (1.0 - p) * (0.9 if weg.x > 0.0 else -0.9)
		b.offset_transform_scale = Vector2(maxf(0.02, absf(cos(PI * u))), 1.0) * lerpf(0.2, 1.0, 1.0 - pow(1.0 - p, 2.0)), 0.0, 1.0, FLUG)
	tw.tween_callback(_liegt.bind(b))

func _liegt(b: Requisite.Karte) -> void:
	flieger.erase(b)
	if b.has_meta("flug"):
		(b.get_meta("flug") as Tween).kill()
		b.remove_meta("flug")
	if b.has_node("Ruecken"):
		b.get_node("Ruecken").queue_free()
	b.modulate.a = 1.0
	b.offset_transform_position = Vector2.ZERO
	b.offset_transform_rotation = 0.0
	b.offset_transform_scale = Vector2(1.07, 0.93)
	b.create_tween().tween_property(b, "offset_transform_scale", Vector2.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	for m in b.get_children():
		if m is Requisite.Marke:
			m.show()
			Requisite.plopp(m, Vector2(2.0, 2.0), 0.4)

## Alle Karten liegen sofort da
func fertig() -> void:
	for b in flieger.duplicate():
		if is_instance_valid(b):
			_liegt(b)
	flieger.clear()

func _input(e: InputEvent) -> void:
	if flieger.is_empty() or not is_visible_in_tree():
		return
	if e is InputEventKey and e.pressed:
		fertig()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		fertig()
		get_viewport().set_input_as_handled() # wer im Kampf gerade klickt, nimmt nicht aus Versehen eine Karte

# ---------------------------------------------------------------- Weg vom Tisch

## Löst die Karte aus der Reihe. Sie ist ab jetzt nur noch Bild.
func _loesen(b: Requisite.Karte) -> void:
	if flieger.has(b):
		_liegt(b)
	b.weg = true
	b.reparent(self)
	b.mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	b.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	b.pivot_offset = b.size * 0.5
	if b.bewegt != null:
		b.bewegt.kill()

## Die gewählte Karte fliegt drehend in den Kessel, dort spritzt es.
func nehmen(b: Requisite.Karte, ziel: Vector2) -> void:
	_loesen(b)
	b.hinein(ziel)
	b.bewegt.finished.connect(func() -> void: platsch(ziel, b.bildfarbe.lightened(0.15), 14))

## Was nicht gewählt wurde, kippt vom Tisch.
func abwerfen(karten: Array) -> void:
	for i in karten.size():
		var b: Requisite.Karte = karten[i]
		_loesen(b)
		var tw := b.create_tween().set_parallel()
		var seite := -1.0 if i % 2 == 0 else 1.0
		tw.tween_property(b, "rotation", seite * (0.5 + 0.1 * i), 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(b, "position", b.position + Vector2(seite * 40.0, 520.0), 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tw.tween_property(b, "modulate:a", 0.0, 0.1).set_delay(0.24)
		tw.chain().tween_callback(b.queue_free)

## Neuziehen: die alten Karten springen zurück in den Kessel, die neuen kommen gleich hinterher.
func einsammeln(karten: Array, ziel: Vector2) -> void:
	for i in karten.size():
		var b: Requisite.Karte = karten[i]
		_loesen(b)
		var tw := b.create_tween().set_parallel()
		tw.tween_property(b, "position", ziel - b.size * 0.5, 0.22).set_delay(0.025 * i).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(b, "scale", Vector2.ONE * 0.1, 0.22).set_delay(0.025 * i).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(b, "rotation", -1.2 if i % 2 == 0 else 1.2, 0.22).set_delay(0.025 * i)
		tw.chain().tween_callback(b.queue_free)

# ---------------------------------------------------------------- Vormerken

## Die Nadel saust von oben herein, die Karte zittert. Beim Lösen hüpft sie nur heraus.
func nadel(n: Requisite.Knopf, b: Requisite.Karte) -> void:
	n.offset_transform_enabled = true
	n.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var tw := n.create_tween()
	if not n.an:
		tw.tween_property(n, "offset_transform_position", Vector2(6, -30), 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(n, "offset_transform_rotation", 0.5, 0.1)
		tw.tween_property(n, "offset_transform_position", Vector2.ZERO, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
		tw.parallel().tween_property(n, "offset_transform_rotation", 0.0, 0.2)
		return
	n.offset_transform_position = Vector2(34, -80)
	n.offset_transform_scale = Vector2.ONE * 2.1
	n.offset_transform_rotation = 0.5
	tw.set_parallel()
	for was: Array in [["position", Vector2.ZERO], ["scale", Vector2.ONE], ["rotation", 0.0]]:
		tw.tween_property(n, "offset_transform_" + was[0], was[1], 0.12).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(func() -> void:
		_funken(n.get_global_transform_with_canvas() * (n.size * 0.5))
		b.offset_transform_enabled = true
		b.offset_transform_pivot_ratio = Vector2(0.5, 0.0)
		b.offset_transform_rotation = 0.055
		b.create_tween().tween_property(b, "offset_transform_rotation", 0.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC))

# ---------------------------------------------------------------- Tropfen und Sterne

func platsch(wo: Vector2, farbe: Color, n: int) -> void:
	for i in n:
		var w := lerpf(-2.7, -0.45, (i + 0.5) / n)
		_neu({p = wo, v = Vector2.from_angle(w) * (230.0 + 130.0 * float(i % 3)), fall = 900.0, r = 5.0 + 2.5 * float(i % 3), farbe = farbe, lang = 0.42 + 0.06 * float(i % 3)})

func _funken(wo: Vector2) -> void:
	for i in 8:
		_neu({p = wo, v = Vector2.from_angle(TAU * i / 8.0 + 0.2) * 190.0, fall = 0.0, r = 7.0, farbe = Requisite.GOLD, lang = 0.22, stern = true})

## Nichts nehmen: Aus dem Zettel steigen Sterne und sausen in die goldene Leiste.
func sterne(von: Rect2, ziel: Vector2) -> void:
	for i in 9:
		_neu({p = von.position + von.size * Vector2((i + 0.5) / 9.0, 0.5), ziel = ziel, v = Vector2(0, -260.0 - 40.0 * float(i % 3)), warten = 0.025 * i, r = 12.0, farbe = Requisite.GOLD, lang = 0.42, stern = true})

func _neu(d: Dictionary) -> void:
	d.t = -float(d.get("warten", 0.0))
	d.von = d.p
	teilchen.append(d)
	set_process(true)

func _process(delta: float) -> void:
	for i in range(teilchen.size() - 1, -1, -1):
		var d := teilchen[i]
		d.t += delta
		if d.t >= d.lang:
			teilchen.remove_at(i)
			continue
		var t: float = maxf(0.0, d.t)
		if d.has("ziel"):
			var u: float = t / d.lang
			d.p = (d.von as Vector2).lerp(d.ziel, u * u * u) + (d.v as Vector2) * t * (1.0 - u)
		else:
			d.p = d.von + d.v * t + Vector2(0, 0.5 * d.fall * t * t)
	queue_redraw()
	if teilchen.is_empty():
		set_process(false)

func _draw() -> void:
	for d in teilchen:
		if d.t < 0.0:
			continue
		var r: float = d.r * (1.0 - 0.5 * pow(d.t / d.lang, 3.0))
		if d.has("stern"):
			Requisite.flaeche(Requisite.stern(d.p, r + 2.6, (r + 2.6) * 0.5, 5), Requisite.INK)
			Requisite.flaeche(Requisite.stern(d.p, r, r * 0.5, 5), d.farbe)
		else:
			Requisite.punkt(d.p, r + 2.2, Requisite.INK)
			Requisite.punkt(d.p, r, d.farbe)
	Requisite.raus(self)
