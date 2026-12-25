class_name Regung
extends RefCounted
## Die sichtbaren Antworten der Anzeigen im Kampf: Ein Bild auf dem Filmstreifen hüpft, wenn die Truppe wächst, der Kessel zeigt, was er
## verliert, das Schild schwingt bei einer neuen Welle, vor dem Boss klopft sein Bild. Liest nur, ändert nie etwas an der Sim.
## Alles ist kurz, nichts hält auf. Mit "Bild wackelt: Weniger" bleibt nur ein kleiner Hüpfer.

const FENSTER := 0.7 # so lange wird Schaden gesammelt, bevor eine Zahl erscheint
const AB := 0.04 # ab diesem Anteil des Lebens lohnt sich eine Zahl
const KNAPP := 0.3
const GERETTET := 0.5
const DANKT := 2.6 # Sekunden, die der Kessel seine Rettung feiert

var hud: Hud
var anzahl: Array[int] = []
var stufe: Array[int] = []
var aroma: Array[int] = []
var welle := -1
var leben := 1.0 # Anteil beim Beginn des Fensters
var seit := 0.0
var not_ := false
var dank := 0.0
var boss_leben := 1.0
var boss_da := false
var schlag := 0.0

func _init(h: Hud) -> void:
	hud = h

func start(sim: Sim) -> void:
	anzahl.assign(sim.count)
	stufe.assign(sim.level)
	aroma.assign(sim.aroma)
	welle = sim.wave
	leben = sim.hp / sim.max_hp
	seit = 0.0
	not_ = false
	dank = 0.0
	boss_da = false

## Kurzer Hüpfer an Ort und Stelle, auch in einer Reihe. drehpunkt in Anteilen der Größe.
static func hopp(c: Control, kraft := 1.0, warte := 0.0, drehpunkt := Vector2(0.5, 1.0)) -> void:
	if Film.ruhig:
		kraft *= 0.35
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = drehpunkt
	var tw := c.create_tween()
	if warte > 0.0:
		tw.tween_interval(warte)
	tw.tween_property(c, "offset_transform_scale", Vector2(1.0 + 0.16 * kraft, 1.0 - 0.2 * kraft), 0.07)
	tw.tween_property(c, "offset_transform_scale", Vector2(1.0 - 0.1 * kraft, 1.0 + 0.24 * kraft), 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "offset_transform_scale", Vector2.ONE, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)

## Schaukelt an seinen Schnüren aus
static func schwingen(c: Control, weit := 0.05) -> void:
	if Film.ruhig:
		return
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = Vector2(0.5, -0.3)
	c.offset_transform_rotation = weit
	c.create_tween().tween_property(c, "offset_transform_rotation", 0.0, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)

## Ein Wort oder eine Zahl steigt an dieser Stelle auf und verschwindet. weg: wohin
func wort(text: String, stelle: Vector2, c: Color, gross := 26, weg := Vector2(0, -34), dauer := 1.3, auf: Control = hud.root) -> void:
	var l := hud.title(auf, text, gross, c)
	hud._shadow(l)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.reset_size()
	var breit := l.size.x
	l.position = Vector2(clampf(stelle.x - breit * 0.5, 8.0, auf.size.x - breit - 8.0), stelle.y - l.size.y)
	Requisite.plopp(l, Vector2(0.4, 1.4), 0.45)
	var tw := l.create_tween()
	tw.tween_property(l, "position", l.position + weg, dauer).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(dauer - 0.3)
	tw.tween_callback(l.queue_free)

## Ruft die Truppenleiste nach jedem Neuaufbau im Kampf für jede Art, vorher gilt noch der alte Stand.
func truppe(bild: Requisite.Filmbild, i: int, nr: int) -> void:
	var sim := hud.sim
	if anzahl.size() <= i or sim.count[i] == anzahl[i] and _stufe(sim.level, i) == _stufe(stufe, i):
		return
	var auf := _stufe(sim.level, i) > _stufe(stufe, i) and anzahl[i] > 0
	hopp(bild, 1.4 if auf else 1.0, 0.06 * nr)
	if auf or anzahl[i] == 0:
		bild.feiern(1.8)
		var text := hud.tr("Neu!") if anzahl[i] == 0 else hud.tr("ausgerastet!") if sim.raging(i) else hud.tr("Stufe %d!") % sim.level[i]
		if anzahl[i] == 0 or not (sim is Dammbruch and sim.raging(i)): # der große Auftritt braucht kein Wort
			_ueber(bild, text)

