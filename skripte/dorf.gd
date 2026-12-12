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
		_laterne(MITTE + Vector3(cos(w + PI / 6) * (RADIUS - 2.6), 0, sin(w + PI / 6) * (RADIUS - 2.6)))
	_dorfbaum()
	_weg()
	_schneemann(MITTE + Vector3(2.4, 0, 2.2))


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
	_rauch(haus.to_global(kamin.position + Vector3(0, 0.85, 0)))
	# Holzstapel an der Seite und ein Stück Zaun
	if zufall.randf() < 0.7:
		_holzstapel(haus, Vector3(b / 2 + 0.55, 0, t * 0.15))
	_zaun(haus, Vector3(-b / 2 - 0.3, 0, -t / 2 - 0.2), Vector3(b / 2 + 0.3, 0, -t / 2 - 0.2))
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
	_fachwerk(haus, b, h, t)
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


## Steinsockel, dunkle Balken an Ecken und Wänden, Rahmen und Läden an
## den Fenstern.
func _fachwerk(haus: Node3D, b: float, h: float, t: float) -> void:
	var balken := Color(0.26, 0.17, 0.11)
	var sockel := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(b + 0.1, 0.45, t + 0.1)
	box.material = _sockelstoff()
	sockel.mesh = box
	sockel.position.y = 0.22
	haus.add_child(sockel)
	var d := 0.14
	for x in [-1, 1]:
		for z in [-1, 1]:
			var ecke := _kasten(Vector3(d, h - 0.45, d), balken)
			ecke.position = Vector3(x * (b / 2 - d / 2 + 0.03), 0.45 + (h - 0.45) / 2, z * (t / 2 - d / 2 + 0.03))
			haus.add_child(ecke)
	for y in [1.1, h - 0.07]:
		for z in [-1, 1]:
			if z == 1 and y < 2.0:
				continue  # vorn säße der Balken quer vor der Tür
			var quer := _kasten(Vector3(b + 0.06, d, 0.06), balken)
			quer.position = Vector3(0, y, z * (t / 2 + 0.01))
			haus.add_child(quer)
		for x in [-1, 1]:
			var laengs := _kasten(Vector3(0.06, d, t + 0.06), balken)
			laengs.position = Vector3(x * (b / 2 + 0.01), y, 0)
			haus.add_child(laengs)
	# Schräge Streben in den Seitenwänden
	var oben := h - 0.07 - 1.1
	for x in [-1, 1]:
		for z in [-1, 1]:
			var laenge := Vector2(t * 0.32, oben).length()
			var strebe := _kasten(Vector3(0.06, laenge, 0.1), balken)
			strebe.position = Vector3(x * (b / 2 + 0.01), 1.1 + oben / 2, z * t * 0.34)
			strebe.rotation.x = z * atan2(t * 0.32, oben)
			haus.add_child(strebe)
	# Fensterrahmen und Läden vorn
	for x in [-b * 0.3, b * 0.3]:
		var rahmen := _kasten(Vector3(0.74, 0.74, 0.04), balken)
		rahmen.position = Vector3(x, 1.6, t / 2 + 0.01)
		haus.add_child(rahmen)
		var kreuz := _kasten(Vector3(0.05, 0.6, 0.03), balken)
		kreuz.position = Vector3(x, 1.6, t / 2 + 0.06)
		haus.add_child(kreuz)
		for seite in [-1, 1]:
			var laden := _kasten(Vector3(0.3, 0.66, 0.04), Color(0.25, 0.36, 0.28))
			laden.position = Vector3(x + seite * 0.54, 1.6, t / 2 + 0.03)
			haus.add_child(laden)
	# Schnee auf den Fensterbänken
	for x in [-b * 0.3, b * 0.3]:
		var bank := _kasten(Vector3(0.78, 0.06, 0.14), SCHNEE)
		bank.position = Vector3(x, 1.25, t / 2 + 0.07)
		haus.add_child(bank)


var _sockel_stoff: StandardMaterial3D


