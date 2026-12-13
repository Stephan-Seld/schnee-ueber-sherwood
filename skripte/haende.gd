class_name Haende
extends Node
## Führt die Arme einer Menschenfigur beim Bogenschießen und beim Werfen.
## Die Bewegungsbibliothek hat dafür nichts; deshalb legt dieses Skript
## Arm-IK (TwoBoneIK3D) und einen Kopfblick (LookAtModifier3D) auf das
## Skelett und fährt die Handziele nacheinander an. Bogen, Pfeil und
## Schneeball werden nach jedem Skelett-Durchlauf an die Hände gesetzt.
##
## Raum „Körper“: der Knoten, den die Spielfigur dreht; vorn ist -Z,
## rechts +X, oben +Y.

## Wie lang Robins Bogen ist und wie weit seine Spitzen nach hinten stehen.
const BOGEN_LAENGE := 1.0
const BOGEN_TIEFE := 0.1

var _koerper: Node3D
var _skelett: Skeleton3D
var _ik: TwoBoneIK3D
var _blick: LookAtModifier3D
var _hand_l: Node3D
var _hand_r: Node3D
var _pol_l: Node3D
var _pol_r: Node3D
var _blickziel: Node3D
var _ruecken_bogen: Node3D  # der Bogen auf dem Rücken (nur Robin)

## Handziele im Körperraum; werden getweent und jedes Bild umgerechnet.
var ziel_l := Vector3.ZERO
var ziel_r := Vector3.ZERO
var pol_l := Vector3.ZERO
var pol_r := Vector3.ZERO

var _schulter_l := Vector3.ZERO
var _schulter_r := Vector3.ZERO
var _arm_laenge := 0.5

var _bogen: Node3D
var _sehne_oben: MeshInstance3D
var _sehne_unten: MeshInstance3D
var _bogen_hand := ""  # "", "l" oder "r": wer den Bogen hält
var _sehne_gezogen := false
var _pfeil: Node3D  # liegt auf der Sehne, bis er losfliegt
var _ball: Node3D  # Schneeball in der Wurfhand
var _ball_seite := "Right"


## Bindet die Hände an eine neu gezeigte Figur. `figur` ist der Knoten aus
## der .glb, `koerper` der Knoten, den die Spielfigur dreht.
func richte_ein(koerper: Node3D, figur: Node3D) -> void:
	_koerper = koerper
	_skelett = figur.find_child("GeneralSkeleton", true, false) as Skeleton3D
	_ruecken_bogen = figur.find_child("*_bogen", true, false) as Node3D
	_raeume_auf()
	if _skelett == null:
		return
	for n in ["_hand_l", "_hand_r", "_pol_l", "_pol_r", "_blickziel"]:
		var marke := Node3D.new()
		marke.top_level = true
		add_child(marke)
		set(n, marke)
	_blick = LookAtModifier3D.new()
	_blick.bone_name = "Head"
	_blick.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z
	_blick.primary_rotation_axis = Vector3.AXIS_Y
	_blick.use_angle_limitation = true
	_blick.symmetry_limitation = true
	_blick.primary_limit_angle = deg_to_rad(150)
	_blick.secondary_limit_angle = deg_to_rad(60)
	_blick.influence = 0.0
	_skelett.add_child(_blick)
	_blick.target_node = _blick.get_path_to(_blickziel)
	_ik = TwoBoneIK3D.new()
	_ik.setting_count = 2
	for i in 2:
		var seite := "Left" if i == 0 else "Right"
		_ik.set_root_bone_name(i, seite + "UpperArm")
		_ik.set_middle_bone_name(i, seite + "LowerArm")
		_ik.set_end_bone_name(i, seite + "Hand")
	_ik.influence = 0.0
	_skelett.add_child(_ik)
	_ik.set_target_node(0, _ik.get_path_to(_hand_l))
	_ik.set_target_node(1, _ik.get_path_to(_hand_r))
	_ik.set_pole_node(0, _ik.get_path_to(_pol_l))
	_ik.set_pole_node(1, _ik.get_path_to(_pol_r))
	_skelett.skeleton_updated.connect(_setze_dinge)


func _raeume_auf() -> void:
	for kind in get_children():
		kind.queue_free()
	_bogen = null
	_pfeil = null
	_ball = null
	_bogen_hand = ""


func _process(_delta: float) -> void:
	if _koerper == null or _ik == null:
		return
	var raum := _koerper.global_transform
	_hand_l.global_position = raum * ziel_l
	_hand_r.global_position = raum * ziel_r
	_pol_l.global_position = raum * pol_l
	_pol_r.global_position = raum * pol_r


