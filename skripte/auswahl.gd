extends CanvasLayer
## Startbildschirm: Robin und Marian stehen vorn auf der Lichtung, die
## Kamera schaut sie von vorn an. Antippen lässt eine Figur vortreten,
## ihr Name leuchtet auf und der Knopf „Los geht's!“ erscheint. Danach wird
## die gewählte Figur zur Spielfigur und die Kamera schwenkt in die
## gewohnte Sicht. Tasten: links/rechts wählen, Eingabe/Leertaste startet.

signal gewaehlt(wer: StringName)

const WAHL: Array[StringName] = [&"robin", &"marian"]
const NAMEN := {&"robin": "Robin", &"marian": "Marian"}
## Wo die beiden stehen (vor der Spielfigur, mit Blick zur Kamera).
const ORTE := {&"robin": Vector3(-0.75, 0.0, 3.6), &"marian": Vector3(0.75, 0.0, 3.6)}
const KAMERA_ORT := Vector3(0.0, 1.55, 8.3)
const KAMERA_ZIEL := Vector3(0.0, 0.85, 3.6)
const VORTRETEN := 0.4
const FIGUR_HOEHE := 1.6

const DUNKEL := Color(0.16, 0.2, 0.24)
const TITEL_FARBE := Color(0.5, 0.13, 0.1)
const GRUEN := Color(0.24, 0.52, 0.26)
const GOLD := Color(0.9, 0.72, 0.3)

var _wald: Node3D
var _spielfigur: CharacterBody3D
var _kamera: Camera3D
var _kamera_vorher: Transform3D

var _figuren := {}  # wer -> {"knoten", "spieler", "knopf", "name"}
var _wahl: StringName = &""
var _los: Button
var _fertig := false


func richte_ein(wald: Node3D, spielfigur: CharacterBody3D, kamera: Camera3D) -> void:
	_wald = wald
	_spielfigur = spielfigur
	_kamera = kamera


func _ready() -> void:
	_spielfigur.visible = false
	_spielfigur.process_mode = Node.PROCESS_MODE_DISABLED
	_kamera_vorher = _kamera.global_transform
	_kamera.set_process(false)
	_kamera.global_position = KAMERA_ORT
	_kamera.look_at(KAMERA_ZIEL)

	var flaeche := Control.new()
	flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	flaeche.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(flaeche)

	flaeche.add_child(_zeile("Schnee über Sherwood", 76, TITEL_FARBE, 30))
	flaeche.add_child(_zeile("Mit wem willst du spielen?", 40, DUNKEL, 126))

	for wer in WAHL:
		_figur_aufstellen(wer, flaeche)

	_los = Button.new()
	_los.text = "Los geht's!"
	_los.add_theme_font_size_override(&"font_size", 54)
	_los.add_theme_color_override(&"font_color", Color.WHITE)
	_los.add_theme_color_override(&"font_hover_color", Color.WHITE)
	_los.add_theme_color_override(&"font_pressed_color", Color.WHITE)
	for zustand in [&"normal", &"hover", &"pressed", &"focus"]:
		_los.add_theme_stylebox_override(zustand, _kasten(GRUEN.lightened(0.08 if zustand == &"hover" else 0.0), Color.WHITE, 4))
	_los.custom_minimum_size = Vector2(380, 104)
	_los.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_los.position.y -= 28
	_los.pivot_offset = _los.custom_minimum_size / 2
	_los.visible = false
	_los.pressed.connect(_starten)
	flaeche.add_child(_los)


func _figur_aufstellen(wer: StringName, flaeche: Control) -> void:
	var knoten := Node3D.new()
	knoten.name = "Wahl_" + String(wer)
	var koerper := Node3D.new()
	koerper.rotation.y = PI  # zur Kamera schauen
	knoten.add_child(koerper)
	var spieler := AnimationPlayer.new()
	knoten.add_child(spieler)
	_wald.add_child(knoten)
	knoten.global_position = ORTE[wer]
	spieler = Figuren.zeige(wer, koerper, spieler)
	spieler.play(Figuren.bewegung(spieler, &"stehen"))
	spieler.seek(randf() * spieler.current_animation_length)

	var knopf := Button.new()
	knopf.flat = true
	knopf.focus_mode = Control.FOCUS_NONE
	knopf.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	knopf.pressed.connect(_waehle.bind(wer))
	flaeche.add_child(knopf)
	var name := _text(NAMEN[wer], 44, DUNKEL)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flaeche.add_child(name)
	_figuren[wer] = {"knoten": knoten, "spieler": spieler, "knopf": knopf, "name": name}


