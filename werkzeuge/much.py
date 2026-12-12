"""Baut Much in Blender und exportiert ihn nach figuren/much/much.glb.

Aufruf aus dem Repo-Ordner:
    /Applications/Blender.app/Contents/MacOS/Blender --background \
        --factory-startup --python werkzeuge/much.py

Vorlage: vorlagen/figurenblaetter/much.jpeg.
"""

import math
import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figur  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(REPO, "figuren", "much", "much.glb")
GROESSE = 1.28

# Farben als sRGB, abgelesen am Figurenblatt.
KITTEL = (0.42, 0.50, 0.60)
HOSE = (0.30, 0.21, 0.14)
STIEFEL = (0.50, 0.33, 0.20)
HAARE = (0.11, 0.09, 0.08)
MUETZE = (0.62, 0.30, 0.22)
LEDER = (0.40, 0.25, 0.14)
MESSING = (0.70, 0.56, 0.28)
LEINEN = (0.76, 0.69, 0.55)
BROETCHEN = (0.72, 0.50, 0.28)


def mensch():
    info = figur.leerer_mensch()
    info["name"] = "Much"
    info["phenotype"].update({
        "gender": 1.0,
        "age": figur.alter(8),
        "muscle": 0.45,
        "weight": 0.62,
        "proportions": 0.5,
        "race": {"asian": 0.0, "caucasian": 1.0, "african": 0.0},
    })
    info["eyebrows"] = "eyebrow001.mhclo"
    info["skin_mhmat"] = "young_caucasian_male.mhmat"
    info["hair"] = "short02.mhclo"
    info["clothes"] = [
        "toigo_fisherman_sweater.mhclo",
        "toigo_wool_pants.mhclo",
        "culturalibre_male_boots.mhclo",
    ]
    return figur.baue_mensch(info, GROESSE)


def teil(teile, wort):
    return next(o for n, o in teile.items() if wort in n.lower())


def faerben(teile):
    stiefel = figur.punkte(teil(teile, "boots"))
    taille = figur.knochen(teil(teile, ".body").parent, "spine_01")[0]
    figur.kuerze(teil(teile, "pants"), stiefel[:, 2].max() - 0.05, taille.z - 0.03)
    for name, obj in teile.items():
        n = name.lower()
        if "sweater" in n:
            figur.textur_toenen(obj, KITTEL, kontrast=0.8)
            figur.tupfen(obj, (0.93, 0.92, 0.88), anteil=0.2, staerke=0.5, korn=14)  # Mehlstaub
        elif "pants" in n:
            figur.textur_toenen(obj, HOSE)
        elif "boots" in n:
            figur.textur_toenen(obj, STIEFEL, kontrast=0.4, loecher=False)
        elif "short02" in n:
            figur.textur_toenen(obj, HAARE, kontrast=1.3)
        elif "high-poly" in n:
            figur.augenfarbe(obj, "brown")
        elif n.endswith(".body"):
            figur.saubere_materialien(obj, rauheit=0.6)
        else:
            figur.saubere_materialien(obj)


