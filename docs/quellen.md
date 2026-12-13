# Quellen

Alles, was nicht im Projekt selbst entstanden ist. Nur Inhalte unter CC0
(gemeinfrei), damit das Spiel ohne Namensnennung auskommt; genannt werden
die Quellen trotzdem.

| Was | Woher | Lizenz |
|---|---|---|
| Körper, Haut, Augen, Brauen, Wimpern, Haare `short02` (Little John, Much) | MakeHuman, Paket `makehuman_system_assets` | CC0 |
| Haare (Robin `cortu_short_messy_hair`, Marian `elvs_unkempt_french_braid`) | MakeHuman, Paket `hair01` | CC0 |
| Pullover (als Kittel bzw. Kleidoberteil umgefärbt) | MakeHuman, Paket `shirts01` (`toigo_fisherman_sweater`) | CC0 |
| Hose bzw. Strumpfhose | MakeHuman, Paket `pants01` (`toigo_wool_pants`) | CC0 |
| Stiefel und Schuhe | MakeHuman, Paket `shoes01` (`culturalibre_male_boots`, `toigo_ankle_boots_male`, `toigo_mj_cloth_shoes`) | CC0 |
| Handschuhe | MakeHuman, Paket `gloves01` (`toigo_gloves_short`) | CC0 |
| Bewegungen | Quaternius, Universal Animation Library (Standard) | CC0 |

Der Drache Funke ist vollständig im Projekt entstanden (Form, Skelett und
Bewegungen aus `werkzeuge/funke.py`), ebenso das Zubehör aller Figuren.

Werkzeuge (nicht im Spiel enthalten): Blender, MPFB (GPL), Godot (MIT).
Figurenblätter: erzeugt in der Gemini-App, Prompts in
[prompts-figurenblaetter.md](prompts-figurenblaetter.md). Die Gesichter
in der Sprechblase (`bilder/gesichter/`) sind aus den Ausdrucksblättern
ausgeschnitten (`werkzeuge/gesichter.gd`).

Alle Geräusche und die Musik sind im Projekt entstanden: `werkzeuge/toene.py`
erzeugt sie aus Code (gezupfte Saiten, Flöte, Glocken, Rauschen). Die
Melodien sind gemeinfrei: „Greensleeves“ (England, 16. Jh.), „Morgen
kommt der Weihnachtsmann“ (Melodie aus Frankreich, 18. Jh.) und „Stille
Nacht“ (Franz Xaver Gruber, 1818); die Schleichmusik der Burg ist neu.

Bogenschießen und Werfen sind im Projekt entstanden: Die Arme führt
`skripte/haende.gd` über Godots Arm-IK, Bogen, Pfeil und Schneeball
baut das Skript selbst.
