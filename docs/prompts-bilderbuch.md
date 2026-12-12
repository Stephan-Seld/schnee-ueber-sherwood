# Prompts: Bilderbuch-Seiten

Fünf ganzseitige Bilder für die Seiten vor jedem Kapitel und am Ende. Im
Spiel erscheint das Bild bildschirmfüllend, darunter ein kurzer Satz, den
die Erzählstimme vorliest. Die Seiten kommen ins Spiel, sobald die Bilder
da sind.

## Seitentexte (freigegeben am 12.12.2026)

| Seite | Bild | Text der Erzählstimme |
|---|---|---|
| 1 | bilder/seite_1.jpeg, vor Kapitel 1 | Kurz vor Weihnachten liegt viel Schnee im Wald von Sherwood. Robin, Marian, Little John und Much wohnen hier – und heute wollen sie üben. |
| 2 | bilder/seite_2.jpeg, vor Kapitel 2 | Am nächsten Morgen machen sich die Freunde auf den Weg. Irgendwo im Wald soll eine Höhle sein … |
| 3 | bilder/seite_3.jpeg, vor Kapitel 3 | Hinter den Felsen liegt die Burg Nottingham. Dort hat der Sheriff die Geschenke versteckt. |
| 4 | bilder/seite_4.jpeg, vor Kapitel 4 | Endlich ist Heiligabend. Die Sterne funkeln, und im Dorf brennen die Lichter. |
| 5 | bilder/seite_5.jpeg, Ende | Und der Sheriff? Der hat zum ersten Mal ein Geschenk bekommen. Frohe Weihnachten! |

## Ablauf

1. In der Gemini-App für jede Seite einen **neuen Chat** öffnen und
   Querformat (16:9) wählen.
2. Die Figurenblätter der Figuren, die auf dem Bild vorkommen, **anhängen**
   (aus `vorlagen/figurenblaetter/`). Dann den Prompt einfügen. So sehen
   die Figuren aus wie im Spiel.
3. Das gewählte Bild speichern unter `bilder/seite_<n>.jpeg`
   (`seite_1.jpeg` bis `seite_5.jpeg`).
4. Prüfen: Figuren wie auf den Blättern (Kleidung, Farben), freundliche
   Gesichter, kein Text im Bild, nichts Gruseliges.

Jeder Prompt beginnt mit demselben Stil-Absatz:

> Children's picture-book illustration for a family-friendly video game for
> primary school children, set in a snowy medieval Sherwood Forest just
> before Christmas. All characters are fictional. Use the attached character
> sheets: draw these characters exactly as shown there (faces, hair,
> clothing, colours). Semi-realistic digital painting with natural
> proportions, soft painterly shading, warm and cosy mood, muted earthy
> colours with red and gold accents. Wide landscape image (16:9). No text,
> no letters, no logo, no frame.

## Seite 1 – vor Kapitel 1 „Sherwood im Schnee“

Anhängen: robin, marian, little-john, much, tuck.

```text
[Stil-Absatz]

Scene: a bright winter morning on a snowy clearing in Sherwood Forest. Friar Tuck stirs a pot over a small campfire. Robin, Marian, Little John and Much stand together, laughing; Robin holds his bow, Much points at three archery targets at the edge of the clearing. Tall snowy fir trees all around, soft snowfall, golden morning light.
```

## Seite 2 – vor Kapitel 2 „Funkes Höhle“

Anhängen: robin, marian, little-john, much.

```text
[Stil-Absatz]

Scene: the next morning. Robin, Marian, Little John and Much walk in a line through deep snow between fir trees towards a rocky hill with a dark cave entrance. Much is in front, curious; Marian looks at a small map. Footprints behind them in the snow. Calm, slightly mysterious but friendly mood, pale blue winter light.
```

## Seite 3 – vor Kapitel 3 „Burg Nottingham“

Anhängen: robin, marian, little-john, much, funke, wache.

```text
[Stil-Absatz]

Scene: from behind snowy rocks, the four friends and Funke the young copper-orange dragon peek at Nottingham Castle: grey stone walls with battlements, round towers with blue pointed roofs, an open wooden gate. Two lanky guards with brimmed iron helmets stand at the gate, yawning. The friends put a finger to their lips: "psst". Late afternoon light, playful sneaking mood.
```

## Seite 4 – vor Kapitel 4 „Heiligabend-Flug“

Anhängen: weihnachtsmann, funke, robin (oder marian).

```text
[Stil-Absatz]

Scene: Christmas Eve night. Funke the young dragon flies through a starry sky and pulls a red wooden sleigh with golden runners, full of presents. Father Christmas and Robin sit in the sleigh, waving. Far below lies a small snowy village with warmly lit windows and a decorated village Christmas tree. Big full moon, falling snow, magical and happy mood.
```

## Seite 5 – Ende

Anhängen: robin, marian, little-john, much, tuck, weihnachtsmann, sheriff, funke.

```text
[Stil-Absatz]

Scene: Christmas night in the snowy castle courtyard, lit by warm lanterns. Everyone stands together and smiles: Robin, Marian, Little John, Much, Friar Tuck, Father Christmas and Funke the young dragon. The Sheriff of Nottingham, no longer grumpy, holds a small wrapped present with a big red bow and smiles shyly for the first time. Gentle snowfall, warm golden light, heart-warming ending.
```
