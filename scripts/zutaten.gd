class_name Zutaten
extends RefCounted
## Was Kessel, Karten, Fundstücke, Relikte, Mischungen und Vorstellungen am neuen Kampf ändern, siehe dammbruch.gd.
## Vor dem Kipppunkt zählt wie immer Schaden (sim.gd). Danach zählt wucht() gegen haerte, deshalb muss alles, was
## Truppen stärker macht, auch hier ankommen. Im Versuch ohne Ausrüstung (Dammbruch.nackt) gilt nichts davon.

# --- Stellschrauben ---
static var KARTEN_TEIL := 0.7 # so viel von den Faktoren der Tauschgeschäfte und Meisterkarten kommt an (Hochzahl)
static var COMBO_WUCHT := 0.05 # je Combo-Stufe der eigenen Geschmäcker
static var DUO_FUNKE := 4.0 # so viel öfter löst ein Partner den anderen aus
static var KNALL_WUCHT := Vector2(1.45, 0.75) # Pulverfass: Knaller, alle anderen
static var GAREN_WUCHT := Vector2(1.6, 0.75) # Langsam garen: Feuer und Gift, alle anderen
static var MISCH_WUCHT := 0.06 # je Karte, die in einer Mischung steckt
static var MISCH_TEMPO := 0.55 # so lange braucht sie bis zum nächsten Ausraster
static var VERWANDT := 0.6 # so viel Ausbau bekommt eine Ausgerastete für jede Karte einer Truppe mit gleichem Geschmack
static var NEULING := 0.5 # und für jede neue Art im Topf
static var GEWUERZ_AUSBAU := 1.0
# Jeder Kessel belohnt etwas anderes
static var ALT_WUCHT := 0.65 # je Stufe seines stärksten Geschmacks, für alle Truppen, die ihn haben
static var ALT_WURF := Vector2(3.0, 1.2) # so weit fliegt, wen er tritt, dazu je Stufe
static var DRUCK_WUCHT := 0.2 # je Druck, für alles, was knallt
static var DRUCK_TEMPO := 0.06 # je Druck sind alle schneller
static var DAMPF_WUCHT := 1.5 # Knaller gegen Verbrühte
static var SUPPE_WUCHT := 0.17 # so viel von Omas Nachschlag wird Wucht
static var FONDUE_WUCHT := 0.14 # je Art über dreien
static var FONDUE_NEU := 1.6 # so viel öfter liegt dort eine neue Truppe aus
static var FADEN_VOLL := Vector2(0.25, 0.09) # so hart trifft es die anderen am Käsefaden, dazu je Art
# So schwer ist jeder der drei Akte im ganzen Spiel, gemessen am Versuch ohne Ausrüstung: Härte und Leben der Gegner
static var AKT_SCHUEBE: Array[int] = [1, 3, 4] # so viele Schübe mehr hat ein gewöhnlicher Sturm, eine Mauer halb so viele
static var SCHUB_MEHR := 0.12 # jeder Schub ist um so viel größer als der erste
static var AKT_HAERTE: Array[float] = [1.0, 1.9, 3.6]
static var AKT_LEBEN: Array[float] = [1.3, 3.0, 6.0]
static var DRAENGLER: Array[float] = [0.15, 0.35, 0.5] # dieser Anteil der Horde lässt sich von deinen Leuten nicht aufhalten oder betäuben und will nur zum Kessel
static var AKT_WEH: Array[float] = [1.0, 1.5, 2.0] # so viel mehr tut die Horde dem Kessel weh
static var AKT_BOSS: Array[float] = [1.2, 2.6, 5.0]
# Vorstellungen, Relikte, Endlosrunde
static var STUFE_HAERTE := 0.55 # so viel vom Mehrleben der Gegner wird Härte
static var ENDLOS_HAERTE := 1.16 # je Sturm nach dem letzten
static var ENDLOS_LEBEN := 1.12
static var ENDLOS_BOSS := 1.5 # je Akt
# XP: Was über die eine Karte je Sturm hinausgeht, sammelt sich an
static var ZAEHLER_XP := 0.2
static var KISTE_XP := 0.25 # in Karten, mal Seltenheit
static var XP_DECKEL := 2.5 # mehr als so viele Karten bringt die XP je Sturm nie
static var STOSS := 4.0 # so weit wirft ein Knall von Kessel und Fundstücken
static var STOSS_RUHE := 0.6

