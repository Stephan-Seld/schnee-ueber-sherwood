"""Baut den jungen Drachen Funke in Blender, samt Skelett und eigenen
Bewegungen (stehen, laufen, fliegen), und exportiert ihn nach
figuren/funke/funke.glb.

Aufruf aus dem Repo-Ordner:
    /Applications/Blender.app/Contents/MacOS/Blender --background \
        --factory-startup --python werkzeuge/funke.py

Vorlage: vorlagen/figurenblaetter/funke.jpeg. Ponygroß (Schulterhöhe
etwa 1,2 m), verspielt, freundlich, nie gruselig.

Funke ist kein Mensch, darum kein MakeHuman: Ein „Strichmännchen“ aus
Gelenkpunkten bekommt mit dem Skin-Modifikator einen weichen Körper, das
Skelett entsteht aus denselben Punkten. Gewichte nach Nähe zum Knochen.
Die Figur schaut wie die Menschen nach -Y.
"""

import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figur  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(REPO, "figuren", "funke", "funke.glb")

SCHUPPEN = (0.80, 0.42, 0.20)
BAUCH = (0.93, 0.76, 0.44)
FLUEGEL = (0.64, 0.30, 0.18)
HORN = (0.80, 0.68, 0.50)
AUGE = (0.85, 0.55, 0.12)
PUPILLE = (0.08, 0.05, 0.04)
KRALLE = (0.88, 0.80, 0.66)

V = Vector

# Gelenkpunkte: Name -> (Ort, Radius des Körpers dort). Kompakt und kräftig
# wie im Figurenblatt: kurze, stämmige Beine, runder Rumpf, großer Kopf.
PUNKTE = {
    "becken": (V((0, 0.36, 0.80)), 0.31),
    "bauch": (V((0, 0.0, 0.83)), 0.37),
    "brust": (V((0, -0.34, 0.88)), 0.33),
    "hals1": (V((0, -0.52, 1.12)), 0.19),
    "hals2": (V((0, -0.58, 1.32)), 0.16),
    "nacken": (V((0, -0.62, 1.44)), 0.15),
    "schwanz1": (V((0, 0.74, 0.74)), 0.21),
    "schwanz2": (V((0, 1.10, 0.56)), 0.15),
    "schwanz3": (V((0, 1.46, 0.38)), 0.10),
    "schwanz4": (V((0, 1.80, 0.26)), 0.06),
    "schwanz5": (V((0, 2.10, 0.22)), 0.03),
}
for s, x in (("L", 1), ("R", -1)):
    PUNKTE.update({
        f"schulter_{s}": (V((x * 0.21, -0.36, 0.80)), 0.16),
        f"ellbogen_{s}": (V((x * 0.26, -0.32, 0.46)), 0.12),
        f"handgelenk_{s}": (V((x * 0.26, -0.38, 0.15)), 0.09),
        f"hand_{s}": (V((x * 0.26, -0.50, 0.07)), 0.09),
        f"huefte_{s}": (V((x * 0.23, 0.36, 0.78)), 0.20),
        f"knie_{s}": (V((x * 0.28, 0.20, 0.46)), 0.145),
        f"sprung_{s}": (V((x * 0.28, 0.42, 0.22)), 0.10),
        f"fuss_{s}": (V((x * 0.28, 0.34, 0.07)), 0.09),
        f"zehe_{s}": (V((x * 0.28, 0.22, 0.06)), 0.08),
    })

# Knochen: Name -> (Kopf, Schwanz, Elternknochen)
KNOCHEN = {
    "becken": ("becken", "bauch", None),
    "bauch": ("bauch", "brust", "becken"),
    "hals1": ("brust", "hals1", "bauch"),
    "hals2": ("hals1", "hals2", "hals1"),
    "hals3": ("hals2", "nacken", "hals2"),
    "schwanz1": ("becken", "schwanz1", "becken"),
    "schwanz2": ("schwanz1", "schwanz2", "schwanz1"),
    "schwanz3": ("schwanz2", "schwanz3", "schwanz2"),
    "schwanz4": ("schwanz3", "schwanz4", "schwanz3"),
    "schwanz5": ("schwanz4", "schwanz5", "schwanz4"),
}
for s in ("L", "R"):
    KNOCHEN.update({
        f"oberarm_{s}": (f"schulter_{s}", f"ellbogen_{s}", "bauch"),
        f"unterarm_{s}": (f"ellbogen_{s}", f"handgelenk_{s}", f"oberarm_{s}"),
        f"hand_{s}": (f"handgelenk_{s}", f"hand_{s}", f"unterarm_{s}"),
        f"oberschenkel_{s}": (f"huefte_{s}", f"knie_{s}", "becken"),
        f"unterschenkel_{s}": (f"knie_{s}", f"sprung_{s}", f"oberschenkel_{s}"),
        f"mittelfuss_{s}": (f"sprung_{s}", f"fuss_{s}", f"unterschenkel_{s}"),
        f"zehen_{s}": (f"fuss_{s}", f"zehe_{s}", f"mittelfuss_{s}"),
    })

