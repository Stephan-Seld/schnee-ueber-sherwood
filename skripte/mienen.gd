class_name Mienen
## Welches Gesicht die Sprechblase zu einem Satz zeigt. Die Bilder kommen
## aus den Ausdrucksblättern (werkzeuge/gesichter.gd) und liegen unter
## bilder/gesichter/<figur>_<miene>.png. Die Kennungen sind die aus
## docs/sprechtexte.md, ohne die Endung _robin/_marian.

const GESICHTER := "res://bilder/gesichter/%s_%s.png"

const MIENE := {
	# Kapitel 1
	"k1_05": "staunend", "k1_06": "traurig", "k1_07": "traurig", "k1_08": "traurig",
	"k1_09": "entschlossen", "k1_12": "entschlossen",
	# Kapitel 2
	"k2_02": "entschlossen", "k2_03": "staunend", "k2_04": "bang", "k2_05": "entschlossen",
	"k2_09": "entschlossen", "k2_11": "traurig", "k2_12": "entschlossen", "k2_zisch": "entschlossen",
	# Kapitel 3
	"k3_01": "entschlossen", "k3_02": "bang", "k3_03": "entschlossen", "k3_04": "staunend",
	"k3_05": "bang", "k3_07": "entschlossen", "k3_08": "staunend", "k3_09": "entschlossen",
	"k3_10": "entschlossen", "k3_11": "entschlossen", "k3_12": "traurig", "k3_13": "entschlossen",
	# Kapitel 4
	"k4_03": "traurig", "k4_04": "entschlossen", "k4_08": "staunend", "k4_10": "staunend",
}


## Pfad zum Gesicht von `sprecher` für den Satz `kennung`, oder "", wenn es
## keins gibt (z. B. „Alle“). Ohne Eintrag schaut die Figur froh.
static func bild(sprecher: String, kennung: String) -> String:
	var figur := sprecher.to_lower().replace(" ", "_")
	var schluessel := kennung.trim_suffix("_robin").trim_suffix("_marian")
	var pfad := GESICHTER % [figur, MIENE.get(schluessel, "froh")]
	return pfad if ResourceLoader.exists(pfad) else ""
