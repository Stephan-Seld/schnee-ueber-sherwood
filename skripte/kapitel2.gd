extends Node
## Kapitel 2 „Funkes Höhle“: die Höhle finden, fünf Stücke Holz sammeln,
## Funkes Feuer anzünden; danach kommt Funke mit und pustet drei Eisblöcke
## weg. Texte abgestimmt am 12.12.2026; Kennungen (k2_…) sind die Namen der
## Sprachaufnahmen unter res://stimmen/.

signal geschafft

const ZAHLEN := [["k2_eins", "Eins!"], ["k2_zwei", "Zwei!"], ["k2_drei", "Drei!"],
		["k2_vier", "Vier!"], ["k2_fuenf", "Fünf!"]]
const START := Vector3(0.0, 0.05, 2.5)
const LITTLE_JOHN_HOEHLE := Vector3(7.2, 0, -12.6)
const MUCH_HOEHLE := Vector3(9.8, 0, -13.0)

## Für den Selbsttest: Ort, zu dem die Figur gehen soll (sonst null).
var wartet_auf_ort = null

var _wald: Node3D
var _figur: CharacterBody3D
var _blase: Sprechblase
var _pfeil: Hinweis
var _zaehler: HBoxContainer
var _name := ""
var _wer := ""
var _feuerstelle: Feuerstelle
var _antippbar: Array = []  # was gerade drankommt


func richte_ein(wald: Node3D, figur: CharacterBody3D) -> void:
	_wald = wald
	_figur = figur


func darf_antippen(ding: Node) -> bool:
	return ding in _antippbar


func _ready() -> void:
	_blase = Sprechblase.new()
	_blase.von_selbst = OS.get_cmdline_user_args().has("--probe-kapitel2")
	add_child(_blase)
	_pfeil = Hinweis.new()
	_wald.add_child(_pfeil)
	_begleiter("Weihnachtsmann").visible = false
	_figur.global_position = START
	_feuerstelle = Feuerstelle.new()
	_wald.add_child(_feuerstelle)
	_feuerstelle.global_position = Hoehle.FEUER
	_ablauf()


func _ablauf() -> void:
	_wer = String(_figur.get("wer"))
	_name = "Robin" if _wer == "robin" else "Marian"
	var little_john := _begleiter("LittleJohn")
	var much := _begleiter("Much")
	var funke := _begleiter("Funke")
	await get_tree().create_timer(1.2).timeout

	# 1) Am Morgen auf der Lichtung
	await _blase.sage("k2_01_" + _wer, "Little John", "Guten Morgen, %s! Heute suchen wir die Höhle." % _name)
	await _blase.sage("k2_02", "Much", "Ich glaube, sie ist dort hinten. Komm mit!")
	var marke := Node3D.new()
	_wald.add_child(marke)
	marke.global_position = Hoehle.ANKUNFT
	_pfeil.zeige_auf(marke)
	little_john.gehe_weg(LITTLE_JOHN_HOEHLE, 2.2)
	much.gehe_weg(MUCH_HOEHLE, 2.2)
	wartet_auf_ort = Hoehle.ANKUNFT
	while _figur.global_position.distance_to(Hoehle.ANKUNFT) > 3.2:
		await get_tree().process_frame
	wartet_auf_ort = null
	_pfeil.verstecke()
	marke.queue_free()

	# 2) An der Höhle
	await _blase.sage("k2_03", "Much", "Psst! Da drin liegt jemand.")
	await _blase.sage("k2_04", "Funke", "Brrr … mir ist so kalt. Mein Feuer ist ausgegangen.")
	await _blase.sage("k2_05_" + _wer, "Little John", "Wir machen dir ein Feuer! %s, sammle fünf Holzstücke." % _name)

	# 3) Holz sammeln
	var holz: Array = []
	for ort in Hoehle.HOLZ:
		var h := Holz.new()
		_wald.add_child(h)
		h.global_position = ort
		holz.append(h)
	_antippbar = holz
	_zeige_zaehler(holz.size())
	for n in holz.size():
		_pfeil.zeige_auf(_naechstes(holz))
		var stueck: Holz = await _irgendeins(holz, &"gesammelt")
		_fuelle_zaehler(n)
		_blase.rufe(ZAHLEN[n][0], "Much", ZAHLEN[n][1])
		var ablage: Array = _feuerstelle.ablage(n)
		stueck.fliege_zu(ablage[0], ablage[1])
	_pfeil.verstecke()
	await get_tree().create_timer(1.0).timeout
	_zaehler.get_parent().get_parent().queue_free()
	await _blase.sage("k2_06", "Little John", "Genug Holz! Jetzt tippe auf die Feuerstelle.")

	# 4) Feuer
	_antippbar = [_feuerstelle]
	_pfeil.zeige_auf(_feuerstelle)
	await _feuerstelle.getippt
	_pfeil.verstecke()
	_antippbar = []
	funke.spiele(&"stehen", 0.6)
	await get_tree().create_timer(0.8).timeout
	await funke.puste_auf(Hoehle.FEUER)
	_feuerstelle.anzuenden()
	await get_tree().create_timer(0.8).timeout
	funke.aufmerksam_ab = 8.0
	await _blase.sage("k2_07", "Funke", "Oh, wie schön warm!")
	await _blase.sage("k2_08", "Funke", "Ich heiße Funke. Danke, ihr seid lieb!")
	await _blase.sage("k2_09_" + _wer, _name, "Wir suchen die Geschenke vom Weihnachtsmann. Hilfst du uns?")
	await _blase.sage("k2_10", "Funke", "Na klar! Ich komme mit.")
	funke.folge(_figur)

	# 5) Eis
	await _blase.sage("k2_11", "Little John", "Oh nein, der Weg ist voller Eis.")
	var eis: Array = []
	for ort in Hoehle.EIS:
		var e := Eisblock.new()
		_wald.add_child(e)
		e.global_position = ort
		eis.append(e)
	await _blase.sage("k2_12", "Funke", "Kein Problem! Tippe auf das Eis, dann puste ich es weg.")
	_antippbar = eis
	for n in eis.size():
		_pfeil.zeige_auf(_naechstes(eis))
		var block: Eisblock = await _irgendeins(eis, &"getippt")
		_pfeil.verstecke()
		_antippbar = []
		funke.folge(null)
		await funke.gehe_weg(block.global_position - Vector3(2.0, 0, 0), 2.6)
		await funke.puste_auf(block.global_position)
		block.schmelzen()
		_blase.rufe("k2_zisch", "Funke", "Zisch!")
		await get_tree().create_timer(1.0).timeout
		funke.folge(_figur)
		_antippbar = eis.filter(func(e: Eisblock) -> bool: return not e.erledigt)
	await get_tree().create_timer(0.6).timeout
	await _blase.sage("k2_13", "Little John", "Der Weg ist frei! Dahinter liegt die Burg Nottingham.")

	# 6) Ende
	Spielstand.speichere(2)
	Abschluss.zeige(self, "Kapitel 2 geschafft!", [
		["Weiter zu Kapitel 3", func() -> void: Spielstand.weiter(get_tree(), _wer, 3)],
		["Nochmal spielen", func() -> void: Spielstand.weiter(get_tree(), _wer, 2)],
	])
	geschafft.emit()


