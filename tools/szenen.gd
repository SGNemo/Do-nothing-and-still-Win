extends SceneTree
## Stellt Zwischentitel, Bossvorstellungen, Akt-Karten und Schlussbilder nach und fotografiert sie, ohne einen Run zu spielen.
## tools/szenen.sh <Ordner> [was=titel,boss,akt,schluss] [welt=suppe,western,krimi] [lang=en] [klein=1] [nur=sieg|aus|boss] [kino=1] [truppen=3:4,4:3,7:2,9:1]

var main: Node
var opt := {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_los()

func foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [opt.ordner, n])
	print("Bild ", n)

func warte(sek: float) -> void:
	await create_timer(sek).timeout

func neu(welt: String) -> void:
	main.opt.welt = welt
	main.opt.truppen = "0:4,1:2,3:3,4,6:2" if welt != "krimi" else "0:3,2:4,7:2"
	if opt.has("truppen"): # etwa truppen=3:4,4:3,7:2,9:1, ohne Mischung und Zusammenspiel
		main.opt.truppen = opt.truppen
	main.new_run(3)
	main.world.bring_colour(true)
	main.sim.player_level = 40 # alles bunt
	main.hud.shop.hide()
	main.sim.paused = false
	if opt.has("klein") and not main.hud.klein.visible:
		main.toggle_small()
	await warte(1.0)

func _los() -> void:
	await process_frame
	var was: PackedStringArray = opt.get("was", "titel,boss,akt,schluss").split(",")
	for welt: String in opt.get("welt", "suppe,western,krimi").split(","):
		await neu(welt)
		var sim: Sim = main.sim
		var hud: Hud = main.hud
		var arten: Array = [Sim.W_RUHE, Sim.W_GOLD, Sim.W_TOTE, Sim.W_BRUT, Sim.W_RING, Sim.W_ALLES, Sim.W_ANSTURM]
		if "titel" in was:
			for k: int in arten:
				if sim.wave_name(k) == "" or welt != "suppe" and k in [Sim.W_TOTE, Sim.W_BRUT]:
					continue
				sim.wave_kinds[0] = k
				sim.fragen[0] = 0 if k == Sim.W_ANSTURM else -1
				hud.titel.welle(sim)
				await warte(1.4)
				await foto("titel-%s-%d" % [welt, k])
		if "boss" in was:
			for i in (3 if welt != "krimi" else 1):
				sim.wave_kinds[0] = Sim.W_BOSS1 + i
				sim.bosses = i
				hud.titel.boss(sim, false)
				if i == 0:
					for b in 3:
						await warte(0.12)
						await foto("boss-%s-%d-%d" % [welt, i, b])
				await warte(1.4)
				await foto("boss-%s-%d" % [welt, i])
				while hud.titel.haelt:
					await process_frame
		sim.wave_kinds[0] = Sim.W_GEMISCHT
		sim.fragen[0] = -1
		if "akt" in was:
			for n: int in ([1, 2, 3, 4] if welt == "suppe" else [1, 2] if welt == "western" else []):
				sim.bosses = n
				sim.decision = true
				sim.paused = true
				main._naechster_akt()
				await warte(1.7)
				await foto("akt-%s-%d" % [welt, n])
				await warte(1.6)
		if "schluss" in was:
			for sieg: bool in [true, false]:
				for boss: bool in ([false] if sieg else [false, true]):
					if opt.get("nur", "") not in ["", "sieg" if sieg else "boss" if boss else "aus"]:
						continue
					await neu(welt)
					sim = main.sim
					if boss:
						sim.wave_kinds[0] = Sim.W_BOSS1
						sim.recent_hurt.fill(0.0)
						sim.recent_hurt[sim.boss_kinds()[0]] = 100.0
					sim.bosses = (1 if sim is Krimi else 3) if sieg else 0
					while sim.wave_kinds.size() < 24:
						sim.wave_kinds.append(Sim.W_GEMISCHT)
						sim.fragen.append(-1)
					sim.wave = 20 if sieg else 6 if boss else 12 # als wäre wirklich gespielt worden
					if boss:
						sim.wave_kinds[sim.wave] = Sim.W_BOSS1
					elif not sieg:
						sim.bosses = mini(1, sim.boss_kinds().size())
						sim.recent_hurt[1] = 60.0
					sim.time = 594.0
					sim.kills = 1164
					for d: Array in [[4, 900.0], [5, 520.0], [8, 380.0], [0, 90.0]]:
						sim.dealt[d[0]] = d[1]
					sim.over = true
					sim.won = sieg
					if not sieg:
						sim.hp = 0.0
					Schlussbild.gesehen = 0
					while not hud.schluss.visible:
						await process_frame
					var n := "schluss-%s-%s%s" % [welt, "sieg" if sieg else "aus", "-boss" if boss else ""]
					await warte(2.3)
					await foto(n)
					while not main.end_shown:
						await process_frame
					await warte(3.2)
					await foto(n + "-tafel")
					if opt.has("kino"): # weiter ins Kino, für Filme
						hud.result.kino_pressed.emit()
						await warte(3.5)
						await foto(n + "-kino")
	quit()
