@tool
extends EditorScenePostImport
## Nachbearbeitung beim Import einer Figur (.glb aus werkzeuge/figur.py).
##
## Haare, Brauen, Wimpern und ausgeschnittene Kleidungsränder kommen mit
## Alpha an. Halbdurchsichtig sortiert Godot sie nicht sauber; mit einer
## festen Schwelle (Alpha Scissor) sehen sie auf allen Geräten gleich aus.


func _post_import(szene: Node) -> Object:
	_bearbeite(szene)
	return szene


func _bearbeite(knoten: Node) -> void:
	if knoten is MeshInstance3D:
		var mesh: Mesh = knoten.mesh
		var fein := false
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null:
				continue
			if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.5
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				fein = true
		var name := String(knoten.name).to_lower()
		if fein and (name.contains("eyebrow") or name.contains("eyelash")):
			knoten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for kind in knoten.get_children():
		_bearbeite(kind)
