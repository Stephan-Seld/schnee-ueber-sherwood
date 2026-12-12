class_name Antippbar
extends StaticBody3D
## Grundform für alles, was man im Wald antippen kann (Holz, Feuerstelle,
## Eis). Liegt auf der Physik-Ebene 3 („Ziele“); der Wald ruft
## `angetippt(figur)`, das Kapitel hört auf das Signal.

signal getippt(ding: Antippbar)

var erledigt := false
## Höhe über dem Boden, wo der Hinweispfeil ansetzt.
var hinweis_hoehe := 0.6


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	add_to_group(&"antippbar")


func angetippt(_figur: Node3D) -> void:
	if not erledigt:
		getippt.emit(self)


func treffpunkt() -> Vector3:
	return global_position + Vector3.UP * hinweis_hoehe


func _form(groesse: Vector3, hoehe: float) -> void:
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = groesse
	form.shape = box
	form.position.y = hoehe
	add_child(form)


func _stoff(farbe: Color, rauheit := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.roughness = rauheit
	return m
