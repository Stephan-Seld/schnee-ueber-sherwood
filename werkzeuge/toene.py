"""Erzeugt alle Geräusche und die Musik des Spiels aus Code.

Aufruf aus dem Repo-Ordner (braucht numpy und ffmpeg mit libmp3lame):
    python3 werkzeuge/toene.py

Geräusche landen als WAV in toene/, die Musik als MP3 in toene/musik/.
Alles ist mit festem Zufallskeim erzeugt, ein neuer Lauf ergibt dieselben
Dateien. Die Melodien sind alte, gemeinfreie Volks- und Weihnachtslieder;
gespielt werden sie von den einfachen Instrumenten unten.
"""

import os
import subprocess
import tempfile
import wave

import numpy as np

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZIEL = os.path.join(REPO, "toene")
R = 44100
zufall = np.random.default_rng(1224)


# --- Grundlagen ------------------------------------------------------------

def sek(s):
    return np.arange(int(R * s)) / R


def leer(s):
    return np.zeros(int(R * s))


def rauschen(s):
    return zufall.standard_normal(int(R * s))


def faltung(x, k):
    n = len(x) + len(k) - 1
    groesse = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(x, groesse) * np.fft.rfft(k, groesse), groesse)[:n]


def tiefpass(x, grenze):
    """Glättet mit einem kurzen Fenster; `grenze` in Hz."""
    breite = max(1, int(R / grenze / 2))
    k = np.hanning(breite * 2 + 1)
    return faltung(x, k / k.sum())[breite:breite + len(x)]


def hochpass(x, grenze):
    return x - tiefpass(x, grenze)


def abklingen(n, staerke):
    return np.exp(-np.linspace(0, staerke, n))


def einblenden(x, s):
    n = min(len(x), int(R * s))
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    return x


def ausblenden(x, s):
    n = min(len(x), int(R * s))
    x = x.copy()
    x[-n:] *= np.linspace(1, 0, n)
    return x


def lege(ziel, x, ab, laut=1.0):
    a = int(ab * R)
    if a >= len(ziel):
        return
    stueck = x[:len(ziel) - a]
    ziel[a:a + len(stueck)] += stueck * laut


def hall(x, laenge=1.6, anteil=0.25):
    n = int(R * laenge)
    antwort = tiefpass(zufall.standard_normal(n), 5000) * abklingen(n, 7)
    antwort[0] = 0
    nass = faltung(x, antwort)
    nass /= max(1e-9, np.abs(nass).max())
    trocken = np.concatenate([x, np.zeros(len(nass) - len(x))])
    return trocken + nass * anteil * np.abs(x).max() * 2.0


def schleife(x, ueberblendung):
    """Macht aus x eine nahtlose Schleife: Das Ende wird über den Anfang geblendet."""
    n = int(R * ueberblendung)
    kopf, rumpf, schwanz = x[:n], x[n:-n], x[-n:]
    rampe = np.linspace(0, 1, n)
    return np.concatenate([kopf * rampe + schwanz * (1 - rampe), rumpf])


def ton(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def speichere(name, x, laut=0.85):
    x = np.asarray(x, dtype=np.float64)
    x = x / max(1e-9, np.abs(x).max()) * laut
    os.makedirs(os.path.dirname(name), exist_ok=True)
    with wave.open(name, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


def geraeusch(name, x, laut=0.85):
    speichere(os.path.join(ZIEL, name + ".wav"), x, laut)


def musikstueck(name, x):
    with tempfile.TemporaryDirectory() as ordner:
        roh = os.path.join(ordner, "roh.wav")
        speichere(roh, x, 0.8)
        ziel = os.path.join(ZIEL, "musik", name + ".mp3")
        os.makedirs(os.path.dirname(ziel), exist_ok=True)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", roh, "-c:a", "libmp3lame",
                        "-q:a", "4", ziel], check=True)


