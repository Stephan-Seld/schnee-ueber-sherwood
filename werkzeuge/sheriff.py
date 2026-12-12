"""Baut den Sheriff von Nottingham in Blender und exportiert ihn nach
figuren/sheriff/sheriff.glb.

Aufruf aus dem Repo-Ordner:
    /Applications/Blender.app/Contents/MacOS/Blender --background \
        --factory-startup --python werkzeuge/sheriff.py

Vorlage: vorlagen/figurenblaetter/sheriff.jpeg. Brummig und schusselig,
nicht gruselig; keine Waffen.
"""

import math
import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figur  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(REPO, "figuren", "sheriff", "sheriff.glb")
GROESSE = 1.76

# Farben als sRGB, abgelesen am Figurenblatt.
SAMT = (0.16, 0.21, 0.38)
STRUMPF = (0.13, 0.12, 0.12)
SCHUHE = (0.45, 0.29, 0.18)
HAARE = (0.33, 0.23, 0.15)
UMHANG = (0.38, 0.27, 0.18)
FELL = (0.70, 0.63, 0.52)
GOLD = (0.83, 0.64, 0.25)
LEDER = (0.42, 0.25, 0.14)
EISEN = (0.45, 0.45, 0.46)


def mensch():
    info = figur.leerer_mensch()
    info["name"] = "Sheriff"
    info["phenotype"].update({
        "gender": 1.0,
        "age": figur.alter(45),
        "muscle": 0.4,
        "weight": 0.3,
        "proportions": 0.55,
        "race": {"asian": 0.0, "caucasian": 1.0, "african": 0.0},
    })
    # Lange, spitze Nase und hagere Wangen wie im Figurenblatt.
    info["targets"] = [
        {"target": "nose-scale-depth-incr", "value": 0.9},
        {"target": "nose-scale-vert-incr", "value": 0.5},
        {"target": "nose-hump-incr", "value": 0.6},
        {"target": "nose-point-width-decr", "value": 0.7},
        {"target": "nose-point-down", "value": 0.35},
        {"target": "l-cheek-volume-decr", "value": 0.6},
        {"target": "r-cheek-volume-decr", "value": 0.6},
        {"target": "chin-triangle", "value": 0.5},
        {"target": "eyebrows-angle-down", "value": 0.4},
    ]
    info["eyebrows"] = "eyebrow004.mhclo"
    info["skin_mhmat"] = "middleage_caucasian_male.mhmat"
    info["hair"] = "short02.mhclo"
    info["clothes"] = [
        "toigo_fisherman_sweater.mhclo",
        "toigo_wool_pants.mhclo",
        "toigo_ankle_boots_male.mhclo",
    ]
    return figur.baue_mensch(info, GROESSE)


def teil(teile, wort):
    return next(o for n, o in teile.items() if wort in n.lower())


