"""Baut Little John in Blender und exportiert ihn nach
figuren/little_john/little_john.glb.

Aufruf aus dem Repo-Ordner:
    /Applications/Blender.app/Contents/MacOS/Blender --background \
        --factory-startup --python werkzeuge/little_john.py

Vorlage: vorlagen/figurenblaetter/little-john.jpeg.
"""

import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figur  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(REPO, "figuren", "little_john", "little_john.glb")
GROESSE = 1.78

# Farben als sRGB, abgelesen am Figurenblatt.
KITTEL = (0.45, 0.34, 0.25)
HOSE = (0.26, 0.23, 0.20)
STIEFEL = (0.47, 0.31, 0.19)
HAARE = (0.58, 0.46, 0.28)
WESTE = (0.56, 0.38, 0.21)
FELL = (0.84, 0.78, 0.66)
SCHAL = (0.52, 0.52, 0.50)
WOLLE = (0.76, 0.73, 0.68)
LEDER = (0.40, 0.24, 0.13)
MESSING = (0.70, 0.56, 0.28)
HOLZ = (0.46, 0.33, 0.21)


def mensch():
    info = figur.leerer_mensch()
    info["name"] = "LittleJohn"
    info["phenotype"].update({
        "gender": 1.0,
        "age": figur.alter(14),
        "muscle": 0.55,
        "weight": 0.5,
        "proportions": 0.6,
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
            figur.textur_toenen(obj, KITTEL, kontrast=0.7)
        elif "pants" in n:
            figur.textur_toenen(obj, HOSE)
        elif "boots" in n:
            figur.textur_toenen(obj, STIEFEL, kontrast=0.4, loecher=False)
        elif "gloves" in n:
            figur.textur_toenen(obj, WOLLE, kontrast=0.5)
        elif "short02" in n:
            figur.textur_toenen(obj, HAARE, kontrast=1.1)
        elif "high-poly" in n:
            figur.augenfarbe(obj, "grey")
        elif n.endswith(".body"):
            figur.saubere_materialien(obj, rauheit=0.6)
        else:
            figur.saubere_materialien(obj)


def zubehoer(rig, teile):
    koerper = teil(teile, ".body")
    kittel = teil(teile, "sweater")
    m = figur.Mass(rig, koerper, [kittel])
    hu, hals, brust, huefte = m.hu, m.hals, m.brust, m.huefte
    weiche, starre_hand = [], []
    gz = m.taille.z - 0.02

    # Kittel: Saum vom Gürtel bis zur Mitte der Oberschenkel.
    oben = gz + 0.01
    unten = gz - 0.28
    hoehen = [oben - (oben - unten) * i / 6 for i in range(7)]
    rock = figur.huelle(np.vstack([m.rumpf, figur.punkte(teil(teile, "pants"))]), (huefte.x, huefte.y),
                        hoehen, [0.012 + 0.006 * i for i in range(7)])
    figur.dicke(rock, 0.006)
    weiche.append(figur.setze(rock, m.stoff("Kittel", KITTEL)))

    # Schaffellweste, vorn offen, mit Fellrand an Kanten und Saum.
    westen_unten = gz - 0.06
    westen_hoehen = [hu - 0.02 - (hu - 0.02 - westen_unten) * i / 11 for i in range(12)]
    weste, ringe = figur.huelle(m.rumpf, (brust.x, brust.y), westen_hoehen,
                                [0.014 + 0.0015 * i for i in range(12)],
                                luecke=28, ringe_zurueck=True)
    figur.dicke(weste, 0.008)
    weiche.append(figur.setze(weste, m.stoff("Weste", WESTE, 0.8)))
    links, rechts, saum = figur.kanten(ringe)
    for linie in (links, rechts, saum):
        rand = figur.rohr([p + (p - Vector((brust.x, brust.y, p.z))).normalized() * 0.006 for p in linie], 0.014, 8)
        weiche.append(figur.setze(rand, m.stoff("Fell", FELL, 1.0)))

    # Dicker Strickschal mit hängendem Ende.
    schal = figur.huelle(m.vk, (hals.x, hals.y), [hu - 0.01, hu + 0.015, hu + 0.04, hu + 0.06],
                         [0.02, 0.04, 0.038, 0.016], max_radius=0.1)
    figur.dicke(schal, 0.008)
    weiche.append(figur.setze(schal, m.stoff("Schal", SCHAL, 1.0)))
    ende = figur.schalende(0.07, 0.026, 0.3)
    weiche.append(figur.setze(ende, m.stoff("Schal", SCHAL, 1.0),
                              Vector((hals.x + 0.06, m.vorn(hu - 0.16, hals.x + 0.06) - 0.035, hu - 0.15)),
                              (6, 0, 4)))

    # Gürtel mit Schnalle und herabhängendem Ende.
    guertel = figur.huelle(m.rumpf, (huefte.x, huefte.y), [gz - 0.018, gz + 0.018], 0.01)
    figur.dicke(guertel, 0.006)
    weiche.append(figur.setze(guertel, m.stoff("Leder", LEDER, 0.7)))
    weiche.append(figur.setze(figur.quader(0.045, 0.012, 0.038), m.stoff("Messing", MESSING, 0.4),
                              Vector((huefte.x, m.vorn(gz, huefte.x) - 0.018, gz))))
    weiche.append(figur.setze(figur.quader(0.024, 0.008, 0.15), m.stoff("Leder", LEDER, 0.7),
                              Vector((huefte.x + 0.02, m.vorn(gz - 0.08) - 0.03, gz - 0.08))))

    # Fellstulpen an den Stiefeln.
    stiefel = figur.punkte(teil(teile, "boots"))
    oben_stiefel = stiefel[:, 2].max()
    for seite in (1, -1):
        bein = stiefel[(stiefel[:, 0] - huefte.x) * seite > 0]
        nah = bein[np.abs(bein[:, 2] - (oben_stiefel - 0.04)) < 0.03]
        mitte = (nah[:, 0].mean(), nah[:, 1].mean())
        stulpe = figur.huelle(bein, mitte, [oben_stiefel - 0.07, oben_stiefel - 0.03, oben_stiefel + 0.005],
                              [0.012, 0.022, 0.014], band=0.02)
        figur.dicke(stulpe, 0.01)
        weiche.append(figur.setze(stulpe, m.stoff("Fell", FELL, 1.0)))

    # Wanderstab in der rechten Hand, knorrig, länger als er selbst hoch ist über der Hand.
    kopf, spitze = figur.knochen(rig, "hand_r")
    richtung = (spitze - kopf).normalized()
    griff = spitze + richtung * 0.02
    pfad = []
    for i in range(13):
        t = i / 12
        lang = -1.0 + t * 1.7  # 1,0 m über der Hand, 0,7 m darunter
        wackeln = Vector((0.012 * np.sin(t * 9.0), 0.01 * np.cos(t * 7.0), 0))
        pfad.append(Vector((0, 0, lang)) + wackeln)
    stab = figur.rohr(pfad, [0.017 - 0.004 * i / 12 for i in range(13)], 8)
    starre_hand.append(figur.setze(stab, m.stoff("Holz", HOLZ, 0.8), griff, figur.zeige_entlang(richtung)))

    for obj in weiche:
        figur.weich(obj, rig, koerper)
    figur.vereine(weiche, "LittleJohn.zubehoer_weich")
    for obj in starre_hand:
        figur.starr(obj, rig, "hand_r")
    figur.vereine(starre_hand, "LittleJohn.zubehoer_starr")


def main():
    figur.leere_szene()
    rig, teile = mensch()
    faerben(teile)
    zubehoer(rig, teile)
    figur.exportiere(rig, ZIEL)


if __name__ == "__main__":
    main()
