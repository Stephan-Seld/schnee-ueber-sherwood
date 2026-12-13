extends Node
## Kapitel 3 „Burg Nottingham“: zwei Wachen mit Schneebällen ablenken (sie
## plumpsen in den Schnee), durchs Tor in den Hof, drei Geschenkesäcke
## herunterholen; dann kommt der Sheriff. Texte abgestimmt am 12.12.2026;
## Kennungen (k3_…) sind die Namen der Sprachaufnahmen unter res://stimmen/.

signal geschafft

const BEGLEITER := preload("res://szenen/begleiter.tscn")
const START := Vector3(18.4, 0.05, -18.0)
const LITTLE_JOHN_START := Vector3(17.6, 0, -16.2)
const MUCH_START := Vector3(17.6, 0, -19.8)
const FUNKE_START := Vector3(16.6, 0, -18.0)
const WACHEN_RUFE := [["k3_04", "Huch! Ist das glatt hier!"], ["k3_05", "Hilfe, ich sitze im Schnee!"]]

## Für den Selbsttest: Ort, zu dem die Figur gehen soll (sonst null).
var wartet_auf_ort = null

var _wald: Node3D
var _figur: CharacterBody3D
var _blase: Sprechblase
var _pfeil: Hinweis
var _name := ""
var _wer := ""


func richte_ein(wald: Node3D, figur: CharacterBody3D) -> void:
	_wald = wald
	_figur = figur


func darf_antippen(_ding: Node) -> bool:
	return false


func _ready() -> void:
	_blase = Sprechblase.new()
	_blase.von_selbst = OS.get_cmdline_user_args().has("--probe-kapitel3")
	add_child(_blase)
	_pfeil = Hinweis.new()
	_wald.add_child(_pfeil)
	_begleiter("Weihnachtsmann").visible = false
	_figur.global_position = START
	_begleiter("LittleJohn").global_position = LITTLE_JOHN_START
	_begleiter("Much").global_position = MUCH_START
	var funke := _begleiter("Funke")
	funke.global_position = FUNKE_START
	funke.spiele(&"stehen", 0.0)
	funke.aufmerksam_ab = 8.0
	_ablauf()