KOPF_BASIS = V((0, -0.62, 1.44))
SCHNAUZE = V((0, -1.02, 1.38))
KOPF = 1.18  # Kopf etwas größer als natürlich: freundlicher

# Flügel (links, rechts gespiegelt): Wurzel auf dem Rücken über den Schultern.
FLUEGEL_PUNKTE = {
    "wurzel": V((0.16, -0.24, 1.10)),
    "ellbogen": V((0.52, -0.18, 1.24)),
    "handgelenk": V((0.94, -0.02, 1.30)),
    "spitze1": V((1.32, 0.14, 1.50)),
    "spitze2": V((1.26, 0.48, 1.06)),
    "spitze3": V((0.88, 0.66, 0.88)),
}


def spiegel(v, x):
    return V((v.x * x, v.y, v.z))


# --- Körper ---------------------------------------------------------------

def koerper_bauen():
    """Skin-Modifikator über die Gelenkpunkte, danach glätten."""
    bm = bmesh.new()
    verts = {n: bm.verts.new(p) for n, (p, _) in PUNKTE.items()}
    kanten = [("becken", "bauch"), ("bauch", "brust"), ("brust", "hals1"), ("hals1", "hals2"),
              ("hals2", "nacken"), ("becken", "schwanz1"), ("schwanz1", "schwanz2"),
              ("schwanz2", "schwanz3"), ("schwanz3", "schwanz4"), ("schwanz4", "schwanz5")]
    for s in ("L", "R"):
        kanten += [("brust", f"schulter_{s}"), (f"schulter_{s}", f"ellbogen_{s}"),
                   (f"ellbogen_{s}", f"handgelenk_{s}"), (f"handgelenk_{s}", f"hand_{s}"),
                   ("becken", f"huefte_{s}"), (f"huefte_{s}", f"knie_{s}"), (f"knie_{s}", f"sprung_{s}"),
                   (f"sprung_{s}", f"fuss_{s}"), (f"fuss_{s}", f"zehe_{s}")]
    for a, b in kanten:
        bm.edges.new((verts[a], verts[b]))
    me = bpy.data.meshes.new("Funke")
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new("Funke.koerper", me)
    bpy.context.scene.collection.objects.link(obj)
    skin = obj.modifiers.new("Haut", "SKIN")
    skin.use_smooth_shade = True
    namen = list(PUNKTE.keys())
    for i, sv in enumerate(me.skin_vertices[0].data):
        r = PUNKTE[namen[i]][1]
        sv.radius = (r, r)
    me.skin_vertices[0].data[namen.index("becken")].use_root = True
    sub = obj.modifiers.new("Glatt", "SUBSURF")
    sub.levels = 3  # feiner, damit die Grenze des goldenen Bauchs glatter wird
    with bpy.context.temp_override(object=obj, active_object=obj, selected_objects=[obj]):
        bpy.ops.object.modifier_apply(modifier=skin.name)
        bpy.ops.object.modifier_apply(modifier=sub.name)
    # Rumpf etwas höher als breit, Bauch etwas tiefer.
    for v in obj.data.vertices:
        if v.co.y > -0.45 and v.co.y < 0.6 and v.co.z > 0.7:
            v.co.x *= 0.92
    figur.glatt(obj)
    return obj


