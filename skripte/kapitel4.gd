extends Node
## Kapitel 4 „Heiligabend-Flug“: In der Nacht zieht Funke den Schlitten
## des Weihnachtsmanns. Über dem Dorf kreisen sie; Antippen eines
## Schornsteins wirft ein Geschenk hinein. Zuletzt bekommt auch der
## Sheriff eines und wird freundlich.
## Kennungen (k4_…) sind die Namen der Sprachaufnahmen unter res://stimmen/.

signal geschafft

const BEGLEITER := preload("res://szenen/begleiter.tscn")
const START := Vector3(0.0, 0.05, 2.0)
const SCHLITTEN_START := Vector3(1.8, 0.0, -1.2)
const FLUGHOEHE := 7.0
const FLUGTEMPO := 4.0  # Meter je Sekunde
const RUFE := [["k4_ruf1", "Weihnachtsmann", "Ho, ho, ho!"], ["k4_ruf2", "Funke", "Treffer!"],
		["k4_ruf3", "Weihnachtsmann", "Wunderbar!"]]
const HOF := Vector3(28.0, 0.05, -18.0)

## Für den Selbsttest: Ort, zu dem die Figur gehen soll (hier nie).
var wartet_auf_ort = null

var _wald: Node3D
var _figur: CharacterBody3D
var _kamera: Camera3D
var _blase: Sprechblase
var _pfeil: Hinweis
var _name := ""
var _wer := ""
var _schlitten: Node3D
var _zuegel: MeshInstance3D
var _funke: Node3D
var _weihnachtsmann: Node3D
var _schellen: AudioStreamPlayer
var _mitfahrer: Node3D
var _kreis_mitte := Vector3.ZERO
var _kreis_radius := 11.0
var _winkel := 0.0
var _fliegt := false
var _wirft := false
var _schwarz: ColorRect


func richte_ein(wald: Node3D, figur: CharacterBody3D) -> void:
	_wald = wald
	_figur = figur


func darf_antippen(_ding: Node) -> bool:
	return false


func _ready() -> void:
	_kamera = _wald.get_node("Kamera")
	_blase = Sprechblase.new()
	_blase.von_selbst = OS.get_cmdline_user_args().has("--probe-kapitel4")
	add_child(_blase)
	_pfeil = Hinweis.new()
	_wald.add_child(_pfeil)
	var ebene := CanvasLayer.new()
	ebene.layer = 15
	add_child(ebene)
	_schwarz = ColorRect.new()
	_schwarz.color = Color(0.01, 0.02, 0.06, 0.0)
	_schwarz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_schwarz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(_schwarz)
	_nacht()
	_figur.global_position = START
	_weihnachtsmann = _begleiter("Weihnachtsmann")
	_weihnachtsmann.visible = true
	_weihnachtsmann.global_position = SCHLITTEN_START + Vector3(-1.6, 0, 1.0)
	_begleiter("LittleJohn").global_position = Vector3(-2.2, 0, 0.6)
	_begleiter("Much").global_position = Vector3(-1.0, 0, -0.4)
	_funke = _begleiter("Funke")
	_funke.stehe_auf()
	_funke.aufmerksam_ab = 8.0
	_schlitten = _baue_schlitten()
	_wald.add_child(_schlitten)
	_schlitten.global_position = SCHLITTEN_START
	_schlitten.rotation.y = PI / 2  # schaut nach Westen, zum Dorf
	_funke.global_position = _schlitten.global_position + _schlitten.global_basis * Vector3(0, 0, -3.0)
	_funke.richte_aus(_schlitten.rotation.y)
	_ablauf()


