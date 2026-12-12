"""Baut Robin in Blender und exportiert ihn nach figuren/robin/robin.glb.

Aufruf aus dem Repo-Ordner:
    /Applications/Blender.app/Contents/MacOS/Blender --background \
        --factory-startup --python werkzeuge/robin.py

Vorlage: vorlagen/figurenblaetter/robin.jpeg. Braucht MPFB und die
CC0-Pakete (siehe README, Abschnitt Figuren).
"""

import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figur  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(REPO, "figuren", "robin", "robin.glb")
GROESSE = 1.52  # Scheitel ohne Hut, Meter

# Farben als sRGB, abgelesen am Figurenblatt.
KITTEL = (0.31, 0.43, 0.23)
HOSE = (0.25, 0.18, 0.13)
STIEFEL = (0.45, 0.29, 0.17)
HANDSCHUHE = (0.42, 0.28, 0.17)
HAARE = (0.55, 0.36, 0.19)
UMHANG = (0.34, 0.24, 0.16)
FELL = (0.63, 0.56, 0.47)
SCHAL = (0.64, 0.23, 0.15)
HUT = (0.32, 0.45, 0.22)
FEDER = (0.74, 0.17, 0.11)
LEDER = (0.33, 0.21, 0.12)
LEDER_HELL = (0.52, 0.34, 0.19)
MESSING = (0.74, 0.58, 0.27)
HOLZ = (0.50, 0.32, 0.17)
WEISS = (0.88, 0.86, 0.80)


def mensch():
    info = figur.leerer_mensch()
    info["name"] = "Robin"
    info["phenotype"].update({
        "gender": 1.0,
        "age": figur.alter(12),
        "muscle": 0.5,
        "weight": 0.42,
        "proportions": 0.6,
        "race": {"asian": 0.0, "caucasian": 1.0, "african": 0.0},
    })
    info["eyebrows"] = "eyebrow010.mhclo"
    info["skin_mhmat"] = "young_caucasian_male.mhmat"
    info["hair"] = "cortu_short_messy_hair.mhclo"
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
    # Hosenbeine enden im Stiefel, der Bund unter dem Gürtel.
    taille = figur.knochen(teil(teile, ".body").parent, "spine_01")[0]
    figur.kuerze(teil(teile, "pants"), stiefel[:, 2].max() - 0.06, taille.z - 0.03)
    for name, obj in teile.items():
        n = name.lower()
        if "sweater" in n:
            figur.textur_toenen(obj, KITTEL)
        elif "pants" in n:
            figur.textur_toenen(obj, HOSE)
        elif "boots" in n:
            figur.textur_toenen(obj, STIEFEL, kontrast=0.4, loecher=False)
        elif "gloves" in n:
            figur.textur_toenen(obj, HANDSCHUHE, kontrast=0.5)
        elif "hair" in n:
            figur.textur_toenen(obj, HAARE, kontrast=1.3)
        elif "high-poly" in n:
            figur.augenfarbe(obj, "green")
        elif n.endswith(".body"):
            figur.saubere_materialien(obj, rauheit=0.6)
        else:
            figur.saubere_materialien(obj)


