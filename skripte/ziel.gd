class_name Ziel
extends StaticBody3D
## Etwas, das man treffen kann: eine Zielscheibe, ein Apfel auf einem
## Pfahl, ein Geschenkesack an einem Seil oder eine Wache (die nur mit
## Schneebällen, nie mit Pfeilen). Antippen lässt die Spielfigur zielen;
## jeder Wurf trifft.
## Liegt auf der Physik-Ebene 3 („Ziele“), damit der Wald Antippen von
## Laufen unterscheiden kann.

signal getroffen(ziel: Ziel)

enum Art { SCHEIBE, APFEL, SACK, WACHE, SCHORNSTEIN }

@export var art := Art.SCHEIBE
## "auto": Robin schießt Pfeile, Marian wirft Schneebälle;
## "schneeball": immer Schneebälle (für Figuren).
var geschoss := "auto"

var ist_getroffen := false:
	set(wert):
		ist_getroffen = wert
		erledigt = wert
var erledigt := false
## Wird statt des Zielens der Spielfigur gerufen, wenn gesetzt (Kapitel 4:
## das Geschenk fliegt vom Schlitten aus).
var antippen_ersatz := Callable()
var _sack: Node3D
var _seil_unten: MeshInstance3D
var _mitte: Node3D  # dort landet das Geschoss
var _apfel: MeshInstance3D
var _scheibe: Node3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	add_to_group(&"ziele")
	_mitte = Node3D.new()
	add_child(_mitte)
	match art:
		Art.SCHEIBE:
			_baue_scheibe()
		Art.APFEL:
			_baue_apfel()
		Art.SACK:
			_baue_sack()
		Art.WACHE:
			geschoss = "schneeball"
			_baue_wache()
		Art.SCHORNSTEIN:
			_baue_schornstein()


func angetippt(figur: Node3D) -> void:
	if ist_getroffen:
		return
	if antippen_ersatz.is_valid():
		antippen_ersatz.call(self)
	else:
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
	elif art == Art.SACK:
		geschoss.queue_free()
		get_tree().create_timer(0.35).timeout.connect(Ton.spiele.bind("plumps"))
		_seil_unten.visible = false
		var tw := create_tween()
		tw.tween_property(_sack, "position:y", 0.32, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_sack, "rotation:z", 0.35, 0.6)
	elif art == Art.WACHE:
		geschoss.queue_free()
	elif art == Art.SCHORNSTEIN:
		Ton.spiele("geschenk", -3.0)
		var tw := create_tween()
		tw.tween_property(geschoss, "global_position", treffpunkt() - Vector3(0, 0.6, 0), 0.25)
		tw.parallel().tween_property(geschoss, "scale", Vector3.ONE * 0.2, 0.25)
		tw.tween_callback(geschoss.queue_free)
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


## Ein Geschenkesack hängt an einem Seil vom Balken (Höhe Burg.BALKEN_HOEHE).
func _baue_sack() -> void:
	var seil_stoff := _stoff(Color(0.7, 0.6, 0.42), 1.0)
	var oben := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = 0.018
	z.bottom_radius = 0.018
	z.height = 0.5
	z.material = seil_stoff
	oben.mesh = z
	oben.position.y = Burg.BALKEN_HOEHE - 0.25
	add_child(oben)
	_seil_unten = MeshInstance3D.new()
	var u := CylinderMesh.new()
	u.top_radius = 0.018
	u.bottom_radius = 0.018
	u.height = 0.45
	u.material = seil_stoff
	_seil_unten.mesh = u
	_seil_unten.position.y = Burg.BALKEN_HOEHE - 0.72
	add_child(_seil_unten)
	_sack = Node3D.new()
	_sack.position.y = 1.85
	add_child(_sack)
	var bauch := MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 0.36
	kugel.height = 0.8
	kugel.material = _stoff(Color(0.66, 0.52, 0.34), 1.0)
	bauch.mesh = kugel
	_sack.add_child(bauch)
	var hals := MeshInstance3D.new()
	var h := CylinderMesh.new()
	h.top_radius = 0.12
	h.bottom_radius = 0.07
	h.height = 0.18
	h.material = kugel.material
	hals.mesh = h
	hals.position.y = 0.44
	_sack.add_child(hals)
	var farben := [Color(0.75, 0.15, 0.12), Color(0.2, 0.45, 0.25), Color(0.9, 0.72, 0.25)]
	for i in 3:
		var paket := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.16, 0.16, 0.16)
		b.material = _stoff(farben[i], 0.7)
		paket.mesh = b
		paket.position = Vector3(-0.1 + 0.1 * i, 0.5 + 0.05 * (i % 2), 0.04 * (i - 1))
		paket.rotation.y = 0.5 * i
		_sack.add_child(paket)
	_mitte.position = Vector3(0, Burg.BALKEN_HOEHE - 0.6, 0)
	var form := CollisionShape3D.new()
	var kapsel := CapsuleShape3D.new()
	kapsel.radius = 0.45
	kapsel.height = 2.4
	form.shape = kapsel
	form.position.y = 2.1
	add_child(form)


## Große unsichtbare Zielfläche um eine Schornsteinöffnung (leicht zu treffen).
func _baue_schornstein() -> void:
	_mitte.position = Vector3.ZERO
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.8, 1.8)
	form.shape = box
	add_child(form)


## Unsichtbare Zielfläche an einer Wache; die Wache selbst ist ein Begleiter.
func _baue_wache() -> void:
	_mitte.position = Vector3(0, 1.62, 0)
	var form := CollisionShape3D.new()
	var kapsel := CapsuleShape3D.new()
	kapsel.radius = 0.4
	kapsel.height = 1.9
	form.shape = kapsel
	form.position.y = 0.95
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
