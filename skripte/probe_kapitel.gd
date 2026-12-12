extends Node
## Selbsttest für ein Kapitel: spielt es von allein durch. Sprechblasen
## gehen selbst weiter; wartet das Kapitel auf einen Ort, läuft die Figur
## hin; alles Antippbare (Ziele, Holz, Feuer, Eis) wird der Reihe nach
## angetippt. Macht unterwegs Fotos; Exit-Code 0, wenn das Kapitel geschafft ist.
##
## Start: godot --path . -- --probe-kapitelN [--figur=marian]

const HOECHSTENS := 180.0

var _ordner := ""
var _name := ""


func _ready() -> void:
	var probe := preload("res://skripte/probe.gd").new()
	_ordner = probe._ordner()
	probe.free()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe-kapitel"):
			_name = "k" + a.trim_prefix("--probe-kapitel")
	_ablauf()


func _ablauf() -> void:
	var wald := get_parent()
	var kapitel := wald.get_node("Kapitel")
	var figur := wald.get_node("Spielfigur")
	var fertig := [false]
	kapitel.geschafft.connect(func() -> void: fertig[0] = true)
	var zeit := 0.0
	var foto_zeit := 0.0
	var nummer := 0
	while not fertig[0] and zeit < HOECHSTENS:
		await get_tree().create_timer(0.25).timeout
		zeit += 0.25
		foto_zeit += 0.25
		if foto_zeit >= 3.0:
			foto_zeit = 0.0
			nummer += 1
			await _foto("%s-%02d" % [_name, nummer])
		if figur.call("ist_beschaeftigt") or _blase_wartet(kapitel):
			continue
		var ort = kapitel.get("wartet_auf_ort")
		if ort != null:
			figur.call("laufe_zu", ort)
			continue
		var offen := []
		for knoten in get_tree().get_nodes_in_group(&"antippbar"):
			if not knoten.erledigt and knoten.is_visible_in_tree() and kapitel.call("darf_antippen", knoten):
				offen.append(knoten)
		for knoten in get_tree().get_nodes_in_group(&"ziele"):
			if not knoten.ist_getroffen and knoten.is_visible_in_tree():
				offen.append(knoten)
		if not offen.is_empty():
			offen[0].angetippt(figur)
	await get_tree().create_timer(1.0).timeout
	await _foto("%s-ende" % _name)
	print("PROBE-KAPITEL %s geschafft=%s zeit=%.1f" % [_name, fertig[0], zeit])
	get_tree().quit(0 if fertig[0] else 1)


## Solange eine Sprechblase offen ist, tippt ein Kind nichts anderes an.
func _blase_wartet(kapitel: Node) -> bool:
	for kind in kapitel.get_children():
		if kind is Sprechblase and kind.wartet():
			return true
	return false


func _foto(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_ordner.path_join(name + ".png"))
