"""Baut Marian in Blender und exportiert sie nach figuren/marian/marian.glb.

Aufruf aus dem Repo-Ordner:
    /Applications/Blender.app/Contents/MacOS/Blender --background \
        --factory-startup --python werkzeuge/marian.py

Vorlage: vorlagen/figurenblaetter/marian.jpeg.
"""

import os
import sys

from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figur  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(REPO, "figuren", "marian", "marian.glb")
GROESSE = 1.46

# Farben als sRGB, abgelesen am Figurenblatt.
KLEID = (0.55, 0.21, 0.17)
STRUMPF = (0.33, 0.26, 0.18)
STIEFEL = (0.47, 0.31, 0.19)
HAARE = (0.30, 0.18, 0.10)
STRICK = (0.86, 0.80, 0.68)
KAPUZE = (0.38, 0.27, 0.18)
FELL = (0.66, 0.59, 0.50)
LEDER = (0.36, 0.23, 0.13)
LEDER_HELL = (0.50, 0.33, 0.19)
MESSING = (0.74, 0.58, 0.27)
PAPIER = (0.90, 0.85, 0.72)
EISEN = (0.30, 0.30, 0.30)
LICHT = (1.00, 0.85, 0.55)


def mensch():
    info = figur.leerer_mensch()
    info["name"] = "Marian"
    info["phenotype"].update({
        "gender": 0.0,
        "age": figur.alter(11),
        "muscle": 0.5,
        "weight": 0.45,
        "proportions": 0.6,
        "race": {"asian": 0.0, "caucasian": 1.0, "african": 0.0},
    })
    info["eyebrows"] = "eyebrow006.mhclo"
    info["skin_mhmat"] = "young_caucasian_female.mhmat"
    info["hair"] = "elvs_unkempt_french_braid.mhclo"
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
    # Hosenbeine enden im Stiefel, der Bund unter dem Gürtel.
    taille = figur.knochen(teil(teile, ".body").parent, "spine_01")[0]
    figur.kuerze(teil(teile, "pants"), stiefel[:, 2].max() - 0.06, taille.z - 0.03)
    for name, obj in teile.items():
        n = name.lower()
        if "sweater" in n:
            figur.textur_toenen(obj, KLEID, kontrast=0.7)
        elif "pants" in n:
            figur.textur_toenen(obj, STRUMPF)
        elif "boots" in n:
            figur.textur_toenen(obj, STIEFEL, kontrast=0.4, loecher=False)
        elif "braid" in n:
            figur.textur_toenen(obj, HAARE)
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
    weiche, starre_hand = [], []

    # Kleid: Rock ab dem Gürtel bis knapp übers Knie, leicht ausgestellt.
    gz = m.taille.z - 0.02
    oben = gz + 0.01
    unten = m.knie.z + 0.03
    hoehen = [oben - (oben - unten) * i / 8 for i in range(9)]
    rock = figur.huelle(figur.np.vstack([m.vr, figur.punkte(teil(teile, "pants"))]), (huefte.x, huefte.y),
                        hoehen, [0.012 + 0.007 * i for i in range(9)], max_radius=0.29)
    figur.dicke(rock, 0.006)
    weiche.append(figur.setze(rock, m.stoff("Kleid", KLEID)))

    # Strickumhang über den Schultern, bis unter die Brust.
    umhang = figur.huelle(m.vr, (brust.x, brust.y),
                          [hu + 0.005, hu - 0.035, hu - 0.075, hu - 0.115, hu - 0.155, hu - 0.19],
                          [0.012, 0.016, 0.019, 0.022, 0.025, 0.028], max_radius=0.22)
    figur.dicke(umhang, 0.012)
    weiche.append(figur.setze(umhang, m.stoff("Strick", STRICK, 1.0)))

    # Kapuze mit Fellrand: Fellkragen um den Hals, Kapuze hängt hinten.
    kragen = figur.huelle(m.vk, (hals.x, hals.y), [hu - 0.03, hu - 0.01, hu + 0.012, hu + 0.03],
                          [0.03, 0.045, 0.04, 0.022], max_radius=0.12)
    figur.dicke(kragen, 0.014)
    weiche.append(figur.setze(kragen, m.stoff("Fell", FELL, 1.0)))
    # Zurückgeschlagene Kapuze: liegt in weichen Falten um den Nacken und
    # fällt hinten auf den Strickumhang; vorn offen.
    kapuze = figur.huelle(m.vr, (hals.x, hals.y), [hu + 0.03, hu - 0.01, hu - 0.05, hu - 0.09, hu - 0.13],
                          [0.045, 0.07, 0.08, 0.065, 0.03], max_radius=0.15, luecke=120)
    figur.dicke(kapuze, 0.012)
    weiche.append(figur.setze(kapuze, m.stoff("Kapuze", KAPUZE)))

    # Gürtel mit Schnalle und herabhängendem Ende.
    guertel = figur.huelle(m.vr, (huefte.x, huefte.y), [gz - 0.017, gz + 0.017], 0.008, max_radius=0.2)
    figur.dicke(guertel, 0.006)
    weiche.append(figur.setze(guertel, m.stoff("Leder", LEDER, 0.7)))
    weiche.append(figur.setze(figur.quader(0.04, 0.012, 0.034), m.stoff("Messing", MESSING, 0.4),
                              Vector((huefte.x + 0.03, m.vorn(gz, huefte.x + 0.03) - 0.016, gz))))
    weiche.append(figur.setze(figur.quader(0.022, 0.008, 0.13), m.stoff("Leder", LEDER, 0.7),
                              Vector((huefte.x + 0.045, m.vorn(gz - 0.07) - 0.022, gz - 0.07))))

    # Fäustling am Gürtel, rechts vorn.
    faeustling = figur.kugel(0.04, 12, 8)
    figur.verforme(faeustling, lambda v: Vector((v.x * 0.8, v.y * 0.35, v.z * 1.3)))
    weiche.append(figur.setze(faeustling, m.stoff("Strick", STRICK, 1.0),
                              Vector((huefte.x - 0.07, m.vorn(gz - 0.08, huefte.x - 0.07) - 0.025, gz - 0.08))))

    # Umhängetasche links an der Hüfte, Gurt über die rechte Schulter, Karte darin.
    links = m.aussen(gz)
    tasche_ort = Vector((links + 0.03, huefte.y + 0.01, gz - 0.08))
    weiche.append(figur.setze(figur.quader(0.06, 0.15, 0.13), m.stoff("Leder hell", LEDER_HELL), tasche_ort))
    weiche.append(figur.setze(figur.quader(0.065, 0.155, 0.06), m.stoff("Leder", LEDER, 0.7),
                              tasche_ort + Vector((0.002, 0, 0.04))))
    rolle = figur.kegelstumpf(0.018, 0.018, 0.16, 10)
    weiche.append(figur.setze(rolle, m.stoff("Papier", PAPIER, 1.0),
                              tasche_ort + Vector((0.0, 0.05, 0.0)), (25, 0, 0)))
    schulter_x = huefte.x - 0.09
    gurt = figur.tragegurt(m, (schulter_x, hu - 0.01), (links + 0.01, gz - 0.03))
    weiche.append(figur.setze(gurt, m.stoff("Leder", LEDER, 0.7), glaetten=False))

    # Laterne in der rechten Hand.
    kopf, spitze = figur.knochen(rig, "hand_r")
    richtung = (spitze - kopf).normalized()
    griff = spitze + richtung * 0.06
    drehung = figur.zeige_entlang(-richtung)
    for form, art in figur.laterne(0.2):
        mat = m.stoff("Glas", LICHT, 0.2, leuchten=3.0) if art == "glas" else m.stoff("Eisen", EISEN, 0.5)
        starre_hand.append(figur.setze(form, mat, griff, drehung))

    for obj in weiche:
        figur.weich(obj, rig, koerper)
    figur.vereine(weiche, "Marian.zubehoer_weich")
    for obj in starre_hand:
        figur.starr(obj, rig, "hand_r")
    figur.vereine(starre_hand, "Marian.zubehoer_starr")


def main():
    figur.leere_szene()
    rig, teile = mensch()
    faerben(teile)
    zubehoer(rig, teile)
    figur.exportiere(rig, ZIEL)


if __name__ == "__main__":
    main()
