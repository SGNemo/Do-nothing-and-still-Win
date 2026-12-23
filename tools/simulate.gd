extends SceneTree
## godot --headless --path . --script tools/simulate.gd -- runs=100 from=1 styles=breit,zufällig keep=...
## Ausgabe je Strategie als CSV. check=1 prüft: gleicher Seed, gleiches Ergebnis.

func _initialize() -> void:
	var o := {"runs": "50", "from": "1", "styles": ",".join(Bots.STYLES), "keep": ",".join(Bots.KEEP), "check": "0", "hp": "1.3"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		o[kv[0]] = kv[1]
	Sim.difficulty = float(o.hp)
	# Zahlen zum Ausprobieren, ohne die Datei zu ändern
	if o.has("grow"):
		Sim.HP_A = float(o.grow.split(",")[0])
		Sim.HP_B = float(o.grow.split(",")[1])
	if o.has("boss"):
		Sim.BOSS_HP = float(o.boss)
	if o.has("kgrow"):
		Sim.K_GROW = float(o.kgrow)
	if o.has("edmg"):
		Sim.E_DMG_UP = float(o.edmg)
	if o.has("bonus"):
		Sim.KEEP_BONUS = float(o.bonus)
	if o.has("stages"):
		for i in 4:
			Sim.STAGE_AT[i] = int(o.stages.split(",")[i])
	if o.check == "1":
		check()
		return
	for style: String in o.styles.split(","):
		for keep: String in o.keep.split(","):
			if keep == "immer behalten" and style != "gleichmäßig":
				continue # kauft nie, der Stil ist egal
			for s in range(int(o.from), int(o.from) + int(o.runs)):
				var m := Bots.play(s, keep, style)
				var top := m.defeat_reason()
				print("R;%s;%s;%d;%d;%.0f;%.0f;%d;%d;%d;%s;%s;%.2f;%d;%d;%d;%d;%s;%s;%s" % [style, keep, s, int(m.won), m.time, m.hp, m.earned, m.spent, m.wave, "-".join(m.wave_kinds.map(str)), str(top.kind), m.dealt[0] / maxf(1.0, m.dealt.reduce(func(a: float, b: float) -> float: return a + b)), m.player_level, m.kept, int(m.level.max() >= 4), m.chests, "-".join(m.dealt.map(func(x: float) -> String: return str(int(x)))), "-".join(m.count.map(str)), "-".join(m.finds.map(str))])
	quit()

func check() -> void:
	var bad := 0
	var seen := {}
	for s in range(1, 13):
		for keep: String in ["nie behalten", "mind. brodelt"]:
			var a := Bots.play(s, keep, "zufällig").fingerprint()
			if a != Bots.play(s, keep, "zufällig").fingerprint():
				bad += 1
			seen[a] = true
	print("Gleicher Seed, gleiches Ergebnis: %s (%d verschiedene Runs)" % ["JA" if bad == 0 else "NEIN, %d Abweichungen" % bad, seen.size()])
	quit(1 if bad else 0)