func _process(_delta: float) -> void:
	if _fertig:
		return
	# Knopf und Name folgen der Figur auf dem Bildschirm.
	for wer in _figuren:
		var f: Dictionary = _figuren[wer]
		var fuss := _kamera.unproject_position(f.knoten.global_position)
		var kopf := _kamera.unproject_position(f.knoten.global_position + Vector3.UP * FIGUR_HOEHE)
		var hoehe := fuss.y - kopf.y
		var name: Label = f.name
		name.position = Vector2(fuss.x - name.size.x / 2, fuss.y + 6)
		var knopf: Button = f.knopf
		knopf.position = Vector2(fuss.x - hoehe * 0.3, kopf.y - 10)
		knopf.size = Vector2(hoehe * 0.6, hoehe + 10 + name.size.y + 12)


func _unhandled_input(ereignis: InputEvent) -> void:
	if _fertig:
		return
	if ereignis.is_action_pressed(&"ui_left") or ereignis.is_action_pressed(&"links"):
		_waehle(WAHL[0])
	elif ereignis.is_action_pressed(&"ui_right") or ereignis.is_action_pressed(&"rechts"):
		_waehle(WAHL[1])
	elif ereignis.is_action_pressed(&"ui_accept") and _wahl != &"":
		_starten()
	else:
		return
	get_viewport().set_input_as_handled()


func _waehle(wer: StringName) -> void:
	Ton.spiele("klick", -6.0, 0.0)
	if _fertig or wer == _wahl:
		return
	if _wahl != &"":
		_zuruecktreten(_wahl)
	_wahl = wer
	var f: Dictionary = _figuren[wer]
	var spieler: AnimationPlayer = f.spieler
	spieler.play(Figuren.bewegung(spieler, &"gehen"), 0.2)
	var tw := create_tween()
	tw.tween_property(f.knoten, "global_position", ORTE[wer] + Vector3(0, 0, VORTRETEN), 0.6)
	tw.tween_callback(func() -> void:
		if _wahl == wer:
			spieler.play(&"Idle_Talking" if spieler.has_animation(&"Idle_Talking") else Figuren.bewegung(spieler, &"stehen"), 0.3))
	var name: Label = f.name
	name.label_settings.font_color = TITEL_FARBE
	name.label_settings.outline_color = GOLD
	if not _los.visible:
		_los.visible = true
		_los.scale = Vector2(0.4, 0.4)
		create_tween().tween_property(_los, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _zuruecktreten(wer: StringName) -> void:
	var f: Dictionary = _figuren[wer]
	var spieler: AnimationPlayer = f.spieler
	spieler.play(Figuren.bewegung(spieler, &"stehen"), 0.3)
	create_tween().tween_property(f.knoten, "global_position", ORTE[wer], 0.5)
	var name: Label = f.name
	name.label_settings.font_color = DUNKEL
	name.label_settings.outline_color = Color.WHITE


func _starten() -> void:
	Ton.spiele("klick", -6.0, 0.0)
	if _fertig or _wahl == &"":
		return
	_fertig = true
	var ort: Vector3 = _figuren[_wahl].knoten.global_position
	for wer in _figuren:
		_figuren[wer].knoten.queue_free()
	_spielfigur.global_position = Vector3(ort.x, 0.05, ort.z)
	_spielfigur.call("zeige", String(_wahl))
	_spielfigur.visible = true
	_spielfigur.process_mode = Node.PROCESS_MODE_INHERIT
	# Kamera zurück in die gewohnte Blickrichtung; den Ort holt sie sich selbst.
	_kamera.set_process(true)
	create_tween().tween_property(_kamera, "quaternion", _kamera_vorher.basis.get_rotation_quaternion(), 1.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	gewaehlt.emit(_wahl)
	var tw := create_tween()
	tw.tween_property(get_child(0), "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)


## Eine Textzeile über die ganze Breite, mittig, `oben` Pixel vom Rand.
func _zeile(inhalt: String, groesse: int, farbe: Color, oben: float) -> Label:
	var l := _text(inhalt, groesse, farbe)
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.offset_left = 0.0
	l.offset_right = 0.0
	l.offset_top = oben
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _text(inhalt: String, groesse: int, farbe: Color) -> Label:
	var l := Label.new()
	l.text = inhalt
	var s := LabelSettings.new()
	s.font_size = groesse
	s.font_color = farbe
	s.outline_size = int(groesse * 0.22)
	s.outline_color = Color.WHITE
	l.label_settings = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _kasten(farbe: Color, rand: Color, breite: int) -> StyleBoxFlat:
	var k := StyleBoxFlat.new()
	k.bg_color = farbe
	k.border_color = rand
	k.set_border_width_all(breite)
	k.set_corner_radius_all(28)
	k.shadow_size = 8
	k.shadow_color = Color(0, 0, 0, 0.25)
	return k