func _ablauf() -> void:
	_wer = String(_figur.get("wer"))
	_name = "Robin" if _wer == "robin" else "Marian"
	await get_tree().create_timer(1.2).timeout

	# 1) Heiligabend auf der Lichtung
	await _blase.sage("k4_01", "Weihnachtsmann", "Es ist Heiligabend! Habt ihr die Geschenke?")
	await _blase.sage("k4_02_" + _wer, _name, "Ja! Alle drei Säcke!")
	await _blase.sage("k4_03", "Weihnachtsmann", "Aber meine Rentiere sind noch erkältet …")
	await _blase.sage("k4_04", "Funke", "Ich ziehe den Schlitten! Steigt ein!")
	await _blase.sage("k4_05", "Much", "Gute Reise! Wir passen auf den Wald auf.")

	# 2) Einsteigen und los
	await _abblenden()
	_figur.visible = false
	_figur.process_mode = Node.PROCESS_MODE_DISABLED
	_weihnachtsmann.get_parent().remove_child(_weihnachtsmann)
	_schlitten.add_child(_weihnachtsmann)
	_weihnachtsmann.position = Vector3(0, 0.15, -0.35)
	_weihnachtsmann.rotation = Vector3.ZERO
	_weihnachtsmann.setze_dich(0.0)
	_mitfahrer = BEGLEITER.instantiate()
	_mitfahrer.wer = StringName(_wer)
	_mitfahrer.aufmerksam_ab = 0.0
	_schlitten.add_child(_mitfahrer)
	_mitfahrer.position = Vector3(0, 0.15, 0.75)
	_mitfahrer.setze_dich(0.0)
	_funke.spiele(&"fliegen", 0.2)
	_schellen = Ton.schleife(_schlitten, "schellen", -14.0)
	var dorf: Dorf = _wald.get_node("Dorf")
	_fliege_um(Dorf.MITTE, 11.0)
	_ueberblick(Dorf.MITTE)
	await _aufblenden()

	# 3) Über dem Dorf
	await _blase.sage("k4_06", "Weihnachtsmann", "Da unten ist das Dorf. Tippe auf einen Schornstein, dann fliegt ein Geschenk hinein!")
	await _beschenke(dorf.schornsteine)
	await _blase.sage("k4_07", "Weihnachtsmann", "Jetzt haben alle Kinder im Dorf ein Geschenk.")
	await _blase.sage("k4_08_" + _wer, _name, "Einer fehlt noch … der Sheriff!")
	await _blase.sage("k4_09", "Weihnachtsmann", "Du hast recht. Ein Geschenk für den Sheriff!")

	# 4) Zur Burg
	await _abblenden()
	_fliege_um(Burg.MITTE, 10.0)
	_ueberblick(Burg.MITTE)
	var sheriff := BEGLEITER.instantiate()
	sheriff.wer = &"sheriff"
	sheriff.aufmerksam_ab = 0.0
	_wald.add_child(sheriff)
	sheriff.global_position = Burg.HAUSTUER + Vector3(-1.2, 0, 0)
	sheriff.richte_aus(-PI / 2)
	await _aufblenden()
	await _beschenke([Burg.SCHORNSTEIN])

	# 5) Landung im Burghof
	await _abblenden()
	_fliegt = false
	if _schellen:
		_schellen.queue_free()
	Ton.musik("ende", 3.0)
	_schlitten.global_position = HOF + Vector3(-1.2, -0.05, -4.2)
	_schlitten.rotation.y = -PI / 2
	_funke.global_position = HOF + Vector3(-2.2, 0, -1.2)
	_funke.richte_aus(-PI / 2)
	_funke.stehe_auf()
	_zuegel.visible = false
	_mitfahrer.visible = false
	_weihnachtsmann.get_parent().remove_child(_weihnachtsmann)
	_wald.add_child(_weihnachtsmann)
	_weihnachtsmann.global_position = HOF + Vector3(1.0, 0, -1.6)
	_weihnachtsmann.stehe_auf()
	_weihnachtsmann.aufmerksam_ab = 10.0
	_figur.global_position = HOF
	_figur.visible = true
	_figur.process_mode = Node.PROCESS_MODE_INHERIT
	_begleiter("LittleJohn").global_position = HOF + Vector3(-0.8, 0, -1.8)
	_begleiter("Much").global_position = HOF + Vector3(0.4, 0, -2.2)
	sheriff.global_position = HOF + Vector3(2.4, 0, 0)
	sheriff.aufmerksam_ab = 10.0
	var geschenk := _geschenk()
	_wald.add_child(geschenk)
	geschenk.global_position = HOF + Vector3(1.7, 0.15, 0.3)
	# Warmes Licht im Hof, damit man in der Nacht alle sieht.
	var laterne := OmniLight3D.new()
	laterne.light_color = Color(1.0, 0.75, 0.45)
	laterne.light_energy = 2.6
	laterne.omni_range = 10.0
	_wald.add_child(laterne)
	laterne.global_position = HOF + Vector3(1.0, 3.2, 1.0)
	_kamera.set_process(true)
	_kamera.set("ziel", _figur)
	_kamera.global_position = _figur.global_position + Vector3(0, 6, 7.5)
	_kamera.look_at(_figur.global_position + Vector3.UP)
	await _aufblenden()
	await _blase.sage("k4_10", "Sheriff", "Für mich? Ein Geschenk? Für mich ganz allein?")
	await _blase.sage("k4_11", "Sheriff", "Danke! Es tut mir leid, dass ich alles gestohlen habe.")
	await _blase.sage("k4_12", "Weihnachtsmann", "Teilen ist schöner als Stehlen.")
	sheriff.spiele(&"Dance", 0.3)
	await _blase.sage("k4_13", "Alle", "Frohe Weihnachten!")

	# 6) Ende
	Spielstand.speichere(4)
	Abschluss.zeige(self, "Frohe Weihnachten!", [
		["Nochmal von vorn", func() -> void: Spielstand.weiter(get_tree(), _wer, 1)],
		["Kapitel 4 nochmal", func() -> void: Spielstand.weiter(get_tree(), _wer, 4)],
	])
	geschafft.emit()