func _stufe(a: Array, i: int) -> int:
	return a[i] if i < a.size() else 0

func _ueber(bild: Control, text: String) -> void:
	await hud.get_tree().process_frame # erst dann steht fest, wo das Bild liegt
	await hud.get_tree().process_frame
	if is_instance_valid(bild) and bild.is_visible_in_tree():
		var r := bild.get_global_rect()
		wort(text, Vector2(r.get_center().x, r.position.y - 8.0), Hud.GOLD, 28, Vector2(0, -26), 1.7)

func combo(c: Control, g: int) -> void:
	if aroma.size() > g and hud.sim.aroma[g] > aroma[g]:
		hopp(c, 1.5, 0.15)

## Nach dem Neuaufbau im Kampf: Das ist jetzt der bekannte Stand
func gesehen() -> void:
	anzahl.assign(hud.sim.count)
	stufe.assign(hud.sim.level)
	aroma.assign(hud.sim.aroma)

func laufen(delta: float) -> void:
	var sim := hud.sim
	if sim.paused or sim.over:
		return
	var l := sim.hp / sim.max_hp
	_kessel(sim, l, delta)
	if sim.wave != welle:
		welle = sim.wave
		schwingen(hud.klein.sign_ if hud.klein.visible else hud.wave_sign)
	var naht := boss_naht(sim)
	hud.wave_sign.farbe_sanft(Requisite.PAPER.lerp(Requisite.RED, 0.28) if naht else Requisite.PAPER)
	schlag = fposmod(schlag + delta, 1.0)
	hud.klein.sign_.farbe_sanft(hud.wave_sign.farbe)
	var z := hud.klein.danach if hud.klein.visible else hud.wave_ziel
	z.pivot_offset = z.size * 0.5
	z.scale = Vector2.ONE * (1.0 + (0.24 * puls(schlag) if naht and not Film.ruhig else 0.0))
	_boss(sim)

## Zwei Schläge und eine Pause, wie ein Herz. p läuft von 0 bis 1
static func puls(p: float) -> float:
	return maxf(exp(-pow((p - 0.12) * 14.0, 2.0)), 0.7 * exp(-pow((p - 0.38) * 14.0, 2.0)))

## Die nächste Welle ist der Boss
static func boss_naht(sim: Sim) -> bool:
	return not sim.is_boss_wave() and sim.wave + 1 == sim.boss_wave()

func _kessel(sim: Sim, l: float, delta: float) -> void:
	dank = maxf(0.0, dank - delta)
	if l < KNAPP and not not_:
		not_ = true
		hopp(hud.left_sign, 1.3, 0.0, Vector2(0.0, 0.5))
	elif not_ and l > GERETTET:
		not_ = false
		dank = DANKT
		hopp(hud.left_sign, 1.0, 0.0, Vector2(0.0, 0.5))
	seit += delta
	if seit < FENSTER:
		return
	seit = 0.0
	var d := l - leben
	leben = l
	if absf(d) < AB:
		return
	var text := "%s%d" % ["+" if d > 0.0 else "−", roundi(absf(d) * 100.0)]
	var c := Color("9cf07a") if d > 0.0 else Color("ff7a66")
	if hud.klein.visible: # über dem Kessel unten links
		wort(text, hud.klein.life.position + Vector2(39.0, 2.0), c, 24, Vector2(0, -20), 1.3, hud.klein.fight)
	elif hud.left.is_visible_in_tree():
		wort(text, Vector2(83.0, 168.0), c, 30, Vector2(0, 26 if d < 0.0 else -10))

func _boss(sim: Sim) -> void:
	if sim.boss == null:
		boss_da = false
		return
	var l: float = sim.boss.hp / sim.boss.max_hp
	if not boss_da:
		boss_da = true
		boss_leben = l
		hopp(hud.klein.boss if hud.klein.visible else hud.boss_box, 1.4, 0.0, Vector2(0.5, 0.0))
	elif boss_leben - l >= 0.05: # nur bei jedem zwanzigsten Teil, sonst zappelt er dauernd
		boss_leben = l
		hopp(hud.klein.boss_bild if hud.klein.visible else hud.boss_face, 0.9, 0.0, Vector2(0.5, 0.5))
	elif l > boss_leben:
		boss_leben = l
