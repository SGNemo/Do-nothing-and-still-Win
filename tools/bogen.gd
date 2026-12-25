extends SceneTree
## Spannungsbogen von "Zwei Töpfe": je Etappe echte Sekunden, verlorene Herzen, wie weit die Front zurückkam und wie viele dort enden.
## godot --headless --path . -s tools/bogen.gd -- runs=2 ab=1 wie=g0 [setz=...]. Gibt eine Zeile JSON aus, tools/bogen.py fasst zusammen.
func _init() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for p: String in o.get("setz", "").split(",", false):
		if ":" in p and p != "X:1":
			(load("res://scripts/topfkrieg.gd") as GDScript).set(p.get_slice(":", 0), float(p.get_slice(":", 1)) if not "/" in p else Array(p.get_slice(":", 1).split("/")).map(func(q: String) -> float: return float(q)))
	for i in int(o.get("runs", 2)):
		var s := Topfkrieg.new(i + int(o.get("ab", 1)))
		var z := RandomNumberGenerator.new()
		z.seed = i * 77 + 5
		var et: Array = []
		var w := 0
		var t := 0.0
		var h := 0
		var tief := 1.0
		while not s.over and s.time < 2500.0:
			if s.paused:
				s.automat(o.get("wie", "klug"), z)
			tief = minf(tief, s.front)
			s.step()
			if s.wave != w or s.over:
				et.append([snappedf((s.time - t) / 1.75, 0.1), s.ueber_n - h, snappedf(tief, 0.01), s.form.max()])
				w = s.wave
				t = s.time
				h = s.ueber_n
				tief = 1.0
		print("BOGEN ", JSON.stringify({"wie": o.get("wie", "klug"), "sieg": s.won, "zeit": s.time / 1.75, "et": et}))
	quit()
