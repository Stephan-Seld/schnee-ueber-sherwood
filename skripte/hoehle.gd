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

const FELS := Color(0.43, 0.43, 0.45)


static func ist_frei(ort: Vector3) -> bool:
	return Vector2(ort.x - LICHTUNG.x, ort.z - LICHTUNG.z).length() < LICHTUNG_RADIUS


## Baut Höhle und Felsen; die Kollisionen kommen unter `gelaende`, damit
## sie in die begehbare Fläche eingehen.
func baue(gelaende: Node3D) -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 77
	var offen := (FEUER - HOEHLE).normalized()
	var offen_winkel := atan2(offen.z, offen.x)
	# Große Felsen im Hufeisen um die Höhle, die Öffnung zeigt zur Feuerstelle.
	for i in 11:
		var w := offen_winkel + deg_to_rad(40) + deg_to_rad(280) * i / 10.0
		var r := 2.4 + zufall.randf_range(-0.2, 0.2)
		var ort := HOEHLE + Vector3(cos(w) * r, 0, sin(w) * r)
		var hinten := 1.0 - absf(angle_difference(w, offen_winkel + PI)) / PI
		var groesse := Vector3(1.7, 1.7 + 0.7 * hinten, 1.6) * zufall.randf_range(0.9, 1.2)
		_fels(gelaende, ort, groesse, zufall)
	# Kleinere Felsen obenauf, nach hinten höher, damit ein Hügel entsteht.
	for i in 7:
		var w := offen_winkel + deg_to_rad(80) + deg_to_rad(200) * i / 6.0
		var ort := HOEHLE + Vector3(cos(w) * 2.0, 1.2, sin(w) * 2.0)
		_fels(gelaende, ort, Vector3(1.3, 1.2, 1.2) * zufall.randf_range(0.85, 1.15), zufall, false)
	# Dach: eine breite Platte, die nach vorn über den Eingang ragt.
	var dach := HOEHLE + Vector3(0, 2.0, 0) - offen * 0.35
	_fels(gelaende, dach, Vector3(3.6, 1.1, 3.3), zufall, false, false)
	_eiszapfen(dach + offen * 1.35 + Vector3(0, -0.15, 0), offen, zufall)
	# Dunkler Boden in der Höhle, darauf Funkes Strohnest und ein warmer Schein.
	var boden := MeshInstance3D.new()
	var scheibe := CylinderMesh.new()
	scheibe.top_radius = 2.1
	scheibe.bottom_radius = 2.1
	scheibe.height = 0.02
	scheibe.material = _stoff(Color(0.28, 0.25, 0.23), 1.0)
	boden.mesh = scheibe
	boden.position = HOEHLE + Vector3(0, 0.01, 0)
	add_child(boden)
	_nest(HOEHLE - offen * 0.5)
	var schein := OmniLight3D.new()
	schein.light_color = Color(1.0, 0.6, 0.3)
	schein.light_energy = 0.45
	schein.omni_range = 3.0
	schein.position = HOEHLE + Vector3(0, 1.5, 0) - offen * 0.2
	add_child(schein)
	# Felsenge im Osten, durch die der Weg zur Burg führt.
	_fels(gelaende, Vector3(16.3, 0, -15.4), Vector3(1.9, 2.4, 1.7), zufall)
	_fels(gelaende, Vector3(15.6, 0, -14.0), Vector3(1.5, 1.6, 1.4), zufall)
	_fels(gelaende, Vector3(17.0, 0, -22.3), Vector3(2.0, 2.6, 1.8), zufall)
	_fels(gelaende, Vector3(16.4, 0, -23.8), Vector3(1.5, 1.7, 1.5), zufall)
	# Ein paar Brocken am Rand der Lichtung
	for ort in [Vector3(5.2, 0, -19.8), Vector3(14.0, 0, -11.6), Vector3(9.0, 0, -22.6)]:
		_fels(gelaende, ort, Vector3(0.8, 0.6, 0.7) * zufall.randf_range(0.8, 1.3), zufall)


