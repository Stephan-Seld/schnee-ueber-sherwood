# Legt die Knochen-Zuordnungen (BoneMap) an und trägt sie in die
# Import-Einstellungen der Figuren und des Bewegungspakets ein.
#
#   godot --headless --path . --script werkzeuge/import_einrichten.gd
#   godot --headless --path . --import
#
# MPFB-Figuren nutzen das Skelett "game_engine", das Bewegungspaket von
# Quaternius ein Rigify-Skelett. Godot übersetzt beide auf sein
# Standard-Menschenskelett (SkeletonProfileHumanoid); danach passen die
# Bewegungen auf jede Figur.
extends SceneTree

# Datei -> Pfad des Skeletts in der importierten Szene
const FIGUREN := {
	"res://figuren/robin/robin.glb": "Robin/Skeleton3D",
	"res://figuren/marian/marian.glb": "Marian/Skeleton3D",
	"res://figuren/little_john/little_john.glb": "LittleJohn/Skeleton3D",
	"res://figuren/much/much.glb": "Much/Skeleton3D",
	"res://figuren/sheriff/sheriff.glb": "Sheriff/Skeleton3D",
	"res://figuren/weihnachtsmann/weihnachtsmann.glb": "Weihnachtsmann/Skeleton3D",
	"res://figuren/tuck/tuck.glb": "Tuck/Skeleton3D",
	"res://figuren/wache/wache.glb": "Wache/Skeleton3D",
}
const BEWEGUNGEN := "res://figuren/bewegungen/ual_standard.glb"
const BEWEGUNGEN_SKELETT := "Rig/Skeleton3D"
const NACHBEARBEITUNG := "res://skripte/figur_import.gd"

const SEITEN := {"Left": ["_l", ".L"], "Right": ["_r", ".R"]}

# Standardname -> [MPFB game_engine, Rigify (Quaternius)]; Seitenteile ohne Endung.
const RUMPF := {
	"Root": ["Root", "root"],
	"Hips": ["pelvis", "DEF-hips"],
	"Spine": ["spine_01", "DEF-spine.001"],
	"Chest": ["spine_02", "DEF-spine.002"],
	"UpperChest": ["spine_03", "DEF-spine.003"],
	"Neck": ["neck_01", "DEF-neck"],
	"Head": ["head", "DEF-head"],
}
const GLIEDER := {
	"Shoulder": ["clavicle", "DEF-shoulder"],
	"UpperArm": ["upperarm", "DEF-upper_arm"],
	"LowerArm": ["lowerarm", "DEF-forearm"],
	"Hand": ["hand", "DEF-hand"],
	"ThumbMetacarpal": ["thumb_01", "DEF-thumb.01"],
	"ThumbProximal": ["thumb_02", "DEF-thumb.02"],
	"ThumbDistal": ["thumb_03", "DEF-thumb.03"],
	"IndexProximal": ["index_01", "DEF-f_index.01"],
	"IndexIntermediate": ["index_02", "DEF-f_index.02"],
	"IndexDistal": ["index_03", "DEF-f_index.03"],
	"MiddleProximal": ["middle_01", "DEF-f_middle.01"],
	"MiddleIntermediate": ["middle_02", "DEF-f_middle.02"],
	"MiddleDistal": ["middle_03", "DEF-f_middle.03"],
	"RingProximal": ["ring_01", "DEF-f_ring.01"],
	"RingIntermediate": ["ring_02", "DEF-f_ring.02"],
	"RingDistal": ["ring_03", "DEF-f_ring.03"],
	"LittleProximal": ["pinky_01", "DEF-f_pinky.01"],
	"LittleIntermediate": ["pinky_02", "DEF-f_pinky.02"],
	"LittleDistal": ["pinky_03", "DEF-f_pinky.03"],
	"UpperLeg": ["thigh", "DEF-thigh"],
	"LowerLeg": ["calf", "DEF-shin"],
	"Foot": ["foot", "DEF-foot"],
	"Toes": ["ball", "DEF-toe"],
}


func _init() -> void:
	var mpfb := _zuordnung(0, "res://figuren/knochen_mpfb.tres")
	var rigify := _zuordnung(1, "res://figuren/knochen_rigify.tres")
	for pfad in FIGUREN:
		_trage_ein(pfad, FIGUREN[pfad], "scene", "PackedScene", mpfb, true)
	_trage_ein(BEWEGUNGEN, BEWEGUNGEN_SKELETT, "animation_library", "AnimationLibrary", rigify, false)
	quit()


func _zuordnung(spalte: int, ziel: String) -> BoneMap:
	var karte := BoneMap.new()
	karte.profile = SkeletonProfileHumanoid.new()
	for name in RUMPF:
		karte.set_skeleton_bone_name(name, RUMPF[name][spalte])
	for seite in SEITEN:
		for teil in GLIEDER:
			karte.set_skeleton_bone_name(seite + teil, GLIEDER[teil][spalte] + SEITEN[seite][spalte])
	var fehler := ResourceSaver.save(karte, ziel)
	assert(fehler == OK, "Konnte %s nicht speichern" % ziel)
	return load(ziel)


func _trage_ein(pfad: String, skelett_pfad: String, importer: String, typ: String, karte: BoneMap, figur: bool) -> void:
	var datei := pfad + ".import"
	var cfg := ConfigFile.new()
	cfg.load(datei)
	cfg.set_value("remap", "importer", importer)
	cfg.set_value("remap", "type", typ)
	var knoten := {
		"retarget/bone_map": karte,
		"retarget/bone_renamer/rename_bones": true,
		"retarget/bone_renamer/unique_node/make_unique": true,
		"retarget/bone_renamer/unique_node/skeleton_name": "GeneralSkeleton",
		"retarget/rest_fixer/apply_node_transforms": true,
		"retarget/rest_fixer/normalize_position_tracks": true,
		"retarget/rest_fixer/overwrite_axis": true,
		"retarget/rest_fixer/fix_silhouette/enable": true,
	}
	cfg.set_value("params", "_subresources", {"nodes": {"PATH:" + skelett_pfad: knoten}})
	if figur:
		cfg.set_value("params", "import_script/path", NACHBEARBEITUNG)
		cfg.set_value("params", "animation/import", false)
	cfg.save(datei)
	print("eingetragen: ", datei, " (", skelett_pfad, ")")

