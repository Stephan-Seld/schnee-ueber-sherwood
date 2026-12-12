"""Baut den Weihnachtsmann in Blender und exportiert ihn nach
figuren/weihnachtsmann/weihnachtsmann.glb.

Aufruf aus dem Repo-Ordner:
    /Applications/Blender.app/Contents/MacOS/Blender --background \
        --factory-startup --python werkzeuge/weihnachtsmann.py

Vorlage: vorlagen/figurenblaetter/weihnachtsmann.jpeg (alte englische Form:
langer Mantel statt Jacke und Hose).
"""

import math
import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figur  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(REPO, "figuren", "weihnachtsmann", "weihnachtsmann.glb")
GROESSE = 1.82

# Farben als sRGB, abgelesen am Figurenblatt.
MANTEL = (0.64, 0.19, 0.15)
PELZ = (0.93, 0.90, 0.83)
WEISS = (0.92, 0.91, 0.88)
HOSE = (0.22, 0.20, 0.18)
STIEFEL = (0.33, 0.26, 0.19)
HANDSCHUH = (0.32, 0.42, 0.26)
LEDER = (0.44, 0.27, 0.15)
MESSING = (0.74, 0.58, 0.27)
SACKLEINEN = (0.70, 0.58, 0.40)
BRILLE = (0.72, 0.58, 0.32)


def mensch():
    info = figur.leerer_mensch()
    info["name"] = "Weihnachtsmann"
    info["phenotype"].update({
        "gender": 1.0,
        "age": figur.alter(70),
        "muscle": 0.45,
        "weight": 0.68,
        "proportions": 0.5,
        "race": {"asian": 0.0, "caucasian": 1.0, "african": 0.0},
    })
    info["eyebrows"] = "eyebrow007.mhclo"
    info["skin_mhmat"] = "old_caucasian_male.mhmat"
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
            figur.textur_toenen(obj, MANTEL, kontrast=0.5)
        elif "pants" in n:
            figur.textur_toenen(obj, HOSE)
        elif "boots" in n:
            figur.textur_toenen(obj, STIEFEL, kontrast=0.4, loecher=False)
        elif "gloves" in n:
            figur.textur_toenen(obj, HANDSCHUH, kontrast=0.6)
        elif "short02" in n or "eyebrow" in n:
            figur.textur_toenen(obj, WEISS, kontrast=0.8)
        elif "high-poly" in n:
            figur.augenfarbe(obj, "lightblue")
        elif n.endswith(".body"):
            figur.saubere_materialien(obj, rauheit=0.6)
        else:
            figur.saubere_materialien(obj)


def ring_um(mitte, achse, radius, dicke, n=16):
    """Pelzring (Wulst) um eine Achse, z. B. Ärmelaufschlag am Handgelenk."""
    quer = achse.orthogonal().normalized()
    quer2 = achse.cross(quer).normalized()
    pfad = [mitte + radius * (math.cos(a) * quer + math.sin(a) * quer2)
            for a in np.linspace(0, 2 * math.pi, n + 1)]
    return figur.rohr(pfad, dicke, 8)


