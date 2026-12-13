class_name Feuerstelle
extends Antippbar
## Steinkreis für Funkes Feuer. Das gesammelte Holz wird hier gestapelt;
## `anzuenden()` lässt Flammen auflodern und warmes Licht flackern.

var _flammen: CPUParticles3D
var _licht: OmniLight3D
var _brennt := false


func _ready() -> void:
	super()
	hinweis_hoehe = 0.5
	var stein := _stoff(Color(0.45, 0.45, 0.47), 0.95)
	for i in 9:
		var w := TAU * i / 9.0
		var s := MeshInstance3D.new()
		var k := SphereMesh.new()
		k.radius = 0.14
		k.height = 0.2
		k.material = stein
		s.mesh = k
		s.position = Vector3(cos(w) * 0.55, 0.07, sin(w) * 0.55)
		add_child(s)
	_flammen = CPUParticles3D.new()
	_flammen.amount = 60
	_flammen.lifetime = 0.8
	_flammen.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_flammen.emission_sphere_radius = 0.22
	_flammen.direction = Vector3.UP
	_flammen.spread = 12.0
	_flammen.gravity = Vector3(0, 1.5, 0)
	_flammen.initial_velocity_min = 0.6
	_flammen.initial_velocity_max = 1.2
	_flammen.scale_amount_min = 0.6
	_flammen.scale_amount_max = 1.2
	var verlauf := Gradient.new()
	verlauf.set_color(0, Color(1.0, 0.85, 0.35, 1.0))
	verlauf.set_color(1, Color(0.9, 0.25, 0.05, 0.0))
	_flammen.color_ramp = verlauf
	var kurve := Curve.new()
	kurve.add_point(Vector2(0, 0.6))
	kurve.add_point(Vector2(0.3, 1.0))
	kurve.add_point(Vector2(1, 0.0))
	_flammen.scale_amount_curve = kurve
	var flamme := SphereMesh.new()
	flamme.radius = 0.12
	flamme.height = 0.3
	var glut := StandardMaterial3D.new()
	glut.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glut.vertex_color_use_as_albedo = true
	glut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glut.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flamme.material = glut
	_flammen.mesh = flamme
	_flammen.position.y = 0.25
	_flammen.emitting = false
	add_child(_flammen)
	_licht = OmniLight3D.new()
	_licht.light_color = Color(1.0, 0.62, 0.3)
	_licht.omni_range = 6.0
	_licht.light_energy = 0.0
	_licht.position.y = 0.8
	add_child(_licht)
	_form(Vector3(1.4, 0.6, 1.4), 0.3)


## Ort für das n-te Holzstück (0…4), kreuz und quer gestapelt.
func ablage(n: int) -> Array:
	var hoehe := 0.1 + 0.07 * (n / 2)
	return [global_position + Vector3(0, hoehe, 0), (PI / 2.0) * (n % 2) + 0.4 * n]


func anzuenden() -> void:
	erledigt = true
	_brennt = true
	_flammen.emitting = true
	create_tween().tween_property(_licht, "light_energy", 2.5, 0.6)
	Ton.spiele("feuer_an")
	Ton.schleife(self, "feuer", -12.0)


func _process(_delta: float) -> void:
	if _brennt:
		_licht.light_energy = 2.3 + 0.4 * sin(Time.get_ticks_msec() / 90.0) * sin(Time.get_ticks_msec() / 230.0)
