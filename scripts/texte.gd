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
