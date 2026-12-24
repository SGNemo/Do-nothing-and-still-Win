extends RefCounted
## Bosskämpfe in Zahlen: wie lange, wie viel der Kessel verliert, wie oft er rennt, keucht und erwischt wird.
## BERICHT="python3 tools/jagd.py" tools/schnell.sh 24 jagd=1 "styles=schlau" [welt=western] [set=Flucht/AN:0]

static func run(o: Dictionary, gear: Dictionary) -> void:
	for style: String in o.styles.split(","):
		for s in range(int(o.from), int(o.from) + int(o.runs)):
			gear.welt = o.welt
			var sim := Meta.new_sim(s, true, gear)
			var r := RandomNumberGenerator.new()
			r.seed = s * 7919 + 13
			var j: Array = []
			while not sim.over and sim.time < 6000.0:
				if sim.paused:
					Bots.choose(sim, "nie auslassen", style, r)
				var b := sim.boss
				if b != null and j.is_empty(): # Art, Dauer, Leben am Anfang, rennt, keucht, schnauft, erwischt, daneben, Abstand, Weg, Schaden durch den Boss, Schaden gesamt
					j = [b.kind, 0.0, sim.hp / sim.max_hp, 0.0, 0.0, 0.0, 0, 0, 0.0, 0.0, 0.0, 0.0]
				var at := sim.kp
				sim.step()
				if not j.is_empty():
					j[1] += Sim.TICK
					if sim.flucht > 0:
						j[2 + sim.flucht] += Sim.TICK
					j[8] += b.pos.distance_to(sim.kp) * Sim.TICK
					j[9] += at.distance_to(sim.kp)
					for ev: Dictionary in sim.events:
						match ev.e:
							"erwischt", "lid", "crash": j[6] += 1
							"daneben", "vorbei", "pushed": j[7] += 1
							"bossakt": j[7] += 1 if ev.akt == Flucht.BENOMMEN else 0
							"kettle":
								j[11] += ev.dmg / sim.max_hp
								if Sim.is_boss(ev.kind):
									j[10] += ev.dmg / sim.max_hp
					if sim.boss == null or sim.over:
						print("J;%s;%d;%s" % [style, int(sim.over and not sim.won), ";".join(j.map(func(x: Variant) -> String: return "%.2f" % x))])
						j = []
				sim.events.clear()
