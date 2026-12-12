"""Baut Bruder Tuck in Blender und exportiert ihn nach figuren/tuck/tuck.glb.

Aufruf aus dem Repo-Ordner:
    /Applications/Blender.app/Contents/MacOS/Blender --background \
        --factory-startup --python werkzeuge/tuck.py

Vorlage: vorlagen/figurenblaetter/tuck.jpeg. Gutmütiger Koch im Wald.
"""

import math
import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figur  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(REPO, "figuren", "tuck", "tuck.glb")
GROESSE = 1.68

# Farben als sRGB, abgelesen am Figurenblatt.
KUTTE = (0.42, 0.30, 0.20)
SCHUERZE = (0.88, 0.85, 0.76)
SCHAL = (0.62, 0.22, 0.15)
SOCKEN = (0.66, 0.62, 0.55)
SANDALEN = (0.45, 0.28, 0.17)
HAARE = (0.48, 0.46, 0.42)
STRICK = (0.76, 0.66, 0.48)
HOLZ = (0.62, 0.45, 0.28)
EISEN = (0.22, 0.22, 0.23)


def mensch():
    info = figur.leerer_mensch()
    info["name"] = "Tuck"
    info["phenotype"].update({
        "gender": 1.0,
        "age": figur.alter(55),
        "muscle": 0.45,
        "weight": 0.8,
        "proportions": 0.45,
        "race": {"asian": 0.0, "caucasian": 1.0, "african": 0.0},
    })
    info["eyebrows"] = "eyebrow004.mhclo"
    info["skin_mhmat"] = "middleage_caucasian_male.mhmat"
    info["hair"] = "short02.mhclo"
    info["clothes"] = [
        "toigo_fisherman_sweater.mhclo",
        "toigo_wool_pants.mhclo",
        "toigo_mj_cloth_shoes.mhclo",
    ]
    return figur.baue_mensch(info, GROESSE)


def teil(teile, wort):
    return next(o for n, o in teile.items() if wort in n.lower())


