class_name Burg
extends Node3D
## Burg Nottingham (Kapitel 3) östlich hinter der Felsenge: Mauern mit
## Zinnen, vier Türme, ein offenes Tor im Westen, innen das Haus des
## Sheriffs und ein Balken, an dem die Geschenkesäcke hängen. Wird vor der
## Wegeplanung gebaut, damit die Wege um die Mauern führen.

const MITTE := Vector3(30.0, 0.0, -18.0)
const HALB := 7.0  # halbe Kantenlänge der Mauer
const MAUER_HOEHE := 4.0
const TOR_BREITE := 3.2
## Lichtung um die Burg (keine Bäume).
const FREI_MITTE := Vector3(28.0, 0.0, -18.0)
const FREI_RADIUS := 12.5

const WACHEN := [Vector3(21.4, 0, -16.3), Vector3(21.4, 0, -19.7)]
const TOR_INNEN := Vector3(25.6, 0, -18.0)
const HAUSTUER := Vector3(32.2, 0, -18.0)
const BALKEN_X := 29.0
const SAECKE := [Vector3(29.0, 0, -19.6), Vector3(29.0, 0, -18.0), Vector3(29.0, 0, -16.4)]
const BALKEN_HOEHE := 3.1
## Öffnung des Schornsteins auf dem Haus des Sheriffs (Kapitel 4).
const SCHORNSTEIN := Vector3(35.0, 5.1, -19.3)

const STEIN := Color(0.62, 0.6, 0.57)
const DACH := Color(0.22, 0.28, 0.45)
const HOLZ := Color(0.42, 0.28, 0.17)
const SCHNEE := Color(0.96, 0.97, 1.0)


static func ist_frei(ort: Vector3) -> bool:
	return Vector2(ort.x - FREI_MITTE.x, ort.z - FREI_MITTE.z).length() < FREI_RADIUS


func baue(gelaende: Node3D) -> void:
	var x0 := MITTE.x - HALB
	var x1 := MITTE.x + HALB
	var z0 := MITTE.z - HALB
	var z1 := MITTE.z + HALB
	# Mauern; die Westmauer hat in der Mitte das Tor.
	_mauer(gelaende, Vector3(x0, 0, z0), Vector3(x1, 0, z0))
	_mauer(gelaende, Vector3(x0, 0, z1), Vector3(x1, 0, z1))
	_mauer(gelaende, Vector3(x1, 0, z0), Vector3(x1, 0, z1))
	_mauer(gelaende, Vector3(x0, 0, z0), Vector3(x0, 0, MITTE.z - TOR_BREITE / 2))
	_mauer(gelaende, Vector3(x0, 0, MITTE.z + TOR_BREITE / 2), Vector3(x0, 0, z1))
	for ecke in [Vector3(x0, 0, z0), Vector3(x0, 0, z1), Vector3(x1, 0, z0), Vector3(x1, 0, z1)]:
		_turm(gelaende, ecke)
	# Torbogen-Türme und offene Torflügel
	for z in [MITTE.z - TOR_BREITE / 2 - 0.6, MITTE.z + TOR_BREITE / 2 + 0.6]:
		_turm(gelaende, Vector3(x0, 0, z), 1.0, 5.2)
	for seite in [-1, 1]:
		var fluegel := _kasten(Vector3(0.18, 2.8, TOR_BREITE / 2), HOLZ)
		fluegel.position = Vector3(x0 + 0.9, 1.4, MITTE.z + seite * (TOR_BREITE / 2 + 0.05))
		fluegel.rotation.y = seite * 1.2
		add_child(fluegel)
	_haus(gelaende)
	_balken(gelaende)


func _mauer(gelaende: Node3D, a: Vector3, b: Vector3) -> void:
	var laenge := a.distance_to(b)
	var mitte := (a + b) / 2
	var drehung := atan2(b.x - a.x, b.z - a.z)
	var stein := _kasten(Vector3(1.0, MAUER_HOEHE, laenge), STEIN)
	stein.position = mitte + Vector3(0, MAUER_HOEHE / 2, 0)
	stein.rotation.y = drehung
	add_child(stein)
	var schnee := _kasten(Vector3(1.1, 0.12, laenge), SCHNEE)
	schnee.position = mitte + Vector3(0, MAUER_HOEHE + 0.06, 0)
	schnee.rotation.y = drehung
	add_child(schnee)
	# Zinnen
	var anzahl := int(laenge / 1.2)
	for i in anzahl:
		var t := (i + 0.5) / anzahl
		var zinne := _kasten(Vector3(1.0, 0.6, 0.6), STEIN)
		zinne.position = a.lerp(b, t) + Vector3(0, MAUER_HOEHE + 0.3, 0)
		zinne.rotation.y = drehung
		add_child(zinne)
	_kollision(gelaende, mitte, Vector3(1.0, MAUER_HOEHE, laenge), drehung)


