extends Node3D
## Der verschneite Wald. Pflanzt Tannen und Kleinzeug, berechnet daraus die
## begehbare Fläche und schickt die Spielfigur dorthin, wo getippt wird.
## Zu Beginn steht hier der Startbildschirm (skripte/auswahl.gd).

## Kantenlänge der begehbaren Fläche in Metern; dahinter steht nur Kulisse.
const GROESSE := 80.0
## Bis zu dieser Entfernung vom Mittelpunkt stehen Bäume (auch außerhalb).
const WALDRAND := 60.0
## Freie Lichtung um den Startpunkt.
const LICHTUNG := 7.0
## Bäume stehen auf einem verwackelten Raster mit dieser Zellgröße.
const ZELLE := 3.4
## Anteil der Rasterzellen mit Baum: innen locker, damit man durchkommt.
const DICHTE_INNEN := 0.42
const DICHTE_AUSSEN := 0.9

@onready var _gelaende: NavigationRegion3D = $Gelaende
@onready var _baeume: MultiMeshInstance3D = $Baeume
@onready var _randwald: MultiMeshInstance3D = $Randwald
@onready var _figur: CharacterBody3D = $Spielfigur
@onready var _kamera: Camera3D = $Kamera
@onready var _marke: MeshInstance3D = $Tippmarke
@onready var _schneefall: GPUParticles3D = $Schneefall

var _marken_tween: Tween
var _baumorte: Array[Vector3] = []


func _ready() -> void:
	_pflanze_baeume()
	_baue_grenzen()
	var hoehle := Hoehle.new()
	hoehle.name = "Hoehle"
	add_child(hoehle)
	hoehle.baue(_gelaende)
	var burg := Burg.new()
	burg.name = "Burg"
	add_child(burg)
	burg.baue(_gelaende)
	var dorf := Dorf.new()
	dorf.name = "Dorf"
	add_child(dorf)
	dorf.baue(_gelaende)
	_gelaende.bake_navigation_mesh(false)
	Ton.schleife(self, "wind", -22.0)
	Ton.musik("wald")
	var args := OS.get_cmdline_user_args()
	var weiter: Dictionary = Engine.get_meta(&"weiter", {})
	if Engine.has_meta(&"weiter"):
		Engine.remove_meta(&"weiter")
	if args.has("--probe"):
		add_child(preload("res://skripte/probe.gd").new())
	elif args.has("--probe-wurf"):
		add_child(load("res://skripte/probe_wurf.gd").new())
	elif _probe_kapitel(args) > 0:
		_starte_kapitel(_probe_kapitel(args))
		add_child(load("res://skripte/probe_kapitel.gd").new())
	elif not weiter.is_empty():
		_figur.call("zeige", weiter.figur)
		_starte_kapitel(weiter.kapitel)
	elif not _hat_figur_vorgabe(args):
		var auswahl := preload("res://skripte/auswahl.gd").new()
		auswahl.name = "Auswahl"
		auswahl.richte_ein(self, _figur, _kamera)
		auswahl.gewaehlt.connect(func(_wer: StringName) -> void: _starte_kapitel(Spielstand.naechstes()))
		add_child(auswahl)
		if args.has("--probe-start"):
			add_child(preload("res://skripte/probe_start.gd").new())


func _starte_kapitel(n: int) -> void:
	_tageszeit(n)
	Ton.musik(["wald", "wald", "wald", "burg", "heiligabend"][n])
	var kapitel: Node = load("res://skripte/kapitel%d.gd" % n).new()
	kapitel.name = "Kapitel"
	kapitel.richte_ein(self, _figur)
	add_child(kapitel)


## Licht wie auf den Bilderbuch-Seiten: Kapitel 1 goldener Morgen,
## Kapitel 2 klarer Vormittag, Kapitel 3 später Nachmittag. Kapitel 4 macht
## seine Nacht selbst; ohne Kapitel bleibt das Licht aus der Szene.
func _tageszeit(kapitel: int) -> void:
	var sonne: DirectionalLight3D = $Sonne
	var umgebung: WorldEnvironment = $Umgebung
	match kapitel:
		1:
			sonne.rotation.x = -0.42
			sonne.light_color = Color(1.0, 0.86, 0.7)
			sonne.light_energy = 1.45
		2:
			sonne.rotation.x = -0.58
			sonne.light_color = Color(0.96, 0.96, 1.0)
			sonne.light_energy = 1.35
		3:
			var env: Environment = umgebung.environment.duplicate(true)  # die Szene selbst bleibt unverändert
			umgebung.environment = env
			var himmel := env.sky.sky_material as ProceduralSkyMaterial
			himmel.sky_horizon_color = Color(0.92, 0.78, 0.66)
			himmel.ground_horizon_color = Color(0.86, 0.76, 0.68)
			env.fog_light_color = Color(0.9, 0.78, 0.68)
			sonne.rotation.x = -0.4
			sonne.light_color = Color(1.0, 0.72, 0.48)
			sonne.light_energy = 1.4


