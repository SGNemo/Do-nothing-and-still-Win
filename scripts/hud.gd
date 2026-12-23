class_name Hud
extends CanvasLayer
## Anzeige und Kaufpause. Käufe laufen über die Signale, geändert wird nur die Sim.

signal buy_pressed(id: String)
signal go_pressed
signal restart_pressed(same: bool)
signal speed_pressed
signal sound_pressed
signal fullscreen_pressed

const GOLD := Color(1.0, 0.82, 0.35)
const PALE := Color(0.93, 0.92, 1.0)
const DIM := Color(0.68, 0.66, 0.8)
const T_TEXT: Array[String] = [
	"Rennt zu Werfern und hält Gegner auf. Zerfällt es, treffen die Knochen alle ringsum.",
	"Platzt mitten in Gruppen und formt sich neu. Was er tötet, gibt 1 Essenz mehr.",
	"Kreist um den Kessel und blitzt weit hinaus. Kann nicht sterben."]
const RAGE_TEXT: Array[String] = [
	"Rastet aus: steht sofort wieder auf, doppelte Knochen.",
	"Rastet aus: schleudert drei Mini-Schleime weiter.",
	"Rastet aus: Blitz springt auf vier weitere Gegner."]
const S_TEXT: Array[String] = ["Truppen: +20 % Schaden", "Truppen: +15 % Tempo", "Truppen: +25 % Leben, schneller zurück"]
const STAGE_TEXT: Array[String] = ["schwach, 1 Ziel", "2 Ziele, 25 % weniger Schaden", "3 Ziele, 40 % weniger Schaden", "4 Ziele, 50 % weniger Schaden"]
const W_TEXT: Array[String] = [
	"Von allem etwas.",
	"Masse direkt am Kessel. Da hilft ein starker Kessel.",
	"Sie stehen weiter weg, als der Kessel schießt. Da helfen Truppen.",
	"Wenige, aber sehr zähe Gegner. Sie schlagen hart zu.",
	"Boss! Kesselschüsse prallen fast ab. Truppen müssen ihn legen."]
const NAGS: Array[String] = [
	"Blubb. Ich koche hier nicht zum Spaß.",
	"Nimm dir Zeit. Ich bin nur ein Kessel mit Gefühlen.",
	"Die Skelette spielen schon Karten.",
	"Ich warte. Aber nicht umrühren!"]

var sim: Sim
var root := Control.new()
var left: VBoxContainer
var wave_label: Label
var wave_bar: ProgressBar
var hp_bar: ProgressBar
var hp_label: Label
var ess_label: Label
var stage_label: Label
var next_label: Label
var boss_box: VBoxContainer
var boss_bar: ProgressBar
var banner: Label
var banner_tween: Tween
var danger: Panel
var veil: ColorRect
var glow: Panel
var shop: PanelContainer
var shop_title: Label
var shop_wave: Label
var shop_ess: Label
var shop_preview: Label
var stage_rows: Array[Label] = []
var buttons := {}
var infos: Array[Label] = []
var end_box: PanelContainer
var end_title: Label
var end_text: Label
var end_stats: Label
var nag: PanelContainer
var nag_label: Label
var speed_btn: Button
var sound_btn: Button
var t := 0.0
var hovered := ""

func _ready() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font_size = 18
	th.set_color("font_color", "Label", PALE)
	th.set_stylebox("panel", "PanelContainer", box(Color(0.1, 0.08, 0.18, 0.96), Color(0.4, 0.34, 0.62), 14, 14))
	th.set_stylebox("normal", "Button", box(Color(0.24, 0.2, 0.4), Color(0.5, 0.43, 0.78), 8, 8))
	th.set_stylebox("hover", "Button", box(Color(0.34, 0.28, 0.56), GOLD, 8, 8))
	th.set_stylebox("pressed", "Button", box(Color(0.18, 0.15, 0.3), GOLD, 8, 8))
	th.set_stylebox("disabled", "Button", box(Color(0.14, 0.12, 0.21), Color(0.24, 0.21, 0.34), 8, 8))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_disabled_color", "Button", Color(0.55, 0.52, 0.66))
	th.set_stylebox("background", "ProgressBar", box(Color(0.08, 0.06, 0.13, 0.9), Color(0.3, 0.26, 0.45), 6, 0))
	root.theme = th
	add_child(root)
	_build_danger()
	_build_top()
	_build_shop()
	_build_end()
	_build_corner()