# --- Instrumente -----------------------------------------------------------

def gezupft(f, dauer, daempfung=0.996, hell=0.5):
    """Gezupfte Saite (Karplus-Strong), blockweise je Schwingung gerechnet."""
    p = max(2, int(round(R / f)))
    n = int(R * dauer)
    anregung = zufall.uniform(-1, 1, p)
    puffer = hell * anregung + (1 - hell) * tiefpass(anregung, 1500)
    bloecke = []
    for _ in range(n // p + 1):
        bloecke.append(puffer)
        puffer = daempfung * 0.5 * (puffer + np.roll(puffer, -1))
    return np.concatenate(bloecke)[:n]


def laute(f, dauer):
    x = gezupft(f, dauer + 0.6, 0.9975, 0.55)
    x += 0.3 * gezupft(f * 2.003, dauer + 0.6, 0.995, 0.4)
    return einblenden(x, 0.002) * abklingen(len(x), 3.5)


def zupfbass(f, dauer):
    x = gezupft(f, dauer + 0.4, 0.994, 0.25)
    return x * abklingen(len(x), 4)


def floete(f, dauer):
    t = sek(dauer + 0.15)
    vibrato = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t * 2.5)
    phase = 2 * np.pi * f * np.cumsum(vibrato) / R
    x = np.sin(phase) + 0.22 * np.sin(2 * phase) + 0.07 * np.sin(3 * phase)
    x += tiefpass(zufall.standard_normal(len(t)), 3000) * 0.05
    huelle = np.minimum(1, t / 0.05) * np.clip((dauer + 0.15 - t) / 0.15, 0, 1)
    return x * huelle


def glocke(f, dauer, helligkeit=2.2, abfall=4.5):
    t = sek(dauer)
    x = np.sin(2 * np.pi * f * t + helligkeit * np.exp(-t * 3) * np.sin(2 * np.pi * f * 3.5 * t))
    return x * np.exp(-t * abfall) * np.minimum(1, t / 0.002)


def spieluhr(f, dauer):
    return glocke(f * 2, dauer + 1.2, 1.4, 3.2) * 0.6 + glocke(f, dauer + 1.2, 0.8, 2.6) * 0.5


def streicher(f, dauer):
    """Weiche Fläche aus leicht verstimmten Teiltönen."""
    t = sek(dauer + 0.8)
    x = np.zeros(len(t))
    for verstimmt in (0.997, 1.0, 1.003):
        for teil, laut in ((1, 1.0), (2, 0.35), (3, 0.15), (4, 0.07)):
            x += laut * np.sin(2 * np.pi * f * verstimmt * teil * t)
    huelle = np.minimum(1, t / 0.35) * np.clip((dauer + 0.8 - t) / 0.8, 0, 1)
    return x * huelle / 3


def pauke(dauer=0.6):
    t = sek(dauer)
    f = 70 * np.exp(-t * 6) + 48
    x = np.sin(2 * np.pi * np.cumsum(f) / R) * abklingen(len(t), 9)
    return x + tiefpass(zufall.standard_normal(len(t)), 600) * abklingen(len(t), 30) * 0.3


def spiele(noten, schlag, instrument, laut=1.0, ab=0.0, laenge=None):
    """noten: Liste aus (Note oder None, Dauer in Schlägen)."""
    gesamt = sum(d for _, d in noten) * schlag
    y = leer((laenge or gesamt) + 3.0)
    pos = ab
    for note, dauer in noten:
        if note is not None:
            lege(y, instrument(ton(note), dauer * schlag), pos, laut)
        pos += dauer * schlag
    return y


def mische(laenge, *spuren):
    y = leer(laenge + 3.0)
    for s in spuren:
        n = min(len(y), len(s))
        y[:n] += s[:n]
    return y


