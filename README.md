# Schnee über Sherwood

Ein kleines 3D-Abenteuer für Kinder der 2. Klasse: Robin Hoods Bande und
der junge Drache Funke holen dem Weihnachtsmann die Geschenke zurück, die
der Sheriff von Nottingham gestohlen hat.

Ziel: iPad, Android-Tablets und Laptops (Windows, macOS). Offline, ohne
Konto, ohne Werbung, ohne Datensammlung. Das Konzept steht in
[docs/konzept.md](docs/konzept.md).

## Stand

Grundgerüst: ein verschneiter Wald mit Platzhalter-Bäumen, eine
Platzhalter-Figur, die dorthin läuft, wo man tippt (und sich den Weg um die
Bäume selbst sucht), Schneefall und eine Kamera, die von selbst folgt.
Auf dem Laptop geht auch WASD, die Pfeiltasten oder ein Gamepad.

## Werkzeuge

- [Godot 4.8](https://godotengine.org) (`brew install --cask godot`),
  Renderer „Mobile“ auf allen Geräten
- Export-Vorlagen 4.8 unter
  `~/Library/Application Support/Godot/export_templates/4.8.stable/`
- Android: SDK mit `build-tools;36.1.0`, Java 21; Godot findet beides selbst
  und legt den Test-Signaturschlüssel selbst an

## Starten und bauen

```sh
godot --path . -e                 # Editor öffnen
godot --path .                    # Spiel starten
godot --path . -- --probe         # Selbsttest, Fotos in bau/probe/

godot --headless --path . --export-debug "macOS" "bau/macos/Schnee über Sherwood.app"
godot --headless --path . --export-debug "Android" bau/android/schnee-ueber-sherwood.apk
adb install -r bau/android/schnee-ueber-sherwood.apk
```

Der Selbsttest schickt die Figur quer durch den Wald, macht drei Fotos und
endet mit Exit-Code 0, wenn sie angekommen ist. In gebauten Fassungen landen
die Fotos unter `user://probe/`.

## Ordner

- `szenen/` – Godot-Szenen (`wald.tscn` ist der Start)
- `skripte/` – GDScript
- `docs/` – Konzept und Entscheidungen
- `bau/` – gebaute Fassungen und Probefotos (nicht im Repo)
