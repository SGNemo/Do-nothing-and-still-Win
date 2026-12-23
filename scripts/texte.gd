class_name Texte
extends RefCounted
## Sprachen. Deutsch steht im Code, jede weitere Sprache ist eine Datei in texte/: Deutsch, Tabulator, Übersetzung.
## Neue Sprache: Datei anlegen und hier eintragen. Prüfen mit tools/texte.gd.

const LANGS := {"de": "Deutsch", "en": "English"}

static func table(lang: String) -> Dictionary:
	var out := {}
	for row in FileAccess.get_file_as_string("res://texte/%s.tsv" % lang).split("\n"):
		var c := row.trim_suffix("\r").split("\t")
		if c.size() >= 2 and not row.begins_with("#"):
			out[c[0].replace("\\n", "\n")] = c[1].replace("\\n", "\n")
	return out

static func setup() -> void:
	for lang: String in LANGS:
		if lang == "de":
			continue
		var t := Translation.new()
		t.locale = lang
		var all := table(lang)
		for k: String in all:
			t.add_message(k, all[k])
		TranslationServer.add_translation(t)

## Gespeicherte Sprache, sonst die des Rechners, sonst Englisch.
static func use(lang: String) -> String:
	if not LANGS.has(lang):
		lang = "de" if OS.get_locale_language() == "de" else "en"
	TranslationServer.set_locale(lang)
	return lang

## Für Tests: sucht auf dem Bildschirm nach Wörtern, die nur im Deutschen vorkommen (Startoption woerter=1).
static var _only_de := {}
static var _seen := {}

static func hunt(n: Node) -> void:
	if _only_de.is_empty():
		var all := table("en")
		var en := {}
		for k: String in all:
			for w in _words(all[k]):
				en[w] = true
		for k: String in all:
			for w in _words(k):
				if not en.has(w):
					_only_de[w] = true
	if n is CanvasItem and not n.visible or n is CanvasLayer and not n.visible:
		return
	if n is Label or n is Button:
		var shown: String = n.atr(n.text) if n.can_auto_translate() else n.text
		for w in _words(shown):
			if _only_de.has(w) and not _seen.has(shown):
				_seen[shown] = true
				print("DEUTSCH: ", shown)
	for c in n.get_children():
		hunt(c)

static func _words(s: String) -> PackedStringArray:
	var out := PackedStringArray()
	var w := ""
	for c in s.to_lower() + " ":
		if c != c.to_upper() or c == "ß":
			w += c
		elif w != "":
			if w.length() > 2:
				out.append(w)
			w = ""
	return out