def als_schleife(x, laenge):
    """Kürzt auf `laenge` und legt den Nachklang über den Anfang."""
    n = int(R * laenge)
    y = x[:n].copy()
    rest = x[n:]
    y[:len(rest)] += rest[:n]
    return y


# --- Noten ----------------------------------------------------------------

C3, D3, E3, F3, G3, A3, B3 = 48, 50, 52, 53, 55, 57, 59
C4, D4, E4, F4, Fis4, G4, Gis4, A4, B4 = 60, 62, 64, 65, 66, 67, 68, 69, 71
C5, D5, E5, F5, Fis5, G5, A5 = 72, 74, 76, 77, 78, 79, 81


def greensleeves():
    """Greensleeves (England, 16. Jh.), a-Moll im 6/8-Takt. Ein Schlag = Achtel."""
    strophe = [(A4, 1), (C5, 2), (D5, 1), (E5, 1.5), (F5, 0.5), (E5, 1), (D5, 2), (B4, 1), (G4, 1.5), (A4, 0.5), (B4, 1),
               (C5, 2), (A4, 1), (A4, 1.5), (Gis4, 0.5), (A4, 1), (B4, 2), (Gis4, 1), (E4, 2), (A4, 1),
               (C5, 2), (D5, 1), (E5, 1.5), (F5, 0.5), (E5, 1), (D5, 2), (B4, 1), (G4, 1.5), (A4, 0.5), (B4, 1),
               (C5, 1.5), (B4, 0.5), (A4, 1), (Gis4, 1.5), (Fis4, 0.5), (Gis4, 1), (A4, 3), (A4, 3)]
    kehrreim = [(G5, 3), (G5, 1.5), (Fis5, 0.5), (E5, 1), (D5, 2), (B4, 1), (G4, 1.5), (A4, 0.5), (B4, 1),
                (C5, 2), (A4, 1), (A4, 1.5), (Gis4, 0.5), (A4, 1), (B4, 2), (Gis4, 1), (E4, 2), (None, 1),
                (G5, 3), (G5, 1.5), (Fis5, 0.5), (E5, 1), (D5, 2), (B4, 1), (G4, 1.5), (A4, 0.5), (B4, 1),
                (C5, 1.5), (B4, 0.5), (A4, 1), (Gis4, 1.5), (Fis4, 0.5), (Gis4, 1), (A4, 3), (A4, 2)]
    # Ein Akkord je Takt (6 Achtel). Die Strophe beginnt mit einer Achtel
    # Auftakt; der Kehrreim endet eine Achtel früher, dort liegt der
    # Auftakt der nächsten Strophe.
    akkorde_strophe = ["Am", "G", "Am", "E", "Am", "G", "AmE", "Am"]
    akkorde_kehrreim = ["C", "G", "Am", "E", "C", "G", "AmE", "Am"]
    return strophe, kehrreim, akkorde_strophe, akkorde_kehrreim


AKKORDE = {"Am": (A3 - 12, E3, A3, C4), "G": (G3 - 12, D3, G3, B3), "E": (E3 - 12, B3 - 12, E3, Gis4 - 12),
           "C": (C3, G3 - 12, C4 - 12, E3), "F": (F3 - 12, C3, F3, A3), "Dm": (D3 - 12, A3 - 12, D3, F3)}


def zupfmuster(akkorde, schlag, auftakt=1.0):
    """Gezupfte Begleitung: je Takt Grundton, dann die Akkordtöne als Achtel."""
    y = leer(len(akkorde) * 6 * schlag + auftakt * schlag + 3)
    pos = auftakt * schlag
    for name in akkorde:
        teile = [name] if len(name) <= 2 or name in AKKORDE else [name[:2], name[2:]]
        for k, teil in enumerate(teile):
            bass, a, b, c = AKKORDE[teil]
            schritte = 6 // len(teile)
            folge = [bass, a, b, c, b, a][:schritte] if len(teile) == 1 else [bass, b, c][:schritte]
            for j, note in enumerate(folge):
                instrument = zupfbass if j == 0 else laute
                lege(y, instrument(ton(note + 12), schlag * 1.5), pos + (k * schritte + j) * schlag,
                     0.9 if j == 0 else 0.45)
        pos += 6 * schlag
    return y