def faerben(teile):
    rig = teil(teile, ".body").parent
    schuhe = figur.punkte(teil(teile, "shoes"))
    # Die Hose wird zur grauen Wollhose mit Socken; unter der Kutte bleibt
    # sie bis zur Taille, damit beim Laufen keine Haut hervorschaut.
    taille = figur.knochen(rig, "spine_01")[0]
    figur.kuerze(teil(teile, "pants"), schuhe[:, 2].max() - 0.03, taille.z - 0.03)
    # Halbglatze: vom Haar bleibt nur der Kranz über den Ohren.
    koerper = figur.punkte(teil(teile, ".body"))
    figur.kuerze(teil(teile, "short02"), ueber_z=koerper[:, 2].max() - 0.05)
    for name, obj in teile.items():
        n = name.lower()
        if "sweater" in n:
            figur.textur_toenen(obj, KUTTE, kontrast=0.6)
        elif "pants" in n:
            figur.textur_toenen(obj, SOCKEN, kontrast=0.8)
        elif "shoes" in n:
            figur.textur_toenen(obj, SANDALEN, kontrast=0.4, loecher=False)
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
    weiche, steife, starre_rechts, starre_links = [], [], [], []
    gz = m.taille.z - 0.02
    kutte = m.stoff("Kutte", KUTTE, 0.95)
    alles = np.vstack([m.rumpf, figur.punkte(teil(teile, "pants")), figur.punkte(teil(teile, "shoes"))])

    # Kutte vom Gürtel bis zur Mitte der Wade, geschlossen.
    unten = m.knie.z - 0.22
    hoehen = [gz + 0.01 - (gz + 0.01 - unten) * i / 12 for i in range(13)]
    rock = figur.huelle(alles, (huefte.x, huefte.y), hoehen,
                        [0.014 + 0.12 * (i / 12) ** 1.3 for i in range(13)], segmente=48)
    figur.dicke(rock, 0.008)
    steife.append(figur.setze(rock, kutte))

    # Schürze vorn, von der Brust bis übers Knie, hinten offen.
    schuerze_hoehen = [hu - 0.13 - (hu - 0.13 - (m.knie.z + 0.03)) * i / 14 for i in range(15)]
    schuerze = figur.huelle(alles, (huefte.x, huefte.y), schuerze_hoehen,
                            [0.02 + 0.12 * max(0.0, (z_i - 6) / 8) ** 1.3 for z_i in range(15)],
                            segmente=48, luecke=105, luecke_winkel=90)
    figur.dicke(schuerze, 0.005)
    steife.append(figur.setze(schuerze, m.stoff("Schürze", SCHUERZE, 1.0)))

    # Schulterkragen der Kutte mit Kapuze hinten.
    kragen = figur.huelle(m.vr, (brust.x, brust.y), [hu + 0.01, hu - 0.04, hu - 0.09, hu - 0.14, hu - 0.18],
                          [0.016, 0.024, 0.03, 0.036, 0.042], max_radius=0.26)
    figur.dicke(kragen, 0.01)
    weiche.append(figur.setze(kragen, kutte))
    kapuze = figur.kugel(0.11, 16, 10)
    figur.verforme(kapuze, lambda v: Vector((v.x * 1.25, v.y * 0.65, v.z * 1.05 - 0.4 * max(-v.z, 0))))
    weiche.append(figur.setze(kapuze, kutte, Vector((hals.x, m.hinten(hu - 0.05) + 0.06, hu - 0.05))))

    # Roter Strickschal mit hängendem Ende links.
    schal = figur.huelle(m.vk, (hals.x, hals.y), [hu - 0.035, hu - 0.01, hu + 0.015, hu + 0.032],
                         [0.025, 0.045, 0.042, 0.02], max_radius=0.11)
    figur.dicke(schal, 0.008)
    weiche.append(figur.setze(schal, m.stoff("Schal", SCHAL, 1.0)))
    ende = figur.schalende(0.075, 0.03, 0.27)
    weiche.append(figur.setze(ende, m.stoff("Schal", SCHAL, 1.0),
                              Vector((hals.x + 0.07, m.vorn(hu - 0.15, hals.x + 0.07) - 0.045, hu - 0.14)),
                              (6, 0, 4)))

    # Strickgürtel mit Knoten vorn rechts und herabhängenden Enden.
    seil = m.stoff("Strick", STRICK, 1.0)
    ring = figur.huelle(alles, (huefte.x, huefte.y), [gz, gz + 0.001], 0.03, segmente=40, ringe_zurueck=True)[1][0]
    bpy_ring = figur.rohr(ring + [ring[0]], 0.011, 8)
    weiche.append(figur.setze(bpy_ring, seil))
    knoten_x = huefte.x - 0.07
    knoten = Vector((knoten_x, m.vorn(gz, knoten_x) - 0.04, gz))
    weiche.append(figur.setze(figur.kugel(0.022, 10, 8), seil, knoten))
    for dx, laenge in ((-0.012, 0.3), (0.012, 0.24)):
        ende = [knoten + Vector((dx, -0.005, -0.01 - laenge * t)) for t in (0, 0.5, 1.0)]
        weiche.append(figur.setze(figur.rohr(ende, 0.009, 6), seil))

    # Kochlöffel in der rechten Hand.
    kopf, spitze = figur.knochen(rig, "hand_r")
    richtung = (spitze - kopf).normalized()
    griff = spitze + richtung * 0.01
    stiel = figur.rohr([Vector((0, 0, -0.12)), Vector((0, 0, 0.16))], 0.009, 8)
    starre_rechts.append(figur.setze(stiel, m.stoff("Holz", HOLZ, 0.7), griff, figur.zeige_entlang(richtung)))
    loeffel = figur.kugel(0.04, 14, 8)
    figur.verforme(loeffel, lambda v: Vector((v.x * 0.9, v.y * 0.45, v.z * 1.3)))
    starre_rechts.append(figur.setze(loeffel, m.stoff("Holz", HOLZ, 0.7), griff + richtung * 0.2,
                                     figur.zeige_entlang(richtung)))

    # Eiserner Topf am Henkel in der linken Hand.
    kopf, spitze = figur.knochen(rig, "hand_l")
    richtung = (spitze - kopf).normalized()
    griff = spitze + richtung * 0.05
    eisen = m.stoff("Eisen", EISEN, 0.5)
    drehung = figur.zeige_entlang(-richtung)
    topf = figur.kugel(0.085, 18, 12)
    figur.verforme(topf, lambda v: Vector((v.x, v.y, min(v.z, 0.05) * 0.85)))
    figur.verschiebe(topf, Vector((0, 0, -0.13)))
    starre_links.append(figur.setze(topf, eisen, griff, drehung))
    rand = figur.rohr([Vector((0.08 * math.cos(a), 0.08 * math.sin(a), -0.087)) for a in np.linspace(0, 2 * math.pi, 25)],
                      0.006, 6)
    starre_links.append(figur.setze(rand, eisen, griff, drehung))
    henkel = figur.rohr([Vector((0.08 * math.cos(a), 0.0, -0.09 + 0.09 * math.sin(a))) for a in np.linspace(0, math.pi, 13)],
                        0.004, 6)
    starre_links.append(figur.setze(henkel, eisen, griff, drehung))

    for obj in weiche:
        figur.weich(obj, rig, koerper)
    for obj in steife:
        figur.weich(obj, rig, koerper, steif_ab=gz - 0.06, staerke=0.35)
    figur.vereine(weiche + steife, "Tuck.zubehoer_weich")
    for obj in starre_rechts:
        figur.starr(obj, rig, "hand_r")
    for obj in starre_links:
        figur.starr(obj, rig, "hand_l")
    figur.vereine(starre_rechts + starre_links, "Tuck.zubehoer_starr")


def main():
    figur.leere_szene()
    rig, teile = mensch()
    faerben(teile)
    zubehoer(rig, teile)
    figur.exportiere(rig, ZIEL)


if __name__ == "__main__":
    main()
