class_name Eisblock
extends Antippbar
## Ein Eisblock, der den Weg versperrt. Funke pustet ihn weg:
## `schmelzen()` lässt ihn zusammensinken und dampfen.

var _eis: MeshInstance3D


func _ready() -> void:
	super()
	collision_layer = 1 | 4  # versperrt auch den Weg
	hinweis_hoehe = 1.7
	_eis = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.5, 1.4)
	var stoff := StandardMaterial3D.new()
	stoff.albedo_color = Color(0.72, 0.88, 1.0, 0.78)
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.roughness = 0.08
	stoff.metallic = 0.1
	stoff.emission_enabled = true
	stoff.emission = Color(0.4, 0.6, 0.85)
	stoff.emission_energy_multiplier = 0.25
	box.material = stoff
	_eis.mesh = box
	_eis.position.y = 0.75
	_eis.rotation.y = randf_range(-0.2, 0.2)
	add_child(_eis)
	_form(Vector3(1.0, 1.5, 1.4), 0.75)


func schmelzen() -> void:
	erledigt = true
	Ton.spiele("zischen", -4.0)
	collision_layer = 0
	var dampf := CPUParticles3D.new()
	dampf.amount = 40
	dampf.lifetime = 1.4
	dampf.one_shot = true
	dampf.explosiveness = 0.6
	dampf.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dampf.emission_box_extents = Vector3(0.5, 0.6, 0.6)
	dampf.direction = Vector3.UP
	dampf.gravity = Vector3(0, 1.2, 0)
	dampf.initial_velocity_min = 0.4
	dampf.initial_velocity_max = 1.0
	dampf.scale_amount_min = 1.0
	dampf.scale_amount_max = 2.0
	var verlauf := Gradient.new()
	verlauf.set_color(0, Color(1, 1, 1, 0.8))
	verlauf.set_color(1, Color(1, 1, 1, 0.0))
	dampf.color_ramp = verlauf
	var wolke := SphereMesh.new()
	wolke.radius = 0.15
	wolke.height = 0.3
	var weich := StandardMaterial3D.new()
	weich.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	weich.vertex_color_use_as_albedo = true
	weich.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wolke.material = weich
	dampf.mesh = wolke
	dampf.position.y = 0.8
	add_child(dampf)
	dampf.emitting = true
	var tw := create_tween()
	tw.tween_property(_eis, "scale", Vector3(1.05, 0.02, 1.05), 1.2).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_eis, "position:y", 0.02, 1.2).set_ease(Tween.EASE_IN)
	await tw.finished
	_eis.visible = false
