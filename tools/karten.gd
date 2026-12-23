extends SceneTree
## Prüft Gewürze, Tauschgeschäfte, Meisterkarten, Neuziehen und Vormerken:
## godot --headless --path . --script tools/karten.gd   (Fehler = Rückgabewert 1)
var bad := 0

func ok(was: String, gut: bool) -> void:
	print("ok    " if gut else "FEHLER ", was)
	bad += 0 if gut else 1

func _initialize() -> void:
	var leer := _lauf("")
	for id in Karten.alle(): # jede Karte muss im Kampf etwas ändern
		ok("%s %s wirkt" % [id, Karten.texte(leer, id)[0]], _lauf(id).fingerprint() != leer.fingerprint())
	var s := Sim.new(4)
	ok("Am Anfang nur bekannte Karten", not s.offer.any(Karten.eigen))
	s.pin(s.offer[1])
	var gemerkt := s.pinned
	s.redeal()
	ok("Vorgemerkte bleibt beim Neuziehen", s.offer.has(gemerkt) and s.redeals == Sim.REDEALS - 1)
	s.take(s.offer.filter(func(id: String) -> bool: return id != gemerkt)[0])
	s._offer()
	ok("Vorgemerkte liegt beim nächsten Mal dabei", s.offer.has(gemerkt) and s.offer.size() == Sim.CARDS)
	s.pin(gemerkt)
	ok("Noch einmal löst sie", s.pinned == "")
	s.pin(gemerkt)
	s.take(gemerkt)
	ok("Genommen ist nicht mehr vorgemerkt", s.pinned == "")
	s.redeals = 0
	s._offer()
	ok("Ohne Rest kein Neuziehen", not s.redeal())
	s.offer = ["p%d" % Karten.PUMP]
	s.take(s.offer[0])
	s.take(s.offer[0])
	ok("Anschreiben lassen: zwei weitere Karten", s.paused and s.taken == 4)
	s.keep()
	ok("Danach geht es weiter", not s.paused)
	s.player_level = 12
	s.bosses = 1
	s._offer()
	ok("Nach dem ersten Boss liegt eine Meisterkarte dabei", s.offer.any(func(id: String) -> bool: return id[0] == "m"))
	s.take(s.offer.filter(func(id: String) -> bool: return id[0] == "m")[0])
	ok("Nur eine Meisterkarte", not range(8).any(func(i: int) -> bool: return s.available("m%d" % i)))
	for stufe in 4: # was neue Spieler schon sehen
		var n := Sim.new(4, false, {"troops": [Sim.SKELETT, Sim.SCHLEIM, Sim.IRRLICHT, Sim.GOLEM], "finds": [], "relics": [], "karten": stufe})
		n.player_level = 12
		ok("Sorten bei Stand %d" % stufe, ["g0", "p0", "m0"].filter(n.available).size() == stufe and not n.available("g10"))
	print("Fehler: ", bad)
	quit(1 if bad else 0)

## Ein Stück Kampf mit allen Geschmäckern im Topf und dieser Karte
func _lauf(id: String) -> Sim:
	var s := Sim.new(9)
	s.player_level = 12
	for k in 5:
		var art: int = [Sim.PILZ, Sim.FEUER, Sim.GEIST, Sim.HASE, Sim.SCHLEIM][k]
		s.count[art] += 2
		s._add_troop(art)
	s.time = 700.0
	s.stat[Sim.ZAEH] = 2
	s.kept = 3
	s.offer = [id if id != "" else "s2"]
	if id != "":
		s.take(id)
	s.paused = false
	for i in 900:
		s.step()
		if s.paused:
			s.keep()
	return s
