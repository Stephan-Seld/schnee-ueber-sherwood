extends SceneTree
## Schneidet die sechs Gesichter aus jedem Ausdrucksblatt
## (vorlagen/figurenblaetter/<figur>-ausdruecke.jpeg, Raster 3×2) und legt
## sie als quadratische Bilder nach bilder/gesichter/<figur>_<ausdruck>.png.
##
## Aufruf aus dem Repo-Ordner:
##     godot --headless --path . -s res://werkzeuge/gesichter.gd

const FIGUREN := ["robin", "marian", "little-john", "much", "tuck", "sheriff", "wache", "weihnachtsmann", "funke"]
## Reihenfolge wie im Prompt (docs/prompts-figurenblaetter.md).
const AUSDRUECKE := ["froh", "staunend", "entschlossen", "traurig", "bang", "muede"]
const GROESSE := 320


func _initialize() -> void:
	for figur in FIGUREN:
		var blatt := Image.load_from_file(ProjectSettings.globalize_path("res://vorlagen/figurenblaetter/%s-ausdruecke.jpeg" % figur))
		blatt.convert(Image.FORMAT_RGB8)
		var zelle := Vector2i(blatt.get_width() / 3, blatt.get_height() / 2)
		for i in 6:
			var ecke := Vector2i((i % 3) * zelle.x, (i / 3) * zelle.y)
			var rahmen := _inhalt(blatt, Rect2i(ecke, zelle))
			# Quadrat über Kopf und Schultern: so breit wie der Inhalt, oben bündig.
			var seite := mini(maxi(rahmen.size.x, int(rahmen.size.y * 0.8)), mini(zelle.x, zelle.y))
			var mitte_x := rahmen.position.x + rahmen.size.x / 2
			var ausschnitt := Rect2i(mitte_x - seite / 2, rahmen.position.y - int(seite * 0.04), seite, seite)
			ausschnitt.position.x = clampi(ausschnitt.position.x, 0, blatt.get_width() - seite)
			ausschnitt.position.y = clampi(ausschnitt.position.y, 0, blatt.get_height() - seite)
			var bild := blatt.get_region(ausschnitt)
			bild.resize(GROESSE, GROESSE, Image.INTERPOLATE_LANCZOS)
			var name: String = (figur as String).replace("-", "_")
			bild.save_png(ProjectSettings.globalize_path("res://bilder/gesichter/%s_%s.png" % [name, AUSDRUECKE[i]]))
	print("fertig")
	quit()


## Kleinstes Rechteck in `feld`, das alles Nicht-Weiße enthält.
func _inhalt(bild: Image, feld: Rect2i) -> Rect2i:
	var x0 := feld.end.x
	var y0 := feld.end.y
	var x1 := feld.position.x
	var y1 := feld.position.y
	for y in range(feld.position.y + 8, feld.end.y - 8, 3):
		for x in range(feld.position.x + 8, feld.end.x - 8, 3):
			var c := bild.get_pixel(x, y)
			if c.r + c.g + c.b < 2.7:
				x0 = mini(x0, x)
				y0 = mini(y0, y)
				x1 = maxi(x1, x)
				y1 = maxi(y1, y)
	return Rect2i(x0, y0, x1 - x0, y1 - y0)