## Wo ein Knochen gerade ist, in Weltkoordinaten.
func _knochen(name: String) -> Vector3:
	var i := _skelett.find_bone(name)
	return _skelett.global_transform * _skelett.get_bone_global_pose(i).origin


func _im_koerper(welt: Vector3) -> Vector3:
	return _koerper.global_transform.affine_inverse() * welt


## Liest Schultern und Armlänge aus der Ruhehaltung (im Körperraum).
func _miss() -> void:
	var raum := _koerper.global_transform.affine_inverse() * _skelett.global_transform
	var rest := func(name: String) -> Vector3:
		return raum * _skelett.get_bone_global_rest(_skelett.find_bone(name)).origin
	_schulter_l = rest.call("LeftUpperArm")
	_schulter_r = rest.call("RightUpperArm")
	_arm_laenge = (rest.call("LeftLowerArm") as Vector3).distance_to(_schulter_l) \
			+ (rest.call("LeftHand") as Vector3).distance_to(rest.call("LeftLowerArm"))
	# Ruheziele: die Hände hängen locker neben dem Körper.
	ziel_l = _schulter_l + Vector3(-0.05, -_arm_laenge * 0.95, 0)
	ziel_r = _schulter_r + Vector3(0.05, -_arm_laenge * 0.95, 0)
	pol_l = _schulter_l + Vector3(-0.3, -0.2, 0.4)
	pol_r = _schulter_r + Vector3(0.3, -0.2, 0.4)


func _halte_an(sekunden: float) -> void:
	await get_tree().create_timer(sekunden).timeout


func _blende(ik: float, blick: float, dauer: float) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(_ik, "influence", ik, dauer)
	tw.tween_property(_blick, "influence", blick, dauer)
	await tw.finished


func _fahre(werte: Dictionary, dauer: float, uebergang := Tween.TRANS_SINE) -> void:
	var tw := create_tween().set_parallel().set_trans(uebergang).set_ease(Tween.EASE_IN_OUT)
	for name in werte:
		tw.tween_property(self, name, werte[name], dauer)
	await tw.finished


# --- Bogenschießen ------------------------------------------------------

## Robin nimmt den Bogen vom Rücken, legt einen Pfeil auf, zieht und lässt
## los. `abschuss` wird mit dem Pfeil gerufen, sobald er losfliegt; der
## Pfeil hängt dann in der Szene und gehört dem Rufer.
func schiesse(ziel_welt: Vector3, abschuss: Callable) -> void:
	_miss()
	_blickziel.global_position = ziel_welt
	# Seitlich zum Ziel stellen: die linke Schulter zeigt hin.
	var blick := _koerper.rotation.y
	var drehen := create_tween().set_trans(Tween.TRANS_SINE)
	drehen.tween_property(_koerper, "rotation:y", blick - 1.15, 0.3)
	# Rechte Hand greift über die Schulter zum Bogen auf dem Rücken.
	var greifen := _schulter_r + Vector3(-0.08, 0.18, 0.16)
	_blende(1.0, 0.0, 0.25)
	await _fahre({"ziel_r": greifen, "pol_r": _schulter_r + Vector3(0.4, 0.1, -0.1)}, 0.3)
	_nimm_bogen("r")
	var richtung := _im_koerper(ziel_welt) - _schulter_l
	var flach := Vector2(richtung.x, richtung.z).length()
	richtung.y = clampf(richtung.y / maxf(flach, 0.1), -0.25, 0.25) * flach
	richtung = richtung.normalized()
	var ausgestreckt := _schulter_l + richtung * _arm_laenge * 0.92 + Vector3(0, 0.02, 0)
	var auf_sehne := ausgestreckt - richtung * (BOGEN_TIEFE + 0.08)
	var anker := ausgestreckt - richtung * 0.56 + Vector3(0, 0.05, 0)
	var seitlich := richtung.cross(Vector3.UP).normalized()  # vom Schützen aus nach rechts
	# Vor der Brust in die linke Hand geben.
	var vorn := (_schulter_l + _schulter_r) / 2 + Vector3(0, -0.12, -0.3)
	_fahre({"ziel_l": vorn + Vector3(-0.04, 0, 0)}, 0.28)
	await _fahre({"ziel_r": vorn + Vector3(0.04, 0, 0), "pol_r": _schulter_r + Vector3(0.4, -0.3, 0.2)}, 0.28)
	_bogen_hand = "l"
	# Arm zum Ziel ausstrecken, Kopf dreht mit, Pfeil auflegen.
	_blende(1.0, 1.0, 0.3)
	await _fahre({"ziel_l": ausgestreckt, "pol_l": _schulter_l + Vector3(0, -0.5, 0) + seitlich * 0.3,
			"ziel_r": auf_sehne, "pol_r": auf_sehne - richtung * 0.3 - seitlich * 0.2 + Vector3(0, -0.3, 0)}, 0.32)
	_lege_pfeil_auf()
	_sehne_gezogen = true
	Ton.spiele("bogen_ziehen", -8.0)
	# Ziehen bis zur Wange, kurz halten.
	await _fahre({"ziel_r": anker, "pol_r": anker - richtung * 0.5 - seitlich * 0.1 + Vector3(0, 0.04, 0)}, 0.45)
	await _halte_an(0.22)
	# Loslassen: die Sehne schnellt vor, die Hand zuckt nach hinten.
	_sehne_gezogen = false
	var pfeil := _pfeil
	_pfeil = null
	if pfeil:
		abschuss.call(pfeil)
	await _fahre({"ziel_r": anker - richtung * 0.08 - seitlich * 0.05}, 0.1, Tween.TRANS_QUAD)
	await _halte_an(0.35)
	# Bogen wieder auf den Rücken und Arme sinken lassen.
	_blende(0.0, 0.0, 0.35)
	drehen = create_tween().set_trans(Tween.TRANS_SINE)
	drehen.tween_property(_koerper, "rotation:y", blick, 0.35)
	await _halte_an(0.2)
	_lege_bogen_weg()
	await _halte_an(0.15)
	_miss()


