class_name Figuren
## Alle Figuren des Spiels an einem Ort. Jede .glb kommt aus
## werkzeuge/<name>.py. Die Menschen teilen sich die Bewegungen aus der
## Universal Animation Library; Funke bringt als Drache eigene mit.

const AUSSEHEN := {
	&"robin": preload("res://figuren/robin/robin.glb"),
	&"marian": preload("res://figuren/marian/marian.glb"),
	&"little_john": preload("res://figuren/little_john/little_john.glb"),
	&"much": preload("res://figuren/much/much.glb"),
	&"sheriff": preload("res://figuren/sheriff/sheriff.glb"),
	&"weihnachtsmann": preload("res://figuren/weihnachtsmann/weihnachtsmann.glb"),
	&"tuck": preload("res://figuren/tuck/tuck.glb"),
	&"wache": preload("res://figuren/wache/wache.glb"),
	&"funke": preload("res://figuren/funke/funke.glb"),
}
const BEWEGUNGEN := preload("res://figuren/bewegungen/ual_standard.glb")

## Unsere Namen für Bewegungen -> Namen in der Bibliothek der Menschen.
## Figuren mit eigenen Bewegungen (Funke) heißen sie direkt so.
const MENSCHEN := {&"stehen": &"Idle", &"laufen": &"Jog_Fwd", &"gehen": &"Walk"}


## Hängt die Figur `wer` unter `koerper` und gibt den Bewegungsspieler
## zurück, der sie bewegt: ihren eigenen, falls sie einen mitbringt, sonst
## `bewegung` mit den Menschen-Bewegungen.
## Die Figuren schauen nach +Z, Spielfigur und Begleiter nach -Z.
static func zeige(wer: StringName, koerper: Node3D, bewegung: AnimationPlayer) -> AnimationPlayer:
	for alt in koerper.get_children():
		alt.queue_free()
	var figur: Node3D = AUSSEHEN[wer].instantiate()
	figur.rotation.y = PI
	koerper.add_child(figur)
	var eigener := figur.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if eigener:
		return eigener
	if not bewegung.has_animation_library(&""):
		bewegung.add_animation_library(&"", BEWEGUNGEN)
	bewegung.root_node = bewegung.get_path_to(figur)
	return bewegung


## Name der Bewegung `art` (stehen, laufen, gehen) für diesen Spieler.
static func bewegung(spieler: AnimationPlayer, art: StringName) -> StringName:
	if spieler.has_animation(art):
		return art
	return MENSCHEN.get(art, art)