static func box(bg: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s

func label(p: Node, text := "", size := 18, c := PALE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	p.add_child(l)
	return l

func bar(p: Node, c: Color, size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = size
	b.max_value = 1.0
	b.step = 0.001
	b.add_theme_stylebox_override("fill", box(c, c.lightened(0.25), 6, 0))
	p.add_child(b)
	return b

func _shadow(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.08))
	l.add_theme_constant_override("outline_size", 8)

func _build_danger() -> void:
	danger = _frame(Color(1.0, 0.08, 0.05), 90)
	veil = ColorRect.new()
	veil.color = Color(0.08, 0.05, 0.2, 0.55)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(veil)
	glow = _frame(GOLD, 60)

func _frame(c: Color, w: int) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = c
	s.set_border_width_all(w)
	s.border_blend = true
	s.bg_color = Color(c, 0.0)
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(p)
	return p

func _build_top() -> void:
	left = VBoxContainer.new()
	left.position = Vector2(22, 16)
	left.add_theme_constant_override("separation", 3)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left)
	stage_label = label(left, "", 34, GOLD)
	_shadow(stage_label)
	ess_label = label(left, "", 24)
	_shadow(ess_label)
	next_label = label(left, "", 16, DIM)
	_shadow(next_label)
	hp_bar = bar(left, Color(0.35, 0.85, 0.4), Vector2(270, 20))
	hp_label = label(left, "", 16, DIM)
	_shadow(hp_label)
	var mid := VBoxContainer.new()
	mid.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mid.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mid.offset_top = 16
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mid)
	wave_label = label(mid, "", 24)
	_shadow(wave_label)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_bar = bar(mid, Color(0.55, 0.45, 0.9), Vector2(340, 10))
	boss_box = VBoxContainer.new()
	mid.add_child(boss_box)
	boss_bar = bar(boss_box, Color(0.9, 0.18, 0.2), Vector2(520, 24))
	banner = label(root, "", 60, GOLD)
	_shadow(banner)
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_top = 110
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.modulate.a = 0.0

func _center(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(c)

func _build_shop() -> void:
	shop = PanelContainer.new()
	_center(shop)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	shop.add_child(v)
	shop_title = label(v, "", 28, GOLD)
	shop_wave = label(v, "", 18)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	# Kessel
	var kp := PanelContainer.new()
	kp.add_theme_stylebox_override("panel", box(Color(0.14, 0.11, 0.24), GOLD.darkened(0.3), 10, 12))
	h.add_child(kp)
	var kv := VBoxContainer.new()
	kv.custom_minimum_size.x = 250
	kp.add_child(kv)
	label(kv, "Im Kessel", 20, GOLD)
	shop_ess = label(kv, "", 40)
	for i in range(3, -1, -1):
		stage_rows.push_front(label(kv, "", 15))
	shop_preview = label(kv, "", 16, GOLD)
	shop_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_preview.custom_minimum_size = Vector2(250, 70)
	# Truppen und Werte
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	h.add_child(g)
	for i in 3:
		var c := _card(g)
		label(c, Sim.T_NAMES[i], 21, World.SRC_COLOR[i + 1])
		infos.append(_wrap(label(c, "", 14, DIM), 108))
		_buy_button(c, "t%d" % i)
		_buy_button(c, "l%d" % i)
	for i in 3:
		var c := _card(g)
		infos.append(_wrap(label(c, "", 14, DIM), 40))
		_buy_button(c, "s%d" % i)
	var go := Button.new()
	go.text = "Weiterkämpfen"
	go.add_theme_font_size_override("font_size", 24)
	go.add_theme_stylebox_override("normal", box(Color(0.5, 0.36, 0.08), GOLD, 10, 10))
	go.add_theme_stylebox_override("hover", box(Color(0.66, 0.48, 0.12), Color(1, 0.95, 0.7), 10, 10))
	go.pressed.connect(func() -> void: go_pressed.emit())
	v.add_child(go)
	nag = PanelContainer.new()
	nag.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	nag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	nag.offset_bottom = -8
	nag.add_theme_stylebox_override("panel", box(Color(0.95, 0.93, 0.85), GOLD, 16, 10))
	root.add_child(nag)
	nag_label = label(nag, "", 20, Color(0.15, 0.1, 0.25))

func _card(p: Node) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(Color(0.14, 0.11, 0.24), Color(0.3, 0.26, 0.46), 10, 10))
	p.add_child(pc)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 250
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	return v

