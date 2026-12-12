class_name Natur
## Bausteine für Wald und Dorf, aus Code erzeugt: Tannen mit hängenden,
## verschneiten Ästen, Büsche, Steine, Schneehügel und Baumstämme.
## Jedes Mesh hat seine Teile als eigene Oberflächen (Stamm, Nadeln,
## Schnee …), damit ein ganzer Wald mit wenigen Zeichenaufrufen auskommt.

const NADELN := Color(0.12, 0.27, 0.16)
const STAMM := Color(0.33, 0.22, 0.14)
const SCHNEE := Color(0.95, 0.96, 1.0)


## Tanne, etwa 4,3 m hoch: Stamm und sieben Astetagen, jede mit zackigem,
## leicht hängendem Rand; Schnee liegt obenauf, die Spitzen bleiben grün.
static func tanne(materialien: Array) -> ArrayMesh:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 1224
	var nadeln := SurfaceTool.new()
	nadeln.begin(Mesh.PRIMITIVE_TRIANGLES)
	var schnee := SurfaceTool.new()
	schnee.begin(Mesh.PRIMITIVE_TRIANGLES)
	var etagen := 7
	for i in etagen:
		var t := float(i) / (etagen - 1)
		var unten := 0.7 + 3.0 * t
		var hoehe := 1.05 - 0.45 * t
		var radius := 1.5 * pow(1.0 - t, 0.85) + 0.18
		_etage(nadeln, schnee, unten, hoehe, radius, zufall.randf() * TAU, zufall, 12)
	var mesh := ArrayMesh.new()
	var stamm := _zylinder(0.17, 0.07, 3.6, 8)
	_uebernimm(mesh, stamm, materialien[0])
	nadeln.generate_normals()
	nadeln.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, materialien[1])
	schnee.generate_normals()
	schnee.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, materialien[2])
	return mesh


## Eine Astetage: Spitze oben, ein Mittelring (leicht durchgebogen) und ein
## zackiger Außenring, dessen Astspitzen tiefer hängen. Der Schnee liegt
## als zur Spitze hin verkleinerte, leicht angehobene Kopie obenauf, so dass
## die Astspitzen grün bleiben.
static func _etage(nadeln: SurfaceTool, schnee: SurfaceTool, unten: float, hoehe: float, radius: float,
		versatz: float, zufall: RandomNumberGenerator, zacken: int) -> void:
	var spitze := Vector3(0, unten + hoehe, 0)
	var mitte: Array[Vector3] = []
	var rand: Array[Vector3] = []
	for k in zacken * 2:
		var w := versatz + TAU * k / (zacken * 2)
		var lang := k % 2 == 0
		var r := radius * (1.0 if lang else 0.8) * zufall.randf_range(0.9, 1.08)
		var tief := 0.14 if lang else 0.02
		rand.append(Vector3(cos(w) * r, unten - tief, sin(w) * r))
		mitte.append(Vector3(cos(w) * r * 0.5, unten + hoehe * 0.42, sin(w) * r * 0.5))
	var n := rand.size()
	var schnee_anteil := zufall.randf_range(0.72, 0.82)
	var heben := Vector3(0, 0.045, 0)
	var auf_schnee := func(p: Vector3) -> Vector3: return spitze + (p - spitze) * schnee_anteil + heben
	for k in n:
		var j := (k + 1) % n
		_dreieck(nadeln, spitze, mitte[j], mitte[k])
		_dreieck(nadeln, mitte[k], mitte[j], rand[j])
		_dreieck(nadeln, mitte[k], rand[j], rand[k])
		_dreieck(schnee, spitze + heben, auf_schnee.call(mitte[j]), auf_schnee.call(mitte[k]))
		_dreieck(schnee, auf_schnee.call(mitte[k]), auf_schnee.call(mitte[j]), auf_schnee.call(rand[j]))
		_dreieck(schnee, auf_schnee.call(mitte[k]), auf_schnee.call(rand[j]), auf_schnee.call(rand[k]))
	# Unterseite, damit man von schräg unten nicht durch die Etage sieht.
	var innen := Vector3(0, unten + 0.12, 0)
	for k in n:
		_dreieck(nadeln, innen, rand[k], rand[(k + 1) % n])


## Godot zeichnet Dreiecke im Uhrzeigersinn als Vorderseite.
static func _dreieck(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)


## Niedriger Busch: drei gedrückte Kugeln mit Schneehauben.
static func busch(materialien: Array) -> ArrayMesh:
	var gruen := []
	var weiss := []
	for teil in [[Vector3(0, 0.28, 0), 0.42], [Vector3(0.35, 0.22, 0.15), 0.32], [Vector3(-0.3, 0.2, -0.12), 0.3]]:
		var k := SphereMesh.new()
		k.radius = teil[1]
		k.height = teil[1] * 1.3
		k.radial_segments = 10
		k.rings = 6
		gruen.append([k, Transform3D(Basis(), teil[0])])
		var h := SphereMesh.new()
		h.radius = teil[1] * 0.82
		h.height = teil[1] * 0.6
		h.radial_segments = 10
		h.rings = 4
		weiss.append([h, Transform3D(Basis(), teil[0] + Vector3(0, teil[1] * 0.42, 0))])
	var mesh := ArrayMesh.new()
	_haenge_an(mesh, gruen, materialien[0])
	_haenge_an(mesh, weiss, materialien[1])
	return mesh