## Faktor auf die Wucht der ausgerasteten Truppe k
static func wucht(s: Dammbruch, k: int) -> float:
	var f := pow(maxf(0.1, s._all_up() * s._dmg_up(k)), KARTEN_TEIL)
	match s.meister:
		Karten.PULVERFASS:
			f *= KNALL_WUCHT.x if Karten.knallt(k) else KNALL_WUCHT.y
		Karten.GAREN:
			f *= GAREN_WUCHT.x if k == Sim.PILZ or Karten.brennt(s, k) else GAREN_WUCHT.y
	var plus := 0.0
	for g: int in Geschmack.VON[k]:
		plus += COMBO_WUCHT * s.combo(g)
	if s.merged.has(k):
		for m in s.mixes:
			plus += MISCH_WUCHT * s.power[m] if Sim.MIX[m].has(k) else 0.0
	match s.pot:
		Sim.K_ALT:
			var g := Kesselkunst.geschmack(s)
			plus += ALT_WUCHT * s.combo(g) if g >= 0 and g in Geschmack.VON[k] else 0.0
		Sim.K_DRUCK:
			plus += DRUCK_WUCHT * s.druck if Karten.knallt(k) else 0.0
		Sim.K_SUPPE:
			plus += SUPPE_WUCHT * (Kesselkunst.satt(s) - 1.0) if s.satt_art[k] > s.time else 0.0
		Sim.K_FONDUE:
			plus += FONDUE_WUCHT * maxi(0, s.kinds() + s.mixes.size() - Sim.FONDUE_AB)
	return f * (1.0 + plus)

## Die Zeile eines Sturms, wie dieser Run sie bekommt: mit Endlosrunde, Vorstellung, Relikten und Duftnote
static func zeile(s: Dammbruch, w: int) -> Array:
	var z: Array = s.sturm(s.falte(w)).duplicate()
	if s.nackt:
		return z
	var n := maxi(0, w - s.sturm_zahl() + 1)
	var akt := clampi(w / 7, 0, 2)
	z[s.leben_spalte()] *= pow(ENDLOS_LEBEN, n) * AKT_LEBEN[akt]
	z[6] *= pow(ENDLOS_HAERTE, n) * AKT_HAERTE[akt] * (1.0 + STUFE_HAERTE * (s.tough() - 1.0))
	match s.art(w):
		Dammbruch.NORMAL:
			z[5] += AKT_SCHUEBE[akt]
		Dammbruch.MAUER:
			z[5] += AKT_SCHUEBE[akt] / 2
	var mehr := (Sim.STUFE_RATE if s.stufe >= Sim.V_TRUPPS else 1.0) * (1.25 if s.handel(Karten.LOCKSTOFF) else 1.0)
	for i in 1 if s.leben_spalte() == 1 else s.leben_spalte():
		z[i] = roundi(z[i] * mehr)
	return z

## Nach einem Sturm: Wie viele Karten gibt es über die eine hinaus? -1: diesmal gar keine.
static func anschreiben(s: Dammbruch) -> int:
	if s.nackt:
		return 0
	var plus := s.xp_bonus + (ZAEHLER_XP if s.has(Sim.ZAEHLER) else 0.0)
	s.vorrat += plus / (1.0 + maxf(0.0, plus) / XP_DECKEL) # mit Deckel, sonst bringt jedes Nichts noch mehr Karten für noch mehr Nichts
	var n := int(s.vorrat)
	s.vorrat -= n
	return maxi(-1, n)

