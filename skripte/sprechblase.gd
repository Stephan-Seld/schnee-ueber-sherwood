class_name Sprechblase
extends CanvasLayer
## Sprechblase unten am Bildschirm: Gesicht und Name der sprechenden Figur
## und ihr Satz. Welche Miene sie macht, steht in Mienen.
##
##   await blase.sage("k1_01", "Little John", "Da bist du ja!")   # wartet auf Tippen
##   blase.rufe("k1_treffer1", "Little John", "Treffer!")         # verschwindet selbst
##
## Gibt es res://stimmen/<kennung>.ogg, wird die Aufnahme dazu abgespielt.
## Für die Selbsttests geht `von_selbst` nach kurzer Zeit allein weiter.

signal weiter

const STIMMEN := "res://stimmen/%s.ogg"

var von_selbst := false

var _kasten: PanelContainer
var _name: Label
var _text: Label
var _pfeil: Label
var _gesicht_rahmen: Panel
var _gesicht: TextureRect
var _stimme: AudioStreamPlayer
var _wartet := false
var _ruf_zaehler := 0


func _ready() -> void:
	layer = 10
	_stimme = AudioStreamPlayer.new()
	_stimme.finished.connect(Ton.stimme.bind(false))
	add_child(_stimme)

	var flaeche := Control.new()
	flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flaeche)

	_kasten = PanelContainer.new()
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(1, 1, 1, 0.94)
	stil.border_color = Color(0.5, 0.13, 0.1)
	stil.set_border_width_all(4)
	stil.set_corner_radius_all(26)
	stil.content_margin_left = 34
	stil.content_margin_right = 34
	stil.content_margin_top = 18
	stil.content_margin_bottom = 22
	stil.shadow_size = 10
	stil.shadow_color = Color(0, 0, 0, 0.25)
	_kasten.add_theme_stylebox_override(&"panel", stil)
	_kasten.anchor_left = 0.08
	_kasten.anchor_right = 0.92
	_kasten.anchor_top = 1.0
	_kasten.anchor_bottom = 1.0
	_kasten.offset_top = -210
	_kasten.offset_bottom = -26
	_kasten.mouse_filter = Control.MOUSE_FILTER_STOP
	_kasten.gui_input.connect(_kasten_angetippt)
	flaeche.add_child(_kasten)

	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override(&"separation", 26)
	reihe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kasten.add_child(reihe)
	_gesicht_rahmen = _rund(Color.WHITE, 0)
	_gesicht_rahmen.custom_minimum_size = Vector2(140, 140)
	_gesicht_rahmen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gesicht_rahmen.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	reihe.add_child(_gesicht_rahmen)
	_gesicht = TextureRect.new()
	_gesicht.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gesicht.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gesicht.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_gesicht.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gesicht_rahmen.add_child(_gesicht)
	var ring := _rund(Color(0, 0, 0, 0), 4)
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gesicht_rahmen.add_child(ring)

	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override(&"separation", 4)
	spalte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reihe.add_child(spalte)
	_name = _beschriftung(32, Color(0.5, 0.13, 0.1))
	spalte.add_child(_name)
	_text = _beschriftung(40, Color(0.13, 0.16, 0.2))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spalte.add_child(_text)
	_pfeil = _beschriftung(34, Color(0.5, 0.13, 0.1))
	_pfeil.text = "▶"
	_pfeil.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	spalte.add_child(_pfeil)
	_kasten.visible = false


## Ob gerade ein Satz auf Weitertippen wartet.
func wartet() -> bool:
	return _wartet


## Zeigt den Satz und wartet, bis weitergetippt wird.
func sage(kennung: String, sprecher: String, satz: String) -> void:
	_ruf_zaehler += 1
	_zeige(kennung, sprecher, satz, true)
	_wartet = true
	if von_selbst:
		get_tree().create_timer(0.4).timeout.connect(_weiter)
	await weiter
	_kasten.visible = false


## Zeigt einen kurzen Ausruf, der nach `dauer` Sekunden von selbst verschwindet.
func rufe(kennung: String, sprecher: String, satz: String, dauer := 1.4) -> void:
	_ruf_zaehler += 1
	var meiner := _ruf_zaehler
	_zeige(kennung, sprecher, satz, false)
	await get_tree().create_timer(dauer).timeout
	if meiner == _ruf_zaehler and not _wartet:
		_kasten.visible = false


func _zeige(kennung: String, sprecher: String, satz: String, mit_pfeil: bool) -> void:
	_name.text = sprecher
	_text.text = satz
	var gesicht := Mienen.bild(sprecher, kennung)
	_gesicht_rahmen.visible = gesicht != ""
	if gesicht != "":
		_gesicht.texture = load(gesicht)
	_pfeil.visible = mit_pfeil
	_kasten.visible = true
	_kasten.scale = Vector2(0.96, 0.96)
	_kasten.pivot_offset = _kasten.size / 2
	create_tween().tween_property(_kasten, "scale", Vector2.ONE, 0.15)
	var pfad := STIMMEN % kennung
	if ResourceLoader.exists(pfad):
		_stimme.stream = load(pfad)
		_stimme.play()
		Ton.stimme(true)
	else:
		_stimme.stop()
		Ton.stimme(false)


func _process(_delta: float) -> void:
	if _pfeil.visible:
		_pfeil.modulate.a = 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() / 400.0))


func _kasten_angetippt(ereignis: InputEvent) -> void:
	var maus := ereignis as InputEventMouseButton
	if maus and maus.pressed and maus.button_index == MOUSE_BUTTON_LEFT:
		_weiter()
		get_viewport().set_input_as_handled()


func _unhandled_input(ereignis: InputEvent) -> void:
	if not _wartet:
		return
	var maus := ereignis as InputEventMouseButton
	var tippen := maus and maus.pressed and maus.button_index == MOUSE_BUTTON_LEFT
	if tippen or ereignis.is_action_pressed(&"ui_accept"):
		_weiter()
		get_viewport().set_input_as_handled()


func _weiter() -> void:
	if not _wartet:
		return
	_wartet = false
	weiter.emit()


func _beschriftung(groesse: int, farbe: Color) -> Label:
	var l := Label.new()
	var s := LabelSettings.new()
	s.font_size = groesse
	s.font_color = farbe
	l.label_settings = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Runde Fläche für das Gesicht; mit `rand` > 0 nur ein Ring.
func _rund(farbe: Color, rand: int) -> Panel:
	var p := Panel.new()
	var stil := StyleBoxFlat.new()
	stil.bg_color = farbe
	stil.border_color = Color(0.5, 0.13, 0.1)
	stil.set_border_width_all(rand)
	stil.set_corner_radius_all(70)
	stil.anti_aliasing = true
	p.add_theme_stylebox_override(&"panel", stil)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p
