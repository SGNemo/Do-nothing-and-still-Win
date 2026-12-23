class_name Messung
extends CanvasLayer
## Misst jedes Bild: Rechnen der Simulation, Bild vorbereiten, Anzeige, Godot selbst, Grafikkarte.
## F3 blendet die Anzeige ein, F4 startet den Messlauf über mehrere Einstellungen. Beides schreibt eine Messdatei.
## tools/messen.sh misst ohne Bedienung.

enum { SIM, WELT, ANZEIGE, SONST, GPU, TEILE }
const NAMES: Array[String] = ["Simulation", "Bild vorbereiten", "Anzeige", "Godot zeichnet", "Grafikkarte"]
const OLD_CAP := 1 # Stelle in SETUPS
const KEEP := 600 # so viele Bilder für die laufende Anzeige
const SETUPS: Array[String] = ["normal", "alte Bremse 60", "ohne VSync", "ohne Filmkorn", "ohne Boden", "ohne Figuren", "ohne Kantenglättung"]

var main: Node
var label := Label.new()
var part := PackedFloat32Array([0, 0, 0, 0, 0]) # Millisekunden dieses Bilds
var frames: Array[PackedFloat32Array] = [] # [Abstand, Teile..., Schritte]
var steps := 0
var last := 0
var shown := 0.0
var running := -1 # laufende Einstellung des Messlaufs
var left := 0.0
var span := 8.0
var rest := 0.0 # nach dem Umschalten kurz warten
var report := ""
var path := ""
var note := ""
var events: Array[String] = [] # was in diesem Bild passiert ist
var hitches := "" # lange Bilder mit dem, was darin passiert ist
var slow := 30.0 # ab so vielen Millisekunden
var probe := "" # Name der laufenden Einstellung
var quit_after := false
var only := false
static var misst := false
static var teile := {} # Name -> [in diesem Bild, Summe, Höchstwert] in Mikrosekunden, siehe teil()

## Feiner aufgeteilt, woraus "Bild vorbereiten" besteht. Gibt die Uhr für den nächsten Teil zurück.
static func teil(n: String, start: int) -> int:
	if not misst:
		return start
	var now := Time.get_ticks_usec()
	var z: Array = teile.get_or_add(n, [0, 0, 0])
	z[0] += now - start
	return now

func _ready() -> void:
	layer = 50
	label.position = Vector2(14, 150)
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("f9f0dc"))
	label.add_theme_color_override("font_outline_color", Color("1a1218"))
	label.add_theme_constant_override("outline_size", 8)
	var back := StyleBoxFlat.new()
	back.bg_color = Color("1a1218", 0.75)
	back.set_content_margin_all(10)
	label.add_theme_stylebox_override("normal", back)
	add_child(label)
	hide()

func active() -> bool:
	return visible

func toggle() -> void:
	visible = not visible
	misst = visible
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), visible)
	frames.clear()
	last = 0
	if not visible and running >= 0:
		_setup(-1)

## Zeit seit start (Mikrosekunden) dem Teil k gutschreiben.
func add(k: int, start: int) -> void:
	part[k] += (Time.get_ticks_usec() - start) / 1000.0

func run_all(sec: float) -> void:
	if running >= 0:
		return
	if not visible:
		toggle()
	span = sec
	report = ""
	_setup(0)

## Für tools/messen.sh: eine Einstellung messen, ausgeben, beenden.
func run_once(sec: float) -> void:
	quit_after = true
	slow = float(main.opt.get("grenze", "30"))
	only = not main.opt.has("alle")
	run_all(sec)

func _setup(i: int) -> void:
	if only and i > 0:
		i = SETUPS.size()
	running = i if i < SETUPS.size() else -1
	left = span
	rest = 0.7
	frames.clear()
	teile.clear()
	probe = SETUPS[running] if running >= 0 else ""
	main.world.probe(probe)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if probe == "ohne Kantenglättung" else Viewport.MSAA_2X
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if probe == "ohne VSync" else DisplayServer.VSYNC_ENABLED)
	if running < 0:
		main.pacing(true)
		if i >= SETUPS.size():
			_write()

