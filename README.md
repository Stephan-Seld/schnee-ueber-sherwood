# Schnee über Sherwood

Ein kleines 3D-Abenteuer für Grundschulkinder: Robin Hoods Bande und
der junge Drache Funke holen dem Weihnachtsmann die Geschenke zurück, die
der Sheriff von Nottingham gestohlen hat.

Ziel: vorerst Windows und macOS (Tablets vielleicht später). Offline, ohne
Konto, ohne Werbung, ohne Datensammlung. Das Konzept steht in
[docs/konzept.md](docs/konzept.md).

## Stand

Zu Beginn wählen die Kinder auf einem Startbildschirm im Wald Robin oder
Marian (antippen, dann „Los geht's!“). Danach: ein verschneiter Wald mit Platzhalter-Bäumen und Robin oder
Marian, die dorthin laufen, wo man klickt oder tippt (und sich den Weg um die Bäume selbst suchen),
Schneefall und eine Kamera, die von selbst folgt. Beide stehen, gehen und
joggen mit echten Bewegungen. Dann beginnt Kapitel 1: drei Zielscheiben und drei Äpfel treffen (Robin
mit Pfeil und Bogen, Marian mit Schneebällen), danach kommt der
Weihnachtsmann und erzählt vom Diebstahl. In Kapitel 2 sucht die Bande
Funkes Höhle, sammelt Holz für sein Feuer, und Funke pustet danach Eis aus
dem Weg. In Kapitel 3 lenkt die Bande die Wachen von Burg Nottingham mit
Schneebällen ab und holt die Geschenkesäcke herunter. In Kapitel 4 zieht
Funke in der Heiligen Nacht den Schlitten übers Dorf; Antippen eines
Schornsteins wirft ein Geschenk hinein, und zuletzt bekommt auch der
Sheriff eines. Das Spiel merkt sich, welches Kapitel geschafft ist
(`user://stand.cfg`). Little John, Much und Bruder Tuck stehen auf der
Lichtung und schauen sich nach der Spielfigur um. Auf dem Laptop geht auch WASD, die
Pfeiltasten oder ein Gamepad.

## Werkzeuge

- [Godot 4.8](https://godotengine.org) (`brew install --cask godot`),
  Renderer „Mobile“ auf allen Geräten
- Export-Vorlagen 4.8 unter
  `~/Library/Application Support/Godot/export_templates/4.8.stable/`
- Android (ruht, vorerst nur Windows und macOS): SDK mit
  `build-tools;36.1.0`, Java 21; Godot findet beides selbst und legt den
  Test-Signaturschlüssel selbst an

## Figuren

Jede Figur entsteht per Skript in Blender aus MakeHuman-Bausteinen (MPFB)
und wird als `.glb` nach `figuren/<name>/` exportiert. Vorlage ist das
Figurenblatt in `vorlagen/figurenblaetter/`. Die Bewegungen stammen aus der
Universal Animation Library von Quaternius; Godot überträgt sie beim Import
auf jede Figur (Retargeting auf das Standard-Menschenskelett).

Einmalig einrichten:

1. `brew install --cask blender`
2. MPFB von extensions.blender.org installieren:
   `Blender --background --command extension install-file -r user_default -e mpfb.zip`
3. Die CC0-Pakete `makehuman_system_assets`, `hair01`, `shirts01`, `pants01`,
   `shoes01`, `gloves01` von static.makehumancommunity.org/assets/assetpacks.html
   nach `~/Library/Application Support/Blender/<Version>/extensions/.user/user_default/mpfb/data/`
   entpacken.

Figur neu bauen und ansehen:

```sh
B=/Applications/Blender.app/Contents/MacOS/Blender
$B --background --factory-startup --python werkzeuge/robin.py    # außerdem marian, little_john, much, sheriff, weihnachtsmann, tuck, wache
$B --background --factory-startup --python werkzeuge/vorschau.py -- figuren/robin/robin.glb bau/vorschau/robin
godot --headless --path . --import
```

Funke ist als Drache anders gebaut (`werkzeuge/funke.py`): ohne MakeHuman,
mit eigenem Skelett und eigenen Bewegungen (stehen, laufen, fliegen). Mit
`-- --vorschau` rendert das Skript zusätzlich Momente aus jeder Bewegung nach
`bau/vorschau/funke_*.png`. Er braucht keinen Eintrag in
`import_einrichten.gd`.

Bei einem neuen Menschen: Eintrag in `werkzeuge/import_einrichten.gd`
ergänzen und das Skript einmal laufen lassen
(`godot --headless --path . --script werkzeuge/import_einrichten.gd`).
Es trägt die Knochen-Zuordnung in die Import-Einstellungen ein.

## Starten und bauen

```sh
godot --path . -e                 # Editor öffnen
godot --path .                    # Spiel starten
godot --path . -- --probe         # Selbsttest, Fotos in bau/probe/
godot --path . -- --probe-start   # Selbsttest des Startbildschirms
godot --path . -- --probe-kapitel1 [--figur=marian]  # spielt Kapitel 1 selbst durch
godot --path . -- --probe-kapitel2 [--figur=marian]  # ebenso Kapitel 2, 3 und 4
godot --path . -- --figur=marian  # ohne Startbildschirm, mit Marian (jede Figur geht)

godot --headless --path . --export-debug "macOS" "bau/macos/Schnee über Sherwood.app"
godot --headless --path . --export-debug "Windows" "bau/windows/Schnee über Sherwood.exe"
```

Der Selbsttest schickt die Figur quer durch den Wald, macht Fotos (auch
Nahaufnahmen der Figur) und
endet mit Exit-Code 0, wenn sie angekommen ist. In gebauten Fassungen landen
die Fotos unter `user://probe/`.

## Ordner

- `szenen/` – Godot-Szenen (`wald.tscn` ist der Start)
- `skripte/` – GDScript
- `figuren/` – Figuren (`.glb`), Bewegungen, Knochen-Zuordnungen
- `werkzeuge/` – Blender-Skripte für die Figuren, Import-Einrichtung
- `vorlagen/` – Figurenblätter als Vorlage (von Godot nicht importiert)
- `docs/` – Konzept, Entscheidungen, Prompts, Quellen, Sprechtexte
- `stimmen/` – gefilterte Sprachaufnahmen (`<kennung>.ogg`, siehe docs/sprechtexte.md)
- `bau/` – gebaute Fassungen und Probefotos (nicht im Repo)

## Lizenz

- **Code** (`skripte/`, `szenen/`, `werkzeuge/`, Projektdateien): MIT, siehe
  [LICENSE](LICENSE).
- **Eigene Inhalte** (`docs/`, `vorlagen/`, `figuren/` außer
  `figuren/bewegungen/`, `icon.svg`, später Sprachaufnahmen): Creative
  Commons Namensnennung 4.0 (CC BY 4.0), siehe
  [LICENSE-CC-BY-4.0.txt](LICENSE-CC-BY-4.0.txt).
- **Fremde Inhalte** (MakeHuman-Bausteine in den Figuren, Bewegungen von
  Quaternius): CC0, siehe [docs/quellen.md](docs/quellen.md).
