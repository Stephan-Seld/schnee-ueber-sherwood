"""Gemeinsame Bausteine für die Figuren-Skripte (läuft in Blender).

Ein Figuren-Skript erzeugt mit MPFB einen Menschen samt Skelett
(game_engine), färbt die Kleidung nach dem Figurenblatt, baut das Zubehör
dazu und exportiert alles als eine .glb-Datei für Godot.

Zubehör gibt es in zwei Arten:
- starr: hängt mit vollem Gewicht an genau einem Knochen (Hut, Köcher)
- weich: übernimmt die Gewichte vom Körper und bewegt sich mit ihm wie
  Kleidung (Umhang, Schal, Gürtel)
"""

import math
import os

import addon_utils
import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

MPFB = "bl_ext.user_default.mpfb"
TEXTURGROESSE = 1024
DURCHSICHTIG = ("hair", "braid", "eyebrow", "eyelash")


# --- Szene und Mensch -------------------------------------------------------

def leere_szene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    addon_utils.enable(MPFB, default_set=True)


def _humanservice():
    import importlib
    return importlib.import_module(MPFB + ".services.humanservice").HumanService


def alter(jahre):
    """MakeHuman-Altersregler: 0 = 1 Jahr, 0,5 = 25 Jahre, 1 = 90 Jahre."""
    if jahre <= 25:
        return (jahre - 1) / 48
    return 0.5 + (jahre - 25) / 130


def leerer_mensch():
    info = _humanservice()._create_default_human_info_dict()
    info.update({
        "rig": "game_engine",
        "eyes": "high-poly.mhclo",
        "eyebrows": "eyebrow001.mhclo",
        "eyelashes": "eyelashes01.mhclo",
        "skin_material_type": "MAKESKIN",
        "clothes_material_type": "MAKESKIN",
    })
    return info


def baue_mensch(info, groesse):
    """Erzeugt den Menschen, backt Formen und Masken ein, skaliert auf
    `groesse` Meter (Scheitel ohne Haare) und gibt (rig, {name: objekt})
    zurück."""
    hs = _humanservice()
    einstellungen = hs.get_default_deserialization_settings()
    einstellungen["subdiv_levels"] = 0
    koerper = hs.deserialize_from_dict(info, einstellungen)
    rig = koerper.parent
    teile = {o.name: o for o in rig.children if o.type == "MESH"}
    for obj in teile.values():
        _einbacken(obj)
        if len(obj.data.vertices) > 9000:
            _vereinfachen(obj, 6000)

    hoehe = _hoehe(koerper)
    faktor = groesse / hoehe
    rig.scale = (faktor, faktor, faktor)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in [rig] + list(teile.values()):
        obj.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    # MPFB stellt den Körper samt Hilfsgeometrie auf den Boden; ohne sie
    # schwebt er. Die tiefste sichtbare Stelle (Sohle) kommt auf z = 0.
    boden = min(punkte(o)[:, 2].min() for o in teile.values())
    rig.location.z -= boden
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    return rig, teile


