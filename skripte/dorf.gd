class_name Dorf
extends Node3D
## Das Dorf im Westen (Kapitel 4): sechs Häuser im Kreis mit erleuchteten
## Fenstern und Schornsteinen, in der Mitte ein geschmückter Dorfbaum.
## Wird vor der Wegeplanung gebaut; `schornsteine` nennt die Orte der
## Schornsteinöffnungen.

const MITTE := Vector3(-22.0, 0.0, -16.0)
const RADIUS := 7.5
const FREI_RADIUS := 12.0
const WAENDE := [Color(0.82, 0.72, 0.58), Color(0.74, 0.62, 0.5), Color(0.86, 0.8, 0.7)]
const DACH := Color(0.5, 0.2, 0.15)
const SCHNEE := Color(0.96, 0.97, 1.0)
const FENSTER := Color(1.0, 0.78, 0.4)

var schornsteine: Array[Vector3] = []


static func ist_frei(ort: Vector3) -> bool:
	return Vector2(ort.x - MITTE.x, ort.z - MITTE.z).length() < FREI_RADIUS


func baue(gelaende: Node3D) -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 2412
	for i in 6:
		var w := TAU * i / 6.0 + 0.3
		var ort := MITTE + Vector3(cos(w) * RADIUS, 0, sin(w) * RADIUS)
		var zur_mitte := MITTE - ort
		_haus(gelaende, ort, atan2(zur_mitte.x, zur_mitte.z), zufall)
	_dorfbaum()


## Ein Haus; `drehung` lässt die Vorderseite (+Z) zur Dorfmitte schauen.
func _haus(gelaende: Node3D, ort: Vector3, drehung: float, zufall: RandomNumberGenerator) -> void:
	var haus := Node3D.new()
	add_child(haus)
	haus.global_position = ort
	haus.rotation.y = drehung
	var b := zufall.randf_range(3.2, 3.8)
	var h := zufall.randf_range(2.6, 3.0)
	var t := zufall.randf_range(3.6, 4.2)
	var wand := _kasten(Vector3(b, h, t), WAENDE[zufall.randi() % WAENDE.size()])
	wand.position.y = h / 2
	haus.add_child(wand)
	var dach := MeshInstance3D.new()
	var prisma := PrismMesh.new()
	prisma.size = Vector3(b + 0.5, 1.6, t + 0.4)
	prisma.material = _stoff(DACH)
	dach.mesh = prisma
	dach.position.y = h + 0.8
	haus.add_child(dach)
	var schnee := MeshInstance3D.new()
	var s := PrismMesh.new()
	s.size = Vector3(b + 0.6, 0.5, t + 0.5)
	s.material = _stoff(SCHNEE)
	schnee.mesh = s
	schnee.position.y = h + 1.45
	haus.add_child(schnee)
	# Schornstein auf der linken Dachhälfte
	var kamin := _kasten(Vector3(0.6, 1.4, 0.6), Color(0.55, 0.35, 0.28))
	kamin.position = Vector3(-b * 0.25, h + 1.3, -t * 0.2)
	haus.add_child(kamin)
	var kappe := _kasten(Vector3(0.7, 0.12, 0.7), SCHNEE)
	kappe.position = kamin.position + Vector3(0, 0.76, 0)
	haus.add_child(kappe)
	schornsteine.append(haus.to_global(kamin.position + Vector3(0, 0.8, 0)))
	# Tür und erleuchtete Fenster
	var tuer := _kasten(Vector3(0.9, 1.7, 0.08), Color(0.4, 0.25, 0.15))
	tuer.position = Vector3(0, 0.85, t / 2 + 0.02)
	haus.add_child(tuer)
	for x in [-b * 0.3, b * 0.3]:
		var fenster := _kasten(Vector3(0.6, 0.6, 0.06), FENSTER, true)
		fenster.position = Vector3(x, 1.6, t / 2 + 0.02)
		haus.add_child(fenster)
	for seite in [-1, 1]:
		var fenster := _kasten(Vector3(0.06, 0.6, 0.6), FENSTER, true)
		fenster.position = Vector3(seite * (b / 2 + 0.02), 1.6, 0)
		haus.add_child(fenster)
	var koerper := StaticBody3D.new()
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(b, h, t)
	form.shape = box
	form.position.y = h / 2
	koerper.add_child(form)
	gelaende.add_child(koerper)
	koerper.global_position = ort
	koerper.rotation.y = drehung


## Tanne mit bunten Lichtern und einem Stern.
func _dorfbaum() -> void:
	var baum := Node3D.new()
	add_child(baum)
	baum.global_position = MITTE
	var gruen := _stoff(Color(0.16, 0.36, 0.22))
	for stufe in [[1.6, 2.0, 1.2], [1.25, 1.8, 2.3], [0.85, 1.5, 3.3]]:
		var kegel := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = stufe[0]
		c.height = stufe[1]
		c.material = gruen
		kegel.mesh = c
		kegel.position.y = stufe[2]
		baum.add_child(kegel)
	var farben := [Color(1, 0.25, 0.2), Color(1, 0.85, 0.3), Color(0.35, 0.6, 1), Color(0.4, 1, 0.5)]
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 5
	for i in 30:
		var hoehe := zufall.randf_range(0.6, 3.6)
		var r := lerpf(1.45, 0.25, (hoehe - 0.6) / 3.0)
		var w := zufall.randf() * TAU
		var licht := MeshInstance3D.new()
		var k := SphereMesh.new()
		k.radius = 0.08
		k.height = 0.16
		k.material = _stoff(farben[i % farben.size()], true)
		licht.mesh = k
		licht.position = Vector3(cos(w) * r, hoehe, sin(w) * r)
		baum.add_child(licht)
	var stern := MeshInstance3D.new()
	var st := SphereMesh.new()
	st.radius = 0.22
	st.height = 0.44
	st.material = _stoff(Color(1, 0.85, 0.3), true)
	stern.mesh = st
	stern.position.y = 4.15
	baum.add_child(stern)


func _kasten(groesse: Vector3, farbe: Color, leuchtet := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = groesse
	box.material = _stoff(farbe, leuchtet)
	m.mesh = box
	return m


func _stoff(farbe: Color, leuchtet := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.roughness = 0.9
	if leuchtet:
		m.emission_enabled = true
		m.emission = farbe
		m.emission_energy_multiplier = 1.6
	return m