def bauch_faerben(obj, schuppen, bauch):
    """Bauch, Brust, Halsunterseite und Schwanzunterseite golden: jede
    Fläche schaut von der nächsten Stelle der Körperachse aus nach unten
    bzw. (am Hals) nach vorn."""
    obj.data.materials.clear()
    obj.data.materials.append(schuppen)
    obj.data.materials.append(bauch)
    achse = [("becken", "bauch"), ("bauch", "brust"), ("brust", "hals1"), ("hals1", "hals2"),
             ("hals2", "nacken"), ("becken", "schwanz1"), ("schwanz1", "schwanz2"),
             ("schwanz2", "schwanz3"), ("schwanz3", "schwanz4"), ("schwanz4", "schwanz5")]
    beine = [n for n in PUNKTE if n[-2:] in ("_L", "_R")]
    for p in obj.data.polygons:
        c = p.center
        beste, richtung, abschnitt = 9.0, None, None
        for a_, b_ in achse:
            a, b = PUNKTE[a_][0], PUNKTE[b_][0]
            ab = b - a
            t = max(0.0, min(1.0, (c - a).dot(ab) / ab.length_squared))
            q = a + ab * t
            if (c - q).length < beste:
                beste, richtung, abschnitt = (c - q).length, (c - q).normalized(), a_
        bein = min((c - PUNKTE[n][0]).length for n in beine)
        if bein < beste * 0.9:
            continue
        hals = abschnitt in ("brust", "hals1", "hals2")
        if (not hals and richtung.z < -0.5) or (hals and richtung.y < -0.45 and richtung.z < 0.35):
            p.material_index = 1


def kopf_bauen(stoffe):
    """Schädel, Schnauze, Kiefer, Augen, Brauenwülste, Hörner, Nüstern."""
    teile = []
    schaedel = figur.kugel(1.0, 24, 16)
    figur.verforme(schaedel, lambda v: V((v.x * 0.17, v.y * 0.18, v.z * 0.16)))
    teile.append(figur.setze(schaedel, stoffe["schuppen"], KOPF_BASIS + V((0, -0.12, 0.02))))
    schnauze = figur.kugel(1.0, 20, 14)
    figur.verforme(schnauze, lambda v: V((v.x * 0.125 * (1 - 0.1 * max(-v.y, 0)), v.y * 0.15, v.z * 0.105)))
    teile.append(figur.setze(schnauze, stoffe["schuppen"], KOPF_BASIS + V((0, -0.26, -0.035))))
    kiefer = figur.kugel(1.0, 16, 10)
    figur.verforme(kiefer, lambda v: V((v.x * 0.105, v.y * 0.13, v.z * 0.06)))
    teile.append(figur.setze(kiefer, stoffe["bauch"], KOPF_BASIS + V((0, -0.23, -0.095))))
    for x in (1, -1):
        auge = figur.kugel(0.062, 16, 12)
        teile.append(figur.setze(auge, stoffe["auge"], KOPF_BASIS + V((x * 0.1, -0.22, 0.06))))
        pupille = figur.kugel(0.034, 12, 8)
        figur.verforme(pupille, lambda v: V((v.x * 0.9, v.y, v.z * 1.05)))
        teile.append(figur.setze(pupille, stoffe["pupille"], KOPF_BASIS + V((x * 0.12, -0.265, 0.065))))
        glanz = figur.kugel(0.011, 8, 6)
        teile.append(figur.setze(glanz, stoffe["glanz"], KOPF_BASIS + V((x * 0.112, -0.283, 0.09))))
        lid = figur.kugel(1.0, 14, 8)
        figur.verforme(lid, lambda v: V((v.x * 0.055, v.y * 0.04, v.z * 0.018)))
        teile.append(figur.setze(lid, stoffe["schuppen"], KOPF_BASIS + V((x * 0.1, -0.215, 0.128)), (0, x * -8, 0)))
        horn = [KOPF_BASIS + V((x * 0.08, -0.04, 0.12)), KOPF_BASIS + V((x * 0.11, 0.02, 0.22)),
                KOPF_BASIS + V((x * 0.12, 0.1, 0.28)), KOPF_BASIS + V((x * 0.1, 0.18, 0.3))]
        teile.append(figur.setze(figur.rohr(horn, [0.035, 0.028, 0.018, 0.006], 10), stoffe["horn"]))
        nuester = figur.kugel(0.016, 8, 6)
        teile.append(figur.setze(nuester, stoffe["pupille"], KOPF_BASIS + V((x * 0.04, -0.405, 0.012))))
        ohr = figur.kegelstumpf(0.03, 0.004, 0.09, 8)
        teile.append(figur.setze(ohr, stoffe["schuppen"], KOPF_BASIS + V((x * 0.15, -0.02, 0.06)), (60, x * -60, 0)))
    for t in teile:
        t.data.transform(Matrix.Translation(KOPF_BASIS) @ Matrix.Scale(KOPF, 4) @ Matrix.Translation(-KOPF_BASIS))
    return teile