def musik_wald():
    strophe, kehrreim, ak_s, ak_k = greensleeves()
    schlag = 0.27
    teil = strophe + kehrreim
    laenge_teil = sum(d for _, d in teil) * schlag
    melodie1 = spiele(teil, schlag, floete, 0.7)
    melodie2 = spiele([(n + 12 if n else None, d) for n, d in teil], schlag, laute, 0.55)
    begleitung = zupfmuster(ak_s + ak_k, schlag)
    gesamt = 2 * laenge_teil
    y = mische(gesamt, melodie1, begleitung * 0.8)
    zweite = mische(laenge_teil, melodie2, begleitung * 0.8, spiele(teil, schlag, floete, 0.25))
    lege(y, zweite, laenge_teil)
    return als_schleife(hall(y, 1.8, 0.22), gesamt)


def musik_burg():
    """Leise Schleichmusik: gezupfter Bass in d-Moll, Pauke wie Herzklopfen."""
    schlag = 0.32
    bass_takte = [(D3, A3, F3, A3), (D3, A3, F3, A3), (C3, G3, E3, G3), (A3 - 12, E3, A3 - 12 + 4, E3)] * 4
    y = leer(len(bass_takte) * 4 * schlag + 3)
    for i, takt in enumerate(bass_takte):
        for j, note in enumerate(takt):
            lege(y, zupfbass(ton(note), schlag), (i * 4 + j) * schlag, 0.8 if j == 0 else 0.45)
        lege(y, pauke(), i * 4 * schlag, 0.5)
    motiv = [(D5, 1), (None, 1), (F5, 1), (E5, 1), (D5, 2), (None, 6), (A4, 1), (None, 1), (C5, 1), (B4 - 1, 1), (A4, 2), (None, 6)]
    gesamt = len(bass_takte) * 4 * schlag
    lege(y, spiele(motiv, schlag, floete, 0.35), 8 * 4 * schlag)
    lege(y, spiele([(n + 12 if n else None, d) for n, d in motiv], schlag, spieluhr, 0.15), 12 * 4 * schlag)
    return als_schleife(hall(y, 1.4, 0.2), gesamt)


def morgen_kommt():
    """Morgen kommt der Weihnachtsmann (Melodie aus Frankreich, 18. Jh.), C-Dur, ein Schlag = Viertel."""
    a = [(C5, 1), (C5, 1), (G5, 1), (G5, 1), (A5, 1), (A5, 1), (G5, 2), (F5, 1), (F5, 1), (E5, 1), (E5, 1), (D5, 1), (D5, 1), (C5, 2)]
    b = [(G5, 1), (G5, 1), (F5, 1), (F5, 1), (E5, 1), (E5, 1), (D5, 2)]
    akkorde = ["C", "F", "C", "C", "F", "C", "G", "C",
               "C", "F", "C", "G", "C", "F", "C", "G",
               "C", "F", "C", "C", "F", "C", "G", "C"]
    return a + b + b + a, akkorde


def musik_heiligabend():
    melodie, akkorde = morgen_kommt()
    schlag = 0.42
    laenge = sum(d for _, d in melodie) * schlag
    y = leer(2 * laenge + 3)
    for runde in range(2):
        start = runde * laenge
        lege(y, spiele(melodie, schlag, spieluhr, 0.8), start)
        if runde == 1:
            lege(y, spiele([(n - 12, d) for n, d in melodie], schlag, floete, 0.35), start)
        for i, name in enumerate(akkorde):
            bass = AKKORDE[name][0] + 12
            lege(y, zupfbass(ton(bass), schlag * 2), start + i * 2 * schlag, 0.6)
            lege(y, zupfbass(ton(bass + 7), schlag), start + (i * 2 + 1) * schlag, 0.35)
        for k in range(int(laenge / schlag)):
            lege(y, schelle_schlag(0.18 if k % 2 == 0 else 0.1), start + k * schlag)
    return als_schleife(hall(y, 2.0, 0.25), 2 * laenge)