## Kreist über den Schornsteinen, bis jeder ein Geschenk hat.
func _beschenke(orte: Array) -> void:
	var ziele: Array[Ziel] = []
	for ort in orte:
		var z := Ziel.new()
		z.art = Ziel.Art.SCHORNSTEIN
		z.antippen_ersatz = _wirf
		_wald.add_child(z)
		z.global_position = ort
		ziele.append(z)
	var getroffen := 0
	while getroffen < ziele.size():
		_pfeil.zeige_auf(_naechstes(ziele))
		var vorher := getroffen
		while getroffen == vorher:
			await get_tree().process_frame
			getroffen = ziele.filter(func(z: Ziel) -> bool: return z.ist_getroffen).size()
		if ziele.size() > 1:
			var ruf: Array = RUFE[(getroffen - 1) % RUFE.size()]
			_blase.rufe(ruf[0], ruf[1], ruf[2])
	_pfeil.verstecke()
	await get_tree().create_timer(1.2).timeout


## Ein Geschenk fliegt vom Schlitten in den Schornstein.
func _wirf(ziel: Ziel) -> void:
	if _wirft or ziel.ist_getroffen:
		return
	_wirft = true
	var geschenk := _geschenk()
	_wald.add_child(geschenk)
	var start := _schlitten.global_position + Vector3.UP * 1.2
	var ankunft := ziel.treffpunkt() + Vector3.UP * 0.4
	geschenk.global_position = start
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		geschenk.global_position = start.lerp(ankunft, t) + Vector3.UP * sin(PI * t) * 2.5
		geschenk.rotation.y = t * TAU, 0.0, 1.0, 0.9)
	await tw.finished
	ziel.treffer(geschenk)
	_wirft = false


func _fliege_um(mitte: Vector3, radius: float) -> void:
	_kreis_mitte = mitte
	_kreis_radius = radius
	_winkel = 0.0
	_fliegt = true
	_zuegel.visible = true
	_bewege_schlitten(0.0)


func _process(delta: float) -> void:
	if _fliegt:
		_bewege_schlitten(delta)


func _bewege_schlitten(delta: float) -> void:
	_winkel += FLUGTEMPO / _kreis_radius * delta
	var ort := _kreis_mitte + Vector3(cos(_winkel) * _kreis_radius, FLUGHOEHE + 0.3 * sin(_winkel * 3.0), sin(_winkel) * _kreis_radius)
	var vorn := Vector3(-sin(_winkel), 0, cos(_winkel))
	_schlitten.global_position = ort
	_schlitten.look_at(ort + vorn)
	_funke.global_position = ort + vorn * 3.2 + Vector3.UP * 0.3
	_funke.richte_aus(_schlitten.global_rotation.y)
	# Zügel vom Schlitten zu Funke
	var a := _schlitten.global_position + vorn * 1.1 + Vector3.UP * 0.6
	var b := _funke.global_position + Vector3.UP * 0.9 - vorn * 0.4
	_zuegel.global_position = (a + b) / 2
	_zuegel.look_at(b)
	_zuegel.scale = Vector3(1, 1, a.distance_to(b))


## Kamera schaut von schräg oben auf den Flugkreis.
func _ueberblick(mitte: Vector3) -> void:
	_kamera.set_process(false)
	_kamera.global_position = mitte + Vector3(0, 24, 21)
	_kamera.look_at(mitte + Vector3(0, 2, 0))


## Nacht: dunkelblauer Himmel, Mondlicht, Sterne und ein Mond.
func _nacht() -> void:
	var umgebung: WorldEnvironment = _wald.get_node("Umgebung")
	var env: Environment = umgebung.environment.duplicate(true)  # die Szene selbst bleibt Tag
	umgebung.environment = env
	var himmel := env.sky.sky_material as ProceduralSkyMaterial
	if himmel:
		himmel.sky_top_color = Color(0.02, 0.04, 0.12)
		himmel.sky_horizon_color = Color(0.1, 0.13, 0.25)
		himmel.ground_horizon_color = Color(0.1, 0.13, 0.25)
		himmel.ground_bottom_color = Color(0.02, 0.03, 0.08)
		himmel.sun_angle_max = 1.0
	env.ambient_light_energy = 0.45
	env.fog_light_color = Color(0.1, 0.13, 0.25)
	env.glow_intensity = 0.9
	var sonne: DirectionalLight3D = _wald.get_node("Sonne")
	sonne.light_color = Color(0.6, 0.7, 1.0)
	sonne.light_energy = 0.35
	var mond := MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 5.0
	kugel.height = 10.0
	var hell := StandardMaterial3D.new()
	hell.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hell.albedo_color = Color(1.0, 0.97, 0.85)
	kugel.material = hell
	mond.mesh = kugel
	_wald.add_child(mond)
	mond.global_position = Vector3(-60, 55, -95)
	var sterne := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var punkt := SphereMesh.new()
	punkt.radius = 0.35
	punkt.height = 0.7
	punkt.radial_segments = 6
	punkt.rings = 3
	var funkeln := StandardMaterial3D.new()
	funkeln.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	funkeln.albedo_color = Color(1, 1, 0.95)
	punkt.material = funkeln
	mm.mesh = punkt
	mm.instance_count = 350
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 24
	for i in mm.instance_count:
		var richtung := Vector3(zufall.randf_range(-1, 1), zufall.randf_range(0.15, 1.0), zufall.randf_range(-1, 1)).normalized()
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * zufall.randf_range(0.5, 1.4)), richtung * 135.0))
	sterne.multimesh = mm
	sterne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wald.add_child(sterne)


