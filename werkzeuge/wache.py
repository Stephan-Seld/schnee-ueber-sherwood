"""Baut eine Wache des Sheriffs in Blender und exportiert sie nach
figuren/wache/wache.glb.

Aufruf aus dem Repo-Ordner:
    /Applications/Blender.app/Contents/MacOS/Blender --background \
        --factory-startup --python werkzeuge/wache.py

Vorlage: vorlagen/figurenblaetter/wache.jpeg. Schlaksig und gutmütig,
keine Waffen: statt eines Spießes trägt sie eine Laterne an einer Stange.
"""

import math
import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figur  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(REPO, "figuren", "wache", "wache.glb")
GROESSE = 1.80

# Farben als sRGB, abgelesen am Figurenblatt.
HEMD = (0.30, 0.30, 0.30)
HOSE = (0.36, 0.34, 0.32)
STIEFEL = (0.48, 0.32, 0.20)
HANDSCHUH = (0.34, 0.33, 0.32)
HAARE = (0.42, 0.29, 0.18)
ROCK = (0.17, 0.24, 0.40)
BORTE = (0.68, 0.56, 0.30)
SCHAL = (0.30, 0.29, 0.28)
LEDER = (0.44, 0.26, 0.15)
STAHL = (0.62, 0.63, 0.65)
HOLZ = (0.42, 0.28, 0.17)
EISEN = (0.32, 0.32, 0.33)
LICHT = (1.00, 0.85, 0.55)


def mensch():
    info = figur.leerer_mensch()
    info["name"] = "Wache"
    info["phenotype"].update({
        "gender": 1.0,
        "age": figur.alter(25),
        "muscle": 0.42,
        "weight": 0.32,
        "proportions": 0.55,
        "race": {"asian": 0.0, "caucasian": 1.0, "african": 0.0},
    })
    info["eyebrows"] = "eyebrow010.mhclo"
    info["skin_mhmat"] = "young_caucasian_male.mhmat"
    info["hair"] = "short02.mhclo"
    info["clothes"] = [
        "toigo_fisherman_sweater.mhclo",
        "toigo_wool_pants.mhclo",
        "culturalibre_male_boots.mhclo",
        "toigo_gloves_short.mhclo",
    ]
    return figur.baue_mensch(info, GROESSE)


def teil(teile, wort):
    return next(o for n, o in teile.items() if wort in n.lower())


def faerben(teile):
    stiefel = figur.punkte(teil(teile, "boots"))
    taille = figur.knochen(teil(teile, ".body").parent, "spine_01")[0]
    figur.kuerze(teil(teile, "pants"), stiefel[:, 2].max() - 0.06, taille.z - 0.03)
    for name, obj in teile.items():
        n = name.lower()
        if "sweater" in n:
            figur.textur_toenen(obj, HEMD, kontrast=0.8)
        elif "pants" in n:
            figur.textur_toenen(obj, HOSE)
        elif "boots" in n:
            figur.textur_toenen(obj, STIEFEL, kontrast=0.4, loecher=False)
        elif "gloves" in n:
            figur.textur_toenen(obj, HANDSCHUH, kontrast=0.6)
        elif "short02" in n:
            figur.textur_toenen(obj, HAARE, kontrast=1.1)
        elif "high-poly" in n:
            figur.augenfarbe(obj, "brownlight")
        elif n.endswith(".body"):
            figur.saubere_materialien(obj, rauheit=0.6)
        else:
            figur.saubere_materialien(obj)