func _nimm_bogen(hand: String) -> void:
	if _bogen == null:
		_bogen = _baue_bogen()
		add_child(_bogen)
	_bogen.visible = true
	if _ruecken_bogen:
		_ruecken_bogen.visible = false
	_bogen_hand = hand


func _lege_bogen_weg() -> void:
	_bogen_hand = ""
	if _bogen:
		_bogen.visible = false
	if _ruecken_bogen:
		_ruecken_bogen.visible = true


func _lege_pfeil_auf() -> void:
	_pfeil = Haende.pfeil()
	_pfeil.top_level = true
	add_child(_pfeil)


## Ein Pfeil; sein Ursprung ist die Spitze, er zeigt nach -Z.
static func pfeil() -> Node3D:
	var knoten := Node3D.new()
	var schaft := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = 0.006
	z.bottom_radius = 0.006
	z.height = 0.62
	z.radial_segments = 6
	z.material = _stoff(Color(0.55, 0.38, 0.22))
	schaft.mesh = z
	schaft.rotation.x = PI / 2
	schaft.position.z = 0.31
	knoten.add_child(schaft)
	var spitze := MeshInstance3D.new()
	var k := CylinderMesh.new()
	k.top_radius = 0.0
	k.bottom_radius = 0.014
	k.height = 0.05
	k.radial_segments = 6
	k.material = _stoff(Color(0.35, 0.35, 0.38))
	spitze.mesh = k
	spitze.rotation.x = -PI / 2
	spitze.position.z = -0.015
	knoten.add_child(spitze)
	for w in [0.0, TAU / 3, 2 * TAU / 3]:
		var fahne := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.002, 0.03, 0.09)
		b.material = _stoff(Color(0.92, 0.9, 0.84))
		fahne.mesh = b
		fahne.rotation.z = w
		fahne.position = Vector3(0, 0, 0.55) + Vector3(-sin(w), cos(w), 0) * 0.015
		knoten.add_child(fahne)
	return knoten