def stille_nacht():
    """Stille Nacht (Franz Xaver Gruber, 1818), C-Dur im 6/8-Takt. Ein Schlag = Achtel."""
    melodie = [(G4, 3), (A4, 1), (G4, 2), (E4, 6), (G4, 3), (A4, 1), (G4, 2), (E4, 6),
               (D5, 4), (D5, 2), (B4, 6), (C5, 4), (C5, 2), (G4, 6),
               (A4, 4), (A4, 2), (C5, 3), (B4, 1), (A4, 2), (G4, 3), (A4, 1), (G4, 2), (E4, 6),
               (A4, 4), (A4, 2), (C5, 3), (B4, 1), (A4, 2), (G4, 3), (A4, 1), (G4, 2), (E4, 6),
               (D5, 4), (D5, 2), (F5, 3), (D5, 1), (B4, 2), (C5, 6), (E5, 6),
               (C5, 3), (G4, 1), (E4, 2), (G4, 3), (F4, 1), (D4, 2), (C4, 12)]
    akkorde = ["C", "C", "C", "C", "G", "G", "C", "C", "F", "F", "C", "C",
               "F", "F", "C", "C", "G", "G", "C", "C", "C", "G", "C", "C"]
    return melodie, akkorde


def musik_ende():
    melodie, akkorde = stille_nacht()
    schlag = 0.34
    laenge = sum(d for _, d in melodie) * schlag
    y = leer(laenge + 4)
    lege(y, spiele([(n + 12, d) for n, d in melodie], schlag, spieluhr, 0.7), 0)
    lege(y, spiele(melodie, schlag, floete, 0.3), 0)
    for i, name in enumerate(akkorde):
        teile = [name] if name in AKKORDE else [name[0], name[1]]
        for k, teil in enumerate(teile):
            dauer = 6 / len(teile)
            bass, a, b, c = AKKORDE[teil]
            for note in (bass + 12, b + 12, c + 12):
                lege(y, streicher(ton(note), dauer * schlag), (i * 6 + k * dauer) * schlag, 0.18)
    return als_schleife(hall(y, 2.4, 0.3), laenge + 1.5)


# --- Geräusche --------------------------------------------------------------

def schritt():
    n = int(R * 0.2)
    knirschen = zufall.standard_normal(n) * (zufall.random(n) < 0.3)
    knirschen = tiefpass(hochpass(knirschen, 600), 5000)
    huelle = abklingen(n, 7) * np.minimum(1, np.linspace(0, 10, n))
    dumpf = tiefpass(zufall.standard_normal(n), 300) * abklingen(n, 14) * 2
    return knirschen * huelle + dumpf


def bogen_ziehen():
    n = int(R * 0.5)
    t = sek(0.5)
    reiben = tiefpass(zufall.standard_normal(n), 900) * 0.4
    knarren = np.sin(2 * np.pi * (85 + 25 * t) * t + 2 * np.sin(2 * np.pi * 9 * t)) * 0.25
    return (reiben + knarren) * np.linspace(0.2, 1, n) * np.clip((0.5 - t) / 0.05, 0, 1)


def bogen_los():
    sehne = gezupft(98, 0.45, 0.982, 0.85) * abklingen(int(R * 0.45), 7)
    n = int(R * 0.4)
    zischen = hochpass(zufall.standard_normal(n), 1500) * np.sin(np.linspace(0, np.pi, n)) ** 2 * 0.35
    y = leer(0.5)
    lege(y, sehne, 0)
    lege(y, zischen, 0.03)
    return y


