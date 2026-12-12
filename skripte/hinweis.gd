class_name Hinweis
extends Node3D
## Ein goldener Pfeil, der über dem nächsten Ziel hüpft und sich dreht.
## Die Kinder müssen nichts lesen: Der Pfeil zeigt, was dran ist.

var _ziel: Node3D
var _pfeil: MeshInstance3D


func _ready() -> void:
	_pfeil = MeshInstance3D.new()
	var kegel := CylinderMesh.new()
	kegel.top_radius = 0.0
	kegel.bottom_radius = 0.18
	kegel.height = 0.36
	kegel.radial_segments = 4
	var stoff := StandardMaterial3D.new()
	stoff.albedo_color = Color(1.0, 0.8, 0.25)
	stoff.emission_enabled = true
	stoff.emission = Color(1.0, 0.72, 0.2)
	stoff.emission_energy_multiplier = 1.2
	kegel.material = stoff
	_pfeil.mesh = kegel
	_pfeil.rotation.x = PI  # Spitze nach unten
	_pfeil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pfeil)
	visible = false


func zeige_auf(ziel: Node3D) -> void:
	_ziel = ziel
	visible = ziel != null


func verstecke() -> void:
	zeige_auf(null)


func _process(delta: float) -> void:
	if _ziel == null or not is_instance_valid(_ziel):
		visible = false
		return
	var oben := _ziel.global_position + Vector3.UP * 2.0
	if _ziel.has_method("treffpunkt"):
		oben = _ziel.call("treffpunkt") + Vector3.UP * 0.85
	var t := Time.get_ticks_msec() / 1000.0
	global_position = oben + Vector3.UP * (0.12 * sin(t * 4.0))
	_pfeil.rotation.y += delta * 2.0
