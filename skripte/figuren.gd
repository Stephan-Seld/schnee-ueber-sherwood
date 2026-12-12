class_name Figuren
## Alle Figuren des Spiels an einem Ort. Jede .glb kommt aus
## werkzeuge/<name>.py; die Bewegungen teilen sich alle.

const AUSSEHEN := {
	&"robin": preload("res://figuren/robin/robin.glb"),
	&"marian": preload("res://figuren/marian/marian.glb"),
	&"little_john": preload("res://figuren/little_john/little_john.glb"),
	&"much": preload("res://figuren/much/much.glb"),
	&"sheriff": preload("res://figuren/sheriff/sheriff.glb"),
	&"weihnachtsmann": preload("res://figuren/weihnachtsmann/weihnachtsmann.glb"),
	&"tuck": preload("res://figuren/tuck/tuck.glb"),
	&"wache": preload("res://figuren/wache/wache.glb"),
}
const BEWEGUNGEN := preload("res://figuren/bewegungen/ual_standard.glb")


## Hängt die Figur `wer` unter `koerper` und richtet `bewegung` auf sie aus.
## Die Figuren schauen nach +Z, Spielfigur und Begleiter nach -Z.
static func zeige(wer: StringName, koerper: Node3D, bewegung: AnimationPlayer) -> Node3D:
	for alt in koerper.get_children():
		alt.queue_free()
	var figur: Node3D = AUSSEHEN[wer].instantiate()
	figur.rotation.y = PI
	koerper.add_child(figur)
	if not bewegung.has_animation_library(&""):
		bewegung.add_animation_library(&"", BEWEGUNGEN)
	bewegung.root_node = bewegung.get_path_to(figur)
	return figur