def treffer_holz():
    n = int(R * 0.3)
    t = sek(0.3)
    tock = (np.sin(2 * np.pi * 190 * t) + 0.6 * np.sin(2 * np.pi * 430 * t) + 0.3 * np.sin(2 * np.pi * 870 * t)) * abklingen(n, 20)
    return tock + tiefpass(zufall.standard_normal(n), 3000) * abklingen(n, 40) * 0.8


def plopp():
    t = sek(0.25)
    f = 900 * np.exp(-t * 25) + 260
    x = np.sin(2 * np.pi * np.cumsum(f) / R) * abklingen(len(t), 14)
    return x + tiefpass(zufall.standard_normal(len(t)), 2500) * abklingen(len(t), 60) * 0.5


def plumps():
    t = sek(0.6)
    f = 90 * np.exp(-t * 8) + 45
    dumpf = np.sin(2 * np.pi * np.cumsum(f) / R) * abklingen(len(t), 8)
    rascheln = tiefpass(zufall.standard_normal(len(t)), 1800) * abklingen(len(t), 10) * 0.5
    return dumpf + rascheln


def formen():
    y = leer(0.45)
    for ab in (0.0, 0.14, 0.27):
        lege(y, schritt() * 0.6, ab)
    return y


def wurf():
    n = int(R * 0.3)
    return tiefpass(zufall.standard_normal(n), 1400) * np.sin(np.linspace(0, np.pi, n)) ** 3


def puff():
    t = sek(0.35)
    x = tiefpass(zufall.standard_normal(len(t)), 1200) * abklingen(len(t), 12)
    x += np.sin(2 * np.pi * 75 * t) * abklingen(len(t), 22) * 0.7
    x += tiefpass(hochpass(zufall.standard_normal(len(t)) * (zufall.random(len(t)) < 0.2), 800), 4000) * abklingen(len(t), 9) * 0.4
    return x


def holz():
    y = leer(0.35)
    for ab, f in ((0.0, 520), (0.11, 610)):
        t = sek(0.15)
        klack = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.7 * t)) * abklingen(len(t), 30)
        lege(y, klack + hochpass(zufall.standard_normal(len(t)), 2000) * abklingen(len(t), 60) * 0.4, ab)
    return y


def feuer_an():
    n = int(R * 0.9)
    t = sek(0.9)
    wusch = tiefpass(zufall.standard_normal(n), 500 + 1500 * np.mean(t)) * np.minimum(1, t / 0.12) * abklingen(n, 4)
    return wusch + knistern(0.9) * 0.5


def knistern(dauer):
    n = int(R * dauer)
    y = np.zeros(n)
    for _ in range(int(dauer * 10)):
        laenge = int(zufall.integers(150, 1200))
        i = int(zufall.integers(0, n - laenge))
        y[i:i + laenge] += hochpass(zufall.standard_normal(laenge), 1200) * abklingen(laenge, 8) * zufall.uniform(0.2, 1.0)
    return y


def feuer():
    dauer = 6.0
    x = tiefpass(zufall.standard_normal(int(R * dauer)), 250) * 1.2 + knistern(dauer)
    return schleife(x, 0.8)


def pusten():
    n = int(R * 1.1)
    t = sek(1.1)
    flackern = 1 + 0.3 * np.sin(2 * np.pi * 13 * t) * np.sin(2 * np.pi * 3 * t)
    fauchen = tiefpass(zufall.standard_normal(n), 900) * flackern
    luft = hochpass(zufall.standard_normal(n), 2500) * 0.25
    huelle = np.minimum(1, t / 0.15) * np.clip((1.1 - t) / 0.4, 0, 1)
    return (fauchen + luft) * huelle