def zacken_bauen(stoffe):
    """Weiche Rückenzacken vom Nacken bis zur Schwanzspitze."""
    teile = []
    pfad = [PUNKTE[n][0] + V((0, 0, PUNKTE[n][1] * 0.92)) for n in
            ("nacken", "hals2", "hals1", "brust", "bauch", "becken", "schwanz1", "schwanz2", "schwanz3", "schwanz4")]
    groessen = [0.08, 0.1, 0.11, 0.12, 0.12, 0.11, 0.1, 0.08, 0.06, 0.04]
    for (a, b), (ga, gb) in zip(zip(pfad, pfad[1:]), zip(groessen, groessen[1:])):
        for t in (0.0, 0.5):
            p = a.lerp(b, t)
            g = ga + (gb - ga) * t
            zacke = figur.kegelstumpf(g * 0.45, 0.003, g, 8)
            figur.verforme(zacke, lambda v: V((v.x * 0.45, v.y, v.z)))
            teile.append(figur.setze(zacke, stoffe["fluegel"], p - V((0, 0, g * 0.25)), (-20, 0, 0)))
    return teile


def krallen_bauen(stoffe):
    teile = []
    for s, x in (("L", 1), ("R", -1)):
        for fuss in (f"hand_{s}", f"zehe_{s}"):
            p = PUNKTE[fuss][0]
            for dx in (-0.04, 0.0, 0.04):
                kralle = figur.kegelstumpf(0.014, 0.002, 0.05, 6)
                teile.append(figur.setze(kralle, stoffe["kralle"], p + V((dx, -0.05, -0.02)), (100, 0, 0)))
    return teile


def fluegel_bauen(stoffe):
    """Flügelhaut zwischen Fingerknochen, Fingerknochen als Röhren."""
    teile = []
    for s, x in (("L", 1), ("R", -1)):
        p = {k: spiegel(v, x) for k, v in FLUEGEL_PUNKTE.items()}
        rumpf_hinten = spiegel(V((0.14, 0.40, 1.00)), x)
        bm = bmesh.new()
        rand = [p["wurzel"], p["ellbogen"], p["handgelenk"], p["spitze1"], p["spitze2"], p["spitze3"], rumpf_hinten]
        # Haut leicht nach innen durchhängen lassen.
        verts = [bm.verts.new(q) for q in rand]
        mitte = bm.verts.new(sum(rand, V()) / len(rand) + V((0, 0, -0.06)))
        for i in range(len(verts)):
            bm.faces.new((mitte, verts[i], verts[(i + 1) % len(verts)]))
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=3, use_grid_fill=True)
        obj = figur._objekt("Fluegelhaut", bm)
        figur.dicke(obj, 0.006)
        teile.append(figur.setze(obj, stoffe["haut"], glaetten=True))
        for a, b, r in (("wurzel", "ellbogen", 0.035), ("ellbogen", "handgelenk", 0.028),
                        ("handgelenk", "spitze1", 0.014), ("handgelenk", "spitze2", 0.012),
                        ("handgelenk", "spitze3", 0.011)):
            teile.append(figur.setze(figur.rohr([p[a], p[b]], [r, r * 0.6], 8), stoffe["fluegel"]))
        daumen = figur.kegelstumpf(0.012, 0.002, 0.06, 6)
        teile.append(figur.setze(daumen, stoffe["kralle"], p["handgelenk"] + V((0, -0.02, 0.02)), (-40, 0, 0)))
    return teile


# --- Skelett und Gewichte -------------------------------------------------

def skelett_bauen():
    arm = bpy.data.armatures.new("Funke")
    rig = bpy.data.objects.new("Funke", arm)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.edit_bones
    for name, (k, t, eltern) in KNOCHEN.items():
        b = eb.new(name)
        b.head, b.tail = PUNKTE[k][0], PUNKTE[t][0]
    kopf = eb.new("kopf")
    kopf.head, kopf.tail = KOPF_BASIS, SCHNAUZE
    for s, x in (("L", 1), ("R", -1)):
        p = {k: spiegel(v, x) for k, v in FLUEGEL_PUNKTE.items()}
        for name, a, b in (("fluegel", "wurzel", "ellbogen"), ("fluegel_unter", "ellbogen", "handgelenk"),
                           ("finger1", "handgelenk", "spitze1"), ("finger2", "handgelenk", "spitze2"),
                           ("finger3", "handgelenk", "spitze3")):
            bone = eb.new(f"{name}_{s}")
            bone.head, bone.tail = p[a], p[b]
    for name, (_, _, eltern) in KNOCHEN.items():
        if eltern:
            eb[name].parent = eb[eltern]
    eb["kopf"].parent = eb["hals3"]
    for s in ("L", "R"):
        eb[f"fluegel_{s}"].parent = eb["bauch"]
        eb[f"fluegel_unter_{s}"].parent = eb[f"fluegel_{s}"]
        for f in ("finger1", "finger2", "finger3"):
            eb[f"{f}_{s}"].parent = eb[f"fluegel_unter_{s}"]
    for b in eb:
        b.roll = 0.0
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def _abstand_zur_strecke(p, a, b):
    ab = b - a
    t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
    return np.linalg.norm(p - (a + t[:, None] * ab), axis=1)


