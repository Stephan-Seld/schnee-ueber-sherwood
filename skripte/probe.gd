extends Node
## Selbsttest: schickt die Figur durch den Wald, macht unterwegs drei
## Bildschirmfotos und beendet das Spiel. Exit-Code 0, wenn die Figur
## angekommen ist.
##
## Start: godot --path . -- --probe
## Die Bilder landen in bau/probe/ (im Editor-Lauf) bzw. user://probe/.

const ZIEL := Vector3(9.0, 0.0, -16.0)
const HOECHSTENS_SEKUNDEN := 20.0


func _ready() -> void:
	_ablauf()


func _ablauf() -> void:
	var figur := get_parent().get_node("Spielfigur") as CharacterBody3D
	var ordner := _ordner()

	await get_tree().create_timer(1.5).timeout
	await _foto(ordner, "1-start")

	var karte := figur.get_world_3d().navigation_map
	var erreichbar := NavigationServer3D.map_get_closest_point(karte, ZIEL)
	figur.call("laufe_zu", ZIEL)
	await get_tree().create_timer(2.5).timeout
	await _foto(ordner, "2-unterwegs")

	var frist := HOECHSTENS_SEKUNDEN
	while figur.call("ist_unterwegs") and frist > 0.0:
		await get_tree().create_timer(0.25).timeout
		frist -= 0.25
	await get_tree().create_timer(0.5).timeout
	await _foto(ordner, "3-angekommen")

	var ort := figur.global_position
	var rest := Vector2(ort.x - erreichbar.x, ort.z - erreichbar.z).length()
	print("PROBE ziel=%s erreichbar=%s ort=%s rest=%.2f fps=%d" % [
		ZIEL, erreichbar, ort, rest, Engine.get_frames_per_second()])
	get_tree().quit(0 if rest < 0.8 else 1)


func _ordner() -> String:
	if not OS.has_feature("editor"):
		DirAccess.make_dir_recursive_absolute("user://probe")
		return "user://probe"
	var bau := ProjectSettings.globalize_path("res://bau")
	var ordner := bau.path_join("probe")
	DirAccess.make_dir_recursive_absolute(ordner)
	# Ohne diese Datei würde Godot die Fotos als Spielinhalte importieren.
	if not FileAccess.file_exists(bau.path_join(".gdignore")):
		FileAccess.open(bau.path_join(".gdignore"), FileAccess.WRITE).close()
	return ordner


func _foto(ordner: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var bild := get_viewport().get_texture().get_image()
	bild.save_png(ordner.path_join(name + ".png"))