def zischen():
    n = int(R * 1.3)
    t = sek(1.3)
    zisch = hochpass(zufall.standard_normal(n), 3000) * np.minimum(1, t / 0.05) * abklingen(n, 3)
    blubbern = np.zeros(n)
    for _ in range(14):
        i = int(zufall.integers(0, n - 3000))
        tt = sek(0.05)
        f = zufall.uniform(500, 1100)
        blubbern[i:i + len(tt)] += np.sin(2 * np.pi * f * tt * (1 + tt * 8)) * abklingen(len(tt), 6) * 0.25
    return zisch + blubbern


def rutschen():
    y = leer(1.0)
    n = int(R * 0.45)
    rutsch = tiefpass(hochpass(zufall.standard_normal(n), 300), 2500) * np.sin(np.linspace(0, np.pi, n)) ** 1.5
    lege(y, rutsch, 0)
    lege(y, plumps(), 0.4)
    lege(y, puff() * 0.6, 0.42)
    return y


def schelle_schlag(laut=0.2):
    y = leer(0.4)
    for f in (2600, 3150, 3700):
        lege(y, glocke(f * (1 + 0.015 * zufall.standard_normal()), 0.35, 2.2, 9), zufall.uniform(0, 0.012),
             laut * zufall.uniform(0.6, 1.0))
    return y


def schellen():
    dauer = 4.0
    y = leer(dauer + 0.5)
    ab = 0.0
    while ab < dauer:
        lege(y, schelle_schlag(1.0), ab)
        ab += 0.17 + zufall.uniform(-0.02, 0.02)
    return schleife(y, 0.5)


def geschenk():
    y = leer(1.6)
    for i in range(5):
        lege(y, plumps() * (0.5 - i * 0.07), i * 0.12)
    lege(y, glocke(ton(84), 1.2, 1.2, 3) + glocke(ton(91), 1.2, 1.2, 3) * 0.6, 0.65, 0.8)
    return y


def klick():
    t = sek(0.08)
    return (np.sin(2 * np.pi * 1300 * t) + 0.4 * np.sin(2 * np.pi * 2900 * t)) * abklingen(len(t), 40)


def geschafft():
    y = leer(2.6)
    for i, (note, ab) in enumerate([(72, 0.0), (76, 0.14), (79, 0.28), (84, 0.46)]):
        dauer = 1.8 if i == 3 else 0.6
        lege(y, glocke(ton(note), dauer + 0.4, 1.4, 3.5), ab)
        lege(y, laute(ton(note - 12), dauer), ab, 0.7)
    return hall(y, 1.2, 0.2)


def wind():
    dauer = 12.0
    n = int(R * dauer)
    t = sek(dauer)
    boeen = 0.6 + 0.4 * np.sin(2 * np.pi * t / 6.0) * np.sin(2 * np.pi * t / 2.3 + 1.0)
    x = tiefpass(zufall.standard_normal(n), 500) * boeen
    x += hochpass(tiefpass(zufall.standard_normal(n), 1500), 700) * boeen ** 2 * 0.3
    return schleife(x, 2.0)


def main():
    for i in range(1, 5):
        geraeusch("schritt_%d" % i, schritt())
    for name, erzeuge in [("bogen_ziehen", bogen_ziehen), ("bogen_los", bogen_los), ("treffer_holz", treffer_holz),
                          ("plopp", plopp), ("plumps", plumps), ("formen", formen), ("wurf", wurf), ("puff", puff),
                          ("holz", holz), ("feuer_an", feuer_an), ("feuer", feuer), ("pusten", pusten),
                          ("zischen", zischen), ("rutschen", rutschen), ("schellen", schellen),
                          ("geschenk", geschenk), ("klick", klick), ("geschafft", geschafft), ("wind", wind)]:
        geraeusch(name, erzeuge())
    musikstueck("wald", musik_wald())
    musikstueck("burg", musik_burg())
    musikstueck("heiligabend", musik_heiligabend())
    musikstueck("ende", musik_ende())
    print("fertig")


if __name__ == "__main__":
    main()