def zubehoer(rig, teile):
    koerper = teil(teile, ".body")
    kittel = teil(teile, "sweater")
    m = figur.Mass(rig, koerper, [kittel])
    hu, hals, brust, huefte = m.hu, m.hals, m.brust, m.huefte
    weiche, steife, starre_kopf, starre_ruecken = [], [], [], []
    gz = m.taille.z - 0.02
    pelz = m.stoff("Pelz", PELZ, 1.0)
    rot = m.stoff("Mantel", MANTEL, 0.85)

    # Mantel vom Gürtel bis unter das Knie, vorn ein schmaler Spalt mit Pelz.
    unten = m.knie.z - 0.14
    hoehen = [gz + 0.01 - (gz + 0.01 - unten) * i / 12 for i in range(13)]
    alles = np.vstack([m.rumpf, figur.punkte(teil(teile, "pants")), figur.punkte(teil(teile, "boots"))])
    mantel, ringe = figur.huelle(alles, (huefte.x, huefte.y), hoehen,
                                 [0.016 + 0.17 * (i / 12) ** 1.3 for i in range(13)],
                                 segmente=64, luecke=8, ringe_zurueck=True)
    figur.dicke(mantel, 0.008)
    steife.append(figur.setze(mantel, rot))
    links, rechts, saum = figur.kanten(ringe)
    for linie, breite in ((links, 0.026), (rechts, 0.026), (saum, 0.034)):
        rand = figur.rohr([p + (p - Vector((huefte.x, huefte.y, p.z))).normalized() * 0.01 for p in linie], breite, 8)
        steife.append(figur.setze(rand, pelz))

    # Pelzleiste vorn am Oberkörper vom Kragen bis zum Gürtel.
    leiste = [Vector((brust.x, m.vorn(z, brust.x) - 0.02, z)) for z in map(float, np.linspace(hu - 0.03, gz, 12))]
    weiche.append(figur.setze(figur.rohr(leiste, 0.026, 8), pelz))

    # Pelzkragen und Kapuze hinten.
    kragen = figur.huelle(m.vr, (hals.x, hals.y), [hu - 0.05, hu - 0.025, hu, hu + 0.02],
                          [0.03, 0.05, 0.05, 0.03], max_radius=0.2)
    figur.dicke(kragen, 0.02)
    weiche.append(figur.setze(kragen, pelz))
    kapuze = figur.kugel(0.1, 16, 10)
    figur.verforme(kapuze, lambda v: Vector((v.x * 1.3, v.y * 0.6, v.z * 1.0 - 0.45 * max(-v.z, 0))))
    weiche.append(figur.setze(kapuze, rot, Vector((hals.x, m.hinten(hu - 0.06) + 0.05, hu - 0.07))))

    # Pelzaufschläge an den Handgelenken.
    for seite in ("l", "r"):
        kopf, spitze = figur.knochen(rig, "lowerarm_" + seite)
        achse = (spitze - kopf).normalized()
        weiche.append(figur.setze(ring_um(spitze - achse * 0.05, achse, 0.052, 0.026), pelz))

    # Gürtel mit Schnalle und herabhängendem Ende, Tasche rechts.
    guertel = figur.huelle(m.rumpf, (huefte.x, huefte.y), [gz - 0.024, gz + 0.024], 0.03)
    figur.dicke(guertel, 0.008)
    weiche.append(figur.setze(guertel, m.stoff("Leder", LEDER, 0.7)))
    weiche.append(figur.setze(figur.quader(0.06, 0.014, 0.05), m.stoff("Messing", MESSING, 0.4),
                              Vector((huefte.x, m.vorn(gz, huefte.x) - 0.04, gz))))
    weiche.append(figur.setze(figur.quader(0.03, 0.01, 0.16), m.stoff("Leder", LEDER, 0.7),
                              Vector((huefte.x + 0.06, m.vorn(gz - 0.09) - 0.045, gz - 0.09))))
    rechts_x = m.aussen(gz, -1)
    weiche.append(figur.setze(figur.quader(0.05, 0.12, 0.11), m.stoff("Leder", LEDER, 0.7),
                              Vector((rechts_x - 0.035, huefte.y - 0.05, gz - 0.08))))

    # Sack auf dem Rücken: unten bauchig, oben zusammengerafft und gebunden,
    # der Hals zeigt zur linken Schulter.
    ruecken = m.hinten(hu - 0.25)
    sack_mitte = Vector((brust.x + 0.08, ruecken + 0.2, hu - 0.27))
    sack = figur.kugel(0.2, 24, 16)

    def bauchig(v):
        unten = max(-v.z, 0.0) / 0.2
        oben = max(v.z, 0.0) / 0.2
        breite = 1.0 + 0.3 * unten - 0.45 * oben * oben
        beule = 1.0 + 0.06 * math.sin(7 * math.atan2(v.y, v.x)) * (1 - oben)
        return Vector((v.x * breite * beule, v.y * 0.8 * breite * beule, v.z * 1.25))
    figur.verforme(sack, bauchig)
    leinen = m.stoff("Sackleinen", SACKLEINEN, 1.0)
    starre_ruecken.append(figur.setze(sack, leinen, sack_mitte, (0, -10, 0)))
    schulter = figur.knochen(rig, "upperarm_l")[0]
    hals_pfad = [sack_mitte + Vector((0.0, -0.01, 0.22)), sack_mitte + Vector((0.02, -0.03, 0.29)),
                 Vector((schulter.x - 0.07, ruecken + 0.08, hu - 0.06))]
    starre_ruecken.append(figur.setze(figur.rohr(hals_pfad, [0.07, 0.045, 0.06], 12), leinen))
    knoten = figur.rohr([sack_mitte + Vector((0.07 * math.cos(w), 0.07 * math.sin(w) - 0.01, 0.25))
                         for w in np.linspace(0, 2 * math.pi, 17)], 0.012, 6)
    starre_ruecken.append(figur.setze(knoten, m.stoff("Kordel", (0.55, 0.42, 0.25), 0.9)))

    # Bart, Schnurrbart, Brille.
    nase, mund, kinn = figur.gesicht(m)
    weiss = m.stoff("Bart", WEISS, 1.0)
    # Voller Bart: von den Wangen bis auf die Brust, unten schmaler.
    bart = figur.kugel(1.0, 24, 16)
    figur.verforme(bart, lambda v: Vector((v.x * 0.105 * (1 - 0.3 * max(-v.z, 0)),
                                             v.y * 0.075,
                                             v.z * (0.19 if v.z < 0 else 0.085))))
    starre_kopf.append(figur.setze(bart, weiss, Vector((kinn.x, kinn.y + 0.045, kinn.z + 0.0))))
    for seite in (1, -1):
        wange = figur.kugel(1.0, 14, 10)
        figur.verforme(wange, lambda v: Vector((v.x * 0.035, v.y * 0.045, v.z * 0.07)))
        starre_kopf.append(figur.setze(wange, weiss, Vector((kinn.x + seite * 0.065, kinn.y + 0.07, mund.z))))
    for seite in (1, -1):
        pfad = [mund + Vector((seite * 0.004, -0.008, 0.014)),
                mund + Vector((seite * 0.022, -0.006, 0.008)),
                mund + Vector((seite * 0.04, 0.0, -0.01)),
                mund + Vector((seite * 0.048, 0.008, -0.03))]
        starre_kopf.append(figur.setze(figur.rohr(pfad, [0.009, 0.011, 0.009, 0.004], 8), weiss))
    auge_z = nase.z + 0.035
    kopf = m.vk[(np.abs(m.vk[:, 2] - auge_z) < 0.006)]
    gold = m.stoff("Brille", BRILLE, 0.3)
    glaeser = []
    for seite in (1, -1):
        x = nase.x + seite * 0.032
        nah = kopf[np.abs(kopf[:, 0] - x) < 0.008]
        y = nah[:, 1].min() - 0.012 if len(nah) else nase.y + 0.02
        mitte = Vector((x, y, auge_z))
        glaeser.append(mitte)
        starre_kopf.append(figur.setze(ring_um(mitte, Vector((0, 1, 0)), 0.017, 0.0018, 20), gold, glaetten=False))
        buegel = [mitte + Vector((seite * 0.017, 0, 0)), mitte + Vector((seite * 0.055, 0.05, 0.002)),
                  mitte + Vector((seite * 0.062, 0.1, 0.0))]
        starre_kopf.append(figur.setze(figur.rohr(buegel, 0.0016, 4), gold, glaetten=False))
    steg = [glaeser[1] + Vector((0.017, 0, 0)), (glaeser[0] + glaeser[1]) / 2 + Vector((0, -0.004, 0.004)),
            glaeser[0] + Vector((-0.017, 0, 0))]
    starre_kopf.append(figur.setze(figur.rohr(steg, 0.0016, 4), gold, glaetten=False))

    # Zipfelmütze mit Pelzrand und Bommel, Zipfel fällt nach links.
    mitte, rx, ry = m.schaedel()
    rx += 0.025
    ry += 0.022
    boden = m.scheitel - 0.07
    kuppel = figur.kugel(1.0, 24, 12)
    figur.verforme(kuppel, lambda v: Vector((v.x * rx, v.y * ry, max(v.z, 0.0) * 0.12)))
    starre_kopf.append(figur.setze(kuppel, rot, Vector((mitte.x, mitte.y, boden))))
    rand = figur.kegelstumpf(1.0, 1.0, 0.05, 28)
    figur.verforme(rand, lambda v: Vector((v.x * (rx + 0.018), v.y * (ry + 0.018), v.z)))
    starre_kopf.append(figur.setze(rand, pelz, Vector((mitte.x, mitte.y, boden - 0.02))))
    p0 = Vector((mitte.x + 0.01, mitte.y + 0.02, boden + 0.11))
    p1 = Vector((mitte.x + 0.09, mitte.y + 0.08, boden + 0.15))
    p2 = Vector((mitte.x + rx + 0.05, mitte.y + 0.07, boden - 0.02))
    pfad = [(1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t * t * p2 for t in map(float, np.linspace(0, 1, 12))]
    radien = [0.055 * (1 - t) + 0.016 * t for t in np.linspace(0, 1, 12)]
    starre_kopf.append(figur.setze(figur.rohr(pfad, radien, 12), rot))
    bommel = figur.kugel(0.04, 12, 8)
    starre_kopf.append(figur.setze(bommel, pelz, pfad[-1] + Vector((0.006, 0, -0.035))))

    for obj in weiche:
        figur.weich(obj, rig, koerper)
    for obj in steife:
        figur.weich(obj, rig, koerper, steif_ab=gz - 0.06, staerke=0.35)
    figur.vereine(weiche + steife, "Weihnachtsmann.zubehoer_weich")
    for obj in starre_kopf:
        figur.starr(obj, rig, "head")
    for obj in starre_ruecken:
        figur.starr(obj, rig, "spine_03")
    figur.vereine(starre_kopf + starre_ruecken, "Weihnachtsmann.zubehoer_starr")


def main():
    figur.leere_szene()
    rig, teile = mensch()
    faerben(teile)
    zubehoer(rig, teile)
    figur.exportiere(rig, ZIEL)


if __name__ == "__main__":
    main()