def zubehoer(rig, teile):
    koerper = teil(teile, ".body")
    kittel = teil(teile, "sweater")
    m = figur.Mass(rig, koerper, [kittel])
    hu, hals, brust, huefte = m.hu, m.hals, m.brust, m.huefte
    weiche, starre_kopf, starre_hand = [], [], []
    gz = m.taille.z - 0.02
    borte = m.stoff("Borte", BORTE, 0.5)
    alles = np.vstack([m.rumpf, figur.punkte(teil(teile, "pants"))])

    # Ärmelloser Wappenrock von den Schultern bis zur Mitte der Oberschenkel.
    unten = gz - 0.3
    hoehen = [hu - 0.02 - (hu - 0.02 - unten) * i / 16 for i in range(17)]
    abstand = [0.012 if z > gz else 0.012 + 0.05 * ((gz - z) / (gz - unten)) for z in hoehen]
    rock, ringe = figur.huelle(alles, (huefte.x, huefte.y), hoehen, abstand, segmente=48, ringe_zurueck=True)
    figur.dicke(rock, 0.008)
    weiche.append(figur.setze(rock, m.stoff("Wappenrock", ROCK, 0.85)))
    saum = ringe[-1] + [ringe[-1][0]]
    weiche.append(figur.setze(figur.rohr([p + Vector((0, 0, 0.01)) for p in saum], 0.007, 6), borte))
    halsloch = ringe[0] + [ringe[0][0]]
    weiche.append(figur.setze(figur.rohr(halsloch, 0.007, 6), borte))
    # Mittelnaht mit Borte und drei Knebelverschlüssen.
    naht = [Vector((huefte.x, m.vorn(z, huefte.x) - 0.024, z)) for z in map(float, np.linspace(hu - 0.04, unten + 0.02, 14))]
    weiche.append(figur.setze(figur.rohr(naht, 0.005, 6), borte))
    for z in (hu - 0.12, hu - 0.2, hu - 0.28):
        knebel = figur.quader(0.04, 0.012, 0.012)
        weiche.append(figur.setze(knebel, borte, Vector((huefte.x, m.vorn(z, huefte.x) - 0.03, z))))

    # Grauer Schal mit hängendem Ende.
    schal = figur.huelle(m.vk, (hals.x, hals.y), [hu - 0.01, hu + 0.015, hu + 0.04, hu + 0.06],
                         [0.02, 0.04, 0.038, 0.016], max_radius=0.1)
    figur.dicke(schal, 0.008)
    weiche.append(figur.setze(schal, m.stoff("Schal", SCHAL, 1.0)))
    ende = figur.schalende(0.07, 0.025, 0.24)
    weiche.append(figur.setze(ende, m.stoff("Schal", SCHAL, 1.0),
                              Vector((hals.x + 0.06, m.vorn(hu - 0.14, hals.x + 0.06) - 0.035, hu - 0.13)),
                              (6, 0, 4)))

    # Gürtel mit Schnalle und herabhängendem Ende, Tasche rechts.
    leder = m.stoff("Leder", LEDER, 0.7)
    guertel = figur.huelle(m.rumpf, (huefte.x, huefte.y), [gz - 0.02, gz + 0.02], 0.03)
    figur.dicke(guertel, 0.006)
    weiche.append(figur.setze(guertel, leder))
    weiche.append(figur.setze(figur.quader(0.045, 0.012, 0.04), borte,
                              Vector((huefte.x, m.vorn(gz, huefte.x) - 0.038, gz))))
    weiche.append(figur.setze(figur.quader(0.024, 0.008, 0.14), leder,
                              Vector((huefte.x + 0.04, m.vorn(gz - 0.08) - 0.045, gz - 0.08))))
    rechts_x = m.aussen(gz, -1)
    weiche.append(figur.setze(figur.quader(0.045, 0.1, 0.1), leder,
                              Vector((rechts_x - 0.03, huefte.y - 0.04, gz - 0.07))))

    # Eisenhut: Kuppel mit Grat, breite, nach unten geneigte Krempe, Nieten.
    stahl = m.stoff("Stahl", STAHL, 0.35, metall=0.8)
    mitte, rx, ry = m.schaedel()
    rx += 0.028
    ry += 0.025
    boden = m.scheitel - 0.085
    kuppel = figur.kugel(1.0, 28, 14)
    figur.verforme(kuppel, lambda v: Vector((v.x * rx, v.y * ry, max(v.z, 0.0) * 0.13)))
    starre_kopf.append(figur.setze(kuppel, stahl, Vector((mitte.x, mitte.y, boden))))
    krempe = figur.kegelstumpf(1.0, 1.0, 0.004, 32, deckel=False)
    figur.verforme(krempe, lambda v: Vector((
        v.x * (rx + (0.075 if v.z < 0.002 else 0.004)),
        v.y * (ry + (0.075 if v.z < 0.002 else 0.004)),
        -0.035 if v.z < 0.002 else 0.0)))
    figur.dicke(krempe, 0.004)
    starre_kopf.append(figur.setze(krempe, stahl, Vector((mitte.x, mitte.y, boden + 0.002))))
    grat = [Vector((mitte.x, mitte.y + ry * math.cos(a) * 1.0, boden + 0.13 * math.sin(a))) for a in np.linspace(0.05, math.pi - 0.05, 16)]
    starre_kopf.append(figur.setze(figur.rohr(grat, 0.007, 6), stahl))
    for a in np.linspace(0, 2 * math.pi, 13)[:-1]:
        niete = figur.kugel(0.0045, 6, 4)
        starre_kopf.append(figur.setze(niete, stahl, Vector((mitte.x + rx * 1.01 * math.cos(a),
                                                               mitte.y + ry * 1.01 * math.sin(a), boden + 0.012))))

    # Stange mit Haken und Laterne in der rechten Hand (+z zeigt nach oben).
    kopf, spitze = figur.knochen(rig, "hand_r")
    richtung = (spitze - kopf).normalized()
    griff = spitze + richtung * 0.02
    drehung = figur.zeige_entlang(-richtung)
    stange = figur.rohr([Vector((0, 0, -0.4)), Vector((0, 0, 1.0))], 0.016, 8)
    starre_hand.append(figur.setze(stange, m.stoff("Holz", HOLZ, 0.8), griff, drehung))
    eisen = m.stoff("Eisen", EISEN, 0.5, metall=0.6)
    haken = figur.rohr([Vector((0, 0, 0.94)), Vector((0.09, 0, 0.96)), Vector((0.11, 0, 0.93))], 0.006, 6)
    starre_hand.append(figur.setze(haken, eisen, griff, drehung))
    for form, art in figur.laterne(0.2):
        figur.verschiebe(form, Vector((0.11, 0, 0.92)))
        mat = m.stoff("Glas", LICHT, 0.2, leuchten=3.0) if art == "glas" else eisen
        starre_hand.append(figur.setze(form, mat, griff, drehung))

    for obj in weiche:
        figur.weich(obj, rig, koerper)
    figur.vereine(weiche, "Wache.zubehoer_weich")
    for obj in starre_kopf:
        figur.starr(obj, rig, "head")
    for obj in starre_hand:
        figur.starr(obj, rig, "hand_r")
    figur.vereine(starre_kopf + starre_hand, "Wache.zubehoer_starr")


def main():
    figur.leere_szene()
    rig, teile = mensch()
    faerben(teile)
    zubehoer(rig, teile)
    figur.exportiere(rig, ZIEL)


if __name__ == "__main__":
    main()
