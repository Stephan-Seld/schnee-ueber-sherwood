extends CharacterBody3D
## Die Spielfigur. Sie läuft zum angetippten Ort und sucht sich dabei
## selbst den Weg um Bäume herum. Tasten oder Gamepad steuern sie direkt.
## Gespielt wird Robin oder Marian; beide teilen dieselben Bewegungen.

const AUSSEHEN := {
	&"robin": preload("res://figuren/robin/robin.glb"),
	&"marian": preload("res://figuren/marian/marian.glb"),
}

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

## So schnell läuft die Figur, wenn die Joggen-Animation in normaler
## Geschwindigkeit spielt; darüber und darunter wird sie schneller oder
## langsamer abgespielt, damit die Füße nicht rutschen.
const JOGGEN_TEMPO := 2.4

var _ziel_aktiv := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--figur="):
			wer = arg.trim_prefix("--figur=")
	zeige(wer)


## Setzt das Aussehen der Figur (Robin oder Marian).
func zeige(name: String) -> void:
	for alt in _koerper.get_children():
		alt.queue_free()
	var figur: Node3D = AUSSEHEN[StringName(name)].instantiate()
	# Die Figuren schauen nach +Z, die Spielfigur nach -Z.
	figur.rotation.y = PI
	_koerper.add_child(figur)
	_bewegung.root_node = _bewegung.get_path_to(figur)
	wer = name


func laufe_zu(ziel: Vector3) -> void:
	_agent.target_position = ziel
	_ziel_aktiv = true


func ist_unterwegs() -> bool:
	return _ziel_aktiv


func _physics_process(delta: float) -> void:
	var richtung := _tastenrichtung()
	if richtung != Vector3.ZERO:
		_ziel_aktiv = false
	elif _ziel_aktiv:
		richtung = _richtung_zum_ziel()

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
		_bewegung.play(&"Jog_Fwd", 0.2)
		_bewegung.speed_scale = clampf(schnell / JOGGEN_TEMPO, 0.6, 1.6)
	else:
		_bewegung.play(&"Idle", 0.3)
		_bewegung.speed_scale = 1.0