def gewichte(obj, rig, erlaubt, schaerfe=6.0, anzahl=3):
    """Gewichte nach Nähe zu den erlaubten Knochen (weich überblendet)."""
    co = np.array([v.co[:] for v in obj.data.vertices])
    namen = [n for n in erlaubt]
    d = np.stack([_abstand_zur_strecke(co, np.array(rig.data.bones[n].head_local), np.array(rig.data.bones[n].tail_local))
                  for n in namen], axis=1)
    w = 1.0 / np.maximum(d, 0.01) ** schaerfe
    beste = np.argsort(-w, axis=1)[:, :anzahl]
    gruppen = {n: obj.vertex_groups.new(name=n) for n in namen}
    for i in range(len(co)):
        auswahl = beste[i]
        summe = w[i, auswahl].sum()
        for j in auswahl:
            gruppen[namen[j]].add([i], float(w[i, j] / summe), "REPLACE")
    obj.parent = rig
    m = obj.modifiers.new("Armature", "ARMATURE")
    m.object = rig


# --- Bewegungen ----------------------------------------------------------

def dreh(rig, name, achse, grad):
    """Pose-Drehung um eine Achse in Weltrichtung (Ruhelage) in Grad."""
    m = rig.data.bones[name].matrix_local.to_3x3()
    welt = Quaternion(V(achse).normalized(), math.radians(grad)).to_matrix()
    return (m.inverted() @ welt @ m).to_quaternion()


def bewegung(rig, name, dauer, schritte, pose):
    """Legt eine Schleife an: pose(t) liefert {knochen: Quaternion} und
    optional Verschiebung des Beckens; t läuft von 0 bis 1."""
    rig.animation_data_create()
    act = bpy.data.actions.new(name)
    rig.animation_data.action = act
    fps = bpy.context.scene.render.fps
    for i in range(schritte + 1):
        t = i / schritte
        frame = 1 + round(t * dauer * fps)
        drehungen, versatz = pose(t)
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = drehungen.get(pb.name, Quaternion())
            pb.keyframe_insert("rotation_quaternion", frame=frame)
        rig.pose.bones["becken"].location = versatz
        rig.pose.bones["becken"].keyframe_insert("location", frame=frame)
    act.use_fake_user = True
    spur = rig.animation_data.nla_tracks.new()
    spur.name = name
    spur.strips.new(name, 1, act)
    rig.animation_data.action = None


def ausrichten(rig, name, ziel, eltern=None):
    """Pose, die den Knochen (in Ruhelage-Weltachsen) auf die Zielrichtung
    dreht. `eltern` ist die Weltdrehung des Elternknochens; gibt
    (Pose-Quaternion, eigene Weltdrehung) zurück."""
    b = rig.data.bones[name]
    eltern = eltern or Quaternion()
    ruhe = (b.tail_local - b.head_local).normalized()
    lokal = ruhe.rotation_difference(eltern.inverted() @ V(ziel).normalized())
    m = b.matrix_local.to_3x3()
    pose = (m.inverted() @ lokal.to_matrix() @ m).to_quaternion()
    return pose, eltern @ lokal


# Flügel angelegt (links; rechts gespiegelt): Oberarm nach hinten oben auf
# den Rücken, Unterarm wieder nach vorn, die Finger fächern nach hinten.
FALTE = {
    "fluegel": V((0.30, 0.55, 0.30)),
    "fluegel_unter": V((0.25, -0.75, -0.10)),
    "finger1": V((0.12, 0.95, 0.05)),
    "finger2": V((0.18, 0.90, -0.25)),
    "finger3": V((0.20, 0.80, -0.45)),
}