## Roter Schlitten mit goldenen Kufen und einem Geschenkestapel hinten;
## vorn ist -Z.
func _baue_schlitten() -> Node3D:
	var s := Node3D.new()
	var rot := _stoff(Color(0.7, 0.12, 0.1), 0.5)
	var gold := _stoff(Color(0.85, 0.66, 0.25), 0.3)
	var wanne := _kasten(Vector3(1.3, 0.55, 2.4), rot)
	wanne.position = Vector3(0, 0.45, 0.1)
	s.add_child(wanne)
	var lehne := _kasten(Vector3(1.3, 0.7, 0.18), rot)
	lehne.position = Vector3(0, 0.95, 1.2)
	s.add_child(lehne)
	var bug := _kasten(Vector3(1.3, 0.5, 0.5), rot)
	bug.position = Vector3(0, 0.6, -1.15)
	bug.rotation.x = -0.6
	s.add_child(bug)
	for x in [-0.55, 0.55]:
		var kufe := _kasten(Vector3(0.08, 0.06, 2.8), gold)
		kufe.position = Vector3(x, 0.05, 0.0)
		s.add_child(kufe)
		var bogen := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.22
		ring.outer_radius = 0.3
		ring.material = gold
		bogen.mesh = ring
		bogen.rotation.z = PI / 2
		bogen.position = Vector3(x, 0.3, -1.42)
		s.add_child(bogen)
	var farben := [Color(0.2, 0.45, 0.25), Color(0.9, 0.72, 0.25), Color(0.3, 0.45, 0.8), Color(0.75, 0.15, 0.12)]
	for i in 6:
		var paket := _kasten(Vector3(0.3, 0.3, 0.3), _stoff(farben[i % farben.size()], 0.6))
		paket.position = Vector3(-0.35 + 0.35 * (i % 3), 1.0 + 0.28 * (i / 3), 1.5)
		paket.rotation.y = 0.4 * i
		s.add_child(paket)
	_zuegel = MeshInstance3D.new()
	var seil := BoxMesh.new()
	seil.size = Vector3(0.04, 0.04, 1.0)
	seil.material = _stoff(Color(0.45, 0.28, 0.16), 0.8)
	_zuegel.mesh = seil
	_zuegel.visible = false
	_wald.add_child(_zuegel)
	return s


func _geschenk() -> Node3D:
	var g := Node3D.new()
	var farben := [Color(0.75, 0.15, 0.12), Color(0.2, 0.45, 0.25), Color(0.3, 0.45, 0.8)]
	var box := _kasten(Vector3(0.36, 0.3, 0.36), _stoff(farben[randi() % farben.size()], 0.6))
	g.add_child(box)
	var gold := _stoff(Color(0.95, 0.78, 0.3), 0.3)
	var band1 := _kasten(Vector3(0.38, 0.32, 0.07), gold)
	g.add_child(band1)
	var band2 := _kasten(Vector3(0.07, 0.32, 0.38), gold)
	g.add_child(band2)
	return g


func _naechstes(ziele: Array[Ziel]) -> Ziel:
	var beste: Ziel = null
	for z in ziele:
		if z.ist_getroffen:
			continue
		if beste == null or z.global_position.distance_to(_schlitten.global_position) < beste.global_position.distance_to(_schlitten.global_position):
			beste = z
	return beste


func _abblenden() -> void:
	await create_tween().tween_property(_schwarz, "color:a", 1.0, 0.5).finished


func _aufblenden() -> void:
	await create_tween().tween_property(_schwarz, "color:a", 0.0, 0.6).finished


func _begleiter(name: String) -> Node3D:
	return _wald.get_node("Gelaende/" + name)


func _kasten(groesse: Vector3, stoff: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = groesse
	box.material = stoff
	m.mesh = box
	return m


func _stoff(farbe: Color, rauheit: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.roughness = rauheit
	return m