func _sockelstoff() -> StandardMaterial3D:
	if _sockel_stoff == null:
		_sockel_stoff = Burg.steinstoff(Color(0.52, 0.5, 0.48), 0.3)
	return _sockel_stoff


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


## Ausgetretener Weg im Kreis um den Dorfbaum.
func _weg() -> void:
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = RADIUS - 3.4
	t.outer_radius = RADIUS - 1.8
	t.rings = 48
	t.material = _stoff(Color(0.86, 0.87, 0.92))
	ring.mesh = t
	ring.scale = Vector3(1, 0.02, 1)
	add_child(ring)
	ring.global_position = MITTE + Vector3(0, 0.01, 0)


## Laterne auf einem Pfahl mit warmem Licht.
func _laterne(ort: Vector3) -> void:
	var pfahl := _kasten(Vector3(0.1, 2.2, 0.1), Color(0.3, 0.22, 0.15))
	pfahl.position = Vector3(0, 1.1, 0)
	var knoten := Node3D.new()
	add_child(knoten)
	knoten.global_position = ort
	knoten.add_child(pfahl)
	var glas := _kasten(Vector3(0.28, 0.34, 0.28), FENSTER, true)
	glas.position = Vector3(0, 2.35, 0)
	knoten.add_child(glas)
	var dach := MeshInstance3D.new()
	var kegel := CylinderMesh.new()
	kegel.top_radius = 0.0
	kegel.bottom_radius = 0.26
	kegel.height = 0.22
	kegel.radial_segments = 4
	kegel.material = _stoff(Color(0.2, 0.2, 0.22))
	dach.mesh = kegel
	dach.position = Vector3(0, 2.63, 0)
	dach.rotation.y = PI / 4
	knoten.add_child(dach)
	var licht := OmniLight3D.new()
	licht.light_color = Color(1.0, 0.72, 0.4)
	licht.light_energy = 1.2
	licht.omni_range = 5.5
	licht.position = Vector3(0, 2.3, 0)
	knoten.add_child(licht)


## Langsam aufsteigender Rauch aus einem Schornstein.
func _rauch(ort: Vector3) -> void:
	var rauch := CPUParticles3D.new()
	rauch.amount = 14
	rauch.lifetime = 4.0
	rauch.direction = Vector3.UP
	rauch.spread = 10.0
	rauch.gravity = Vector3(0.25, 0.35, 0)
	rauch.initial_velocity_min = 0.3
	rauch.initial_velocity_max = 0.5
	rauch.scale_amount_min = 0.8
	rauch.scale_amount_max = 1.3
	var kurve := Curve.new()
	kurve.add_point(Vector2(0, 0.5))
	kurve.add_point(Vector2(1, 2.6))
	rauch.scale_amount_curve = kurve
	var verlauf := Gradient.new()
	verlauf.set_color(0, Color(0.72, 0.72, 0.75, 0.6))
	verlauf.set_color(1, Color(0.8, 0.8, 0.84, 0.0))
	rauch.color_ramp = verlauf
	var wolke := SphereMesh.new()
	wolke.radius = 0.2
	wolke.height = 0.4
	wolke.radial_segments = 8
	wolke.rings = 4
	var weich := StandardMaterial3D.new()
	weich.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	weich.vertex_color_use_as_albedo = true
	weich.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wolke.material = weich
	rauch.mesh = wolke
	add_child(rauch)
	rauch.global_position = ort


