class_name Ziel
extends StaticBody3D
## Etwas, das man treffen kann: eine Zielscheibe oder ein Apfel auf einem
## Pfahl. Antippen lässt die Spielfigur zielen; jeder Wurf trifft.
## Liegt auf der Physik-Ebene 3 („Ziele“), damit der Wald Antippen von
## Laufen unterscheiden kann.

signal getroffen(ziel: Ziel)

enum Art { SCHEIBE, APFEL }

@export var art := Art.SCHEIBE

var ist_getroffen := false
var _mitte: Node3D  # dort landet das Geschoss
var _apfel: MeshInstance3D
var _scheibe: Node3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	_mitte = Node3D.new()
	add_child(_mitte)
	if art == Art.SCHEIBE:
		_baue_scheibe()
	else:
		_baue_apfel()


func angetippt(figur: Node3D) -> void:
	if not ist_getroffen:
		figur.call("ziele_auf", self)


func treffpunkt() -> Vector3:
	return _mitte.global_position


## Wird vom Geschoss gerufen, wenn es ankommt.
func treffer(geschoss: Node3D) -> void:
	if ist_getroffen:
		geschoss.queue_free()
		return
	ist_getroffen = true
	if art == Art.SCHEIBE:
		# Das Geschoss bleibt stecken bzw. kleben, die Scheibe wackelt.
		var welt := geschoss.global_transform
		geschoss.get_parent().remove_child(geschoss)
		_scheibe.add_child(geschoss)
		geschoss.global_transform = welt
		var tw := create_tween()
		for winkel in [-0.18, 0.12, -0.06, 0.0]:
			tw.tween_property(_scheibe, "rotation:x", winkel, 0.12)
	else:
		geschoss.queue_free()
		var start := _apfel.position
		var tw := create_tween()
		tw.tween_property(_apfel, "position", start + Vector3(0.25, -start.y + 0.06, 0.15), 0.45) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_apfel, "rotation:z", -2.5, 0.45)
	_funkeln()
	getroffen.emit(self)


func _baue_scheibe() -> void:
	var holz := _stoff(Color(0.45, 0.3, 0.18), 0.9)
	for x in [-0.32, 0.32]:
		var bein := MeshInstance3D.new()
		var zylinder := CylinderMesh.new()
		zylinder.top_radius = 0.035
		zylinder.bottom_radius = 0.04
		zylinder.height = 1.25
		zylinder.material = holz
		bein.mesh = zylinder
		bein.position = Vector3(x, 0.6, 0.12)
		bein.rotation.x = -0.18
		add_child(bein)
	_scheibe = Node3D.new()
	_scheibe.position = Vector3(0, 1.0, 0)
	add_child(_scheibe)
	var ringe := [[0.5, Color(0.92, 0.9, 0.84)], [0.4, Color(0.72, 0.16, 0.12)], [0.29, Color(0.92, 0.9, 0.84)],
			[0.18, Color(0.72, 0.16, 0.12)], [0.08, Color(0.95, 0.78, 0.25)]]
	for i in ringe.size():
		var ring := MeshInstance3D.new()
		var z := CylinderMesh.new()
		z.top_radius = ringe[i][0]
		z.bottom_radius = ringe[i][0]
		z.height = 0.06
		z.radial_segments = 40
		z.material = _stoff(ringe[i][1], 0.85)
		ring.mesh = z
		ring.rotation.x = PI / 2
		ring.position.z = 0.012 * i
		_scheibe.add_child(ring)
	_mitte.position = Vector3(0, 1.0, 0.09)
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 1.6, 0.4)
	form.shape = box
	form.position = Vector3(0, 0.8, 0)
	add_child(form)


func _baue_apfel() -> void:
	var pfahl := MeshInstance3D.new()
	var zylinder := CylinderMesh.new()
	zylinder.top_radius = 0.07
	zylinder.bottom_radius = 0.08
	zylinder.height = 1.0
	zylinder.material = _stoff(Color(0.42, 0.28, 0.17), 0.9)
	pfahl.mesh = zylinder
	pfahl.position.y = 0.5
	add_child(pfahl)
	var schnee := MeshInstance3D.new()
	var kappe := CylinderMesh.new()
	kappe.top_radius = 0.06
	kappe.bottom_radius = 0.085
	kappe.height = 0.04
	kappe.material = _stoff(Color(0.97, 0.98, 1.0), 0.6)
	schnee.mesh = kappe
	schnee.position.y = 1.01
	add_child(schnee)
	_apfel = MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 0.1
	kugel.height = 0.19
	kugel.material = _stoff(Color(0.78, 0.12, 0.1), 0.45)
	_apfel.mesh = kugel
	_apfel.position.y = 1.12
	add_child(_apfel)
	var stiel := MeshInstance3D.new()
	var s := CylinderMesh.new()
	s.top_radius = 0.008
	s.bottom_radius = 0.01
	s.height = 0.06
	s.material = _stoff(Color(0.35, 0.22, 0.12), 0.9)
	stiel.mesh = s
	stiel.position.y = 0.11
	_apfel.add_child(stiel)
	var blatt := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 0.03
	b.height = 0.012
	b.material = _stoff(Color(0.3, 0.55, 0.22), 0.7)
	blatt.mesh = b
	blatt.position = Vector3(0.03, 0.12, 0)
	blatt.rotation.z = -0.5
	_apfel.add_child(blatt)
	_mitte.position = Vector3(0, 1.12, 0)
	var form := CollisionShape3D.new()
	var kapsel := CapsuleShape3D.new()
	kapsel.radius = 0.3
	kapsel.height = 1.4
	form.shape = kapsel
	form.position.y = 0.75
	add_child(form)


## Kleine goldene Sterne an der Trefferstelle.
func _funkeln() -> void:
	var funken := CPUParticles3D.new()
	funken.one_shot = true
	funken.amount = 24
	funken.lifetime = 0.8
	funken.explosiveness = 0.95
	funken.direction = Vector3(0, 1, 1)
	funken.spread = 70.0
	funken.initial_velocity_min = 1.5
	funken.initial_velocity_max = 3.0
	funken.gravity = Vector3(0, -4, 0)
	funken.scale_amount_min = 0.5
	funken.scale_amount_max = 1.0
	var stern := SphereMesh.new()
	stern.radius = 0.03
	stern.height = 0.06
	var leuchten := StandardMaterial3D.new()
	leuchten.albedo_color = Color(1.0, 0.85, 0.3)
	leuchten.emission_enabled = true
	leuchten.emission = Color(1.0, 0.8, 0.3)
	leuchten.emission_energy_multiplier = 2.0
	stern.material = leuchten
	funken.mesh = stern
	add_child(funken)
	funken.global_position = treffpunkt()
	funken.emitting = true
	get_tree().create_timer(1.5).timeout.connect(funken.queue_free)


func _stoff(farbe: Color, rauheit: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.roughness = rauheit
	return m