def zubehoer(rig, teile):
    koerper = teil(teile, ".body")
    kittel = teil(teile, "sweater")
    vk = figur.punkte(koerper)
    vr = np.vstack([vk, figur.punkte(kittel)])
    hals = figur.knochen(rig, "neck_01")[0]
    brust = figur.knochen(rig, "spine_03")[0]
    taille = figur.knochen(rig, "spine_01")[0]
    huefte = figur.knochen(rig, "pelvis")[0]
    hu = hals.z
    scheitel = vk[:, 2].max()

    def band(v, z, d=0.012, r=None, mitte=(huefte.x, huefte.y)):
        sel = np.abs(v[:, 2] - z) < d
        if r is not None:
            sel &= np.hypot(v[:, 0] - mitte[0], v[:, 1] - mitte[1]) < r
        return v[sel]

    def vorn(z, x=None):
        b = band(vr, z, r=0.2)
        if x is not None:
            b = b[np.abs(b[:, 0] - x) < 0.03]
        return b[:, 1].min()

    def hinten(z):
        return band(vr, z, r=0.2)[:, 1].max()

    stoffe = {}

    def stoff(name, farbe, rau=0.9):
        if name not in stoffe:
            stoffe[name] = figur.material(name, farbe, rau)
        return stoffe[name]

    weiche, starre = [], []

    # Filzhut mit Krempe, vorn spitz, hinten hochgeklappt, und Feder.
    schaedel = band(vk, scheitel - 0.07, 0.02)
    kx = (schaedel[:, 0].min() + schaedel[:, 0].max()) / 2
    ky = (schaedel[:, 1].min() + schaedel[:, 1].max()) / 2
    rx = (schaedel[:, 0].max() - schaedel[:, 0].min()) / 2 + 0.022
    ry = (schaedel[:, 1].max() - schaedel[:, 1].min()) / 2 + 0.018
    hutboden = Vector((kx, ky, scheitel - 0.06))
    krone = figur.kegelstumpf(1.0, 0.62, 0.105, 24)
    figur.verforme(krone, lambda v: Vector((v.x * rx, v.y * ry + 0.012 * v.z / 0.105, v.z)))
    starre.append(figur.setze(krone, stoff("Hut", HUT), hutboden, (-8, 0, 0)))
    krempe = figur.scheibe(1.0, 0.009, 32)
    figur.verforme(krempe, lambda v: Vector((
        v.x * rx * 1.42,
        v.y * ry * (1.55 if v.y < 0 else 1.25),
        v.z + 0.045 * max(v.y, 0) + 0.012 * v.x * v.x)))
    starre.append(figur.setze(krempe, stoff("Hut", HUT), hutboden + Vector((0, 0, 0.004)), (-8, 0, 0)))
    feder = figur.feder(0.17, 0.035)
    starre.append(figur.setze(feder, stoff("Feder", FEDER, 0.7),
                              hutboden + Vector((rx * 0.92, ry * 0.25, 0.03)), (-52, 22, 0)))

    # Schulterumhang, Fellkragen, Kapuze hinten.
    # fällt über die Schultern bis knapp über die Ellbogen und weitet sich
    hoehen = [hu + 0.005 - 0.034 * i for i in range(8)]
    umhang = figur.huelle(vr, (brust.x, brust.y), hoehen,
                          [0.012 + 0.06 * (i / 7) ** 1.6 for i in range(8)], max_radius=0.31)
    figur.dicke(umhang, 0.008)
    weiche.append(figur.setze(umhang, stoff("Umhang", UMHANG)))
    kragen = figur.huelle(vk, (hals.x, hals.y), [hu - 0.03, hu - 0.012, hu + 0.008],
                          [0.032, 0.046, 0.026], max_radius=0.12)
    figur.dicke(kragen, 0.012)
    weiche.append(figur.setze(kragen, stoff("Fell", FELL, 1.0)))
    kapuze = figur.kugel(0.1, 16, 10)
    figur.verforme(kapuze, lambda v: Vector((v.x * 1.15, v.y * 0.5, v.z * 0.72)))
    weiche.append(figur.setze(kapuze, stoff("Umhang", UMHANG),
                              Vector((hals.x, hinten(hu - 0.07) + 0.04, hu - 0.06))))

    # Schal: dick um den Hals, ein Ende hängt vorn links.
    schal = figur.huelle(vk, (hals.x, hals.y), [hu - 0.005, hu + 0.015, hu + 0.035, hu + 0.052],
                         [0.016, 0.032, 0.03, 0.014], max_radius=0.085)
    figur.dicke(schal, 0.006)
    weiche.append(figur.setze(schal, stoff("Schal", SCHAL)))
    ende = figur.schalende(0.065, 0.022, 0.24)
    weiche.append(figur.setze(ende, stoff("Schal", SCHAL),
                              Vector((hals.x + 0.05, vorn(hu - 0.13, hals.x + 0.05) - 0.03, hu - 0.12)),
                              (8, 0, 6)))

    # Kittelsaum bis zur Mitte der Oberschenkel.
    rumpf = band(figur.punkte(kittel), 0, 10, r=0.17)
    saum = rumpf[:, 2].min() + 0.03
    rock = figur.huelle(np.vstack([vr, figur.punkte(teil(teile, "pants"))]), (huefte.x, huefte.y),
                        [saum, saum - 0.04, saum - 0.08, saum - 0.12, saum - 0.16],
                        [0.014, 0.026, 0.04, 0.052, 0.064], max_radius=0.2)
    figur.dicke(rock, 0.006)
    weiche.append(figur.setze(rock, stoff("Kittel", KITTEL)))

    # Gürtel mit Schnalle und Tasche.
    gz = taille.z - 0.02
    guertel = figur.huelle(vr, (huefte.x, huefte.y), [gz - 0.018, gz + 0.018], 0.007, max_radius=0.2)
    figur.dicke(guertel, 0.006)
    weiche.append(figur.setze(guertel, stoff("Leder", LEDER, 0.7)))
    weiche.append(figur.setze(figur.quader(0.04, 0.012, 0.036), stoff("Messing", MESSING, 0.4),
                              Vector((huefte.x, vorn(gz, huefte.x) - 0.014, gz))))
    seite = band(vr, gz, r=0.2)[:, 0].max()
    weiche.append(figur.setze(figur.quader(0.03, 0.08, 0.085), stoff("Leder hell", LEDER_HELL),
                              Vector((seite + 0.012, huefte.y - 0.01, gz - 0.065))))

    # Köcher mit Pfeilen und Bogen auf dem Rücken.
    ruecken = hinten(hu - 0.2)
    koecher_mitte = Vector((brust.x + 0.02, ruecken + 0.075, hu - 0.25))
    teile_koecher = [(figur.kegelstumpf(0.04, 0.05, 0.44, 14), "Leder hell", LEDER_HELL)]
    for dx, dy in [(-0.016, 0.0), (0.014, 0.012), (0.0, -0.014), (0.02, -0.006)]:
        schaft = figur.kegelstumpf(0.004, 0.004, 0.17, 6)
        figur.verschiebe(schaft, Vector((dx, dy, 0.44)))
        fahne = figur.quader(0.002, 0.03, 0.065)
        figur.verschiebe(fahne, Vector((dx, dy, 0.58)))
        teile_koecher += [(schaft, "Holz", HOLZ), (fahne, "Weiß", WEISS)]
    for form, name, farbe in teile_koecher:
        figur.verschiebe(form, Vector((0, 0, -0.22)))
        starre.append(figur.setze(form, stoff(name, farbe), koecher_mitte, (-6, -24, 0)))
    stab, sehne = figur.bogen(1.0, 0.1, 0.012)
    for form in (stab, sehne):
        figur.verforme(form, lambda v: Vector((-v.y, v.x, v.z)))
    bogen_mitte = Vector((brust.x, ruecken + 0.035, hu - 0.3))
    # Der Bogen ist ein eigenes Teil: Beim Schießen blendet das Spiel ihn
    # auf dem Rücken aus und zeigt einen in der Hand.
    bogen = [figur.setze(stab, stoff("Holz", HOLZ, 0.6), bogen_mitte, (0, 30, 0)),
             figur.setze(sehne, stoff("Weiß", WEISS), bogen_mitte, (0, 30, 0))]

    for obj in weiche:
        figur.weich(obj, rig, koerper)
    figur.vereine(weiche, "Robin.zubehoer_weich")
    hut = starre[:3]
    for obj in hut:
        figur.starr(obj, rig, "head")
    for obj in starre[3:]:
        figur.starr(obj, rig, "spine_03")
    figur.vereine(starre, "Robin.zubehoer_starr")
    for obj in bogen:
        figur.starr(obj, rig, "spine_03")
    figur.vereine(bogen, "Robin.bogen")


def main():
    figur.leere_szene()
    rig, teile = mensch()
    faerben(teile)
    zubehoer(rig, teile)
    figur.exportiere(rig, ZIEL)


if __name__ == "__main__":
    main()
