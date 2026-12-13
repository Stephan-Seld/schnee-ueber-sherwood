extends StaticBody3D
## Eine Figur, die nicht gespielt wird (Bande, Weihnachtsmann, Wachen …).
## Sie steht da, atmet und dreht sich zur Spielfigur, wenn die näher kommt.
## Sie kann Wegen durch den Wald folgen (`gehe_weg`), hinter der Spielfigur
## herlaufen (`folge`) und, wenn sie Funke ist, Feuer pusten (`puste_auf`).
## Sie liegt auf der Physik-Ebene „Figuren“: Sie versperrt keinen Weg und
## geht nicht in die Wegeplanung ein, weil sie ja herumläuft.

signal angekommen

@export var wer: StringName = &"little_john"
## Bewegung beim Start (Funke friert zu Beginn in seiner Höhle).
@export var start_bewegung: StringName = &"stehen"
## Ab dieser Entfernung (Meter) schaut sie die Spielfigur an; 0 = nie.
@export var aufmerksam_ab := 6.0
@export var drehtempo := 3.0

const FOLGE_ABSTAND := 2.2

@onready var _koerper: Node3D = $Koerper
@onready var _bewegung: AnimationPlayer = $Bewegung

var _spielfigur: Node3D
var _geht := false
var _pfad := PackedVector3Array()
var _pfad_i := 0
var _tempo := 1.6
var _folgt: Node3D
var _neu_planen := 0.0
var _pustet := false
var _rauch_in := 2.0  # Sekunden bis zum nächsten Rauchwölkchen (nur Funke)
var _kopf_knochen := -1
var _skelett: Skeleton3D


func _ready() -> void:
	_bewegung = Figuren.zeige(wer, _koerper, _bewegung)
	spiele(start_bewegung)
	# Nicht alle im Gleichtakt atmen lassen.
	_bewegung.seek(randf() * _bewegung.current_animation_length)
	_spielfigur = get_tree().get_first_node_in_group(&"spielfigur")
	if wer == &"funke":
		_skelett = _koerper.find_child("Skeleton3D", true, false) as Skeleton3D
		if _skelett:
			_kopf_knochen = _skelett.find_bone("kopf")


func spiele(art: StringName, ueberblenden := 0.3) -> void:
	_bewegung.play(Figuren.bewegung(_bewegung, art), ueberblenden)


## Geht in `dauer` Sekunden in gerader Linie zum Ort (ohne Wegsuche).
func gehe_zu(ort: Vector3, dauer: float) -> void:
	_geht = true
	_schaue_nach(ort)
	spiele(&"gehen", 0.2)
	var tw := create_tween()
	tw.tween_property(self, "global_position", ort, dauer)
	await tw.finished
	spiele(&"stehen")
	_geht = false


## Folgt dem Weg durch den Wald zum Ort und wartet, bis sie dort ist.
func gehe_weg(ort: Vector3, tempo := 1.6) -> void:
	_folgt = null
	_tempo = tempo
	_plane(ort)
	await angekommen


## Läuft der Spielfigur hinterher (null hört damit auf).
func folge(figur: Node3D) -> void:
	_folgt = figur
	_neu_planen = 0.0
	_tempo = 2.6


## Schaut zum Ort, holt Luft und pustet Feuer dorthin.
func puste_auf(ort: Vector3) -> void:
	_pustet = true
	_schaue_nach(ort)
	spiele(&"pusten", 0.2)
	await get_tree().create_timer(0.5).timeout
	var vorn := ort - global_position
	vorn.y = 0.0
	vorn = vorn.normalized()
	var maul := global_position + vorn * 1.05 + Vector3.UP * 1.35
	Ton.spiele("pusten", -2.0)
	_feuer(maul, ort + Vector3.UP * 0.5)
	await get_tree().create_timer(0.8).timeout
	spiele(&"stehen")
	_pustet = false


## Sitzt (im Schlitten); `hoehe` hebt oder senkt den Körper zum Sitz.
func setze_dich(hoehe := 0.0) -> void:
	_folgt = null
	_geht = false
	_pfad = PackedVector3Array()
	aufmerksam_ab = 0.0
	_koerper.position.y = hoehe
	_koerper.rotation.y = 0.0
	if _bewegung.has_animation(&"Sitting_Idle"):
		_bewegung.play(&"Sitting_Idle", 0.2)


## Steht wieder normal (nach dem Sitzen oder Plumpsen).
func stehe_auf() -> void:
	_koerper.position.y = 0.0
	_koerper.rotation.x = 0.0
	spiele(&"stehen", 0.2)


## Schaut in Weltrichtung `gier` (Bogenmaß, wie rotation.y).
func richte_aus(gier: float) -> void:
	rotation.y = gier
	_koerper.rotation.y = 0.0


## Rutscht aus und plumpst in den Schnee; bleibt verdutzt sitzen.
func plumpse() -> void:
	Ton.spiele("rutschen", -3.0)
	_folgt = null
	_halt()
	aufmerksam_ab = 0.0
	var tw := create_tween()
	tw.tween_property(_koerper, "rotation:x", -0.35, 0.18)
	tw.tween_property(_koerper, "position:y", -0.46, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_koerper, "rotation:x", 0.0, 0.3)
	if _bewegung.has_animation(&"Sitting_Idle"):
		_bewegung.play(&"Sitting_Idle", 0.25)
	await tw.finished


func _plane(ort: Vector3) -> void:
	var karte := get_world_3d().navigation_map
	_pfad = NavigationServer3D.map_get_path(karte, global_position, ort, true)
	_pfad_i = 0
	if _pfad.is_empty():
		_pfad = PackedVector3Array([ort])
	if not _geht:
		_geht = true
		spiele(&"laufen" if _tempo > 2.0 else &"gehen", 0.2)


