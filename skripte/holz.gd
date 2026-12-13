class_name Holz
extends Antippbar
## Ein Stück Holz im Schnee. Antippen schickt die Spielfigur hin, sie hebt
## es auf; danach fliegt es zur Feuerstelle.

signal gesammelt(holz: Holz)

var _scheit: Node3D


func _ready() -> void:
	super()
	hinweis_hoehe = 0.3
	_scheit = Node3D.new()
	add_child(_scheit)
	var rinde := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = 0.07
	z.bottom_radius = 0.08
	z.height = 0.7
	z.material = _stoff(Color(0.42, 0.27, 0.16))
	rinde.mesh = z
	rinde.rotation.z = PI / 2
	rinde.position.y = 0.08
	_scheit.add_child(rinde)
	for seite in [-1, 1]:
		var schnitt := MeshInstance3D.new()
		var s := CylinderMesh.new()
		s.top_radius = 0.065
		s.bottom_radius = 0.065
		s.height = 0.01
		s.material = _stoff(Color(0.82, 0.66, 0.44))
		schnitt.mesh = s
		schnitt.rotation.z = PI / 2
		schnitt.position = Vector3(0.352 * seite, 0.08, 0)
		_scheit.add_child(schnitt)
	_scheit.rotation.y = randf() * TAU
	_form(Vector3(0.9, 0.5, 0.9), 0.2)


func angetippt(figur: Node3D) -> void:
	if erledigt:
		return
	figur.call("gehe_hin_und", self, _aufgehoben)


func _aufgehoben() -> void:
	if erledigt:
		return
	erledigt = true
	collision_layer = 0
	Ton.spiele("holz", -2.0)
	gesammelt.emit(self)


## Fliegt im Bogen zur Feuerstelle und bleibt dort liegen.
func fliege_zu(ziel: Vector3, drehung: float) -> void:
	var start := global_position + Vector3.UP * 0.9
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		global_position = start.lerp(ziel, t) + Vector3.UP * sin(PI * t) * 1.2, 0.0, 1.0, 0.7)
	tw.parallel().tween_property(_scheit, "rotation:y", drehung, 0.7)
	await tw.finished
