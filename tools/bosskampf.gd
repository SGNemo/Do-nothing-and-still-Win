extends SceneTree
## Protokoll der Bosskämpfe eines Runs, alle 30 Spielsekunden: -- <Seed> <Spielweise> [ausr] [topf] [welt]
## Zum Suchen zuerst tools/schnell.sh, report.py nennt die längsten Kämpfe mit Seed.
func _initialize() -> void:
	var o := OS.get_cmdline_user_args()
	var g: Dictionary = load("res://tools/lauf.gd").gear(o[2] if o.size() > 2 else "", int(o[3]) if o.size() > 3 else 0)
	g.welt = o[4] if o.size() > 4 else ""
	var m: Sim = Meta.new_sim(int(o[0]), true, g)
	var r := RandomNumberGenerator.new()
	r.seed = int(o[0]) * 7919 + 13
	Bots.folge.clear()
	var ab := 0.0
	var alt := []
	var heil := 0.0
	var vor := 0.0
	while not m.over and m.time < 6000.0:
		if m.paused:
			Bots.choose(m, "nie auslassen", o[1], r)
		m.events.clear()
		m.step()
		if m.boss == null:
			ab = m.time
			alt = m.dealt.duplicate()
			heil = 0.0
			vor = 0.0
			continue
		if m.boss.hp > vor and vor > 0.0:
			heil += m.boss.hp - vor
		vor = m.boss.hp
		if m.tick % 300 == 0:
			var s := []
			for i in alt.size():
				if m.dealt[i] - alt[i] > 1.0:
					s.append("%d:%d" % [i, (m.dealt[i] - alt[i]) / 1000.0])
			alt = m.dealt.duplicate()
			print("Boss %d seit %4d s  Leben %3d %% (geheilt bisher %3d %%)  Kessel %3d %%  Abstand %.1f  lebende Truppen %d/%d  Diener %d  Gegner %d  Schaden je Quelle (Tsd) %s" % [m.bosses + 1, m.time - ab, 100.0 * m.boss.hp / m.boss.max_hp, 100.0 * heil / m.boss.max_hp,
				100.0 * m.hp / m.max_hp, m.boss.pos.distance_to(m.kp), m.troops.filter(func(u: Sim.Unit) -> bool: return u.dead <= 0.0).size(), m.troops.size(), m.minions.size(), m.enemies.size(), s])
	print("Ende Sieg=%s Boss max %d Anzahl %s Stufe %s Werte %s Aroma %s Karten %s" % [m.won, m.boss.max_hp if m.boss != null else 0.0, m.count, m.level, m.stat, m.aroma, " ".join(Bots.folge)])
	quit()
