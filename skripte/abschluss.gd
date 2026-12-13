class_name Abschluss
## Die Karte am Ende eines Kapitels: großer Titel und ein, zwei Knöpfe.


## `knoepfe`: Liste aus [Text, Callable]; der erste Knopf ist grün.
static func zeige(eltern: Node, titel: String, knoepfe: Array) -> void:
	Ton.spiele("geschafft", -4.0, 0.0)
	var ebene := CanvasLayer.new()
	ebene.layer = 20
	eltern.add_child(ebene)
	var flaeche := ColorRect.new()
	flaeche.color = Color(1, 1, 1, 0.0)
	flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	ebene.add_child(flaeche)
	var spalte := VBoxContainer.new()
	spalte.set_anchors_preset(Control.PRESET_CENTER)
	spalte.alignment = BoxContainer.ALIGNMENT_CENTER
	spalte.add_theme_constant_override(&"separation", 30)
	spalte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	spalte.grow_vertical = Control.GROW_DIRECTION_BOTH
	flaeche.add_child(spalte)
	var kopf := Label.new()
	kopf.text = titel
	var s := LabelSettings.new()
	s.font_size = 80
	s.font_color = Color(0.5, 0.13, 0.1)
	s.outline_size = 16
	s.outline_color = Color.WHITE
	kopf.label_settings = s
	kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spalte.add_child(kopf)
	for i in knoepfe.size():
		var knopf := Button.new()
		knopf.text = knoepfe[i][0]
		var gruen := i == 0
		knopf.add_theme_font_size_override(&"font_size", 48 if gruen else 38)
		var schrift := Color.WHITE if gruen else Color(0.2, 0.42, 0.22)
		knopf.add_theme_color_override(&"font_color", schrift)
		knopf.add_theme_color_override(&"font_hover_color", schrift)
		knopf.add_theme_color_override(&"font_pressed_color", schrift)
		var stil := StyleBoxFlat.new()
		stil.bg_color = Color(0.24, 0.52, 0.26) if gruen else Color(1, 1, 1, 0.92)
		stil.border_color = Color.WHITE if gruen else Color(0.24, 0.52, 0.26)
		stil.set_border_width_all(4)
		stil.set_corner_radius_all(28)
		stil.content_margin_left = 40
		stil.content_margin_right = 40
		stil.content_margin_top = 14
		stil.content_margin_bottom = 14
		for zustand in [&"normal", &"hover", &"pressed", &"focus"]:
			knopf.add_theme_stylebox_override(zustand, stil)
		knopf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		knopf.pressed.connect(Ton.spiele.bind("klick", -6.0, 0.0))
		knopf.pressed.connect(knoepfe[i][1])
		spalte.add_child(knopf)
	eltern.create_tween().tween_property(flaeche, "color:a", 0.55, 0.8)