def fluegel_angelegt(rig, d, atmen=0.0):
    for s, x in (("L", 1), ("R", -1)):
        ziel = {k: spiegel(v + V((0, 0, atmen * 0.01)), x) for k, v in FALTE.items()}
        d[f"fluegel_{s}"], welt = ausrichten(rig, f"fluegel_{s}", ziel["fluegel"])
        d[f"fluegel_unter_{s}"], welt2 = ausrichten(rig, f"fluegel_unter_{s}", ziel["fluegel_unter"], welt)
        for f in ("finger1", "finger2", "finger3"):
            d[f"{f}_{s}"], _ = ausrichten(rig, f"{f}_{s}", ziel[f], welt2)


def pose_stehen(rig):
    def pose(t):
        w = math.sin(2 * math.pi * t)
        d = {
            "bauch": dreh(rig, "bauch", (1, 0, 0), 1.5 * w),
            "hals1": dreh(rig, "hals1", (1, 0, 0), -2 * w),
            "kopf": dreh(rig, "kopf", (1, 0, 0), 3 * math.sin(2 * math.pi * t + 0.6))
                    @ dreh(rig, "kopf", (0, 0, 1), 6 * math.sin(2 * math.pi * t * 1)),
        }
        for i in range(1, 6):
            d[f"schwanz{i}"] = dreh(rig, f"schwanz{i}", (0, 0, 1), 7 * math.sin(2 * math.pi * t - i * 0.5))
        fluegel_angelegt(rig, d, atmen=2 * w)
        return d, V((0, 0, 0.008 * w))
    return pose


def pose_laufen(rig):
    def pose(t):
        d = {}
        phase = 2 * math.pi * t
        # Diagonale Paare: vorn links mit hinten rechts.
        for s, versatz in (("L", 0.0), ("R", math.pi)):
            vorn = phase + versatz
            hinten = phase + versatz + math.pi
            d[f"oberarm_{s}"] = dreh(rig, f"oberarm_{s}", (1, 0, 0), 28 * math.sin(vorn))
            d[f"unterarm_{s}"] = dreh(rig, f"unterarm_{s}", (1, 0, 0), -35 * max(0, math.cos(vorn)))
            d[f"hand_{s}"] = dreh(rig, f"hand_{s}", (1, 0, 0), 20 * max(0, math.cos(vorn)))
            d[f"oberschenkel_{s}"] = dreh(rig, f"oberschenkel_{s}", (1, 0, 0), 26 * math.sin(hinten))
            d[f"unterschenkel_{s}"] = dreh(rig, f"unterschenkel_{s}", (1, 0, 0), 30 * max(0, math.cos(hinten)))
            d[f"mittelfuss_{s}"] = dreh(rig, f"mittelfuss_{s}", (1, 0, 0), -25 * max(0, math.cos(hinten)))
        d["bauch"] = dreh(rig, "bauch", (0, 1, 0), 3 * math.sin(phase))
        d["hals1"] = dreh(rig, "hals1", (1, 0, 0), 4 * math.sin(2 * phase))
        d["kopf"] = dreh(rig, "kopf", (1, 0, 0), -4 * math.sin(2 * phase))
        for i in range(1, 6):
            d[f"schwanz{i}"] = dreh(rig, f"schwanz{i}", (0, 0, 1), 9 * math.sin(phase - i * 0.6))
        fluegel_angelegt(rig, d)
        return d, V((0, 0, 0.025 * abs(math.sin(2 * phase))))
    return pose


def pose_fliegen(rig):
    def pose(t):
        d = {}
        schlag = math.sin(2 * math.pi * t)
        for s, x in (("L", 1), ("R", -1)):
            d[f"fluegel_{s}"] = dreh(rig, f"fluegel_{s}", (0, 1, 0), x * -38 * schlag)
            d[f"fluegel_unter_{s}"] = dreh(rig, f"fluegel_unter_{s}", (0, 1, 0), x * -18 * math.sin(2 * math.pi * t - 0.6))
            for f in ("finger1", "finger2", "finger3"):
                d[f"{f}_{s}"] = dreh(rig, f"{f}_{s}", (0, 1, 0), x * -10 * math.sin(2 * math.pi * t - 1.0))
            # Beine angezogen.
            d[f"oberarm_{s}"] = dreh(rig, f"oberarm_{s}", (1, 0, 0), -45)
            d[f"unterarm_{s}"] = dreh(rig, f"unterarm_{s}", (1, 0, 0), 80)
            d[f"oberschenkel_{s}"] = dreh(rig, f"oberschenkel_{s}", (1, 0, 0), 55)
            d[f"unterschenkel_{s}"] = dreh(rig, f"unterschenkel_{s}", (1, 0, 0), -60)
        d["hals1"] = dreh(rig, "hals1", (1, 0, 0), 12)
        d["kopf"] = dreh(rig, "kopf", (1, 0, 0), -10)
        for i in range(1, 6):
            d[f"schwanz{i}"] = dreh(rig, f"schwanz{i}", (1, 0, 0), -6 + 4 * math.sin(2 * math.pi * t - i * 0.5))
        return d, V((0, 0, 0.05 * -schlag))
    return pose