## Kleiner Stein mit Schnee obenauf.
static func stein(materialien: Array) -> ArrayMesh:
	return fels(materialien, Vector3(1.1, 0.7, 0.9), 31)


## Kantiger Fels: eine verbeulte Kugel mit flachen Facetten. Wo die
## Oberfläche nach oben zeigt, liegt eine Schicht Schnee darauf.
## Mit `boden` wird die Unterseite flach, damit er auf dem Boden steht;
## die Mitte der Grundfläche liegt dann bei y = 0.
static func fels(materialien: Array, groesse: Vector3, keim: int, boden := true) -> ArrayMesh:
	var rauschen := FastNoiseLite.new()
	rauschen.seed = keim
	rauschen.frequency = 1.3
	rauschen.fractal_octaves = 3
	var kugel := SphereMesh.new()
	kugel.radius = 0.5
	kugel.height = 1.0
	kugel.radial_segments = 14
	kugel.rings = 9
	var flaechen := kugel.get_mesh_arrays()
	var punkte: PackedVector3Array = flaechen[Mesh.ARRAY_VERTEX]
	var indizes: PackedInt32Array = flaechen[Mesh.ARRAY_INDEX]
	var versatz := Vector3(keim * 0.37, keim * 0.11, keim * 0.53)
	for i in punkte.size():
		var p := punkte[i]
		var r := 1.0 + 0.32 * rauschen.get_noise_3dv(p * 2.0 + versatz)
		p = p * r * groesse
		if boden:
			p.y = maxf(p.y + groesse.y * 0.32, 0.0)
		punkte[i] = p
	var stein := SurfaceTool.new()
	stein.begin(Mesh.PRIMITIVE_TRIANGLES)
	var schnee := SurfaceTool.new()
	schnee.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hat_schnee := false
	for k in range(0, indizes.size(), 3):
		var a := punkte[indizes[k]]
		var b := punkte[indizes[k + 1]]
		var c := punkte[indizes[k + 2]]
		if a.y <= 0.0 and b.y <= 0.0 and c.y <= 0.0:
			continue
		# Die Kugel von Godot liefert ihre Dreiecke schon in Zeichenreihenfolge.
		stein.add_vertex(a)
		stein.add_vertex(b)
		stein.add_vertex(c)
		var n := (c - a).cross(b - a).normalized()
		if n.y > 0.55:
			var heben := Vector3(0, 0.035, 0) + n * 0.015
			schnee.add_vertex(a + heben)
			schnee.add_vertex(b + heben)
			schnee.add_vertex(c + heben)
			hat_schnee = true
	var mesh := ArrayMesh.new()
	stein.generate_normals()
	stein.commit(mesh)
	mesh.surface_set_material(0, materialien[0])
	if hat_schnee:
		schnee.generate_normals()
		schnee.commit(mesh)
		mesh.surface_set_material(1, materialien[1])
	return mesh


## Weicher Schneehügel.
static func huegel(material: Material) -> ArrayMesh:
	var k := SphereMesh.new()
	k.radius = 1.0
	k.height = 0.7
	k.radial_segments = 14
	k.rings = 6
	var mesh := ArrayMesh.new()
	_haenge_an(mesh, [[k, Transform3D(Basis(), Vector3(0, -0.12, 0))]], material)
	return mesh


## Umgefallener Baumstamm mit Schnee obenauf.
static func baumstamm(materialien: Array) -> ArrayMesh:
	var z := _zylinder(0.22, 0.2, 2.4, 10)
	var s := _zylinder(0.15, 0.13, 2.3, 8)
	var mesh := ArrayMesh.new()
	_haenge_an(mesh, [[z, Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(0, 0.2, 0))]], materialien[0])
	_haenge_an(mesh, [[s, Transform3D(Basis(Vector3.FORWARD, PI / 2).scaled(Vector3(1, 1, 0.6)), Vector3(0, 0.36, 0))]], materialien[1])
	return mesh


static func _zylinder(unten: float, oben: float, hoehe: float, segmente: int) -> CylinderMesh:
	var z := CylinderMesh.new()
	z.bottom_radius = unten
	z.top_radius = oben
	z.height = hoehe
	z.radial_segments = segmente
	z.rings = 1
	return z


static func _uebernimm(mesh: ArrayMesh, stamm: CylinderMesh, material: Material) -> void:
	_haenge_an(mesh, [[stamm, Transform3D(Basis(), Vector3(0, stamm.height / 2, 0))]], material)


static func _haenge_an(mesh: ArrayMesh, teile: Array, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for teil in teile:
		st.append_from(teil[0], 0, teil[1])
	st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
