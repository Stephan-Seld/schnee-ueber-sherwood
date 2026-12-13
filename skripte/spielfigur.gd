extends CharacterBody3D
## Die Spielfigur. Sie läuft zum angetippten Ort und sucht sich dabei
## selbst den Weg um Bäume herum. Tasten oder Gamepad steuern sie direkt.
## Gespielt wird Robin oder Marian; beide teilen dieselben Bewegungen.

## Wer gespielt wird. Zum Ausprobieren auch per Startparameter:
## godot --path . -- --figur=marian
@export_enum("robin", "marian") var wer := "robin"
@export var tempo := 2.6
@export var drehtempo := 10.0

## Die Kamera schaut immer aus derselben Richtung. Tastenrichtungen
## gelten deshalb in Weltkoordinaten: „vor“ heißt Richtung -Z.

@onready var _agent: NavigationAgent3D = $NavigationAgent3D
@onready var _koerper: Node3D = $Koerper
@onready var _bewegung: AnimationPlayer = $Bewegung
var _haende := Haende.new()

## So schnell läuft die Figur, wenn die Joggen-Animation in normaler
## Geschwindigkeit spielt; darüber und darunter wird sie schneller oder
## langsamer abgespielt, damit die Füße nicht rutschen.
const JOGGEN_TEMPO := 2.4
## Bis zu dieser Entfernung wirft oder schießt die Figur sofort; weiter weg
## läuft sie erst näher heran.
const REICHWEITE := 11.0
const WURFABSTAND := 7.0

var _ziel_aktiv := false
var _anvisiert: Ziel  # wartet, bis die Figur nah genug ist
var _pfeil_schuss := false  # Pfeil (nur Robin, nie auf Figuren) oder Schneeball
var _wirft := false
var _hinweg: Node3D  # dorthin geht die Figur, um etwas zu tun
var _hinweg_aktion: Callable
var _schritt_in := 0.0  # Sekunden bis zum nächsten Schrittgeräusch


func _ready() -> void:
	add_to_group(&"spielfigur")
	add_child(_haende)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--figur="):
			wer = arg.trim_prefix("--figur=")
	zeige(wer)


## Setzt das Aussehen der Figur (Robin oder Marian).
func zeige(name: String) -> void:
	_bewegung = Figuren.zeige(StringName(name), _koerper, $Bewegung)
	wer = name
	_haende.richte_ein(_koerper, _koerper.get_child(_koerper.get_child_count() - 1))


func laufe_zu(ziel: Vector3) -> void:
	_agent.target_position = ziel
	_ziel_aktiv = true


## Ein Tipp auf den Boden bricht ein Anvisieren oder Hingehen ab.
func laufe_zu_boden(ziel: Vector3) -> void:
	_anvisiert = null
	_hinweg = null
	laufe_zu(ziel)


func ist_unterwegs() -> bool:
	return _ziel_aktiv


func ist_beschaeftigt() -> bool:
	return _ziel_aktiv or _wirft or _anvisiert != null or _hinweg != null


## Geht zu `ding`, bückt sich und ruft dann `aktion` (z. B. Holz aufheben).
func gehe_hin_und(ding: Node3D, aktion: Callable) -> void:
	if _wirft:
		return
	_anvisiert = null
	_hinweg = ding
	_hinweg_aktion = aktion
	var zu := ding.global_position - global_position
	zu.y = 0.0
	if zu.length() < 1.1:
		_tue_dort()
	else:
		laufe_zu(ding.global_position - zu.normalized() * 0.8)


func _tue_dort() -> void:
	var ding := _hinweg
	_ziel_aktiv = false
	_wirft = true  # steht still, solange sie sich bückt
	var zu := ding.global_position - global_position
	_koerper.rotation.y = atan2(-zu.x, -zu.z)
	var buecken := &"PickUp_Table"
	if _bewegung.has_animation(buecken):
		_bewegung.play(buecken, 0.15)
		_bewegung.speed_scale = 1.4
	await get_tree().create_timer(0.7).timeout
	_hinweg = null
	_hinweg_aktion.call()
	await get_tree().create_timer(0.3).timeout
	_wirft = false


## Zielt auf `ziel` und trifft: Robin mit Pfeil und Bogen, Marian mit einem
## Schneeball. Ist das Ziel zu weit weg, läuft die Figur erst heran.
func ziele_auf(ziel: Ziel) -> void:
	_pfeil_schuss = wer == "robin" and ziel.geschoss != "schneeball"
	if _wirft or ziel.ist_getroffen:
		return
	var abstand := Vector2(ziel.global_position.x - global_position.x, ziel.global_position.z - global_position.z)
	if abstand.length() > REICHWEITE:
		_anvisiert = ziel
		var heran := ziel.global_position - Vector3(abstand.x, 0, abstand.y).normalized() * WURFABSTAND
		laufe_zu(heran)
		return
	_anvisiert = null
	_ziel_aktiv = false
	_werfen(ziel)