## Langbogen in der Hand: Griff im Ursprung, Wurfarme entlang ±Y, die
## Spitzen stehen nach +Z (zur Figur hin). Die Sehne setzt _setze_dinge.
func _baue_bogen() -> Node3D:
	var knoten := Node3D.new()
	knoten.top_level = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	var ringe: Array = []
	for i in n + 1:
		var t := float(i) / n * 2.0 - 1.0
		var mitte := Vector3(0, t * BOGEN_LAENGE / 2, BOGEN_TIEFE * t * t)
		var r := 0.013 * (1.0 - 0.55 * absf(t))
		var ring: Array[Vector3] = []
		for k in 6:
			var w := TAU * k / 6
			ring.append(mitte + Vector3(cos(w) * r, 0, sin(w) * r))
		ringe.append(ring)
	for i in n:
		for k in 6:
			var j := (k + 1) % 6
			var a: Vector3 = ringe[i][k]
			var b: Vector3 = ringe[i][j]
			var c: Vector3 = ringe[i + 1][j]
			var d: Vector3 = ringe[i + 1][k]
			for p in [a, c, b, a, d, c]:
				st.add_vertex(p)
	st.generate_normals()
	var stab := MeshInstance3D.new()
	stab.mesh = st.commit()
	stab.material_override = _stoff(Color(0.42, 0.27, 0.15))
	knoten.add_child(stab)
	var griff := MeshInstance3D.new()
	var g := CylinderMesh.new()
	g.top_radius = 0.017
	g.bottom_radius = 0.017
	g.height = 0.1
	g.radial_segments = 8
	g.material = _stoff(Color(0.3, 0.18, 0.1))
	griff.mesh = g
	knoten.add_child(griff)
	_sehne_oben = _sehnenstueck()
	_sehne_unten = _sehnenstueck()
	knoten.add_child(_sehne_oben)
	knoten.add_child(_sehne_unten)
	return knoten


func _sehnenstueck() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = 0.0018
	z.bottom_radius = 0.0018
	z.height = 1.0
	z.radial_segments = 4
	z.rings = 1
	z.material = _stoff(Color(0.92, 0.9, 0.85))
	m.mesh = z
	return m


## Nach jedem Skelett-Durchlauf: Bogen, Sehne, Pfeil und Schneeball an die
## Hände setzen.
func _setze_dinge() -> void:
	if _bogen and _bogen_hand != "":
		var griff := _greifpunkt("Left" if _bogen_hand == "l" else "Right")
		var nach_vorn := -_koerper.global_basis.z
		if _bogen_hand == "l":
			nach_vorn = (_hand_l.global_position - _hand_r.global_position)
			nach_vorn.y *= 0.5
			if nach_vorn.length() < 0.2 or not _sehne_gezogen and _pfeil == null:
				nach_vorn = (_blickziel.global_position - griff)
				nach_vorn.y = 0.0
			nach_vorn = nach_vorn.normalized()
		# Etwas schräg gehalten, wie beim Bogenschießen üblich.
		var oben := (Vector3.UP + nach_vorn.cross(Vector3.UP).normalized() * -0.15).normalized()
		_bogen.global_transform = Transform3D(Basis.looking_at(nach_vorn, oben), griff)
		var spitze_oben := _bogen.global_transform * Vector3(0, BOGEN_LAENGE / 2, BOGEN_TIEFE)
		var spitze_unten := _bogen.global_transform * Vector3(0, -BOGEN_LAENGE / 2, BOGEN_TIEFE)
		var kerbe := (spitze_oben + spitze_unten) / 2
		if _sehne_gezogen:
			kerbe = _greifpunkt("Right")
		_strecke(_sehne_oben, spitze_oben, kerbe)
		_strecke(_sehne_unten, spitze_unten, kerbe)
		if _pfeil:
			var flug := (griff - kerbe).normalized()
			# Der Pfeil liegt mit dem Ende in der Kerbe; sein Ursprung ist die Spitze.
			var spitze := kerbe + flug * 0.62
			_pfeil.global_transform = Transform3D(Basis.looking_at(flug, oben), spitze)
	if _ball:
		_ball.global_position = _greifpunkt(_ball_seite) + _koerper.global_basis * Vector3(0, -0.03, -0.03)


## Mitte der Handfläche: zwischen Handgelenk und Fingeransatz.
func _greifpunkt(seite: String) -> Vector3:
	return (_knochen(seite + "Hand") + _knochen(seite + "MiddleProximal")) / 2