## Wartet, bis eines der Dinge das Signal sendet, und gibt es zurück.
func _irgendeins(dinge: Array, signalname: StringName) -> Node:
	var erstes := [null]
	var merke := func(d: Node) -> void:
		if erstes[0] == null:
			erstes[0] = d
	for d in dinge:
		if not d.erledigt or signalname == &"gesammelt":
			d.connect(signalname, merke)
	while erstes[0] == null:
		await get_tree().process_frame
	for d in dinge:
		if d.is_connected(signalname, merke):
			d.disconnect(signalname, merke)
	return erstes[0]


func _naechstes(dinge: Array) -> Node3D:
	var beste: Node3D = null
	for d in dinge:
		if d.erledigt:
			continue
		if beste == null or d.global_position.distance_to(_figur.global_position) < beste.global_position.distance_to(_figur.global_position):
			beste = d
	return beste


func _begleiter(name: String) -> Node3D:
	return _wald.get_node("Gelaende/" + name)


## Fünf Holz-Bildchen oben am Bildschirm; sie füllen sich beim Sammeln.
func _zeige_zaehler(anzahl: int) -> void:
	var ebene := CanvasLayer.new()
	ebene.layer = 5
	add_child(ebene)
	var mitte := CenterContainer.new()
	mitte.anchor_right = 1.0
	mitte.offset_top = 24
	mitte.offset_bottom = 70
	mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(mitte)
	_zaehler = HBoxContainer.new()
	_zaehler.add_theme_constant_override(&"separation", 18)
	mitte.add_child(_zaehler)
	for i in anzahl:
		var feld := Panel.new()
		feld.custom_minimum_size = Vector2(84, 40)
		feld.add_theme_stylebox_override(&"panel", _holzstil(false))
		_zaehler.add_child(feld)


func _fuelle_zaehler(n: int) -> void:
	var feld: Panel = _zaehler.get_child(n)
	feld.add_theme_stylebox_override(&"panel", _holzstil(true))
	feld.pivot_offset = feld.size / 2
	feld.scale = Vector2(1.3, 1.3)
	create_tween().tween_property(feld, "scale", Vector2.ONE, 0.25)


func _holzstil(voll: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.55, 0.36, 0.2) if voll else Color(1, 1, 1, 0.55)
	s.border_color = Color(0.36, 0.22, 0.12) if voll else Color(0.55, 0.36, 0.2, 0.8)
	s.set_border_width_all(4)
	s.set_corner_radius_all(20)
	return s
