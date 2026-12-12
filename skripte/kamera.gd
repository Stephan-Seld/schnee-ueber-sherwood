extends Camera3D
## Folgt der Spielfigur aus fester Richtung, schräg von hinten oben.
## Die Kamera dreht sich nie: Kinder müssen sie nicht steuern.

@export var ziel: Node3D
@export var abstand := Vector3(0.0, 6.0, 7.5)
@export var blickhoehe := 1.0
@export var weichheit := 4.0


func _ready() -> void:
	if ziel == null:
		return
	global_position = ziel.global_position + abstand
	look_at(ziel.global_position + Vector3.UP * blickhoehe)


func _process(delta: float) -> void:
	if ziel == null:
		return
	var soll := ziel.global_position + abstand
	global_position = global_position.lerp(soll, 1.0 - exp(-weichheit * delta))
