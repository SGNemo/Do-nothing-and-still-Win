class_name Ablauf
extends Node
## Lässt nach dem Run alles der Reihe nach kommen: Strecke, Zettel, Balken, Ruhm. Ein Klick oder eine Taste, und alles steht sofort da.
## Knöpfe bleiben dabei die ganze Zeit benutzbar, der Klick wird nicht verschluckt. Ab dem dritten Mal läuft es schneller.
## Alles hängt an einer Uhr statt an vielen Tweens, darum gibt es kein „halb fertig“.

signal klang(n: String, db: float)

static var gesehen := 0
static var zuletzt := {} # Auswertung, die der Spieler schon ganz gesehen hat, sie kommt nicht noch einmal gelaufen

var t := 0.0
var tempo := 1.0
var still := false # wird gerade abgekürzt: kein Knall, kein Geräusch
var laeuft := true
var _schritte: Array = [] # [wann, wie lange, was(0..1) oder bei 0 Sekunden was()]

## `gezeigt`: Liegt die Tafel gerade verdeckt (kleines Fenster), zählt das nicht als gesehen. Aufrufen, wenn alles angemeldet ist.
func los(news: Dictionary, gezeigt: bool) -> void:
	if not gezeigt or is_same(news, zuletzt):
		fertig()
		return
	zuletzt = news
	gesehen += 1
	tempo = 1.0 if gesehen < 3 else 1.6

## Von `wann` an `lang` Sekunden lang tu(0..1)
func dauert(wann: float, lang: float, tu: Callable) -> void:
	_schritte.append([wann, lang, tu])
	tu.call(0.0)

func dann(wann: float, tu: Callable) -> void:
	_schritte.append([wann, 0.0, tu])

func fertig() -> void:
	if not laeuft:
		return
	still = true
	laeuft = false
	set_process(false)
	set_process_input(false)
	for s: Array in _schritte:
		_tu(s, 1.0)
	_schritte.clear()

func _tu(s: Array, x: float) -> void:
	if s[1] > 0.0:
		s[2].call(x)
	else:
		s[2].call()

func _process(delta: float) -> void:
	t += minf(delta, 0.05) * tempo # ein langes Bild beim Aufbau soll nichts überspringen
	var rest: Array = []
	for s: Array in _schritte:
		if t < s[0]:
			rest.append(s)
			continue
		var x := 1.0 if s[1] <= 0.0 else minf(1.0, (t - s[0]) / s[1])
		_tu(s, x)
		if x < 1.0:
			rest.append(s)
	_schritte = rest
	if rest.is_empty():
		laeuft = false
		set_process(false)
		set_process_input(false)

func _input(e: InputEvent) -> void:
	var m := e as InputEventMouseButton
	var k := e as InputEventKey
	if m != null and m.pressed and m.button_index <= MOUSE_BUTTON_MIDDLE or k != null and k.pressed and not k.echo:
		fertig()

# ---------------------------------------------------------------- Bewegungen

static func weich(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)

## Springt aus dem Nichts auf und federt nach, wie Kulisse.plopp
func plopp(k: Control, wann: float, von := 0.3) -> void:
	_bereit(k)
	dauert(wann, 0.25, func(x: float) -> void:
		k.modulate.a = 1.0 if x > 0.0 else 0.0
		k.offset_transform_scale = _stufen(x, [Vector2.ONE * von, Vector2(0.92, 1.12), Vector2(1.05, 0.95), Vector2.ONE]))

## Wird wie ein Blatt Papier auf den Tisch geworfen: groß und schief, klatscht auf, liegt
func wirf(k: Control, wann: float, schief: float) -> void:
	_bereit(k)
	dauert(wann, 0.34, func(x: float) -> void:
		k.modulate.a = 1.0 if x > 0.0 else 0.0
		k.offset_transform_scale = _stufen(x, [Vector2.ONE * 1.45, Vector2(1.03, 0.95), Vector2(0.99, 1.015), Vector2.ONE])
		k.offset_transform_rotation = schief * maxf(0.0, 1.0 - x * 2.2))
	dann(wann + 0.12, func() -> void: _laut("karte", -4.0))

func knall(k: Control, wann: float, gross: float) -> void:
	dann(wann, func() -> void: jetzt_knall(k, gross))

func jetzt_knall(k: Control, gross: float) -> void:
	if not still:
		Kulisse.Knall.bei(k, k.size * 0.5, gross)

## Zahl, die hochläuft. `text` macht aus ihr die Beschriftung.
func zaehle(l: Label, wann: float, lang: float, bis: float, text: Callable) -> void:
	dauert(wann, lang, func(x: float) -> void:
		var s: String = text.call(roundi(bis * weich(x)))
		if l.text != s:
			l.text = s)

func _laut(n: String, db: float) -> void:
	if not still:
		klang.emit(n, db)

func _bereit(k: Control) -> void:
	k.offset_transform_enabled = true
	k.offset_transform_pivot_ratio = Vector2(0.5, 0.5)

static func _stufen(x: float, s: Array) -> Vector2:
	if x < 0.4:
		return s[0].lerp(s[1], x / 0.4)
	return s[1].lerp(s[2], (x - 0.4) / 0.28) if x < 0.68 else s[2].lerp(s[3], (x - 0.68) / 0.32)