## --probe-kapitelN startet den Selbsttest für Kapitel N (sonst 0).
func _probe_kapitel(args: PackedStringArray) -> int:
	for a in args:
		if a.begins_with("--probe-kapitel"):
			return int(a.trim_prefix("--probe-kapitel"))
	return 0


## Wer mit --figur=… startet, will direkt spielen (zum Ausprobieren).
func _hat_figur_vorgabe(args: PackedStringArray) -> bool:
	for a in args:
		if a.begins_with("--figur="):
			return true
	return false


func _process(_delta: float) -> void:
	_schneefall.global_position = _figur.global_position + Vector3(0.0, 9.0, -3.0)


func _unhandled_input(event: InputEvent) -> void:
	var maus := event as InputEventMouseButton
	if maus and maus.button_index == MOUSE_BUTTON_LEFT and maus.pressed:
		_tippe(maus.position, true)
		return
	var zug := event as InputEventMouseMotion
	if zug and zug.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_tippe(zug.position, false)


## Ein Tipp setzt das Ziel der Figur. Bleibt der Finger liegen und wandert,
## läuft die Figur hinterher.
func _tippe(bildpunkt: Vector2, mit_marke: bool) -> void:
	var von := _kamera.project_ray_origin(bildpunkt)
	var nach := von + _kamera.project_ray_normal(bildpunkt) * 200.0
	var anfrage := PhysicsRayQueryParameters3D.create(von, nach, 1 | 4)
	var treffer := get_world_3d().direct_space_state.intersect_ray(anfrage)
	if treffer.is_empty():
		return
	if treffer.collider.has_method("angetippt"):
		if mit_marke:
			treffer.collider.angetippt(_figur)
		return
	var ort: Vector3 = treffer.position
	_figur.laufe_zu_boden(ort)
	if mit_marke:
		_zeige_marke(ort)


func _zeige_marke(ort: Vector3) -> void:
	_marke.global_position = Vector3(ort.x, 0.03, ort.z)
	_marke.scale = Vector3.ONE * 0.6
	_marke.transparency = 0.0
	_marke.show()
	if _marken_tween:
		_marken_tween.kill()
	_marken_tween = create_tween().set_parallel()
	_marken_tween.tween_property(_marke, "scale", Vector3.ONE * 1.2, 0.6)
	_marken_tween.tween_property(_marke, "transparency", 1.0, 0.6)
	_marken_tween.chain().tween_callback(_marke.hide)


func _pflanze_baeume() -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 1224
	var innen: Array[Transform3D] = []
	var aussen: Array[Transform3D] = []
	var grenze := GROESSE * 0.5
	var schritte := int(WALDRAND / ZELLE)
	for ix in range(-schritte, schritte + 1):
		for iz in range(-schritte, schritte + 1):
			var wackeln := Vector3(zufall.randf_range(-1.0, 1.0), 0.0, zufall.randf_range(-1.0, 1.0))
			var ort := Vector3(ix, 0.0, iz) * ZELLE + wackeln * ZELLE * 0.35
			var groesse := zufall.randf_range(0.8, 1.6)
			var drehung := zufall.randf() * TAU
			var wurf := zufall.randf()
			var drinnen := absf(ort.x) < grenze and absf(ort.z) < grenze
			if wurf > (DICHTE_INNEN if drinnen else DICHTE_AUSSEN):
				continue
			if Vector2(ort.x, ort.z).length() < LICHTUNG or Hoehle.ist_frei(ort) or Burg.ist_frei(ort) or Dorf.ist_frei(ort):
				continue
			var lage := Transform3D(Basis(Vector3.UP, drehung).scaled(Vector3.ONE * groesse), ort)
			if drinnen:
				innen.append(lage)
				_baumorte.append(ort)
				_gelaende.add_child(_stamm(ort, groesse))
			else:
				aussen.append(lage)
	var baum := Natur.tanne([_material(Natur.STAMM), _material(Natur.NADELN, true), _material(Natur.SCHNEE)])
	_baeume.multimesh = _vielfach(baum, innen, zufall)
	_randwald.multimesh = _vielfach(baum, aussen, zufall)
	_streue_kleinzeug()