func _ablauf() -> void:
	_wer = String(_figur.get("wer"))
	_name = "Robin" if _wer == "robin" else "Marian"
	var little_john := _begleiter("LittleJohn")
	var much := _begleiter("Much")
	var funke := _begleiter("Funke")
	funke.folge(_figur)

	# Wachen am Tor und der Sheriff (noch im Haus)
	var wachen: Array = []
	var ziele: Array[Ziel] = []
	for ort in Burg.WACHEN:
		var wache := BEGLEITER.instantiate()
		wache.wer = &"wache"
		wache.aufmerksam_ab = 0.0
		_wald.add_child(wache)
		wache.global_position = ort
		wache.rotation.y = PI / 2  # schaut nach Westen, zur Felsenge
		var ziel := Ziel.new()
		ziel.art = Ziel.Art.WACHE
		wache.add_child(ziel)
		wachen.append(wache)
		ziele.append(ziel)
	var sheriff := BEGLEITER.instantiate()
	sheriff.wer = &"sheriff"
	sheriff.aufmerksam_ab = 0.0
	_wald.add_child(sheriff)
	sheriff.global_position = Burg.HAUSTUER + Vector3(0.8, 0, 0)
	sheriff.visible = false
	await get_tree().create_timer(1.2).timeout

	# 1) Vor der Burg
	await _blase.sage("k3_01", "Little John", "Da vorne ist die Burg Nottingham. Psst, ganz leise!")
	await _blase.sage("k3_02", "Much", "Oh je, am Tor stehen zwei Wachen.")
	await _blase.sage("k3_03", "Funke", "Wirf einen Schneeball! Tippe auf eine Wache.")

	# 2) Wachen ablenken
	var erledigt: Array[Ziel] = []
	for n in ziele.size():
		_pfeil.zeige_auf(_naechstes(ziele))
		var ziel: Ziel = await _naechster_treffer(ziele, erledigt)
		erledigt.append(ziel)
		_pfeil.verstecke()
		var wache: Node3D = ziel.get_parent()
		await wache.plumpse()
		var ruf: Array = WACHEN_RUFE[n]
		await _blase.sage(ruf[0], "Wache", ruf[1])
	await _blase.sage("k3_06", "Much", "Hihi! Jetzt ist der Weg frei.")

	# 3) Hinein
	await _blase.sage("k3_07", "Little John", "Schnell, durch das Tor!")
	var marke := Node3D.new()
	_wald.add_child(marke)
	marke.global_position = Burg.TOR_INNEN
	_pfeil.zeige_auf(marke)
	little_john.gehe_weg(Burg.TOR_INNEN + Vector3(0.6, 0, 2.0), 2.4)
	much.gehe_weg(Burg.TOR_INNEN + Vector3(0.6, 0, -2.0), 2.4)
	wartet_auf_ort = Burg.TOR_INNEN
	while _figur.global_position.distance_to(Burg.TOR_INNEN) > 2.0:
		await get_tree().process_frame
	wartet_auf_ort = null
	_pfeil.verstecke()
	marke.queue_free()

	# 4) Geschenke
	await _blase.sage("k3_08", "Much", "Da hängen die Geschenke vom Weihnachtsmann!")
	var saecke: Array[Ziel] = []
	for ort in Burg.SAECKE:
		var sack := Ziel.new()
		sack.art = Ziel.Art.SACK
		_wald.add_child(sack)
		sack.global_position = ort
		saecke.append(sack)
	await _blase.sage("k3_09", "Little John", "Tippe auf die Säcke, dann holen wir sie herunter.")
	for n in saecke.size():
		_pfeil.zeige_auf(_naechstes(saecke))
		await _irgendeins_getroffen(saecke)
		_blase.rufe("k3_plumps", "Much", "Plumps!")
	_pfeil.verstecke()
	await get_tree().create_timer(1.2).timeout

	# 5) Der Sheriff
	sheriff.visible = true
	await sheriff.gehe_zu(Burg.HAUSTUER + Vector3(-1.4, 0, 0), 1.6)
	sheriff.aufmerksam_ab = 12.0
	await _blase.sage("k3_10", "Sheriff", "Halt! Was macht ihr da mit meinen Geschenken?")
	await _blase.sage("k3_11_" + _wer, _name, "Die gehören dem Weihnachtsmann! Für alle Kinder!")
	await _blase.sage("k3_12", "Sheriff", "Pah! Ich habe noch nie ein Geschenk bekommen …")
	await _blase.sage("k3_13", "Funke", "Schnell, wir bringen sie in Sicherheit!")
	await _blase.sage("k3_14", "Little John", "Morgen ist Heiligabend. Dann fliegen wir!")

	# 6) Ende
	Spielstand.speichere(3)
	Abschluss.zeige(self, "Kapitel 3 geschafft!", [
		["Weiter zu Kapitel 4", func() -> void: Spielstand.weiter(get_tree(), _wer, 4)],
		["Nochmal spielen", func() -> void: Spielstand.weiter(get_tree(), _wer, 3)],
	])
	geschafft.emit()


## Wartet auf einen getroffenen Ziel, der noch nicht abgearbeitet ist
## (auch wenn der Treffer schon vorher passiert ist).
func _naechster_treffer(ziele: Array[Ziel], schon: Array[Ziel]) -> Ziel:
	while true:
		for z in ziele:
			if z.ist_getroffen and not z in schon:
				return z
		await get_tree().process_frame
	return null


func _irgendeins_getroffen(ziele: Array[Ziel]) -> Ziel:
	var erstes := [null]
	var merke := func(z: Ziel) -> void:
		if erstes[0] == null:
			erstes[0] = z
	for z in ziele:
		if not z.ist_getroffen:
			z.getroffen.connect(merke)
	while erstes[0] == null:
		await get_tree().process_frame
	for z in ziele:
		if z.getroffen.is_connected(merke):
			z.getroffen.disconnect(merke)
	return erstes[0]


func _naechstes(ziele: Array[Ziel]) -> Ziel:
	var beste: Ziel = null
	for z in ziele:
		if z.ist_getroffen:
			continue
		if beste == null or z.global_position.distance_to(_figur.global_position) < beste.global_position.distance_to(_figur.global_position):
			beste = z
	return beste


func _begleiter(name: String) -> Node3D:
	return _wald.get_node("Gelaende/" + name)
