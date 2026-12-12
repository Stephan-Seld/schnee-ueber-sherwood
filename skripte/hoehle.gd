class_name Hoehle
extends Node3D
## Funkes Höhle samt Lichtung davor (Kapitel 2): Felsen als Höhle mit
## Öffnung zur Feuerstelle, dazu eine Felsenge im Osten, die Eisblöcke
## versperren. Wird gebaut, bevor der Wald seine begehbare Fläche
## berechnet, damit die Wege um die Felsen herumführen.

## Mitte der Lichtung um die Höhle; dort wachsen keine Bäume.
const LICHTUNG := Vector3(12.0, 0.0, -18.0)
const LICHTUNG_RADIUS := 7.5
const HOEHLE := Vector3(11.4, 0.0, -19.8)
const FEUER := Vector3(9.4, 0.0, -15.8)
const FUNKE := Vector3(10.6, 0.0, -18.2)
## Wohin die Bande zuerst geht (vor der Höhle).
const ANKUNFT := Vector3(8.4, 0.0, -13.6)
const HOLZ := [Vector3(6.8, 0, -12.8), Vector3(13.8, 0, -13.2), Vector3(7.4, 0, -19.6),
		Vector3(14.6, 0, -15.0), Vector3(5.8, 0, -16.4)]
const EIS := [Vector3(16.0, 0, -17.3), Vector3(16.3, 0, -18.8), Vector3(16.6, 0, -20.3)]

const FELS := Color(0.5, 0.5, 0.52)


static func ist_frei(ort: Vector3) -> bool:
	return Vector2(ort.x - LICHTUNG.x, ort.z - LICHTUNG.z).length() < LICHTUNG_RADIUS


## Baut Höhle und Felsen; die Kollisionen kommen unter `gelaende`, damit
## sie in die begehbare Fläche eingehen.
func baue(gelaende: Node3D) -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 77
	var offen := (FEUER - HOEHLE).normalized()
	var offen_winkel := atan2(offen.z, offen.x)
	# Felsen im Hufeisen um die Höhle, die Öffnung zeigt zur Feuerstelle.
	for i in 11:
		var w := offen_winkel + deg_to_rad(40) + deg_to_rad(280) * i / 10.0
		var r := 2.3 + zufall.randf_range(-0.2, 0.2)
		var ort := HOEHLE + Vector3(cos(w) * r, 0, sin(w) * r)
		_fels(gelaende, ort, Vector3(1.3, 1.6, 1.3) * zufall.randf_range(0.9, 1.25), zufall)
	# Dach
	_fels(gelaende, HOEHLE + Vector3(0, 2.2, 0) - offen * 0.4, Vector3(2.9, 1.2, 2.6), zufall, false)
	# Dunkler Boden in der Höhle
	var boden := MeshInstance3D.new()
	var scheibe := CylinderMesh.new()
	scheibe.top_radius = 2.0
	scheibe.bottom_radius = 2.0
	scheibe.height = 0.02
	scheibe.material = _stoff(Color(0.28, 0.25, 0.23), 1.0)
	boden.mesh = scheibe
	boden.position = HOEHLE + Vector3(0, 0.01, 0)
	add_child(boden)
	# Felsenge im Osten, durch die der Weg zur Burg führt.
	_fels(gelaende, Vector3(16.3, 0, -15.4), Vector3(1.7, 2.2, 1.5), zufall)
	_fels(gelaende, Vector3(15.6, 0, -14.0), Vector3(1.3, 1.5, 1.2), zufall)
	_fels(gelaende, Vector3(17.0, 0, -22.3), Vector3(1.8, 2.4, 1.6), zufall)
	_fels(gelaende, Vector3(16.4, 0, -23.8), Vector3(1.3, 1.6, 1.3), zufall)


func _fels(gelaende: Node3D, ort: Vector3, groesse: Vector3, zufall: RandomNumberGenerator, mit_kollision := true) -> void:
	var fels := MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 0.5
	kugel.height = 1.0
	kugel.radial_segments = 12
	kugel.rings = 7
	kugel.material = _felsstoff()
	fels.mesh = kugel
	fels.scale = groesse
	fels.rotation = Vector3(zufall.randf_range(-0.2, 0.2), zufall.randf() * TAU, zufall.randf_range(-0.2, 0.2))
	fels.position = ort + Vector3(0, groesse.y * 0.32, 0)
	add_child(fels)
	var kappe := MeshInstance3D.new()
	var schnee := SphereMesh.new()
	schnee.radius = 0.5
	schnee.height = 0.5
	schnee.material = _stoff(Color(0.96, 0.97, 1.0), 0.7)
	kappe.mesh = schnee
	kappe.scale = Vector3(groesse.x * 0.85, groesse.y * 0.35, groesse.z * 0.85)
	kappe.position = ort + Vector3(0, groesse.y * 0.72, 0)
	add_child(kappe)
	if mit_kollision:
		var koerper := StaticBody3D.new()
		var form := CollisionShape3D.new()
		var zylinder := CylinderShape3D.new()
		zylinder.radius = maxf(groesse.x, groesse.z) * 0.45
		zylinder.height = 2.0
		form.shape = zylinder
		form.position.y = 1.0
		koerper.add_child(form)
		gelaende.add_child(koerper)
		koerper.global_position = ort


var _fels_stoff: StandardMaterial3D


func _felsstoff() -> StandardMaterial3D:
	if _fels_stoff == null:
		_fels_stoff = Burg.steinstoff(FELS, 0.35, false)
	return _fels_stoff


func _stoff(farbe: Color, rauheit: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.roughness = rauheit
	return m