func _fels(gelaende: Node3D, ort: Vector3, groesse: Vector3, zufall: RandomNumberGenerator,
		mit_kollision := true, boden := true) -> void:
	var fels := MeshInstance3D.new()
	fels.mesh = Natur.fels([_felsstoff(), _stoff(Color(0.96, 0.97, 1.0), 0.7)], groesse, zufall.randi() % 1000, boden)
	fels.rotation = Vector3(zufall.randf_range(-0.08, 0.08), zufall.randf() * TAU, zufall.randf_range(-0.08, 0.08))
	fels.position = ort
	add_child(fels)
	if mit_kollision:
		var koerper := StaticBody3D.new()
		var form := CollisionShape3D.new()
		var zylinder := CylinderShape3D.new()
		zylinder.radius = maxf(groesse.x, groesse.z) * 0.42
		zylinder.height = 2.0
		form.shape = zylinder
		form.position.y = 1.0
		koerper.add_child(form)
		gelaende.add_child(koerper)
		koerper.global_position = ort


## Eiszapfen an der Vorderkante des Dachs, quer zur Öffnung aufgereiht.
func _eiszapfen(mitte: Vector3, offen: Vector3, zufall: RandomNumberGenerator) -> void:
	var quer := Vector3(-offen.z, 0, offen.x)
	var eis := StandardMaterial3D.new()
	eis.albedo_color = Color(0.8, 0.92, 1.0, 0.75)
	eis.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	eis.roughness = 0.1
	eis.metallic_specular = 0.9
	for i in 11:
		var laenge := zufall.randf_range(0.15, 0.5)
		var zapfen := MeshInstance3D.new()
		var kegel := CylinderMesh.new()
		kegel.top_radius = zufall.randf_range(0.03, 0.05)
		kegel.bottom_radius = 0.0
		kegel.height = laenge
		kegel.radial_segments = 6
		kegel.rings = 1
		kegel.material = eis
		zapfen.mesh = kegel
		var seitlich := (i - 5) * 0.22 + zufall.randf_range(-0.05, 0.05)
		# Zur Seite hin folgt die Reihe der runden Dachkante etwas nach hinten und oben.
		var rund := seitlich * seitlich * 0.12
		zapfen.position = mitte + quer * seitlich - offen * rund + Vector3(0, rund * 0.6 - laenge / 2, 0)
		add_child(zapfen)


## Funkes Schlafplatz: ein flaches Nest aus Stroh mit ein paar Halmen.
func _nest(ort: Vector3) -> void:
	var stroh := _stoff(Color(0.62, 0.5, 0.27), 1.0)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.45
	t.outer_radius = 0.85
	t.rings = 16
	t.ring_segments = 8
	t.material = stroh
	ring.mesh = t
	ring.scale = Vector3(1, 0.45, 1)
	ring.position = ort + Vector3(0, 0.08, 0)
	add_child(ring)
	var mitte := MeshInstance3D.new()
	var s := CylinderMesh.new()
	s.top_radius = 0.5
	s.bottom_radius = 0.5
	s.height = 0.05
	s.material = _stoff(Color(0.5, 0.4, 0.22), 1.0)
	mitte.mesh = s
	mitte.position = ort + Vector3(0, 0.04, 0)
	add_child(mitte)
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 5
	for i in 14:
		var halm := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.02, 0.02, zufall.randf_range(0.3, 0.5))
		b.material = stroh
		halm.mesh = b
		var w := zufall.randf() * TAU
		halm.position = ort + Vector3(cos(w), 0, sin(w)) * zufall.randf_range(0.7, 0.95) + Vector3(0, 0.05, 0)
		halm.rotation = Vector3(zufall.randf_range(-0.3, 0.3), w + zufall.randf_range(-0.8, 0.8), 0)
		add_child(halm)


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
