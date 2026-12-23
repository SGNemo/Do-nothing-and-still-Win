class_name Fenster
extends RefCounted
## Das kleine Fenster in der Bildschirmecke: Größe, Platz, Monitor und der Weg zurück.
## Es liegt immer oben und nimmt nie den Tastaturfokus, Klicks kommen trotzdem an.
## Gerechnet wird mit der Höhe des Monitors und seiner freien Fläche, damit Ultrawide und Taskleiste nicht stören.

const BASE := Vector2i(480, 270) # so groß ist die kleine Ansicht gerechnet, das Fenster vergrößert sie nur
const SHARE: Array[float] = [0.25, 0.33, 0.42] # Anteil an der Höhe des Monitors
const MARGIN := 12.0
const SNAP := 28.0

var win: Window
var data: Dictionary # save.data.klein: groesse, schirm, x und y von 0 bis 1 in der freien Fläche
var on := false
var before := {}
var big_scale: Vector2i
var held := false # Maustaste ist unten
var drag_from: Vector2i
var drag_win: Vector2i
var watch := 0.0

func _init(w: Window, d: Dictionary) -> void:
	win = w
	data = d
	big_scale = w.content_scale_size

func enter() -> void:
	if on:
		return
	on = true
	var at := win.current_screen
	before = {"mode": win.mode, "screen": at}
	if win.mode != Window.MODE_WINDOWED:
		win.mode = Window.MODE_WINDOWED
	before.pos = win.position
	before.size = win.size
	if int(data.schirm) < 0:
		data.schirm = at
	win.borderless = true
	win.always_on_top = true
	win.unfocusable = true
	win.content_scale_size = BASE
	place()

func leave() -> void:
	if not on:
		return
	on = false
	held = false
	win.unfocusable = false
	win.always_on_top = false
	win.borderless = false
	win.content_scale_size = big_scale
	win.size = before.size
	win.position = before.pos
	if screen_at(Rect2i(before.pos, before.size)) != before.screen: # Monitor ist weg, oder das Vollbild lag auf einem anderen
		win.current_screen = mini(before.screen, DisplayServer.get_screen_count() - 1)
		win.move_to_center()
	if before.mode != Window.MODE_WINDOWED:
		win.mode = before.mode
	win.grab_focus()

# ---------------------------------------------------------------- Größe und Platz

## Anzeigeskalierung von Windows, 1.0 heißt 100 %
static func scale_of(screen: int) -> float:
	return clampf(DisplayServer.screen_get_dpi(screen) / 96.0, 1.0, 3.0)

## Rechnet nur, damit es ohne echte Monitore prüfbar ist.
static func size_for(full: Vector2i, free: Vector2i, dpi: float, step: int) -> Vector2i:
	var h := maxf(BASE.y * dpi, full.y * SHARE[clampi(step, 0, SHARE.size() - 1)])
	h = minf(h, minf(free.y * 0.9, free.x * 0.9 * BASE.y / BASE.x)) # Hochkant und sehr kleine Monitore
	return Vector2i(roundi(h * BASE.x / BASE.y), roundi(h))

static func spot(free: Rect2i, size: Vector2i, x: float, y: float, dpi: float) -> Vector2i:
	var gap := Vector2.ONE * MARGIN * dpi
	var room := (Vector2(free.size - size) - gap * 2.0).max(Vector2.ZERO)
	return free.position + Vector2i(gap + room * Vector2(clampf(x, 0.0, 1.0), clampf(y, 0.0, 1.0)))

## Umkehrung von spot, nahe am Rand rastet es ein.
static func share_of(free: Rect2i, size: Vector2i, pos: Vector2i, dpi: float) -> Vector2:
	var gap := Vector2.ONE * MARGIN * dpi
	var room := (Vector2(free.size - size) - gap * 2.0).max(Vector2.ONE)
	var at := Vector2(pos - free.position) - gap
	var out := (at / room).clamp(Vector2.ZERO, Vector2.ONE)
	for k in 2:
		if at[k] < SNAP * dpi:
			out[k] = 0.0
		elif room[k] - at[k] < SNAP * dpi:
			out[k] = 1.0
	return out

## Der Monitor, auf dem das meiste vom Fenster liegt. -1: nirgends zu sehen.
static func screen_at(r: Rect2i) -> int:
	var best := -1
	var most := 0
	for i in DisplayServer.get_screen_count():
		var part := r.intersection(Rect2i(DisplayServer.screen_get_position(i), DisplayServer.screen_get_size(i))).get_area()
		if part > most:
			most = part
			best = i
	return best

func place() -> void:
	var s := int(data.schirm)
	if s < 0 or s >= DisplayServer.get_screen_count(): # dieser Monitor ist gerade nicht da
		s = DisplayServer.get_primary_screen()
	var free := DisplayServer.screen_get_usable_rect(s)
	var dpi := scale_of(s)
	var size := size_for(DisplayServer.screen_get_size(s), free.size, dpi, int(data.groesse))
	var pos := spot(free, size, data.x, data.y, dpi)
	if win.size != size:
		win.size = size
	if win.position != pos:
		win.position = pos

func next_size() -> void:
	data.groesse = (int(data.groesse) + 1) % SHARE.size()
	place()

# ---------------------------------------------------------------- Ziehen

func grab() -> void:
	held = true
	drag_from = DisplayServer.mouse_get_position()
	drag_win = win.position

## Jedes Bild aufrufen. Gibt true zurück, wenn sich Platz oder Monitor geändert haben und gespeichert werden soll.
func update(delta: float) -> bool:
	if not on:
		return false
	if not held:
		watch += delta
		if watch > 2.0: # Monitor abgesteckt, Auflösung geändert, Taskleiste verschoben
			watch = 0.0
			if win.mode == Window.MODE_WINDOWED:
				place()
		return false
	var moved := DisplayServer.mouse_get_position() - drag_from
	if DisplayServer.mouse_get_button_state() & MOUSE_BUTTON_MASK_LEFT:
		if moved.length() > 4.0:
			win.position = drag_win + moved
		return false
	held = false
	if moved.length() <= 4.0:
		return false
	var s := screen_at(Rect2i(win.position, win.size))
	if s >= 0:
		data.schirm = s
		var at := share_of(DisplayServer.screen_get_usable_rect(s), win.size, win.position, scale_of(s))
		data.x = at.x
		data.y = at.y
	place()
	return true

func dragging() -> bool:
	return held and (DisplayServer.mouse_get_position() - drag_from).length() > 4.0

func hovered() -> bool:
	return on and Rect2i(win.position, win.size).has_point(DisplayServer.mouse_get_position())
