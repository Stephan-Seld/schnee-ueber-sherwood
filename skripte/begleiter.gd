extends StaticBody3D
## Eine Figur, die nicht gespielt wird (Bande, Weihnachtsmann, Wachen …).
## Sie steht da, atmet und dreht sich zur Spielfigur, wenn die näher kommt.
## Weil sie ein StaticBody3D unter dem Gelände ist, plant der Wald seine
## Wege um sie herum.

@export var wer: StringName = &"little_john"
## Ab dieser Entfernung (Meter) schaut sie die Spielfigur an.
@export var aufmerksam_ab := 6.0
@export var drehtempo := 3.0

@onready var _koerper: Node3D = $Koerper
@onready var _bewegung: AnimationPlayer = $Bewegung

var _spielfigur: Node3D
var _geht := false


func _ready() -> void:
	_bewegung = Figuren.zeige(wer, _koerper, _bewegung)
	_bewegung.play(Figuren.bewegung(_bewegung, &"stehen"))
	# Nicht alle im Gleichtakt atmen lassen.
	_bewegung.seek(randf() * _bewegung.current_animation_length)
	_spielfigur = get_tree().get_first_node_in_group(&"spielfigur")


## Geht in `dauer` Sekunden zum Ort und bleibt dort stehen.
func gehe_zu(ort: Vector3, dauer: float) -> void:
	_geht = true
	var zu := ort - global_position
	_koerper.rotation.y = atan2(-zu.x, -zu.z) - rotation.y
	_bewegung.play(Figuren.bewegung(_bewegung, &"gehen"), 0.2)
	var tw := create_tween()
	tw.tween_property(self, "global_position", ort, dauer)
	await tw.finished
	_bewegung.play(Figuren.bewegung(_bewegung, &"stehen"), 0.3)
	_geht = false


func _process(delta: float) -> void:
	if _spielfigur == null or _geht:
		return
	var zu := _spielfigur.global_position - global_position
	zu.y = 0.0
	if zu.length() > aufmerksam_ab or zu.length_squared() < 0.01:
		return
	var blick := atan2(-zu.x, -zu.z)
	_koerper.rotation.y = lerp_angle(_koerper.rotation.y, blick - rotation.y, drehtempo * delta)
