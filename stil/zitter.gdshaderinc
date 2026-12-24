// Zitternde Tuschelinien (Boiling Lines): Die Umrisse werden sieben- bis achtmal je Sekunde neu "gezeichnet", wie auf Folie.
// Takt und Stärke setzt stil/film.gd als globale Werte. Stärke 0 heißt: genau das gezeichnete Bild.
global uniform float film_takt; // zählt die Zeichnungen hoch, eine Zeichnung je ganze Zahl
global uniform float film_zittern; // 0 bis 1

// Weiches, zufälliges Feld, etwa -1 bis 1. p: Ort, eine Welle ist gut 6 Einheiten lang. versatz: feste Zahl je Figur (0 bis 1), dann wechseln nicht alle im selben Bild.
vec2 zitter(vec2 p, float versatz) {
	float n = floor(film_takt + versatz) + versatz * 57.0;
	vec4 s = fract(n * vec4(0.6180, 0.4142, 0.7320, 0.2361)) * 6.2832;
	return sin(p.yx * vec2(1.0, 1.13) + s.xy) * 0.62 + sin(p * vec2(2.3, 2.1) + p.yx * 0.7 + s.zw) * 0.38;
}

// Verschiebt einen Bildzugriff. punkt: Größe eines Bildpunkts in UV (1 / Bildgröße), weit: Ausschlag in Bildpunkten, welle: Bildpunkte je Einheit.
vec2 zitter_uv(vec2 uv, vec2 punkt, float versatz, float weit, float welle) {
	return uv + zitter(uv / punkt / welle, versatz) * punkt * weit * film_zittern;
}