func _process(delta: float) -> void:
	if _kopf_knochen >= 0:
		_rauche(delta)
	if _folgt:
		_neu_planen -= delta
		var abstand := Vector2(_folgt.global_position.x - global_position.x, _folgt.global_position.z - global_position.z).length()
		if abstand > FOLGE_ABSTAND + 0.6 and _neu_planen <= 0.0:
			_neu_planen = 0.4
			_plane(_folgt.global_position)
		elif abstand < FOLGE_ABSTAND and _geht:
			_halt()
	if _geht and not _pfad.is_empty():
		_schritt(delta)
		return
	if _spielfigur == null or _pustet or aufmerksam_ab <= 0.0:
		return
	var zu := _spielfigur.global_position - global_position
	zu.y = 0.0
	if zu.length() > aufmerksam_ab or zu.length_squared() < 0.01:
		return
	var blick := atan2(-zu.x, -zu.z)
	_koerper.rotation.y = lerp_angle(_koerper.rotation.y, blick - rotation.y, drehtempo * delta)


func _schritt(delta: float) -> void:
	var ziel := _pfad[_pfad_i]
	var zu := Vector3(ziel.x - global_position.x, 0, ziel.z - global_position.z)
	var weite := _tempo * delta
	if zu.length() <= weite:
		global_position = Vector3(ziel.x, global_position.y, ziel.z)
		_pfad_i += 1
		if _pfad_i >= _pfad.size():
			_halt()
			angekommen.emit()
		return
	global_position += zu.normalized() * weite
	var blick := atan2(-zu.x, -zu.z)
	_koerper.rotation.y = lerp_angle(_koerper.rotation.y, blick - rotation.y, 8.0 * delta)


func _halt() -> void:
	_geht = false
	_pfad = PackedVector3Array()
	spiele(&"stehen")


func _schaue_nach(ort: Vector3) -> void:
	var zu := ort - global_position
	_koerper.rotation.y = atan2(-zu.x, -zu.z) - rotation.y


## Funke pustet ab und zu kleine Rauchwölkchen aus den Nüstern – außer
## wenn er friert (sein Feuer ist dann aus).
func _rauche(delta: float) -> void:
	_rauch_in -= delta
	if _rauch_in > 0.0 or not visible:
		return
	_rauch_in = randf_range(2.5, 4.5)
	if _bewegung.current_animation == &"frieren":
		return
	var kopf := _skelett.global_transform * _skelett.get_bone_global_pose(_kopf_knochen)
	var nase := kopf.origin + kopf.basis.y.normalized() * 0.5 + kopf.basis.z.normalized() * 0.02
	var wolken := CPUParticles3D.new()
	wolken.amount = 9
	wolken.lifetime = 1.4
	wolken.one_shot = true
	wolken.explosiveness = 0.7
	wolken.direction = Vector3.UP
	wolken.spread = 25.0
	wolken.gravity = Vector3(0, 0.25, 0)
	wolken.initial_velocity_min = 0.15
	wolken.initial_velocity_max = 0.35
	wolken.scale_amount_min = 0.6
	wolken.scale_amount_max = 1.2
	var kurve := Curve.new()
	kurve.add_point(Vector2(0, 0.4))
	kurve.add_point(Vector2(1, 2.2))
	wolken.scale_amount_curve = kurve
	var verlauf := Gradient.new()
	verlauf.set_color(0, Color(0.62, 0.62, 0.66, 0.85))
	verlauf.set_color(1, Color(0.78, 0.78, 0.82, 0.0))
	wolken.color_ramp = verlauf
	var kugel := SphereMesh.new()
	kugel.radius = 0.065
	kugel.height = 0.13
	var weich := StandardMaterial3D.new()
	weich.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	weich.vertex_color_use_as_albedo = true
	weich.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	kugel.material = weich
	wolken.mesh = kugel
	get_parent().add_child(wolken)
	wolken.global_position = nase
	wolken.emitting = true
	get_tree().create_timer(2.0).timeout.connect(wolken.queue_free)


## Ein Feuerstrahl aus dem Maul zum Ziel.
func _feuer(von: Vector3, nach: Vector3) -> void:
	var strahl := CPUParticles3D.new()
	strahl.amount = 70
	strahl.lifetime = 0.45
	strahl.one_shot = true
	strahl.explosiveness = 0.2
	var weite := (nach - von).length()
	strahl.direction = Vector3.FORWARD
	strahl.spread = 9.0
	strahl.gravity = Vector3.ZERO
	strahl.initial_velocity_min = weite / 0.45 * 0.8
	strahl.initial_velocity_max = weite / 0.45 * 1.05
	strahl.scale_amount_min = 0.6
	strahl.scale_amount_max = 1.4
	var verlauf := Gradient.new()
	verlauf.set_color(0, Color(1.0, 0.9, 0.4, 1.0))
	verlauf.set_color(1, Color(0.95, 0.3, 0.05, 0.0))
	strahl.color_ramp = verlauf
	var flamme := SphereMesh.new()
	flamme.radius = 0.08
	flamme.height = 0.16
	var glut := StandardMaterial3D.new()
	glut.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glut.vertex_color_use_as_albedo = true
	glut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glut.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flamme.material = glut
	strahl.mesh = flamme
	get_parent().add_child(strahl)
	strahl.global_position = von
	strahl.look_at(nach)
	strahl.emitting = true
	get_tree().create_timer(1.5).timeout.connect(strahl.queue_free)
