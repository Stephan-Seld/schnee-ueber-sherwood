extends Node
## Geräusche und Musik (als Autoload „Ton“ überall erreichbar). Die
## Dateien erzeugt werkzeuge/toene.py: Geräusche unter res://toene/<name>.wav,
## Musik unter res://toene/musik/<name>.mp3.
##
##   Ton.spiele("plopp")                 # einmal abspielen
##   Ton.schleife(self, "feuer", -12.0)  # Endlosschleife, hängt an `self`
##   Ton.musik("wald")                   # Musik wechseln (mit Überblendung)
##
## Gibt es ein Geräusch in mehreren Fassungen (schritt_1 … schritt_4),
## nimmt `spiele("schritt")` jedes Mal eine andere.

const GERAEUSCHE := "res://toene/%s.wav"
const MUSIK := "res://toene/musik/%s.mp3"
## So laut läuft die Musik; leiser, solange eine Stimme spricht.
const MUSIK_DB := -9.0
const MUSIK_UNTER_STIMME_DB := -18.0

var _spieler: Array[AudioStreamPlayer] = []
var _naechster := 0
var _fassungen := {}
var _musik_a: AudioStreamPlayer  # spielt die aktuelle Musik
var _musik_b: AudioStreamPlayer  # blendet die vorige aus
var _musik_name := ""
var _stimme_spricht := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_spieler.append(p)
	_musik_a = AudioStreamPlayer.new()
	_musik_b = AudioStreamPlayer.new()
	for p in [_musik_a, _musik_b]:
		p.volume_db = -60.0
		add_child(p)


## Spielt ein Geräusch einmal; `streuung` verändert die Tonhöhe ein wenig,
## damit Wiederholungen nicht gleich klingen.
func spiele(name: String, laut_db := 0.0, streuung := 0.05) -> void:
	var klang := _lade(name)
	if klang == null:
		return
	var p := _spieler[_naechster]
	_naechster = (_naechster + 1) % _spieler.size()
	p.stream = klang
	p.volume_db = laut_db
	p.pitch_scale = 1.0 + randf_range(-streuung, streuung)
	p.play()


## Hängt eine Endlosschleife an `eltern`; sie endet, wenn `eltern`
## verschwindet (etwa beim Kapitelwechsel).
func schleife(eltern: Node, name: String, laut_db := 0.0) -> AudioStreamPlayer:
	var klang := _lade(name)
	var p := AudioStreamPlayer.new()
	if klang is AudioStreamWAV:
		var kopie := (klang as AudioStreamWAV).duplicate() as AudioStreamWAV
		kopie.loop_mode = AudioStreamWAV.LOOP_FORWARD
		kopie.loop_begin = 0
		kopie.loop_end = int(kopie.get_length() * kopie.mix_rate)
		p.stream = kopie
	p.volume_db = laut_db
	p.autoplay = true
	eltern.add_child(p)
	return p


## Wechselt zur Musik `name` (leer: Stille). Läuft sie schon, geht sie
## einfach weiter, auch über einen Kapitelwechsel hinweg.
func musik(name: String, ueberblenden := 2.0) -> void:
	if name == _musik_name:
		return
	_musik_name = name
	var alt := _musik_a
	_musik_a = _musik_b
	_musik_b = alt
	if alt.playing:
		var aus := create_tween()
		aus.tween_property(alt, "volume_db", -60.0, ueberblenden)
		aus.tween_callback(alt.stop)
	var pfad := MUSIK % name
	if name == "" or not ResourceLoader.exists(pfad):
		return
	var stueck := load(pfad) as AudioStreamMP3
	stueck.loop = true
	_musik_a.stream = stueck
	_musik_a.volume_db = -40.0
	_musik_a.play()
	create_tween().tween_property(_musik_a, "volume_db", _musik_ziel(), ueberblenden)


## Die Sprechblase meldet, ob gerade eine aufgenommene Stimme spricht;
## dann tritt die Musik zurück.
func stimme(spricht: bool) -> void:
	if spricht == _stimme_spricht:
		return
	_stimme_spricht = spricht
	if _musik_a.playing:
		create_tween().tween_property(_musik_a, "volume_db", _musik_ziel(), 0.4)


func _musik_ziel() -> float:
	return MUSIK_UNTER_STIMME_DB if _stimme_spricht else MUSIK_DB


func _lade(name: String) -> AudioStream:
	if not _fassungen.has(name):
		var liste: Array[AudioStream] = []
		if ResourceLoader.exists(GERAEUSCHE % name):
			liste.append(load(GERAEUSCHE % name))
		var i := 1
		while ResourceLoader.exists(GERAEUSCHE % ("%s_%d" % [name, i])):
			liste.append(load(GERAEUSCHE % ("%s_%d" % [name, i])))
			i += 1
		_fassungen[name] = liste
	var fassungen: Array = _fassungen[name]
	if fassungen.is_empty():
		return null
	return fassungen[randi() % fassungen.size()]