def faerben(teile):
    schuhe = figur.punkte(teil(teile, "boots"))
    taille = figur.knochen(teil(teile, ".body").parent, "spine_01")[0]
    figur.kuerze(teil(teile, "pants"), schuhe[:, 2].max() - 0.04, taille.z - 0.03)
    for name, obj in teile.items():
        n = name.lower()
        if "sweater" in n:
            figur.textur_toenen(obj, SAMT, kontrast=0.5)
        elif "pants" in n:
            figur.textur_toenen(obj, STRUMPF, kontrast=0.6)
        elif "boots" in n:
            figur.textur_toenen(obj, SCHUHE, kontrast=0.4, loecher=False)
        elif "short02" in n:
            figur.textur_toenen(obj, HAARE, kontrast=1.1)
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
    hu, hals, brust, huefte = m.hu, m.hals, m.brust, m.huefte
    weiche, steife, starre_kopf = [], [], []
    gz = m.taille.z - 0.02
    gold = m.stoff("Gold", GOLD, 0.35)

    # Wams: Saum vom Gürtel bis zur Mitte der Oberschenkel, Goldborte unten.
    oben = gz - 0.01
    unten = gz - 0.3
    hoehen = [oben - (oben - unten) * i / 7 for i in range(8)]
    wams, ringe = figur.huelle(np.vstack([m.rumpf, figur.punkte(teil(teile, "pants"))]), (huefte.x, huefte.y),
                               hoehen, [0.012 + 0.005 * i for i in range(8)], ringe_zurueck=True)
    figur.dicke(wams, 0.006)
    weiche.append(figur.setze(wams, m.stoff("Samt", SAMT, 0.7)))
    saum = ringe[-1] + [ringe[-1][0]]
    weiche.append(figur.setze(figur.rohr([p + Vector((0, 0, 0.012)) for p in saum], 0.006, 6), gold))

    # Langer Umhang mit Fellrand, vorn offen; unterhalb der Hüfte hängt er steif.
    knoechel = m.knie.z - 0.16
    umhang_hoehen = [hu + 0.01 - (hu + 0.01 - knoechel) * i / 16 for i in range(17)]
    abstand = [0.016 + 0.17 * (i / 16) ** 1.4 for i in range(17)]
    alles = np.vstack([m.vr, figur.punkte(teil(teile, "pants")), figur.punkte(teil(teile, "boots"))])
    umhang, ringe = figur.huelle(alles, (brust.x, brust.y + 0.02), umhang_hoehen, abstand,
                                 max_radius=0.3, luecke=38, ringe_zurueck=True)
    figur.dicke(umhang, 0.01)
    steife.append(figur.setze(umhang, m.stoff("Umhang", UMHANG, 0.9)))
    links, rechts, saumlinie = figur.kanten(ringe)
    for linie in (links, rechts, saumlinie):
        rand = figur.rohr([p + (p - Vector((brust.x, brust.y, p.z))).normalized() * 0.008 for p in linie], 0.022, 8)
        steife.append(figur.setze(rand, m.stoff("Fell", FELL, 1.0)))
    kragen = figur.huelle(m.vr, (hals.x, hals.y), [hu - 0.06, hu - 0.035, hu - 0.01, hu + 0.015],
                          [0.03, 0.055, 0.06, 0.035], max_radius=0.2)
    figur.dicke(kragen, 0.02)
    weiche.append(figur.setze(kragen, m.stoff("Fell", FELL, 1.0)))

    # Amtskette mit Gliedern und Medaillon auf der Brust.
    kette = []
    for i in range(15):
        t = i / 14
        x = huefte.x + (t - 0.5) * 0.22
        z = hu - 0.05 - 0.12 * math.sin(math.pi * t)
        kette.append(Vector((x, m.vorn(z, x) - 0.012, z)))
    weiche.append(figur.setze(figur.rohr(kette, 0.006, 6), gold))
    for p in kette[2:-2:2]:
        glied = figur.quader(0.018, 0.006, 0.018)
        weiche.append(figur.setze(glied, gold, p + Vector((0, -0.004, 0)), (0, 0, 45)))
    medaillon_z = hu - 0.21
    medaillon = figur.scheibe(0.032, 0.008, 24)
    weiche.append(figur.setze(medaillon, gold,
                              Vector((huefte.x, m.vorn(medaillon_z, huefte.x) - 0.014, medaillon_z)), (90, 0, 0)))

    # Gürtel mit Schnalle, Tasche rechts, Schlüsselbund links.
    guertel = figur.huelle(m.rumpf, (huefte.x, huefte.y), [gz - 0.02, gz + 0.02], 0.016)
    figur.dicke(guertel, 0.006)
    weiche.append(figur.setze(guertel, m.stoff("Leder", LEDER, 0.7)))
    weiche.append(figur.setze(figur.quader(0.05, 0.012, 0.045), gold,
                              Vector((huefte.x, m.vorn(gz, huefte.x) - 0.024, gz))))
    rechts_x = m.aussen(gz, -1)
    weiche.append(figur.setze(figur.quader(0.04, 0.1, 0.1), m.stoff("Leder", LEDER, 0.7),
                              Vector((rechts_x - 0.02, huefte.y - 0.03, gz - 0.07))))
    links_x = m.aussen(gz, 1)
    ring_mitte = Vector((links_x + 0.01, huefte.y - 0.06, gz - 0.07))
    ring = [ring_mitte + Vector((0, 0.035 * math.cos(a), 0.035 * math.sin(a)))
            for a in np.linspace(0, 2 * math.pi, 17)]
    weiche.append(figur.setze(figur.rohr(ring, 0.004, 6), m.stoff("Eisen", EISEN, 0.4)))
    for k, (dy, neig) in enumerate([(-0.02, 10), (0.0, 0), (0.02, -12)]):
        schluessel = figur.quader(0.008, 0.012, 0.09)
        weiche.append(figur.setze(schluessel, m.stoff("Eisen", EISEN, 0.4),
                                  ring_mitte + Vector((0.004, dy, -0.075)), (neig, 0, 0)))

    # Samtmütze: Band mit Goldbrosche, darüber eine weite, weiche Kuppel.
    mitte, rx, ry = m.schaedel()
    rx += 0.018
    ry += 0.015
    boden = m.scheitel - 0.06
    band = figur.kegelstumpf(1.0, 1.04, 0.05, 28)
    figur.verforme(band, lambda v: Vector((v.x * rx, v.y * ry, v.z)))
    starre_kopf.append(figur.setze(band, m.stoff("Samt", SAMT, 0.7), Vector((mitte.x, mitte.y, boden))))
    kuppel = figur.kugel(1.0, 24, 14)
    figur.verforme(kuppel, lambda v: Vector((v.x * rx * 1.3, v.y * ry * 1.25,
                                               max(v.z, -0.25) * 0.075 + 0.02 * math.sin(6 * math.atan2(v.y, v.x)) * max(v.z, 0))))
    starre_kopf.append(figur.setze(kuppel, m.stoff("Samt", SAMT, 0.7), Vector((mitte.x, mitte.y, boden + 0.07))))
    brosche = figur.scheibe(0.016, 0.006, 16)
    starre_kopf.append(figur.setze(brosche, gold, Vector((mitte.x + rx * 0.55, mitte.y - ry * 0.95, boden + 0.026)),
                                   (90, 0, 0)))

    # Schnurrbart mit hochgezwirbelten Enden und Spitzbart.
    nase, mund, kinn = figur.gesicht(m)
    haar = m.stoff("Bart", HAARE, 0.9)
    for seite in (1, -1):
        pfad = [mund + Vector((seite * 0.004, -0.006, 0.012)),
                mund + Vector((seite * 0.018, -0.004, 0.009)),
                mund + Vector((seite * 0.032, 0.002, 0.004)),
                mund + Vector((seite * 0.042, 0.008, 0.012))]
        starre_kopf.append(figur.setze(figur.rohr(pfad, [0.004, 0.0045, 0.003, 0.0015], 6), haar))
    spitzbart = figur.kegelstumpf(0.004, 0.016, 0.045, 10)
    starre_kopf.append(figur.setze(spitzbart, haar, kinn + Vector((0, -0.004, -0.04)), (8, 0, 0)))

    for obj in weiche:
        figur.weich(obj, rig, koerper)
    for obj in steife:
        figur.weich(obj, rig, koerper, steif_ab=gz - 0.05)
    figur.vereine(weiche + steife, "Sheriff.zubehoer_weich")
    for obj in starre_kopf:
        figur.starr(obj, rig, "head")
    figur.vereine(starre_kopf, "Sheriff.zubehoer_starr")


def main():
    figur.leere_szene()
    rig, teile = mensch()
    faerben(teile)
    zubehoer(rig, teile)
    figur.exportiere(rig, ZIEL)


if __name__ == "__main__":
    main()