func _wrap(l: Label, h: int) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(250, h)
	return l

func _buy_button(p: Node, id: String) -> void:
	var b := Button.new()
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(func() -> void: buy_pressed.emit(id))
	b.mouse_entered.connect(func() -> void:
		hovered = id
		refresh_shop())
	b.mouse_exited.connect(func() -> void:
		hovered = ""
		refresh_shop())
	p.add_child(b)
	buttons[id] = b

func _build_end() -> void:
	end_box = PanelContainer.new()
	_center(end_box)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 640
	v.add_theme_constant_override("separation", 14)
	end_box.add_child(v)
	end_title = label(v, "", 40, GOLD)
	end_text = _wrap(label(v, "", 21), 90)
	end_stats = label(v, "", 17, DIM)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for same: bool in [false, true]:
		var b := Button.new()
		b.text = "Gleiche Wellen nochmal" if same else "Neuer Run"
		b.add_theme_font_size_override("font_size", 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: restart_pressed.emit(same))
		h.add_child(b)

func _build_corner() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	h.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	h.offset_right = -16
	h.offset_top = 14
	root.add_child(h)
	speed_btn = _small(h, "Tempo x1", func() -> void: speed_pressed.emit())
	speed_btn.tooltip_text = "Nur zum Testen"
	sound_btn = _small(h, "Ton an", func() -> void: sound_pressed.emit())
	_small(h, "Vollbild (F11)", func() -> void: fullscreen_pressed.emit())