func _werfen(ziel: Ziel) -> void:
	_wirft = true
	var zu := ziel.global_position - global_position
	_koerper.rotation.y = atan2(-zu.x, -zu.z)
	_bewegung.play(Figuren.bewegung(_bewegung, &"stehen"), 0.2)
	_bewegung.speed_scale = 1.0
	var ankunft := ziel.treffpunkt()
	var fliege := func(geschoss: Node3D) -> void:
		_fliege(geschoss, ankunft, ziel)
	if _pfeil_schuss:
		await _haende.schiesse(ankunft, fliege)
	else:
		var buecken := func() -> void:
			if _bewegung.has_animation(&"PickUp_Table"):
				_bewegung.play(&"PickUp_Table", 0.15)
				_bewegung.speed_scale = 1.3
				_bewegung.queue(Figuren.bewegung(_bewegung, &"stehen"))
		# Marian hält rechts ihre Laterne und wirft deshalb mit links.
		var marian := wer == "marian"
		await _haende.werfe(ankunft, buecken, fliege, marian, not marian)
	_bewegung.play(Figuren.bewegung(_bewegung, &"stehen"), 0.3)
	_wirft = false


## Lässt Pfeil oder Schneeball zum Ziel fliegen. Pfeile fliegen flach,
## Schneebälle im Bogen.
func _fliege(geschoss: Node3D, ankunft: Vector3, ziel: Ziel) -> void:
	var start := geschoss.global_position
	geschoss.top_level = false
	geschoss.get_parent().remove_child(geschoss)
	get_parent().add_child(geschoss)
	geschoss.global_position = start
	var weite := start.distance_to(ankunft)
	var dauer := clampf(weite / (22.0 if _pfeil_schuss else 13.0), 0.2, 0.9)
	var bogen := 0.04 if _pfeil_schuss else 0.3
	var pfeil := _pfeil_schuss
	var bahn := func(t: float) -> Vector3:
		return start.lerp(ankunft, t) + Vector3.UP * sin(PI * t) * bogen * weite
	if pfeil:
		Ton.spiele("bogen_los", -3.0)
	else:
		Ton.spiele("wurf", -6.0)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var p: Vector3 = bahn.call(t)
		if pfeil and t < 0.99:
			geschoss.look_at(bahn.call(t + 0.01))
		geschoss.global_position = p, 0.0, 1.0, dauer)
	await tw.finished
	Ton.spiele("treffer_holz" if pfeil else "puff", -4.0)
	ziel.treffer(geschoss)


func _physics_process(delta: float) -> void:
	if _wirft:
		velocity = Vector3.ZERO
		return
	var richtung := _tastenrichtung()
	if richtung != Vector3.ZERO:
		_ziel_aktiv = false
		_anvisiert = null
		_hinweg = null
	elif _ziel_aktiv:
		richtung = _richtung_zum_ziel()
		if not _ziel_aktiv and _anvisiert:
			ziele_auf(_anvisiert)
			return
		if not _ziel_aktiv and _hinweg:
			_tue_dort()
			return

	velocity.x = richtung.x * tempo
	velocity.z = richtung.z * tempo
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()

	var laeuft := richtung.length_squared() > 0.0001
	if laeuft:
		var blick := atan2(-richtung.x, -richtung.z)
		_koerper.rotation.y = lerp_angle(_koerper.rotation.y, blick, drehtempo * delta)
	_bewege_glieder()


func _tastenrichtung() -> Vector3:
	var eingabe := Input.get_vector("links", "rechts", "vor", "zurueck")
	return Vector3(eingabe.x, 0.0, eingabe.y)


func _richtung_zum_ziel() -> Vector3:
	if _agent.is_navigation_finished():
		_ziel_aktiv = false
		return Vector3.ZERO
	var richtung := _agent.get_next_path_position() - global_position
	richtung.y = 0.0
	if richtung.length_squared() < 0.0001:
		return Vector3.ZERO
	return richtung.normalized()


func _bewege_glieder() -> void:
	var schnell := Vector2(velocity.x, velocity.z).length()
	if schnell > 0.2:
		_bewegung.play(Figuren.bewegung(_bewegung, &"laufen"), 0.2)
		_bewegung.speed_scale = clampf(schnell / JOGGEN_TEMPO, 0.6, 1.6)
		_schritt_in -= get_physics_process_delta_time()
		if _schritt_in <= 0.0:
			_schritt_in = 0.34 / _bewegung.speed_scale
			Ton.spiele("schritt", -13.0, 0.1)
	else:
		_bewegung.play(Figuren.bewegung(_bewegung, &"stehen"), 0.3)
		_bewegung.speed_scale = 1.0
