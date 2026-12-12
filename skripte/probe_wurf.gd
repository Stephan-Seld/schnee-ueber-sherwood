extends Node
## Selbsttest für Schießen und Werfen: stellt eine Zielscheibe vor die
## Figur, lässt Robin schießen und Marian werfen und fotografiert dabei
## alle 0,12 s von der Seite. Start: godot --path . -- --probe-wurf
## Die Bilder landen in bau/probe/wurf-<wer>-NN.png.

const ABSTAND := 7.0


func _ready() -> void:
	_ablauf()


func _ablauf() -> void:
	var figur := get_parent().get_node("Spielfigur") as CharacterBody3D
	var ordner := ProjectSettings.globalize_path("res://bau/probe")
	DirAccess.make_dir_recursive_absolute(ordner)
	await get_tree().create_timer(1.0).timeout
	for wer in ["robin", "marian"]:
		figur.call("zeige", wer)
		await get_tree().create_timer(0.5).timeout
		var ziel := Ziel.new()
		get_parent().add_child(ziel)
		ziel.global_position = figur.global_position + Vector3(0, 0, -ABSTAND)
		var kamera := Camera3D.new()
		kamera.fov = 35.0
		get_parent().add_child(kamera)
		var mitte := figur.global_position + Vector3(0, 1.0, -0.4)
		kamera.global_position = mitte + Vector3(3.0, 0.4, -1.4)
		kamera.look_at(mitte)
		var spielkamera := get_viewport().get_camera_3d()
		kamera.make_current()
		figur.call("ziele_auf", ziel)
		var nr := 0
		while figur.call("ist_beschaeftigt") and nr < 40:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(ordner.path_join("wurf-%s-%02d.png" % [wer, nr]))
			nr += 1
			await get_tree().create_timer(0.12).timeout
		print("PROBE-WURF ", wer, " bilder=", nr, " getroffen=", ziel.ist_getroffen)
		spielkamera.make_current()
		kamera.queue_free()
		ziel.queue_free()
	get_tree().quit()