def pose_frieren(rig):
    """Zusammengerollt am Boden, Kopf auf den Vorderpfoten, zittert."""
    def pose(t):
        zittern = 1.5 * math.sin(2 * math.pi * t * 6)
        d = {}
        for s, x in (("L", 1), ("R", -1)):
            d[f"oberarm_{s}"] = dreh(rig, f"oberarm_{s}", (1, 0, 0), -70)
            d[f"unterarm_{s}"] = dreh(rig, f"unterarm_{s}", (1, 0, 0), 120)
            d[f"hand_{s}"] = dreh(rig, f"hand_{s}", (1, 0, 0), -50)
            d[f"oberschenkel_{s}"] = dreh(rig, f"oberschenkel_{s}", (1, 0, 0), -55) @ dreh(rig, f"oberschenkel_{s}", (0, 1, 0), x * -10)
            d[f"unterschenkel_{s}"] = dreh(rig, f"unterschenkel_{s}", (1, 0, 0), 110)
            d[f"mittelfuss_{s}"] = dreh(rig, f"mittelfuss_{s}", (1, 0, 0), -60)
        d["bauch"] = dreh(rig, "bauch", (0, 0, 1), 6)
        d["hals1"] = dreh(rig, "hals1", (1, 0, 0), 40) @ dreh(rig, "hals1", (0, 0, 1), 12)
        d["hals2"] = dreh(rig, "hals2", (1, 0, 0), 25)
        d["kopf"] = dreh(rig, "kopf", (1, 0, 0), 10 + zittern) @ dreh(rig, "kopf", (0, 0, 1), 15)
        for i in range(1, 6):
            d[f"schwanz{i}"] = dreh(rig, f"schwanz{i}", (0, 0, 1), 30 + zittern) @ dreh(rig, f"schwanz{i}", (1, 0, 0), 6)
        fluegel_angelegt(rig, d, atmen=zittern)
        return d, V((0, 0, -0.38 + 0.004 * zittern))
    return pose


def pose_pusten(rig):
    """Holt Luft (Kopf zurück, Brust hebt sich) und pustet nach vorn."""
    def pose(t):
        if t < 0.4:
            k = t / 0.4
            hals, kopf, brust = -18 * k, 12 * k, 4 * k
        else:
            k = min(1.0, (t - 0.4) / 0.15)
            ende = max(0.0, (t - 0.8) / 0.2)
            hals = -18 + 40 * k - 22 * ende
            kopf = 12 - 30 * k + 18 * ende
            brust = 4 - 6 * k + 2 * ende
        d = {
            "bauch": dreh(rig, "bauch", (1, 0, 0), brust),
            "hals1": dreh(rig, "hals1", (1, 0, 0), hals),
            "hals2": dreh(rig, "hals2", (1, 0, 0), hals * 0.5),
            "kopf": dreh(rig, "kopf", (1, 0, 0), kopf),
        }
        fluegel_angelegt(rig, d)
        return d, V((0, 0, 0))
    return pose


# --- Vorschau ------------------------------------------------------------

