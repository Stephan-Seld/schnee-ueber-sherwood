# Konzept

## Geschichte

Kurz vor Heiligabend hat der Sheriff von Nottingham dem Weihnachtsmann alle
Geschenke gestohlen. Die Rentiere sind erkältet, der Schlitten steht still.
Robin Hoods Bande will helfen. Im verschneiten Sherwood finden die Kinder
einen jungen Drachen, Funke, der friert. Sie päppeln ihn auf, und am Ende
zieht Funke den Schlitten.

Botschaft: teilen statt stehlen. Am Schluss bekommt auch der Sheriff ein
Geschenk und wird freundlich.

## Figuren

Natürlich gestaltet, wie echte Menschen, leicht weichgezeichnet (keine
fotorealistischen Gesichter). Alle Figuren sind erfunden; Robin Hood ist
Volkssage, die Figuren sehen aber eigenständig aus.

**Die Bande (Kinder und Jugendliche)**

- Robin, etwa 12 – Anführer, bester Bogenschütze
- Marian, etwa 11 – klug, liest Karten, schmiedet Pläne
- Little John, etwa 14 – groß und sanft
- Much, etwa 8 – der Jüngste, so alt wie die Spielenden

Zu Beginn wählen die Kinder, ob sie Robin oder Marian spielen.

**Erwachsene**

- der Sheriff von Nottingham – brummig und schusselig, nicht gruselig
- der Weihnachtsmann
- Bruder Tuck – gutmütiger Koch im Wald
- die Wachen des Sheriffs

**Funke** – ein junger Drache, natürlich gestaltet.

## Kapitel (je 10–15 Minuten)

1. **Sherwood im Schnee** – laufen, Bogenschießen auf Zielscheiben und Äpfel,
   den Weihnachtsmann treffen.
2. **Funkes Höhle** – Holz sammeln, Funkes Feuer wieder entfachen; danach
   läuft Funke mit und schmilzt Eis weg.
3. **Burg Nottingham** – schleichen, Wachen mit Schneebällen ablenken (sie
   plumpsen in den Schnee), Seile durchschießen, damit die Geschenkesäcke
   herunterfallen. Pfeile treffen nie Figuren.
4. **Heiligabend-Flug** – mit Funke und dem Schlitten übers Dorf fliegen und
   Geschenke in Schornsteine werfen.

## Für die Grundschule

- Alles wird vorgelesen; Text nur als Ergänzung.
- Die Kamera führt sich selbst und dreht sich nie.
- Steuerung: tippen, wohin man gehen will, plus eine Aktionstaste.
  Auf dem Laptop zusätzlich Tasten und Gamepad.
- Kein Verlieren, kein Zeitdruck. Wer erwischt wird, fängt kurz vorher
  wieder an. Automatisch speichern.
- Optionale Lernaufgaben: Taler gerecht verteilen, Geschenke zählen
  (Zahlenraum bis 100, Geld).

## Entscheidungen

- **Geräte:** vorerst nur Laptops und Rechner mit Windows und macOS
  (entschieden am 12.12.2026). iPad und Android-Tablets kommen vielleicht
  später; die Steuerung per Tippen bleibt deshalb erhalten.
- **Engine:** Godot 4, ein Renderer („Mobile“) für alle Geräte, Licht
  vorab gebacken. Tauri wurde verworfen, weil natürliche, animierte Figuren
  in Godot deutlich weniger Handarbeit brauchen und nativ schneller laufen.
- **Offline:** kein Konto, kein Internet, kein Chat, keine Werbung, keine
  Datensammlung.
- **Stimmen:** Gesprochen wird nur von zwei Erwachsenen (die Entwicklerin
  bzw. der Entwickler und eine erwachsene Freundin). Kinderfiguren, Drache
  und Erwachsene unterscheiden sich durch feste Filter je Figur
  (Tonhöhe, Klangfarbe, Hall). Ins Repo kommen nur die gefilterten
  Aufnahmen, die Rohaufnahmen bleiben privat. Keine Kinderstimmen.
- **Keine Fotos der Kinder.** Die Idee, dass Kinder Fotos aus der
  Nachbarschaft einbringen, ist verworfen: Kaum ein Kind geht dafür raus.

## Grafik-Werkzeuge

- Menschen: MakeHuman bzw. MPFB in Blender (CC0, Altersregler für Kinder),
  per Skript gebaut (`werkzeuge/`); Kleidung aus CC0-Paketen, nach dem
  Figurenblatt umgefärbt, Zubehör (Hut, Köcher, Umhang …) selbst geformt.
- Bewegungen: Universal Animation Library von Quaternius (CC0), von Godot
  auf alle Figuren übertragen. Kein Mixamo (bräuchte ein Adobe-Konto).
- Landschaft: freie Pakete (Kenney, Quaternius, KayKit; CC0).
- Bilder (Figurenblätter als Vorlage, Bilderbuch-Seiten zwischen den
  Kapiteln, Texturen, Symbole): von Hand in der Gemini-App erzeugt. Zu jedem
  Bild kommt der Prompt ins Repo. Stil selbst beschreiben, keine bekannten
  Studios oder Künstlernamen im Prompt.

## Offen

- Paketname für die Stores (vorläufig `de.openany.sherwood`) – vor der
  ersten Veröffentlichung festlegen, danach nicht mehr änderbar.
- Ob die Kinder im Spiel selbst etwas malen (Kugeln für den Dorfbaum,
  Wunschzettel).