func _holzstapel(haus: Node3D, ort: Vector3) -> void:
	var holz := _stoff(Color(0.45, 0.3, 0.18))
	var schnitt := _stoff(Color(0.8, 0.64, 0.42))
	for reihe in 3:
		for i in 4 - reihe:
			var scheit := MeshInstance3D.new()
			var z := CylinderMesh.new()
			z.top_radius = 0.09
			z.bottom_radius = 0.09
			z.height = 0.8
			z.radial_segments = 8
			z.material = holz
			scheit.mesh = z
			scheit.rotation.x = PI / 2
			scheit.position = ort + Vector3((i - (3 - reihe) / 2.0) * 0.19, 0.09 + reihe * 0.16, 0)
			haus.add_child(scheit)
			for seite in [-1, 1]:
				var stirn := MeshInstance3D.new()
				var s := CylinderMesh.new()
				s.top_radius = 0.085
				s.bottom_radius = 0.085
				s.height = 0.01
				s.radial_segments = 8
				s.material = schnitt
				stirn.mesh = s
				stirn.transform = scheit.transform.translated_local(Vector3(0, seite * 0.4, 0))
				haus.add_child(stirn)
	var schnee := _kasten(Vector3(0.42, 0.06, 0.82), SCHNEE)
	schnee.position = ort + Vector3(0, 0.53, 0)
	haus.add_child(schnee)


## Holzzaun zwischen zwei Punkten (im Hausraum), mit Pfosten und zwei Latten.
func _zaun(haus: Node3D, a: Vector3, b: Vector3) -> void:
	var holz := _stoff(Color(0.42, 0.3, 0.2))
	var laenge := a.distance_to(b)
	var pfosten := int(laenge / 1.0) + 1
	for i in pfosten + 1:
		var p := _kasten(Vector3(0.09, 0.9, 0.09), Color(0.42, 0.3, 0.2))
		p.position = a.lerp(b, float(i) / pfosten) + Vector3(0, 0.45, 0)
		haus.add_child(p)
		var kappe := _kasten(Vector3(0.12, 0.05, 0.12), SCHNEE)
		kappe.position = p.position + Vector3(0, 0.47, 0)
		haus.add_child(kappe)
	for hoehe in [0.35, 0.7]:
		var latte := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(laenge, 0.07, 0.04)
		box.material = holz
		latte.mesh = box
		latte.position = (a + b) / 2 + Vector3(0, hoehe, 0)
		latte.rotation.y = -atan2(b.z - a.z, b.x - a.x)
		haus.add_child(latte)


## Ein Schneemann mit Karottennase, Kohleaugen, Stockarmen und rotem Schal.
func _schneemann(ort: Vector3) -> void:
	var mann := Node3D.new()
	add_child(mann)
	mann.global_position = ort
	mann.rotation.y = PI * 0.25
	var weiss := _stoff(SCHNEE)
	for kugel in [[0.0, 0.42], [0.62, 0.32], [1.08, 0.22]]:
		var k := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = kugel[1]
		s.height = kugel[1] * 2
		s.material = weiss
		k.mesh = s
		k.position = Vector3(0, kugel[0] + kugel[1] * 0.85, 0)
		mann.add_child(k)
	var kopf := Vector3(0, 1.08 + 0.22 * 0.85, 0)
	var nase := MeshInstance3D.new()
	var n := CylinderMesh.new()
	n.top_radius = 0.0
	n.bottom_radius = 0.035
	n.height = 0.18
	n.material = _stoff(Color(0.95, 0.5, 0.15))
	nase.mesh = n
	nase.rotation.x = -PI / 2
	nase.position = kopf + Vector3(0, 0, 0.27)
	mann.add_child(nase)
	for x in [-0.07, 0.07]:
		var auge := MeshInstance3D.new()
		var a := SphereMesh.new()
		a.radius = 0.025
		a.height = 0.05
		a.material = _stoff(Color(0.08, 0.08, 0.08))
		auge.mesh = a
		auge.position = kopf + Vector3(x, 0.06, 0.19)
		mann.add_child(auge)
	var schal := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.17
	t.outer_radius = 0.25
	t.material = _stoff(Color(0.75, 0.15, 0.12))
	schal.mesh = t
	schal.position = Vector3(0, 0.98, 0)
	mann.add_child(schal)
	for seite in [-1, 1]:
		var arm := _kasten(Vector3(0.5, 0.035, 0.035), Color(0.35, 0.24, 0.15))
		arm.position = Vector3(seite * 0.48, 0.9, 0)
		arm.rotation.z = seite * 0.5
		mann.add_child(arm)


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
