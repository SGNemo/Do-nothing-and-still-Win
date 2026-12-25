class_name KlappeBot
extends RefCounted
## Spielt den Versuch "Klappe!" von selbst: fürs Messen (tools/klappe.gd) und fürs Vorführen (Startoption auto=).

static func wert(k: Klappe) -> float:
	var d := k.dreh()
	d.alles()
	return minf(d.wert(), d.ziel() * 3) + d.lacher * 0.0001

static func zug(k: Klappe, wie: String, w: RandomNumberGenerator) -> Array:
	var zuege: Array = []
	for id in k.angebot:
		for m in Klappe.MARKEN:
			zuege.append([id, m])
	if wie == "blind":
		return zuege[w.randi() % zuege.size()]
	if wie == "naheliegend":
		var paar: Array = []
		for i in 4:
			paar.append(zuege[w.randi() % zuege.size()])
		zuege = paar
	else:
		for a in Klappe.MARKEN:
			for b in range(a + 1, Klappe.MARKEN):
				if k.buehne[a] != null or k.buehne[b] != null:
					zuege.append([a, b])
	var alt := k.buehne.duplicate(true)
	var beste: Array = []
	var bw := -1.0
	for z: Array in zuege:
		tu(k, z)
		var v := wert(k) + w.randf() * 0.5
		k.buehne = alt.duplicate(true)
		if v > bw:
			bw = v
			beste = z
	return beste

static func tu(k: Klappe, z: Array) -> void:
	if z[0] is String:
		k.setzen(z[0], z[1])
	else:
		k.umstellen(z[0], z[1])