func _turm(gelaende: Node3D, ort: Vector3, radius := 1.7, hoehe := 6.0) -> void:
	var turm := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = radius
	z.bottom_radius = radius * 1.05
	z.height = hoehe
	z.material = _stoff(STEIN)
	turm.mesh = z
	turm.position = ort + Vector3(0, hoehe / 2, 0)
	add_child(turm)
	var dach := MeshInstance3D.new()
	var kegel := CylinderMesh.new()
	kegel.top_radius = 0.0
	kegel.bottom_radius = radius * 1.25
	kegel.height = radius * 1.6
	kegel.material = _stoff(DACH)
	dach.mesh = kegel
	dach.position = ort + Vector3(0, hoehe + radius * 0.8, 0)
	add_child(dach)
	var kappe := MeshInstance3D.new()
	var k := CylinderMesh.new()
	k.top_radius = 0.0
	k.bottom_radius = radius * 0.7
	k.height = radius * 0.6
	k.material = _stoff(SCHNEE)
	kappe.mesh = k
	kappe.position = ort + Vector3(0, hoehe + radius * 1.35, 0)
	add_child(kappe)
	var koerper := StaticBody3D.new()
	var form := CollisionShape3D.new()
	var zyl := CylinderShape3D.new()
	zyl.radius = radius
	zyl.height = hoehe
	form.shape = zyl
	form.position.y = hoehe / 2
	koerper.add_child(form)
	gelaende.add_child(koerper)
	koerper.global_position = ort


## Das Haus des Sheriffs mit Tür nach Westen.
func _haus(gelaende: Node3D) -> void:
	var mitte := Vector3(34.4, 0, -18.0)
	var groesse := Vector3(3.6, 3.2, 5.0)
	var wand := _kasten(groesse, Color(0.72, 0.66, 0.56))
	wand.position = mitte + Vector3(0, groesse.y / 2, 0)
	add_child(wand)
	var dach := MeshInstance3D.new()
	var prisma := PrismMesh.new()
	prisma.size = Vector3(groesse.x + 0.6, 1.8, groesse.z + 0.4)
	prisma.material = _stoff(DACH)
	dach.mesh = prisma
	dach.position = mitte + Vector3(0, groesse.y + 0.9, 0)
	add_child(dach)
	var tuer := _kasten(Vector3(0.1, 2.0, 1.1), HOLZ)
	tuer.position = Vector3(mitte.x - groesse.x / 2 - 0.04, 1.0, mitte.z)
	add_child(tuer)
	for z in [-1.4, 1.4]:
		var fenster := _kasten(Vector3(0.1, 0.8, 0.8), Color(0.95, 0.78, 0.4))
		fenster.position = Vector3(mitte.x - groesse.x / 2 - 0.04, 2.0, mitte.z + z)
		add_child(fenster)
	var kamin := _kasten(Vector3(0.6, 1.6, 0.6), Color(0.55, 0.35, 0.28))
	kamin.position = SCHORNSTEIN - Vector3(0, 0.8, 0)
	add_child(kamin)
	_kollision(gelaende, mitte, groesse, 0.0)


## Holzgerüst mit Querbalken, an dem die Säcke hängen.
func _balken(gelaende: Node3D) -> void:
	var holz := _stoff(HOLZ)
	for z in [SAECKE[0].z - 1.0, SAECKE[2].z + 1.0]:
		var pfosten := MeshInstance3D.new()
		var zyl := CylinderMesh.new()
		zyl.top_radius = 0.1
		zyl.bottom_radius = 0.12
		zyl.height = BALKEN_HOEHE + 0.2
		zyl.material = holz
		pfosten.mesh = zyl
		pfosten.position = Vector3(BALKEN_X, (BALKEN_HOEHE + 0.2) / 2, z)
		add_child(pfosten)
		_kollision(gelaende, Vector3(BALKEN_X, 0, z), Vector3(0.3, 2.0, 0.3), 0.0)
	var quer := _kasten(Vector3(0.22, 0.22, SAECKE[2].z - SAECKE[0].z + 2.2), HOLZ)
	quer.position = Vector3(BALKEN_X, BALKEN_HOEHE + 0.1, (SAECKE[0].z + SAECKE[2].z) / 2)
	add_child(quer)


func _kasten(groesse: Vector3, farbe: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = groesse
	box.material = _stoff(farbe)
	m.mesh = box
	return m


func _kollision(gelaende: Node3D, mitte: Vector3, groesse: Vector3, drehung: float) -> void:
	var koerper := StaticBody3D.new()
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = groesse
	form.shape = box
	form.position.y = groesse.y / 2
	koerper.add_child(form)
	gelaende.add_child(koerper)
	koerper.global_position = mitte
	koerper.rotation.y = drehung


## Wie bei den Bäumen: nah an der Kamera löst sich die Burg in ein feines
## Muster auf, damit sie die Figuren im Hof nicht verdeckt.
func _stoff(farbe: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.roughness = 0.9
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_min_distance = 4.0
	m.distance_fade_max_distance = 7.5
	return m