## Welche normale Art steht für eine Wurf-Quelle, die keine Truppe ist?
static func werfer(s: Dammbruch) -> int:
	var k := s.beste_art()
	return k if k < Sim.KINDS else Sim.MIX[k - Sim.KNOCHEN][0]

## Ein Knall vom Kessel oder von einem Fundstück wirft alle um, die er nicht erledigt.
static func stoss(s: Dammbruch, p: Vector2, r: float) -> void:
	if s.nackt or s.stoss_ab > s.time:
		return
	s.stoss_ab = s.time + STOSS_RUHE
	var k := werfer(s)
	for e in s.enemies:
		if s.frei(e) and not s.riese(e) and e.pos.distance_squared_to(p) <= r * r:
			s.werfen(e, e.pos - p + Vector2.from_angle(e.id), STOSS, false, 0, k)

## Der alte Kessel tritt: Wer getroffen ist, fliegt.
static func tritt(s: Sim, e: Sim.Unit, stufe: int) -> void:
	var d := s as Dammbruch
	if d != null and not d.nackt and d.frei(e) and not d.riese(e):
		d.werfen(e, e.pos - d.kp, ALT_WURF.x + ALT_WURF.y * stufe, false, 0, werfer(d))

## Hängt er am Käsefaden, reißt es alle anderen daran mit.
static func ziehen(s: Dammbruch, e: Sim.Unit, k: int, weit: float, glied: int, voll: float) -> void:
	s.am_faden = true
	var teil := voll * (FADEN_VOLL.x + FADEN_VOLL.y * s.kinds())
	for o: Sim.Unit in s.faden:
		if o != e and s.frei(o):
			s.umhauen(o, k, o.pos - e.pos, weit * 0.7, glied, teil)
	s.am_faden = false

## Zündet diese Truppe jene besonders oft?
static func partner(s: Dammbruch, a: int, b: int) -> int:
	for i in Duo.ANZAHL:
		if s.duos[i] and Duo.PAARE[i].has(a) and Duo.PAARE[i].has(b) and a != b:
			return i
	return -1

## Eine Mischung kann die Ausraster beider Zutaten, immer abwechselnd und schneller. true: Sie ist gerade beschäftigt.
static func mischung(s: Dammbruch, u: Sim.Unit) -> bool:
	var teile: Array = Sim.MIX[u.kind - Sim.KNOCHEN]
	var k: int = teile[u.r_teil]
	var vorher := u.r_cd
	var dran := false
	if k == Sim.MOPS or k == Sim.SCHLEIM: # diese beiden hängen sonst an ihrem eigenen Angriff
		u.r_cd -= Sim.TICK * s._haste()
		if u.r_cd <= 0.0:
			var t := s._densest(u.pos, 9.0)
			if t != null:
				u.r_cd = 2.6
				if k == Sim.SCHLEIM:
					s.knaller.append([t.pos, 0])
				else:
					Rausch.ring(s, t.pos, 3.6 * s.mass(k), k, 7.0, 1.0, "stoss")
	else:
		var echt := u.kind
		u.kind = k
		s.mischt = true
		dran = Rausch.takt(s, u)
		s.mischt = false
		u.kind = echt
	if u.r_cd > vorher and u.r_t <= 0.0: # fertig, jetzt ist die andere Zutat dran
		u.r_teil = 1 - u.r_teil
		u.r_cd *= MISCH_TEMPO
	return dran

# ---------------------------------------------------------------- Karten

## So sehr hilft ein Gewürz, Tauschgeschäft, eine Meisterkarte oder Mischung der Truppe k, wie Dammbruch.hilft
static func hilft(s: Dammbruch, id: String, k: int) -> float:
	var i := Sim.num(id)
	match id[0]:
		"g":
			return 0.0 if not Karten.schmeckt(k, i / 2) else 1.0 if s.raging(k) else 0.3
		"f":
			return 2.0 if Sim.MIX[i].has(k) else 0.0
		"p", "m":
			return 1.4 * Karten.passt(s, id)
	return 0.0
