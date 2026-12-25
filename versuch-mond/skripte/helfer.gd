class_name Helfer
extends RefCounted
## Stellt eine Reihe durch Ausprobieren gut auf. Nur für Messungen und Probefilme.

static func schaetz(r: Regeln) -> float:
	return (r.wurf(1).weit + r.wurf(2).weit + r.wurf(3).weit) / 3.0

static func ordne(r: Regeln, b: RandomNumberGenerator, versuche: int) -> float:
	while r.reihe.size() < r.plaetze() and r.bank.size() > 0:
		r.reihe.append(r.bank.pop_back())
	var best := schaetz(r)
	for v in versuche:
		var a := b.randi_range(0, r.reihe.size() - 1)
		if r.bank.size() > 0 and b.randf() < 0.4:
			var c := b.randi_range(0, r.bank.size() - 1)
			var t := r.reihe[a]; r.reihe[a] = r.bank[c]; r.bank[c] = t
			var n := schaetz(r)
			if n >= best: best = n
			else:
				t = r.reihe[a]; r.reihe[a] = r.bank[c]; r.bank[c] = t
		else:
			var c := b.randi_range(0, r.reihe.size() - 1)
			var alt := r.reihe.duplicate()
			var k: Regeln.Kerl = r.reihe.pop_at(a)
			r.reihe.insert(c, k)
			var n := schaetz(r)
			if n >= best: best = n
			else: r.reihe = alt
	return best

static func probe(r: Regeln, c: int, b: RandomNumberGenerator, v: int) -> float:
	var q := Regeln.new()
	q.runde = r.runde; q.plan = r.plan
	for k in r.reihe: q.reihe.append(kopie(k))
	for k in r.bank: q.bank.append(kopie(k))
	q.nimm(c)
	return ordne(q, b, v)

static func kopie(k: Regeln.Kerl) -> Regeln.Kerl:
	var n := Regeln.Kerl.new(k.art, k.stufe)
	n.wuchs = k.wuchs
	return n
