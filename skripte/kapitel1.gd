extends Node
## Kapitel 1 „Sherwood im Schnee“: drei Zielscheiben, drei Äpfel, dann
## kommt der Weihnachtsmann und erzählt, was passiert ist.
## Texte abgestimmt am 12.12.2026; Kennungen (k1_…) sind die Dateinamen
## der Sprachaufnahmen unter res://stimmen/.

signal geschafft

const SCHEIBEN := [Vector3(-3.0, 0, -5.2), Vector3(0.2, 0, -6.2), Vector3(3.4, 0, -5.0)]
const AEPFEL := [Vector3(5.2, 0, -1.4), Vector3(5.9, 0, 0.6), Vector3(5.4, 0, 2.6)]
const LOB := [["k1_lob1", "Treffer!"], ["k1_lob2", "Super!"], ["k1_lob3", "Klasse!"]]
const WEIHNACHTSMANN_START := Vector3(7.5, 0, -11.0)
const WEIHNACHTSMANN_ZIEL := Vector3(1.6, 0, -2.6)

var _wald: Node3D
var _figur: CharacterBody3D
var _blase: Sprechblase
var _pfeil: Hinweis
var _name := ""
## Für den Selbsttest: Ort, zu dem die Figur gehen soll (hier nie).
var wartet_auf_ort = null


func darf_antippen(_ding: Node) -> bool:
	return false


func richte_ein(wald: Node3D, figur: CharacterBody3D) -> void:
	_wald = wald
	_figur = figur


func _ready() -> void:
	_blase = Sprechblase.new()
	_blase.von_selbst = OS.get_cmdline_user_args().has("--probe-kapitel1")
	add_child(_blase)
	_pfeil = Hinweis.new()
	_wald.add_child(_pfeil)
	var weihnachtsmann := _begleiter("Weihnachtsmann")
	weihnachtsmann.visible = false
	weihnachtsmann.global_position = WEIHNACHTSMANN_START
	_ablauf()


func _ablauf() -> void:
	_name = "Robin" if _figur.get("wer") == "robin" else "Marian"
	await get_tree().create_timer(1.2).timeout

	# 1) Ankunft
	await _blase.sage("k1_01_" + String(_figur.get("wer")), "Little John", "Da bist du ja, %s! Komm, wir üben ein bisschen." % _name)
	var scheiben := _stelle_auf(SCHEIBEN, Ziel.Art.SCHEIBE)
	await _blase.sage("k1_02", "Little John", "Siehst du die drei Zielscheiben? Tippe eine an.")

	# 2) Zielscheiben
	await _alle_treffen(scheiben, "Little John", LOB)

	# 3) Äpfel
	var aepfel := _stelle_auf(AEPFEL, Ziel.Art.APFEL)
	await _blase.sage("k1_03", "Much", "Jetzt die Äpfel! Ich habe drei auf die Pfähle gelegt.")
	await _alle_treffen(aepfel, "Much", [["k1_plopp", "Plopp!"]])
	await _blase.sage("k1_04", "Much", "Alle getroffen! Die heben wir gut auf.")

	# 4) Der Weihnachtsmann
	await _blase.sage("k1_05", "Little John", "Schaut mal, wer da kommt!")
	var weihnachtsmann := _begleiter("Weihnachtsmann")
	weihnachtsmann.visible = true
	await weihnachtsmann.gehe_weg(WEIHNACHTSMANN_ZIEL, 1.8)
	await _blase.sage("k1_06", "Weihnachtsmann", "Ho, ho … oh je. Hallo, ihr Lieben.")
	await _blase.sage("k1_07", "Weihnachtsmann", "Der Sheriff hat mir alle Geschenke gestohlen!")
	await _blase.sage("k1_08", "Weihnachtsmann", "Und meine Rentiere sind erkältet. Ohne sie kann mein Schlitten nicht fliegen.")
	await _blase.sage("k1_09_" + String(_figur.get("wer")), _name, "Keine Sorge, wir helfen dir!")
	await _blase.sage("k1_10", "Much", "Die Äpfel sind für deine Rentiere!")
	await _blase.sage("k1_11", "Weihnachtsmann", "Danke! Ihr seid wirklich gute Freunde.")
	await _blase.sage("k1_12", "Little John", "Morgen suchen wir die Geschenke. Im Wald gibt es eine Höhle mit einem Geheimnis …")

	# 5) Ende
	_zeige_ende()
	geschafft.emit()


## Wartet, bis alle Ziele getroffen sind; der Pfeil zeigt jeweils auf das
## nächstgelegene, nach jedem Treffer ruft jemand ein Lob.
func _alle_treffen(ziele: Array[Ziel], sprecher: String, rufe: Array) -> void:
	var getroffen := 0
	while getroffen < ziele.size():
		_pfeil.zeige_auf(_naechstes(ziele))
		var ziel: Ziel = await _irgendeins_getroffen(ziele)
		var ruf: Array = rufe[getroffen % rufe.size()]
		_blase.rufe(ruf[0], sprecher, ruf[1])
		getroffen += 1
	_pfeil.verstecke()
	await get_tree().create_timer(1.0).timeout


func _irgendeins_getroffen(ziele: Array[Ziel]) -> Ziel:
	var signal_ziel := [null]
	var fertig := func(z: Ziel) -> void: signal_ziel[0] = z
	for z in ziele:
		if not z.ist_getroffen:
			z.getroffen.connect(fertig, CONNECT_ONE_SHOT)
	while signal_ziel[0] == null:
		await get_tree().process_frame
	for z in ziele:
		if z.getroffen.is_connected(fertig):
			z.getroffen.disconnect(fertig)
	return signal_ziel[0]


func _naechstes(ziele: Array[Ziel]) -> Ziel:
	var beste: Ziel = null
	for z in ziele:
		if z.ist_getroffen:
			continue
		if beste == null or z.global_position.distance_to(_figur.global_position) < beste.global_position.distance_to(_figur.global_position):
			beste = z
	return beste


## Ziele erscheinen mit einem kleinen Hüpfer; Zielscheiben schauen zur Mitte.
func _stelle_auf(orte: Array, art: Ziel.Art) -> Array[Ziel]:
	var ziele: Array[Ziel] = []
	for ort: Vector3 in orte:
		var z := Ziel.new()
		z.art = art
		_wald.add_child(z)
		z.global_position = ort
		if art == Ziel.Art.SCHEIBE:
			var zur_mitte: Vector3 = Vector3(0, 0, 3.0) - ort
			z.rotation.y = atan2(zur_mitte.x, zur_mitte.z)
		z.scale = Vector3.ONE * 0.01
		create_tween().tween_property(z, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ziele.append(z)
	return ziele


func _begleiter(name: String) -> Node3D:
	return _wald.get_node("Gelaende/" + name)


func _zeige_ende() -> void:
	Spielstand.speichere(1)
	var wer := String(_figur.get("wer"))
	Abschluss.zeige(self, "Kapitel 1 geschafft!", [
		["Weiter zu Kapitel 2", func() -> void: Spielstand.weiter(get_tree(), wer, 2)],
		["Nochmal spielen", func() -> void: Spielstand.weiter(get_tree(), wer, 1)],
	])