def _einbacken(obj):
    """Formschlüssel und alle Modifikatoren außer dem Skelett fest
    übernehmen, damit der Export genau das zeigt, was MPFB anzeigt."""
    skelett = [m for m in obj.modifiers if m.type == "ARMATURE"]
    for m in skelett:
        m.show_viewport = False
    dg = bpy.context.evaluated_depsgraph_get()
    neu = bpy.data.meshes.new_from_object(obj.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    alt = obj.data
    if obj.data.shape_keys:
        obj.shape_key_clear()
    obj.data = neu
    bpy.data.meshes.remove(alt)
    for m in list(obj.modifiers):
        if m.type != "ARMATURE":
            obj.modifiers.remove(m)
    for m in skelett:
        m.show_viewport = True


def _vereinfachen(obj, ziel):
    m = obj.modifiers.new("Vereinfachen", "DECIMATE")
    m.ratio = ziel / len(obj.data.vertices)
    with bpy.context.temp_override(object=obj, active_object=obj, selected_objects=[obj]):
        bpy.ops.object.modifier_move_to_index(modifier=m.name, index=0)
        bpy.ops.object.modifier_apply(modifier=m.name)


def _hoehe(koerper):
    z = [(koerper.matrix_world @ v.co).z for v in koerper.data.vertices]
    return max(z) - min(z)


def kuerze(obj, unter_z=None, ueber_z=None):
    """Löscht alle Punkte unterhalb von `unter_z` bzw. oberhalb von
    `ueber_z` (Welt), z. B. Hosenbeine, die sonst durch Stiefel oder Rock
    stechen."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    mw = obj.matrix_world
    weg = [v for v in bm.verts
           if (unter_z is not None and (mw @ v.co).z < unter_z)
           or (ueber_z is not None and (mw @ v.co).z > ueber_z)]
    bmesh.ops.delete(bm, geom=weg, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()


def punkte(*objekte):
    """Alle Eckpunkte der Objekte in Weltkoordinaten als numpy-Array."""
    alle = []
    for obj in objekte:
        n = len(obj.data.vertices)
        co = np.empty(n * 3)
        obj.data.vertices.foreach_get("co", co)
        co = co.reshape(n, 3)
        mw = np.array(obj.matrix_world)
        alle.append(co @ mw[:3, :3].T + mw[:3, 3])
    return np.vstack(alle)


ARM = ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")


def punkte_rumpf(*objekte):
    """Wie `punkte`, aber ohne Arme und Hände (nach den Knochengewichten).
    So lassen sich Rumpf und Beine messen, ohne dass die abgespreizten Arme
    der Grundhaltung mitzählen."""
    alle = []
    for obj in objekte:
        arm = {g.index for g in obj.vertex_groups if g.name.startswith(ARM)}
        mw = obj.matrix_world
        for v in obj.data.vertices:
            anteil = sum(g.weight for g in v.groups if g.group in arm)
            if anteil < 0.5:
                alle.append(tuple(mw @ v.co))
    return np.array(alle)


def knochen(rig, name):
    b = rig.data.bones[name]
    return rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local


# --- Materialien ------------------------------------------------------------

def _srgb_zu_linear(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def material(name, farbe, rauheit=0.9):
    """Einfarbiges Material; `farbe` als sRGB wie im Figurenblatt."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*_srgb_zu_linear(farbe), 1.0)
    bsdf.inputs["Roughness"].default_value = rauheit
    return mat


def _bild(obj):
    mat = obj.material_slots[0].material
    knoten = mat.node_tree.nodes.get("diffuseTexture")
    return knoten.image if knoten else None


def saubere_materialien(obj, bild=None, rauheit=0.85, loecher=None):
    """Ersetzt das MPFB-Material durch ein schlichtes, das glTF versteht:
    Principled BSDF mit Farbbild, Alpha nur für Haare, Brauen, Wimpern."""
    bild = bild or _bild(obj)
    if bild is None:
        return
    if max(bild.size) > TEXTURGROESSE:
        bild.scale(TEXTURGROESSE, TEXTURGROESSE)
    mat = bpy.data.materials.new(obj.name.split(".", 1)[-1])
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rauheit
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bild
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if loecher is None:
        loecher = any(w in obj.name.lower() for w in DURCHSICHTIG) or _hat_loecher(bild)
    if loecher:
        nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
        mat.surface_render_method = "DITHERED"
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def _hat_loecher(bild):
    """Ob das Bild ausgeschnittene Ränder hat (z. B. Stulpen, Fransen)."""
    if bild.channels < 4 or bild.alpha_mode == "NONE":
        return False
    px = np.empty(bild.size[0] * bild.size[1] * 4, dtype=np.float32)
    bild.pixels.foreach_get(px)
    return float((px[3::4] < 0.5).mean()) > 0.005


def textur_toenen(obj, farbe, kontrast=1.0, ordner=None, loecher=None):
    """Färbt das Kleidungsbild in `farbe` um und behält dabei das Muster
    (Strick, Leder, Haarsträhnen) als Helligkeitsverlauf."""
    alt = _bild(obj)
    w, h = alt.size
    px = np.empty(w * h * 4, dtype=np.float32)
    alt.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    hell = px[:, :3] @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    # Bezug ist der mittlere Ton des Stoffs, nicht die leeren Flächen im Bild.
    stoff = (px[:, 3] > 0.5) & (hell > 0.04)
    bezug = float(np.median(hell[stoff])) if stoff.any() else float(hell.mean())
    rel = np.clip(hell / max(bezug, 1e-3), 0, 1.8) ** kontrast
    px[:, :3] = np.clip(np.array(farbe, dtype=np.float32) * rel[:, None], 0, 1)
    neu = bpy.data.images.new(obj.name.split(".", 1)[-1] + "_farbe", w, h, alpha=True)
    neu.pixels.foreach_set(px.ravel())
    if ordner:
        os.makedirs(ordner, exist_ok=True)
        neu.filepath_raw = os.path.join(ordner, neu.name + ".png")
        neu.file_format = "PNG"
        neu.save()
    if loecher is False:
        px[:, 3] = 1.0
        neu.pixels.foreach_set(px.ravel())
    neu.pack()
    saubere_materialien(obj, neu, loecher=loecher)


def tupfen(obj, farbe, anteil=0.25, staerke=0.55, korn=24, seed=1):
    """Streut unregelmäßige Flecken in `farbe` über das Bild des Objekts
    (z. B. Mehlstaub). `anteil` ist der bedeckte Anteil, `korn` die Größe
    des Rasters, aus dem die Flecken weich vergrößert werden."""
    bild = _bild(obj) or next(n.image for n in obj.material_slots[0].material.node_tree.nodes if n.type == "TEX_IMAGE")
    w, h = bild.size
    px = np.empty(w * h * 4, dtype=np.float32)
    bild.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    zufall = np.random.default_rng(seed)

    def weich(raster):
        # Raster auf Bildgröße vergrößern und mehrfach verwischen: runde Flecken.
        block = (h // raster.shape[0] + 1, w // raster.shape[1] + 1)
        m = np.kron(raster, np.ones(block, np.float32))[:h, :w]
        k = max(3, block[0])
        for _ in range(3):
            m = (np.cumsum(np.pad(m, ((k, 0), (0, 0)), mode="edge"), axis=0)[k:] - np.cumsum(np.pad(m, ((k, 0), (0, 0)), mode="edge"), axis=0)[:-k]) / k
            m = (np.cumsum(np.pad(m, ((0, 0), (k, 0)), mode="edge"), axis=1)[:, k:] - np.cumsum(np.pad(m, ((0, 0), (k, 0)), mode="edge"), axis=1)[:, :-k]) / k
        return m

    maske = 0.7 * weich(zufall.random((korn, korn)).astype(np.float32)) \
        + 0.3 * weich(zufall.random((korn * 3, korn * 3)).astype(np.float32))
    schwelle = np.quantile(maske, 1.0 - anteil)
    deck = np.clip((maske - schwelle) / max(1e-3, 1.0 - schwelle) * 2.5, 0, 1) * staerke
    px[:, :, :3] = px[:, :, :3] * (1 - deck[:, :, None]) + np.array(farbe, np.float32) * deck[:, :, None]
    bild.pixels.foreach_set(px.ravel())
    bild.pack()


def augenfarbe(obj, farbe):
    pfad = os.path.join(bpy.utils.user_resource("EXTENSIONS"), ".user", "user_default", "mpfb",
                        "data", "eyes", "materials", farbe + "_eye.png")
    saubere_materialien(obj, bpy.data.images.load(pfad), rauheit=0.3)


# --- Formen -----------------------------------------------------------------

def _objekt(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def kegelstumpf(r_unten, r_oben, hoehe, segmente=16, deckel=True):
    """Von z=0 bis z=hoehe, Achse senkrecht."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=deckel, cap_tris=False, segments=segmente,
                          radius1=r_unten, radius2=r_oben, depth=hoehe)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, hoehe / 2))
    return _objekt("Kegel", bm)


def scheibe(r, dicke, segmente=24):
    return kegelstumpf(r, r, dicke, segmente)


def kugel(r, u=16, v=10):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=r)
    return _objekt("Kugel", bm)


def quader(x, y, z):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(x, y, z), verts=bm.verts)
    return _objekt("Quader", bm)


def rohr(pfad, radius, segmente=8):
    """Schlauch entlang einer Punktliste; `radius` Zahl oder Liste."""
    bm = bmesh.new()
    ringe = []
    radien = [float(r) for r in radius] if isinstance(radius, (list, tuple)) else [float(radius)] * len(pfad)
    pfad = [Vector(p) for p in pfad]
    quer = None
    achse_alt = None
    for i, p in enumerate(pfad):
        vor = pfad[min(i + 1, len(pfad) - 1)] - pfad[max(i - 1, 0)]
        achse = vor.normalized()
        if quer is None:
            quer = achse.orthogonal().normalized()
        else:
            # Querachse mitführen statt neu wählen, sonst verdreht sich der Schlauch.
            quer = (achse_alt.rotation_difference(achse) @ quer).normalized()
        achse_alt = achse
        quer2 = achse.cross(quer)
        ring = []
        for k in range(segmente):
            a = 2 * math.pi * k / segmente
            ring.append(bm.verts.new(p + radien[i] * (math.cos(a) * quer + math.sin(a) * quer2)))
        ringe.append(ring)
    for a, b in zip(ringe, ringe[1:]):
        for k in range(segmente):
            bm.faces.new((a[k], a[(k + 1) % segmente], b[(k + 1) % segmente], b[k]))
    bm.faces.new(list(reversed(ringe[0])))
    bm.faces.new(ringe[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _objekt("Rohr", bm)


def schalende(breite, dicke, laenge, fransen=6):
    """Herabhängendes Schalende: läuft nach unten etwas schmaler zu, biegt
    sich leicht nach vorn und hat unten Fransen. Mitte bei z=0."""
    streifen = quader(breite, dicke, laenge)
    for v in streifen.data.vertices:
        t = (laenge / 2 - v.co.z) / laenge  # 0 oben, 1 unten
        v.co.x *= 1.0 - 0.2 * t
        v.co.y -= 0.025 * t * t
    teile = [streifen]
    for i in range(fransen):
        x = (i - (fransen - 1) / 2) * breite * 0.8 / fransen
        franse = quader(breite * 0.08, dicke * 0.6, 0.045)
        verschiebe(franse, Vector((x, -0.025, -laenge / 2 - 0.02)))
        teile.append(franse)
    return vereine(teile, "Schalende")


def feder(laenge, breite):
    """Schmale, leicht gebogene Feder entlang +z."""
    bm = bmesh.new()
    n = 10
    links, rechts, mitte = [], [], []
    for i in range(n + 1):
        t = i / n
        z = laenge * t
        x = 0.15 * laenge * t * t
        b = breite / 2 * math.sin(math.pi * min(1.0, t * 1.1)) ** 0.7
        mitte.append(bm.verts.new((x, 0.004, z)))
        links.append(bm.verts.new((x - b, 0, z)))
        rechts.append(bm.verts.new((x + b, 0, z)))
    for i in range(n):
        bm.faces.new((links[i], mitte[i], mitte[i + 1], links[i + 1]))
        bm.faces.new((mitte[i], rechts[i], rechts[i + 1], mitte[i + 1]))
    obj = _objekt("Feder", bm)
    dicke(obj, 0.004)
    return obj


def bogen(laenge, tiefe, staerke):
    """Langbogen entlang z, Bauch nach +x; gibt (Stab, Sehne) zurück."""
    n = 16
    pfad, radien = [], []
    for i in range(n + 1):
        t = i / n * 2 - 1
        pfad.append(Vector((tiefe * (1 - t * t), 0, t * laenge / 2)))
        radien.append(staerke * (1.0 - 0.55 * abs(t)))
    stab = rohr(pfad, radien, 8)
    sehne = rohr([pfad[0] + Vector((0.004, 0, 0.01)), pfad[-1] + Vector((0.004, 0, -0.01))], 0.0018, 4)
    return stab, sehne


def _konvexe_radien(punkte2d, segmente):
    """Abstand vom Ursprung zum konvexen Umriss der Punkte, je Winkel."""
    p = sorted(map(tuple, np.round(punkte2d, 5)))
    if len(p) < 3:
        return None

    def kreuz(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    unten, oben = [], []
    for q in p:
        while len(unten) >= 2 and kreuz(unten[-2], unten[-1], q) <= 0:
            unten.pop()
        unten.append(q)
    for q in reversed(p):
        while len(oben) >= 2 and kreuz(oben[-2], oben[-1], q) <= 0:
            oben.pop()
        oben.append(q)
    rand = np.array(unten[:-1] + oben[:-1])
    radien = np.zeros(segmente)
    for k in range(segmente):
        a = (k + 0.5) / segmente * 2 * math.pi - math.pi
        d = np.array([math.cos(a), math.sin(a)])
        beste = 0.0
        for i in range(len(rand)):
            p1, p2 = rand[i], rand[(i + 1) % len(rand)]
            e = p2 - p1
            nenner = d[0] * (-e[1]) - d[1] * (-e[0])
            if abs(nenner) < 1e-12:
                continue
            t = (p1[0] * (-e[1]) - p1[1] * (-e[0])) / nenner
            u = (d[0] * p1[1] - d[1] * p1[0]) / nenner
            if t > 0 and -1e-9 <= u <= 1 + 1e-9:
                beste = max(beste, t)
        radien[k] = beste
    return radien


def huelle(quellen, mitte, hoehen, abstand, segmente=32, band=0.012, max_radius=None, glaettung=1,
           konvex=True, luecke=0.0, ringe_zurueck=False, luecke_winkel=-90.0):
    """Röhre, die sich in den angegebenen Höhen um die Punkte `quellen`
    legt (plus `abstand`, Zahl oder Liste je Höhe). Für Gürtel, Schal,
    Umhang und Rocksaum.

    `luecke` (Grad, halbe Breite) lässt eine Öffnung, vorn (-90°) für eine
    offene Weste, hinten (90°) für eine Schürze.
    Mit `ringe_zurueck` gibt es zusätzlich die Ringe als Punktlisten
    zurück; Punkte in der Lücke sind dort None."""
    cx, cy = mitte
    abstaende = abstand if isinstance(abstand, (list, tuple)) else [abstand] * len(hoehen)
    rel = quellen[:, :2] - np.array([cx, cy])
    r = np.hypot(rel[:, 0], rel[:, 1])
    winkel = np.arctan2(rel[:, 1], rel[:, 0])
    sektor = ((winkel + math.pi) / (2 * math.pi) * segmente).astype(int) % segmente
    if max_radius is not None:
        nah = r < max_radius
    else:
        nah = np.ones(len(r), bool)
    bm = bmesh.new()
    ringe = []
    for z, extra in zip(hoehen, abstaende):
        imband = nah & (np.abs(quellen[:, 2] - z) < band)
        if konvex:
            radien = _konvexe_radien(rel[imband], segmente)
            if radien is None:
                raise ValueError(f"Keine Punkte in Höhe {z:.3f}")
            ring = []
            for k in range(segmente):
                a = (k + 0.5) / segmente * 2 * math.pi - math.pi
                rr = radien[k] + extra
                ring.append(bm.verts.new((cx + rr * math.cos(a), cy + rr * math.sin(a), z)))
            ringe.append(ring)
            continue
        radien = np.full(segmente, np.nan)
        for k in range(segmente):
            sel = imband & (sektor == k)
            if sel.any():
                radien[k] = r[sel].max()
        if np.isnan(radien).all():
            raise ValueError(f"Keine Punkte in Höhe {z:.3f}")
        gueltig = ~np.isnan(radien)
        idx = np.arange(segmente)
        radien = np.interp(idx, idx[gueltig], radien[gueltig], period=segmente)
        for _ in range(glaettung):
            radien = (radien + np.roll(radien, 1) + np.roll(radien, -1)) / 3
        ring = []
        for k in range(segmente):
            a = (k + 0.5) / segmente * 2 * math.pi - math.pi
            rr = radien[k] + extra
            ring.append(bm.verts.new((cx + rr * math.cos(a), cy + rr * math.sin(a), z)))
        ringe.append(ring)
    def offen(k):
        a = (k + 1) / segmente * 2 * math.pi - math.pi  # Mitte zwischen Punkt k und k+1
        return abs((a - math.radians(luecke_winkel) + math.pi) % (2 * math.pi) - math.pi) < math.radians(luecke)

    def punkt_offen(k):
        return luecke and offen(k) and offen((k - 1) % segmente)

    for a, b in zip(ringe, ringe[1:]):
        for k in range(segmente):
            if luecke and offen(k):
                continue
            bm.faces.new((a[k], a[(k + 1) % segmente], b[(k + 1) % segmente], b[k]))
    koordinaten = [[None if punkt_offen(k) else Vector(v.co) for k, v in enumerate(r)] for r in ringe]
    if luecke:
        lose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=lose, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = _objekt("Huelle", bm)
    return (obj, koordinaten) if ringe_zurueck else obj


def kanten(ringe):
    """Aus den Ringen einer Hülle mit Lücke: linke und rechte Vorderkante
    (je eine Punktliste von oben nach unten) und der untere Saum."""
    links, rechts = [], []
    for ring in ringe:
        n = len(ring)
        offen = [p is None for p in ring]
        for k in range(n):
            if offen[k] and not offen[(k + 1) % n]:
                rechts.append(ring[(k + 1) % n])
            if offen[k] and not offen[(k - 1) % n]:
                links.append(ring[(k - 1) % n])
    saum = ringe[-1]
    n = len(saum)
    start = next(k for k in range(n) if saum[k] is None and saum[(k + 1) % n] is not None)
    saumlinie = [saum[(start + 1 + i) % n] for i in range(n) if saum[(start + 1 + i) % n] is not None]
    return links, rechts, saumlinie


def verforme(obj, f):
    for v in obj.data.vertices:
        v.co = f(v.co.copy())


def verschiebe(obj, v):
    verforme(obj, lambda co: co + v)


def dicke(obj, d):
    m = obj.modifiers.new("Dicke", "SOLIDIFY")
    m.thickness = d
    m.offset = 1.0
    with bpy.context.temp_override(object=obj, active_object=obj, selected_objects=[obj]):
        bpy.ops.object.modifier_apply(modifier=m.name)


def glatt(obj):
    for p in obj.data.polygons:
        p.use_smooth = True


# --- Körper ausmessen -------------------------------------------------------

class Mass:
    """Maße eines fertigen Menschen, damit das Zubehör am Körper sitzt.

    `kleider` sind Objekte, die über dem Körper liegen (Kittel, Hose); sie
    zählen mit, wenn gemessen wird, wo vorn, hinten und außen ist."""

    def __init__(self, rig, koerper, kleider=()):
        self.rig = rig
        self.vk = punkte(koerper)
        self.vr = np.vstack([self.vk] + [punkte(k) for k in kleider])
        self.rumpf = punkte_rumpf(koerper, *kleider)
        self.hals = knochen(rig, "neck_01")[0]
        self.brust = knochen(rig, "spine_03")[0]
        self.taille = knochen(rig, "spine_01")[0]
        self.huefte = knochen(rig, "pelvis")[0]
        self.knie = knochen(rig, "calf_l")[0]
        self.hu = self.hals.z
        self.scheitel = self.vk[:, 2].max()
        self._stoffe = {}
        from mathutils.bvhtree import BVHTree
        dg = bpy.context.evaluated_depsgraph_get()
        self._flaechen = [(o, BVHTree.FromObject(o, dg)) for o in (koerper, *kleider)]

    def band(self, v, z, d=0.012, r=None, mitte=None):
        mitte = mitte or (self.huefte.x, self.huefte.y)
        sel = np.abs(v[:, 2] - z) < d
        if r is not None:
            sel &= np.hypot(v[:, 0] - mitte[0], v[:, 1] - mitte[1]) < r
        return v[sel]

    def _strahl(self, start, richtung):
        """Erster Treffer eines Strahls auf Körper oder Kleidung (Welt)."""
        beste = None
        for obj, baum in self._flaechen:
            inv = obj.matrix_world.inverted()
            treffer = baum.ray_cast(inv @ start, (inv.to_3x3() @ richtung).normalized())
            if treffer[0] is not None:
                p = obj.matrix_world @ treffer[0]
                if beste is None or (p - start).length < (beste - start).length:
                    beste = p
        return beste

    # vorn/hinten: Strahl von vorn bzw. hinten auf die echte Oberfläche;
    # aussen: am Rumpf ohne Arme (Knochengewichte), damit die abgespreizten
    # Arme der Grundhaltung nicht mitzählen.
    def vorn(self, z, x=None):
        x = self.huefte.x if x is None else x
        p = self._strahl(Vector((x, -2.0, z)), Vector((0, 1, 0)))
        return p.y if p is not None else self.band(self.rumpf, z)[:, 1].min()

    def hinten(self, z, x=None):
        x = self.huefte.x if x is None else x
        p = self._strahl(Vector((x, 2.0, z)), Vector((0, -1, 0)))
        return p.y if p is not None else self.band(self.rumpf, z)[:, 1].max()

    def aussen(self, z, seite=1):
        """Äußerster Punkt des Rumpfs auf Höhe z; seite 1 = links (+x)."""
        b = self.band(self.rumpf, z)[:, 0]
        return b.max() if seite > 0 else b.min()

    def schaedel(self):
        """Mitte und Halbachsen des Kopfes knapp unter dem Scheitel."""
        s = self.band(self.vk, self.scheitel - 0.07, 0.02)
        return (Vector(((s[:, 0].min() + s[:, 0].max()) / 2, (s[:, 1].min() + s[:, 1].max()) / 2, 0)),
                (s[:, 0].max() - s[:, 0].min()) / 2, (s[:, 1].max() - s[:, 1].min()) / 2)

    def stoff(self, name, farbe, rau=0.9, leuchten=0.0, metall=0.0):
        if name not in self._stoffe:
            mat = material(name, farbe, rau)
            mat.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = metall
            if leuchten:
                bsdf = mat.node_tree.nodes["Principled BSDF"]
                bsdf.inputs["Emission Color"].default_value = (*_srgb_zu_linear(farbe), 1.0)
                bsdf.inputs["Emission Strength"].default_value = leuchten
            self._stoffe[name] = mat
        return self._stoffe[name]


def tragegurt(m, von, nach, breite=0.035, abstand=0.012, schritte=12):
    """Gurt schräg über Brust und Rücken, von der Schulter `von` (x, z) zur
    Hüfte `nach` (x, z); liegt vorn und hinten auf dem Körper auf."""
    bm = bmesh.new()
    seiten = []
    for vorne in (True, False):
        reihe = []
        for i in range(schritte + 1):
            t = i / schritte
            x = von[0] + (nach[0] - von[0]) * t
            z = von[1] + (nach[1] - von[1]) * t
            b = m.band(m.rumpf, z, r=0.25)
            nah = b[np.abs(b[:, 0] - x) < 0.025]
            if len(nah) == 0:
                nah = b
            y = nah[:, 1].min() - abstand if vorne else nah[:, 1].max() + abstand
            reihe.append((x, y, z))
        seiten.append(reihe)
    for reihe in seiten:
        oben = [bm.verts.new((x, y, z + breite / 2)) for x, y, z in reihe]
        unten = [bm.verts.new((x, y, z - breite / 2)) for x, y, z in reihe]
        for i in range(len(reihe) - 1):
            bm.faces.new((oben[i], oben[i + 1], unten[i + 1], unten[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = _objekt("Gurt", bm)
    dicke(obj, 0.005)
    return obj


def laterne(hoehe=0.2):
    """Laterne entlang -z (Henkel oben bei z=0); gibt [(form, teil)] zurück,
    teil ist 'metall' oder 'glas'."""
    r = hoehe * 0.28
    teile = []
    boden = kegelstumpf(r * 1.05, r, hoehe * 0.12, 16)
    verschiebe(boden, Vector((0, 0, -hoehe)))
    teile.append((boden, "metall"))
    glas = kegelstumpf(r * 0.8, r * 0.8, hoehe * 0.5, 16)
    verschiebe(glas, Vector((0, 0, -hoehe * 0.88)))
    teile.append((glas, "glas"))
    dach = kegelstumpf(r * 1.05, r * 0.35, hoehe * 0.22, 16)
    verschiebe(dach, Vector((0, 0, -hoehe * 0.38)))
    teile.append((dach, "metall"))
    for a in range(4):
        w = a * math.pi / 2 + math.pi / 4
        stab = kegelstumpf(0.004, 0.004, hoehe * 0.5, 6)
        verschiebe(stab, Vector((math.cos(w) * r * 0.85, math.sin(w) * r * 0.85, -hoehe * 0.88)))
        teile.append((stab, "metall"))
    henkel = rohr([Vector((r * 0.9 * math.cos(math.pi * t / 10), 0, -hoehe * 0.16 + r * 0.7 * math.sin(math.pi * t / 10)))
                   for t in range(11)], 0.004, 6)
    teile.append((henkel, "metall"))
    return teile


def gesicht(m):
    """Nasenspitze, Mund und Kinn (ungefähr), aus dem Körper gemessen."""
    kopf = m.vk[(m.vk[:, 2] > m.hu + 0.05) & (np.abs(m.vk[:, 0] - m.hals.x) < 0.02)]
    nase = kopf[np.argmin(kopf[:, 1])]
    def vorn_bei(z):
        b = kopf[np.abs(kopf[:, 2] - z) < 0.006]
        return b[:, 1].min() if len(b) else nase[1] + 0.02
    mund_z = nase[2] - 0.035
    kinn_z = nase[2] - 0.075
    return (Vector(nase), Vector((nase[0], vorn_bei(mund_z), mund_z)),
            Vector((nase[0], vorn_bei(kinn_z), kinn_z)))


def zeige_entlang(richtung):
    """Drehmatrix, die +z auf `richtung` legt."""
    return Vector((0, 0, 1)).rotation_difference(richtung.normalized()).to_matrix()


# --- Zubehör anbringen ------------------------------------------------------

def setze(obj, mat, ort=None, neigung=(0, 0, 0), glaetten=True):
    """Dreht (Grad, XYZ, oder eine fertige Drehmatrix) und verschiebt die
    Form an ihren Platz in der Welt und gibt ihr das Material."""
    if isinstance(neigung, Matrix):
        drehung = neigung.to_4x4()
    else:
        drehung = Euler([math.radians(a) for a in neigung]).to_matrix().to_4x4()
    m = Matrix.Translation(ort or Vector()) @ drehung
    obj.data.transform(m)
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    if glaetten:
        glatt(obj)
    return obj


def starr(obj, rig, knochenname):
    """Hängt das Objekt mit vollem Gewicht an einen Knochen."""
    g = obj.vertex_groups.new(name=knochenname)
    g.add(range(len(obj.data.vertices)), 1.0, "REPLACE")
    _an_skelett(obj, rig)


def weich(obj, rig, koerper, steif_ab=None, staerke=1.0):
    """Übernimmt die Knochengewichte vom nächstgelegenen Körperpunkt.
    Mit `steif_ab` (Höhe) hängt alles darunter steif an der Hüfte."""
    m = obj.modifiers.new("Gewichte", "DATA_TRANSFER")
    m.object = koerper
    m.use_vert_data = True
    m.data_types_verts = {"VGROUP_WEIGHTS"}
    m.vert_mapping = "POLYINTERP_NEAREST"
    with bpy.context.temp_override(object=obj, active_object=obj, selected_objects=[obj]):
        bpy.ops.object.datalayout_transfer(modifier=m.name)
        bpy.ops.object.modifier_apply(modifier=m.name)
    knochennamen = {b.name for b in rig.data.bones}
    for g in list(obj.vertex_groups):
        if g.name not in knochennamen:
            obj.vertex_groups.remove(g)
    if steif_ab is not None:
        steif_unter(obj, steif_ab, staerke=staerke)
    _an_skelett(obj, rig)


def steif_unter(obj, z, knochenname="pelvis", uebergang=0.12, staerke=1.0):
    """Lässt den Teil unterhalb von `z` steif am Knochen hängen statt den
    Beinen zu folgen (lange Umhänge). Darüber bleibt die Körperbewegung,
    dazwischen wird weich überblendet. `staerke` < 1 lässt den Stoff zum
    Teil mit den Beinen gehen. Nach `weich()` aufrufen."""
    mw = obj.matrix_world
    ziel = obj.vertex_groups.get(knochenname) or obj.vertex_groups.new(name=knochenname)
    for v in obj.data.vertices:
        hoehe = (mw @ v.co).z
        anteil = min(max((z - hoehe) / uebergang, 0.0), 1.0) * staerke
        if anteil <= 0.0:
            continue
        for g in v.groups:
            if g.group != ziel.index:
                obj.vertex_groups[g.group].add([v.index], g.weight * (1.0 - anteil), "REPLACE")
        alt = next((g.weight for g in v.groups if g.group == ziel.index), 0.0)
        ziel.add([v.index], alt * (1.0 - anteil) + anteil, "REPLACE")


def _an_skelett(obj, rig):
    obj.parent = rig
    obj.matrix_parent_inverse = rig.matrix_world.inverted()
    m = obj.modifiers.new("Armature", "ARMATURE")
    m.object = rig


def vereine(objekte, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objekte:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objekte[0]
    bpy.ops.object.join()
    objekte[0].name = name
    objekte[0].data.name = name
    return objekte[0]


# --- Export -----------------------------------------------------------------

def exportiere(rig, ziel):
    os.makedirs(os.path.dirname(ziel), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for o in rig.children:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=ziel,
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_animations=False,
        export_morph=False,
        export_skins=True,
        export_yup=True,
        export_image_format="AUTO",
    )
    print("EXPORTIERT", ziel, os.path.getsize(ziel) // 1024, "KB")