## Am Ende jedes Bilds.
func frame(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var row := PackedFloat32Array([(now - last) / 1000.0])
	var vp := get_viewport().get_viewport_rid()
	part[SONST] = RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
	part[GPU] = RenderingServer.viewport_get_measured_render_time_gpu(vp)
	row.append_array(part)
	row.append(steps)
	part.fill(0.0)
	steps = 0
	var waits: bool = running >= 0 and (main.in_kino or main.sim == null or main.sim.paused or main.sim.over)
	if waits: # im Level-up läuft nichts, das würde die Werte verfälschen
		rest = 0.7
	var zaehlt := last > 0 and rest <= 0.0
	var am_meisten := ""
	for n: String in teile:
		var z: Array = teile[n]
		if am_meisten == "" or z[0] > teile[am_meisten][0]:
			am_meisten = n
		if zaehlt:
			z[1] += z[0]
			z[2] = maxi(z[2], z[0])
	if zaehlt:
		frames.append(row)
		if row[0] > slow:
			hitches += "%.0f ms (Godot zeichnet %.0f, vorbereiten %.1f, davon am meisten %s, Simulation %.1f, Anzeige %.1f) bei Spielzeit %.0f, neu: %s, Ereignisse: %s\n" % [row[0], row[1 + SONST], row[1 + WELT], am_meisten, row[1 + SIM], row[1 + ANZEIGE], main.sim.time if main.sim != null else 0.0, ", ".join(main.world.fresh), ", ".join(events)]
	for z: Array in teile.values():
		z[0] = 0
	events.clear()
	main.world.fresh.clear()
	last = now
	if running < 0 and frames.size() > KEEP:
		frames = frames.slice(frames.size() - KEEP)
	if not waits:
		rest -= delta
	shown -= delta
	if shown <= 0.0:
		shown = 0.5
		label.text = _live()
	if running >= 0 and rest <= 0.0:
		left -= delta
		if left <= 0.0:
			report += "\n## %s\n%s\n%s\n%s\n" % [SETUPS[running], _state(), _table(true), _teile()]
			_setup(running + 1)

func _teile() -> String:
	var out := PackedStringArray()
	for n: String in teile:
		out.append("%s %.2f (höchstens %.1f)" % [n, teile[n][1] / 1000.0 / maxi(1, frames.size()), teile[n][2] / 1000.0])
	return "Vorbereiten im Einzelnen, ms: " + ", ".join(out)

func _live() -> String:
	var top := ("Messlauf %d von %d: %s, noch %d s. Karten normal wählen, nicht wegklicken." % [running + 1, SETUPS.size(), SETUPS[running], ceili(left)]) if running >= 0 else "F3 schließen, F4 Messlauf"
	return "%s\n%s\n%s%s" % [top, _state(), _table(false), "\n" + note if note != "" and running < 0 else ""]

func _state() -> String:
	var w := get_window()
	var info := RenderingServer
	return "Fenster %dx%d, Monitor %.0f Hz, Bremse %d, VSync %s, %s, Tempo x%d\n%d Figuren, %d Zeichenaufrufe, %d MB Bilder, %d MB Arbeitsspeicher" % [
		w.size.x, w.size.y, DisplayServer.screen_get_refresh_rate(w.current_screen), Engine.max_fps,
		"an" if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED else "aus",
		"im Vordergrund" if main.focused else "im Hintergrund", int(main.speed), main.world.shows.size(),
		info.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		info.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, _ram()]

## Was das Spiel dem Betriebssystem wirklich wegnimmt. In der fertigen Fassung zählt Godot selbst nicht mit.
static func _ram() -> int:
	if OS.get_name() == "Linux":
		return int(FileAccess.open("/proc/self/statm", FileAccess.READ).get_line().get_slice(" ", 1)) * 4096 / 1048576
	return OS.get_static_memory_usage() / 1048576

static func _at(sorted: Array, q: float) -> float:
	return sorted[mini(sorted.size() - 1, int(sorted.size() * q))]

## Je Teil: Mittel, langsamstes Hundertstel, Höchstwert.
func _table(full: bool) -> String:
	if frames.is_empty():
		return "…"
	var col: Array[Array] = []
	for k in 2 + TEILE:
		var c := []
		for r in frames:
			c.append(r[k])
		col.append(c)
	var sum: float = col[0].reduce(func(a: float, b: float) -> float: return a + b)
	var usual: Array = col[0].duplicate()
	usual.sort()
	var med := _at(usual, 0.5)
	var uneven := 0 # deutlich länger oder kürzer als üblich
	var hitch := 0
	for x: float in col[0]:
		if absf(x - med) > med * 0.35:
			uneven += 1
		if x > 40.0:
			hitch += 1
	var out := "%.0f Bilder/s, üblich %.1f ms, ungleichmäßig %.0f %%, Hänger über 40 ms: %d in %.0f s" % [
		1000.0 * frames.size() / maxf(1.0, sum), med, 100.0 * uneven / frames.size(), hitch, sum / 1000.0]
	var names: Array[String] = ["Abstand der Bilder"]
	names.append_array(NAMES)
	for k in 1 + TEILE:
		var c: Array = col[k].duplicate()
		var mean: float = c.reduce(func(a: float, b: float) -> float: return a + b) / c.size()
		c.sort()
		out += "\n%s: Mittel %.2f, 1 %% über %.2f, höchstens %.2f ms" % [names[k], mean, _at(c, 0.99), c[-1]]
	var ms := 0.0
	var n := 0.0
	var top := 0.0
	for r in frames:
		ms += r[1 + SIM]
		n += r[-1]
		if r[-1] > 0.0:
			top = maxf(top, r[1 + SIM] / r[-1])
	out += "\nSimulation je Schritt: Mittel %.2f, höchstens %.2f ms" % [ms / maxf(1.0, n), top]
	if full: # die ersten Abstände am Stück zeigen das Muster des Bildtakts
		var seq := PackedStringArray()
		for r in frames.slice(0, 90):
			seq.append("%.1f" % r[0])
		out += "\nAbstände: " + " ".join(seq)
	return out

func _write() -> void:
	var head := "Brew Another Day %s, Messung %s\n%s, %s, %s\nGrafik: %s, %s, %s\nProzessor: %s, %d Kerne\n" % [
		ProjectSettings.get_setting("application/config/version"), Time.get_datetime_string_from_system(false, true),
		OS.get_name(), OS.get_distribution_name(), OS.get_version(),
		RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), RenderingServer.get_current_rendering_driver_name(),
		OS.get_processor_name(), OS.get_processor_count()]
	for i in DisplayServer.get_screen_count():
		head += "Monitor %d: %s, %.1f Hz\n" % [i + 1, DisplayServer.screen_get_size(i), DisplayServer.screen_get_refresh_rate(i)]
	report = head + "\n## Lange Bilder\n" + (hitches if hitches != "" else "keine\n") + report
	hitches = ""
	# Neben das Spiel, dort findet man sie leicht. Geht das nicht, in den Ordner der Spielstände.
	path = OS.get_executable_path().get_base_dir().path_join("Messung.txt")
	var f: FileAccess = null
	if OS.has_feature("template"):
		f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		path = OS.get_user_data_dir().path_join("Messung.txt")
		f = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(report)
		f.close()
		note = "Gespeichert: " + path
	if quit_after:
		print(report)
		get_tree().quit()
	elif f != null:
		OS.shell_show_in_file_manager(path)