## Büsche, Steine, Schneehügel und umgefallene Stämme zwischen den Bäumen;
## nicht auf den Lichtungen, damit nichts im Weg liegt.
func _streue_kleinzeug() -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 99
	var schnee := _material(Natur.SCHNEE)
	var arten := [
		[Natur.busch([_material(Color(0.14, 0.3, 0.17), true), schnee]), 170, 0.7, 1.4],
		[Natur.stein([_steinstoff(), schnee]), 70, 0.5, 1.3],
		[Natur.huegel(schnee), 60, 0.8, 1.8],
		[Natur.baumstamm([_material(Natur.STAMM), schnee]), 14, 0.9, 1.2],
	]
	var grenze := GROESSE * 0.5 - 2.0
	for art in arten:
		var lagen: Array[Transform3D] = []
		var versuche := 0
		while lagen.size() < art[1] and versuche < art[1] * 20:
			versuche += 1
			var ort := Vector3(zufall.randf_range(-grenze, grenze), 0, zufall.randf_range(-grenze, grenze))
			var abstand := Vector2(ort.x, ort.z).length()
			if abstand < LICHTUNG - 0.6 or Hoehle.ist_frei(ort) or Burg.ist_frei(ort) or Dorf.ist_frei(ort):
				continue
			if _baumorte.any(func(b: Vector3) -> bool: return b.distance_to(ort) < 1.3):
				continue
			var g := zufall.randf_range(art[2], art[3])
			lagen.append(Transform3D(Basis(Vector3.UP, zufall.randf() * TAU).scaled(Vector3.ONE * g), ort))
		var knoten := MultiMeshInstance3D.new()
		knoten.multimesh = _vielfach(art[0], lagen, zufall)
		knoten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if art[1] > 100 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(knoten)


## Jede Kopie bekommt einen leicht anderen Farbton (wirkt nur auf
## Materialien, die die Instanzfarbe nutzen: Nadeln, Blätter).
func _vielfach(mesh: Mesh, lagen: Array[Transform3D], zufall: RandomNumberGenerator) -> MultiMesh:
	var vielfach := MultiMesh.new()
	vielfach.transform_format = MultiMesh.TRANSFORM_3D
	vielfach.use_colors = true
	vielfach.mesh = mesh
	vielfach.instance_count = lagen.size()
	for i in lagen.size():
		vielfach.set_instance_transform(i, lagen[i])
		var hell := zufall.randf_range(0.82, 1.15)
		vielfach.set_instance_color(i, Color(hell * zufall.randf_range(0.95, 1.05), hell, hell * zufall.randf_range(0.92, 1.04)))
	return vielfach


func _steinstoff() -> StandardMaterial3D:
	var m := Burg.steinstoff(Color(0.5, 0.5, 0.52), 0.6, false)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_min_distance = 4.0
	m.distance_fade_max_distance = 7.5
	return m


## Der Stamm samt unterster Zweige ist für die Figur ein Hindernis.
func _stamm(ort: Vector3, groesse: float) -> StaticBody3D:
	var koerper := StaticBody3D.new()
	koerper.position = ort
	var form := CollisionShape3D.new()
	var zylinder := CylinderShape3D.new()
	zylinder.radius = 0.7 * groesse
	zylinder.height = 3.0
	form.shape = zylinder
	form.position.y = 1.5
	koerper.add_child(form)
	return koerper


## Unsichtbare Wände am Rand der begehbaren Fläche.
func _baue_grenzen() -> void:
	var halb := GROESSE * 0.5
	for seite in [Vector3(halb, 0, 0), Vector3(-halb, 0, 0), Vector3(0, 0, halb), Vector3(0, 0, -halb)]:
		var wand := StaticBody3D.new()
		var form := CollisionShape3D.new()
		var kiste := BoxShape3D.new()
		var quer: bool = seite.x != 0.0
		kiste.size = Vector3(1.0, 4.0, GROESSE) if quer else Vector3(GROESSE, 4.0, 1.0)
		form.shape = kiste
		wand.position = seite + Vector3.UP * 2.0
		wand.add_child(form)
		_gelaende.add_child(wand)


## Nahe an der Kamera werden Bäume durchsichtig, damit sie die Figur
## nicht verdecken. Das Rastern (dither) ist auch auf Tablets billig.
func _material(farbe: Color, getoent := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = farbe
	material.vertex_color_use_as_albedo = getoent
	material.roughness = 0.9
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	material.distance_fade_min_distance = 4.0
	material.distance_fade_max_distance = 7.5
	return material
