extends Node
## Selbsttest für Kapitel 1: spielt es von allein durch (Sprechblasen gehen
## selbst weiter, die Figur zielt der Reihe nach auf alle Ziele) und macht
## unterwegs Fotos. Exit-Code 0, wenn das Kapitel geschafft ist.
##
## Start: godot --path . -- --probe-kapitel1 [--figur=marian]

const HOECHSTENS := 120.0

var _ordner := ""
var _fotos := {}


func _ready() -> void:
	var probe := preload("res://skripte/probe.gd").new()
	_ordner = probe._ordner()
	probe.free()
	_ablauf()


func _ablauf() -> void:
	var wald := get_parent()
	var kapitel := wald.get_node("Kapitel1")
	var figur := wald.get_node("Spielfigur")
	var fertig := [false]
	kapitel.geschafft.connect(func() -> void: fertig[0] = true)
	var zeit := 0.0
	while not fertig[0] and zeit < HOECHSTENS:
		await get_tree().create_timer(0.25).timeout
		zeit += 0.25
		var ziele := get_tree().get_nodes_in_group(&"__keine__")
		for knoten in wald.get_children():
			if knoten is Ziel and not knoten.ist_getroffen:
				ziele.append(knoten)
		if ziele.size() == 3 and not _fotos.has(ziele[0].art):
			_fotos[ziele[0].art] = true
			await get_tree().create_timer(0.6).timeout
			await _foto("k1-%d-ziele" % ziele[0].art)
		if ziele.size() > 0 and not figur.call("ist_beschaeftigt"):
			figur.call("ziele_auf", ziele[0])
		var weihnachtsmann := wald.get_node("Gelaende/Weihnachtsmann")
		if weihnachtsmann.visible and not _fotos.has("wm") and weihnachtsmann.global_position.distance_to(kapitel.WEIHNACHTSMANN_ZIEL) < 0.2:
			_fotos["wm"] = true
			await _foto("k1-3-weihnachtsmann")
	await get_tree().create_timer(1.0).timeout
	await _foto("k1-4-ende")
	print("PROBE-KAPITEL1 geschafft=%s zeit=%.1f" % [fertig[0], zeit])
	get_tree().quit(0 if fertig[0] else 1)


func _foto(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_ordner.path_join(name + ".png"))
