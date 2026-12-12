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
DURCHSICHTIG = ("hair", "eyebrow", "eyelash")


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


def kuerze(obj, unter_z):
    """Löscht alle Punkte unterhalb von `unter_z` (Welt), z. B. Hosenbeine,
    die sonst durch die Stiefel stechen."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    mw = obj.matrix_world
    weg = [v for v in bm.verts if (mw @ v.co).z < unter_z]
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


def saubere_materialien(obj, bild=None, rauheit=0.85):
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
    if any(w in obj.name.lower() for w in DURCHSICHTIG) or _hat_loecher(bild):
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


def textur_toenen(obj, farbe, kontrast=1.0, ordner=None):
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
    neu.pack()
    saubere_materialien(obj, neu)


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
    radien = radius if isinstance(radius, (list, tuple)) else [radius] * len(pfad)
    for i, p in enumerate(pfad):
        vor = pfad[min(i + 1, len(pfad) - 1)] - pfad[max(i - 1, 0)]
        achse = vor.normalized()
        quer = achse.orthogonal().normalized()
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


def huelle(quellen, mitte, hoehen, abstand, segmente=32, band=0.012, max_radius=None):
    """Röhre, die sich in den angegebenen Höhen um die Punkte `quellen`
    legt (plus `abstand`, Zahl oder Liste je Höhe). Für Gürtel, Schal,
    Umhang und Rocksaum."""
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
        radien = (radien + np.roll(radien, 1) + np.roll(radien, -1)) / 3
        ring = []
        for k in range(segmente):
            a = (k + 0.5) / segmente * 2 * math.pi - math.pi
            rr = radien[k] + extra
            ring.append(bm.verts.new((cx + rr * math.cos(a), cy + rr * math.sin(a), z)))
        ringe.append(ring)
    for a, b in zip(ringe, ringe[1:]):
        for k in range(segmente):
            bm.faces.new((a[k], a[(k + 1) % segmente], b[(k + 1) % segmente], b[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _objekt("Huelle", bm)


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


# --- Zubehör anbringen ------------------------------------------------------

def setze(obj, mat, ort=None, neigung=(0, 0, 0), glaetten=True):
    """Dreht (Grad, XYZ) und verschiebt die Form an ihren Platz in der Welt
    und gibt ihr das Material."""
    m = Matrix.Translation(ort or Vector()) @ Euler([math.radians(a) for a in neigung]).to_matrix().to_4x4()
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


def weich(obj, rig, koerper):
    """Übernimmt die Knochengewichte vom nächstgelegenen Körperpunkt."""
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
    _an_skelett(obj, rig)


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
