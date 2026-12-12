extends Node
## Selbsttest des Startbildschirms: fotografiert die Auswahl, wählt Marian,
## drückt „Los geht's!“ und fotografiert die Spielsicht danach.
##
## Start: godot --path . -- --probe-start   (Fotos in bau/probe/start-*.png)


func _ready() -> void:
	_ablauf()


func _ablauf() -> void:
	var auswahl := get_parent().get_node("Auswahl")
	var probe := preload("res://skripte/probe.gd").new()
	var ordner: String = probe._ordner()
	probe.free()
	await get_tree().create_timer(1.5).timeout
	await _foto(ordner, "start-1-auswahl")
	auswahl.call("_waehle", &"marian")
	await get_tree().create_timer(1.2).timeout
	await _foto(ordner, "start-2-marian")
	auswahl.call("_starten")
	await get_tree().create_timer(2.0).timeout
	await _foto(ordner, "start-3-los")
	var figur := get_parent().get_node("Spielfigur")
	print("PROBE-START wer=%s sichtbar=%s" % [figur.get("wer"), figur.visible])
	get_tree().quit(0 if figur.get("wer") == "marian" and figur.visible else 1)


func _foto(ordner: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ordner.path_join(name + ".png"))