def zubehoer(rig, teile):
    koerper = teil(teile, ".body")
    kittel = teil(teile, "sweater")
    m = figur.Mass(rig, koerper, [kittel])
    hu, huefte = m.hu, m.huefte
    weiche, starre_kopf = [], []
    gz = m.taille.z - 0.015

    # Kittel: Saum vom Gürtel bis zur Mitte der Oberschenkel, etwas weit.
    oben = gz - 0.012
    unten = gz - 0.21
    hoehen = [oben - (oben - unten) * i / 6 for i in range(7)]
    rock = figur.huelle(np.vstack([m.rumpf, figur.punkte(teil(teile, "pants"))]), (huefte.x, huefte.y),
                        hoehen, [0.012 + 0.007 * i for i in range(7)])
    figur.dicke(rock, 0.006)
    weiche.append(figur.setze(rock, m.stoff("Kittel", KITTEL)))
    # Mehlstaub auch auf dem Kittelsaum: helle Flecken als zweites Material
    staub = figur.huelle(np.vstack([m.rumpf, figur.punkte(teil(teile, "pants"))]), (huefte.x, huefte.y),
                         hoehen[2:5], [0.012 + 0.007 * i + 0.002 for i in range(2, 5)], segmente=24)
    for i, p in enumerate(staub.data.polygons):
        p.select = i % 5 in (0, 2)
    import bmesh as _bm
    b = _bm.new()
    b.from_mesh(staub.data)
    weg = [f for i, f in enumerate(b.faces) if i % 5 not in (0, 2)]
    _bm.ops.delete(b, geom=weg, context="FACES")
    b.to_mesh(staub.data)
    b.free()
    weiche.append(figur.setze(staub, m.stoff("Mehl", (0.9, 0.89, 0.85), 1.0)))

    # Gürtel mit Schnalle.
    guertel = figur.huelle(m.rumpf, (huefte.x, huefte.y), [gz - 0.016, gz + 0.016], 0.016)
    figur.dicke(guertel, 0.005)
    weiche.append(figur.setze(guertel, m.stoff("Leder", LEDER, 0.7)))
    weiche.append(figur.setze(figur.quader(0.035, 0.01, 0.03), m.stoff("Messing", MESSING, 0.4),
                              Vector((huefte.x, m.vorn(gz, huefte.x) - 0.022, gz))))

    # Stoffbeutel links an der Hüfte, Gurt über die rechte Schulter, Brötchen schaut heraus.
    links = m.aussen(gz)
    beutel_ort = Vector((links + 0.035, huefte.y - 0.005, gz - 0.07))
    beutel = figur.kugel(0.07, 16, 10)
    figur.verforme(beutel, lambda v: Vector((v.x * 0.5, v.y * 1.05, v.z * 0.85 - 0.25 * max(v.z, 0))))
    weiche.append(figur.setze(beutel, m.stoff("Leinen", LEINEN, 1.0), beutel_ort))
    deckel = figur.quader(0.06, 0.13, 0.05)
    weiche.append(figur.setze(deckel, m.stoff("Leinen", LEINEN, 1.0), beutel_ort + Vector((0.004, 0, 0.035))))
    broetchen = figur.kugel(0.03, 12, 8)
    figur.verforme(broetchen, lambda v: Vector((v.x, v.y * 1.3, v.z * 0.8)))
    weiche.append(figur.setze(broetchen, m.stoff("Brötchen", BROETCHEN, 0.8),
                              beutel_ort + Vector((0.0, 0.03, 0.06))))
    gurt = figur.tragegurt(m, (huefte.x - 0.07, hu - 0.01), (links + 0.01, gz - 0.02), breite=0.03)
    weiche.append(figur.setze(gurt, m.stoff("Leder", LEDER, 0.7), glaetten=False))

    # Strickmütze: Kuppel über dem Kopf, Umschlag, Zipfel nach links hinten, Bommel.
    mitte, rx, ry = m.schaedel()
    rx += 0.02
    ry += 0.018
    boden = m.scheitel - 0.075
    kuppel = figur.kugel(1.0, 24, 12)
    figur.verforme(kuppel, lambda v: Vector((v.x * rx, v.y * ry, max(v.z, 0.0) * 0.105)))
    starre_kopf.append(figur.setze(kuppel, m.stoff("Mütze", MUETZE, 1.0), Vector((mitte.x, mitte.y, boden))))
    umschlag = figur.kegelstumpf(1.0, 1.0, 0.035, 24)
    figur.verforme(umschlag, lambda v: Vector((v.x * (rx + 0.008), v.y * (ry + 0.008), v.z)))
    starre_kopf.append(figur.setze(umschlag, m.stoff("Mütze", MUETZE, 1.0),
                                   Vector((mitte.x, mitte.y, boden - 0.012))))
    # Zipfel: von der Kuppel nach hinten links, hängt bis auf Ohrhöhe herab.
    p0 = Vector((mitte.x + 0.01, mitte.y + 0.01, boden + 0.10))
    p1 = Vector((mitte.x + 0.07, mitte.y + 0.07, boden + 0.13))
    p2 = Vector((mitte.x + rx + 0.03, mitte.y + 0.05, boden - 0.01))
    pfad, radien = [], []
    for i in range(11):
        t = i / 10
        pfad.append((1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t * t * p2)
        radien.append(0.045 * (1 - t) + 0.016 * t)
    zipfel = figur.rohr(pfad, radien, 12)
    starre_kopf.append(figur.setze(zipfel, m.stoff("Mütze", MUETZE, 1.0)))
    bommel = figur.kugel(0.035, 12, 8)
    starre_kopf.append(figur.setze(bommel, m.stoff("Mütze", MUETZE, 1.0), pfad[-1] + Vector((0.006, 0.0, -0.03))))

    for obj in weiche:
        figur.weich(obj, rig, koerper)
    figur.vereine(weiche, "Much.zubehoer_weich")
    for obj in starre_kopf:
        figur.starr(obj, rig, "head")
    figur.vereine(starre_kopf, "Much.zubehoer_starr")


def main():
    figur.leere_szene()
    rig, teile = mensch()
    faerben(teile)
    zubehoer(rig, teile)
    figur.exportiere(rig, ZIEL)


if __name__ == "__main__":
    main()
