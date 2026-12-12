class_name Spielstand
## Merkt sich, welches Kapitel zuletzt geschafft wurde (user://stand.cfg),
## damit es nach dem Startbildschirm beim nächsten offenen Kapitel weitergeht.
## Die Selbsttests speichern nichts.

const DATEI := "user://stand.cfg"
const LETZTES_KAPITEL := 2


static func geschafft() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(DATEI) != OK:
		return 0
	return int(cfg.get_value("stand", "geschafft", 0))


static func naechstes() -> int:
	return clampi(geschafft() + 1, 1, LETZTES_KAPITEL)


static func speichere(kapitel: int) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--probe"):
			return
	if kapitel <= geschafft():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("stand", "geschafft", kapitel)
	cfg.save(DATEI)


## Lädt den Wald neu und startet dort gleich das Kapitel mit der Figur.
static func weiter(baum: SceneTree, figur: String, kapitel: int) -> void:
	Engine.set_meta(&"weiter", {"figur": figur, "kapitel": kapitel})
	baum.reload_current_scene()