func _small(p: Node, text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(f)
	p.add_child(b)
	return b

# ---------------------------------------------------------------- Anzeige

func start(s: Sim) -> void:
	sim = s
	end_box.hide()
	nag.hide()
	open_shop()

func open_shop() -> void:
	hovered = ""
	shop.show()
	nag.hide()
	refresh_shop()

func close_shop(extra := "") -> void:
	shop.hide()
	nag.hide()
	show_banner(Sim.W_NAMES[sim.wave_kinds[sim.wave]] + ("\n" + extra if extra != "" else ""))

func show_banner(text: String) -> void:
	banner.text = text
	if banner_tween != null:
		banner_tween.kill()
	banner_tween = create_tween()
	var tw := banner_tween
	tw.tween_property(banner, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.7)

func show_nag(i: int) -> void:
	nag_label.text = NAGS[i % NAGS.size()]
	nag.show()

func refresh_shop() -> void:
	var k := sim.wave_kinds[sim.wave]
	var s := sim.stage()
	shop_title.text = "Was nimmst du aus dem Kessel?"
	shop_wave.text = "Als Nächstes, Welle %d von %d: %s. %s" % [sim.wave + 1, Sim.WAVES, W_NAME(k), W_TEXT[k]]
	shop_ess.text = "%d Essenz" % sim.essence
	for i in 4:
		stage_rows[i].text = "%s%s, ab %d\n     %s" % ["► " if i == s else "     ", Sim.STAGE_NAMES[i], Sim.STAGE_AT[i], STAGE_TEXT[i]]
		stage_rows[i].add_theme_color_override("font_color", World.STAGE_COLOR[i].lightened(0.35) if i == s else DIM.darkened(0.15))
	for i in 3:
		var lv := sim.level[i]
		var txt: String = T_TEXT[i] if lv < 3 or sim.count[i] == 0 else RAGE_TEXT[i]
		infos[i].text = "%d im Kampf, Stufe %d\n%s" % [sim.count[i], lv, txt]
		infos[3 + i].text = "%s: %s" % ["Stufe %d von 3" % sim.stat[i], S_TEXT[i]]
		_button("t%d" % i, "Beschwören", "höchstens %d" % Sim.MAX_COUNT)
		var why := "ausgerastet!"
		if sim.count[i] == 0:
			why = "erst beschwören"
		elif lv < Sim.MAX_LEVEL:
			why = "braucht %s %d" % [Sim.S_NAMES[Sim.RAGE_STAT[i]], Sim.RAGE_NEED]
		_button("l%d" % i, "Ausrasten" if lv == 3 else "Stufe %d" % mini(lv + 1, 4), why)
		_button("s%d" % i, Sim.S_NAMES[i], "voll")
	if hovered != "" and sim.can_buy(hovered):
		var rest := sim.essence - sim.cost(hovered)
		var ns := Sim.stage_for(rest)
		shop_preview.text = "Danach: %d Essenz, Kessel %s%s" % [rest, Sim.STAGE_NAMES[ns], " (schwächer!)" if ns < s else " wie jetzt"]
	else:
		shop_preview.text = "Was du drinlässt, macht den Kessel stark. Du kannst es später noch ausgeben."

func W_NAME(k: int) -> String:
	return Sim.W_NAMES[k]

func _button(id: String, text: String, why_not: String) -> void:
	var b: Button = buttons[id]
	var c := sim.cost(id)
	b.disabled = not sim.can_buy(id)
	if c < 0:
		b.text = "%s: %s" % [text, why_not]
		return
	b.text = "%s: %d" % [text, c]
	var drop := c <= sim.essence and Sim.stage_for(sim.essence - c) < sim.stage()
	if drop:
		b.text += "  ▼ Kessel"
	b.add_theme_color_override("font_color", Color(1.0, 0.72, 0.5) if drop else PALE)

func show_end() -> void:
	shop.hide()
	nag.hide()
	var r := sim.defeat_reason()
	var sum := maxf(1.0, sim.dealt[0] + sim.dealt[1] + sim.dealt[2] + sim.dealt[3])
	if sim.won:
		end_title.text = "Geschafft! Der Umrührer ist weg."
		end_text.text = "Der Kessel steht noch, mit %d %% Leben und %d Essenz." % [ceili(100.0 * sim.hp / Sim.K_HP), sim.essence]
	else:
		end_title.text = "Der Kessel ist zerbrochen."
		end_text.text = "Zerstört von: %s (%d %% des Schadens am Ende).\n%s" % [Sim.E_NAMES[r.kind], r.share, r.tip]
	end_title.add_theme_color_override("font_color", GOLD if sim.won else Color(1.0, 0.45, 0.4))
	end_stats.text = "Welle %d von %d, %s Minuten, %d Gegner besiegt, %d Essenz verdient, %d ausgegeben\nSchaden: Kessel %d %%, Skelette %d %%, Schleime %d %%, Irrlichter %d %%" % [
		sim.wave + 1, Sim.WAVES, clock(sim.time), sim.kills, sim.earned, sim.spent,
		roundi(100 * sim.dealt[0] / sum), roundi(100 * sim.dealt[1] / sum), roundi(100 * sim.dealt[2] / sum), roundi(100 * sim.dealt[3] / sum)]
	end_box.show()

static func clock(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]

func draw(delta: float) -> void:
	if sim == null:
		return
	t += delta
	var s := sim.stage()
	stage_label.text = "Kessel " + Sim.STAGE_NAMES[s]
	stage_label.add_theme_color_override("font_color", World.STAGE_COLOR[s].lightened(0.3))
	ess_label.text = "%d Essenz" % sim.essence
	next_label.text = "höchste Stufe" if s == 3 else "noch %d bis „%s“" % [Sim.STAGE_AT[s + 1] - sim.essence, Sim.STAGE_NAMES[s + 1]]
	var life := sim.hp / Sim.K_HP
	hp_bar.value = life
	var c := Color(0.35, 0.85, 0.4) if life > 0.6 else (Color(0.95, 0.75, 0.2) if life > 0.3 else Color(0.95, 0.2, 0.15))
	var fill: StyleBoxFlat = hp_bar.get_theme_stylebox("fill")
	fill.bg_color = c
	fill.border_color = c.lightened(0.25)
	hp_label.text = "Kessel hält zu %d %%" % ceili(life * 100.0)
	var k := sim.wave_kinds[sim.wave]
	wave_label.text = "Welle %d von %d: %s" % [sim.wave + 1, Sim.WAVES, W_NAME(k)]
	wave_bar.visible = k != 4
	wave_bar.value = 0.0 if sim.paused else 1.0 - sim.wave_left / Sim.WAVE_TIME
	boss_box.visible = sim.boss != null
	if sim.boss != null:
		boss_bar.value = sim.boss.hp / sim.boss.max_hp
	danger.modulate.a = clampf((0.45 - life) / 0.35, 0.0, 1.0) * (0.45 + 0.2 * sin(t * 4.0)) if not sim.over else 0.0
	left.visible = not sim.paused
	banner.visible = not sim.paused and not sim.over
	veil.visible = sim.paused or sim.over
	glow.visible = sim.paused and not sim.over
	glow.modulate.a = 0.4 + 0.2 * sin(t * 1.5)