def vorschau(rig):
    """Rendert Ruhelage und je einen Moment aus jeder Bewegung von der Seite
    und schräg vorn nach bau/vorschau/funke_*.png."""
    szene = bpy.context.scene
    szene.render.engine = "BLENDER_EEVEE"
    szene.render.resolution_x, szene.render.resolution_y = 900, 700
    szene.view_settings.view_transform = "Standard"
    welt = bpy.data.worlds.new("Welt")
    welt.use_nodes = True
    welt.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
    szene.world = welt
    sonne = bpy.data.objects.new("Sonne", bpy.data.lights.new("Sonne", "SUN"))
    sonne.data.energy = 3.0
    sonne.rotation_euler = (math.radians(50), 0, math.radians(30))
    szene.collection.objects.link(sonne)
    kamera = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
    kamera.data.type = "ORTHO"
    kamera.data.ortho_scale = 4.4
    szene.collection.objects.link(kamera)
    szene.camera = kamera
    ordner = os.path.join(REPO, "bau", "vorschau")
    os.makedirs(ordner, exist_ok=True)
    spuren = rig.animation_data.nla_tracks
    momente = [("ruhe", None, 1)] + [(sp.name, sp.name, 1 + round(0.25 * sp.strips[0].frame_end))
                                     for sp in spuren] + [("fliegen_spaet", "fliegen_loop", 13)]
    for name, spur, frame in momente:
        for sp in spuren:
            sp.mute = sp.name != spur
        szene.frame_set(frame)
        for blick, winkel in (("seite", 90), ("schraeg", 35)):
            a = math.radians(winkel)
            kamera.location = (6 * math.sin(a), 0.5 - 6 * math.cos(a), 0.9)
            kamera.rotation_euler = (math.radians(90), 0, a)
            szene.render.filepath = os.path.join(ordner, f"funke_{name}_{blick}.png")
            bpy.ops.render.render(write_still=True)
    for sp in spuren:
        sp.mute = False
    szene.frame_set(1)


# --- Zusammenbau ----------------------------------------------------------

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    stoffe = {
        "schuppen": figur.material("Schuppen", SCHUPPEN, 0.6),
        "bauch": figur.material("Bauch", BAUCH, 0.7),
        "fluegel": figur.material("Flügel", FLUEGEL, 0.6),
        "haut": figur.material("Flügelhaut", FLUEGEL, 0.75),
        "horn": figur.material("Horn", HORN, 0.45),
        "auge": figur.material("Auge", AUGE, 0.15),
        "pupille": figur.material("Pupille", PUPILLE, 0.2),
        "glanz": figur.material("Glanz", (1, 1, 1), 0.1),
        "kralle": figur.material("Kralle", KRALLE, 0.4),
    }
    stoffe["haut"].surface_render_method = "DITHERED"
    stoffe["haut"].use_backface_culling = False

    rig = skelett_bauen()
    koerper = koerper_bauen()
    bauch_faerben(koerper, stoffe["schuppen"], stoffe["bauch"])
    rumpf_knochen = list(KNOCHEN.keys())
    gewichte(koerper, rig, rumpf_knochen)

    kopf = figur.vereine(kopf_bauen(stoffe), "Funke.kopf")
    gewichte(kopf, rig, ["kopf"], anzahl=1)
    zacken = figur.vereine(zacken_bauen(stoffe), "Funke.zacken")
    gewichte(zacken, rig, ["hals1", "hals2", "hals3", "bauch", "becken", "schwanz1", "schwanz2", "schwanz3",
                           "schwanz4", "schwanz5"], schaerfe=8.0, anzahl=2)
    krallen = figur.vereine(krallen_bauen(stoffe), "Funke.krallen")
    gewichte(krallen, rig, ["hand_L", "hand_R", "zehen_L", "zehen_R"], anzahl=1)
    fluegel = figur.vereine(fluegel_bauen(stoffe), "Funke.fluegel")
    fluegel_knochen = [f"{n}_{s}" for s in ("L", "R") for n in ("fluegel", "fluegel_unter", "finger1", "finger2", "finger3")]
    gewichte(fluegel, rig, fluegel_knochen + ["bauch"], schaerfe=5.0, anzahl=3)

    bewegung(rig, "stehen_loop", 3.0, 30, pose_stehen(rig))
    bewegung(rig, "laufen_loop", 1.0, 20, pose_laufen(rig))
    bewegung(rig, "fliegen_loop", 0.8, 16, pose_fliegen(rig))
    bewegung(rig, "frieren_loop", 2.0, 40, pose_frieren(rig))
    bewegung(rig, "pusten", 1.2, 24, pose_pusten(rig))

    if "--vorschau" in sys.argv:
        vorschau(rig)

    os.makedirs(os.path.dirname(ZIEL), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for o in rig.children:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=ZIEL, export_format="GLB", use_selection=True, export_apply=False,
        export_animations=True, export_animation_mode="NLA_TRACKS", export_morph=False,
        export_skins=True, export_yup=True)
    print("EXPORTIERT", ZIEL, os.path.getsize(ZIEL) // 1024, "KB")


if __name__ == "__main__":
    main()