## Setzt einen Zylinder der Höhe 1 so, dass er von a nach b reicht.
func _strecke(stueck: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var lang := b - a
	var laenge := maxf(lang.length(), 0.001)
	var y := lang / laenge
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	stueck.global_transform = Transform3D(Basis(x, y * laenge, z), (a + b) / 2)


# --- Werfen -------------------------------------------------------------

## Die Figur bückt sich, formt einen Schneeball, holt über die Schulter aus
## und wirft. `abwurf` wird mit dem Ball gerufen, sobald er die Hand
## verlässt. `buecken` spielt die Bückbewegung (der Rufer kennt den
## Bewegungsspieler). `links` wirft mit der linken Hand; mit `andere_frei`
## = false bleibt die andere Hand unten (Marian hält dort ihre Laterne).
func werfe(ziel_welt: Vector3, buecken: Callable, abwurf: Callable, links := false, andere_frei := true) -> void:
	_miss()
	_blickziel.global_position = ziel_welt
	# Alles für die rechte Hand beschrieben; `s` spiegelt es für links.
	var s := -1.0 if links else 1.0
	var wurf := "ziel_l" if links else "ziel_r"
	var wurf_pol := "pol_l" if links else "pol_r"
	var gegen := "ziel_r" if links else "ziel_l"
	var gegen_pol := "pol_r" if links else "pol_l"
	var schulter := _schulter_l if links else _schulter_r
	var gegenschulter := _schulter_r if links else _schulter_l
	var gespiegelt := func(v: Vector3) -> Vector3: return Vector3(v.x * s, v.y, v.z)
	_ball_seite = "Left" if links else "Right"
	buecken.call()
	await _halte_an(0.55)
	_ball = Haende.schneeball()
	_ball.top_level = true
	add_child(_ball)
	Ton.spiele("formen", -8.0)
	await _halte_an(0.3)
	var vorn := (_schulter_l + _schulter_r) / 2 + Vector3(0, -0.18, -0.28)
	set(wurf, vorn + gespiegelt.call(Vector3(0.05, 0, 0)))
	set(wurf_pol, schulter + gespiegelt.call(Vector3(0.4, -0.3, 0.1)))
	set(gegen_pol, gegenschulter + gespiegelt.call(Vector3(-0.4, -0.3, 0.1)))
	_blende(1.0, 1.0, 0.25)
	if andere_frei:
		# Beide Hände vor der Brust: den Ball festdrücken.
		set(gegen, vorn + gespiegelt.call(Vector3(-0.05, 0, 0)))
		await _fahre({gegen: vorn + gespiegelt.call(Vector3(-0.04, 0.03, 0)), wurf: vorn + gespiegelt.call(Vector3(0.04, -0.02, 0))}, 0.18)
		await _fahre({gegen: vorn + gespiegelt.call(Vector3(-0.05, -0.01, 0)), wurf: vorn + gespiegelt.call(Vector3(0.05, 0.02, 0))}, 0.15)
	else:
		await _fahre({wurf: vorn + gespiegelt.call(Vector3(0.08, 0.02, 0))}, 0.3)
	# Ausholen: Wurfhand nach hinten oben, die andere zeigt zum Ziel, der
	# Oberkörper dreht sich mit.
	var blick := _koerper.rotation.y
	var drehen := create_tween().set_trans(Tween.TRANS_SINE)
	drehen.tween_property(_koerper, "rotation:y", blick - 0.45 * s, 0.35)
	var ausholen := {wurf: schulter + gespiegelt.call(Vector3(0.12, 0.28, 0.32)), wurf_pol: schulter + gespiegelt.call(Vector3(0.5, -0.1, 0.3))}
	if andere_frei:
		ausholen[gegen] = gegenschulter + gespiegelt.call(Vector3(-0.05, 0.02, -_arm_laenge * 0.9))
		ausholen[gegen_pol] = gegenschulter + gespiegelt.call(Vector3(-0.3, -0.4, 0))
	await _fahre(ausholen, 0.35)
	await _halte_an(0.08)
	# Werfen: Arm schnell nach vorn, Körper dreht zurück, Ball fliegt los.
	drehen = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	drehen.tween_property(_koerper, "rotation:y", blick + 0.12 * s, 0.22)
	var vor := {wurf: schulter + gespiegelt.call(Vector3(0.0, 0.2, -0.3)), wurf_pol: schulter + gespiegelt.call(Vector3(0.5, 0.1, 0.0))}
	if andere_frei:
		vor[gegen] = gegenschulter + gespiegelt.call(Vector3(-0.1, -0.3, -0.15))
	await _fahre(vor, 0.11, Tween.TRANS_QUAD)
	var ball := _ball
	_ball = null
	if ball:
		abwurf.call(ball)
	await _fahre({wurf: schulter + gespiegelt.call(Vector3(-0.1, -0.25, -0.4))}, 0.14, Tween.TRANS_QUAD)
	await _halte_an(0.25)
	drehen = create_tween().set_trans(Tween.TRANS_SINE)
	drehen.tween_property(_koerper, "rotation:y", blick, 0.3)
	await _blende(0.0, 0.0, 0.3)
	_miss()


static func schneeball() -> Node3D:
	var ball := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = 0.06
	k.height = 0.12
	k.radial_segments = 10
	k.rings = 6
	k.material = _stoff(Color(0.97, 0.98, 1.0))
	ball.mesh = k
	return ball


static func _stoff(farbe: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.roughness = 0.7
	return m
