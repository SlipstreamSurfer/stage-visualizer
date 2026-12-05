# Choreografie: de show vertelt een verhaal

Sinds 0.62 heeft de show één beslisketen. Eerder speelden acht lagen naast elkaar, elk met een eigen klok:
programma's, stapels, composities, passages, gebaren, sequencer, bliksem en depth chase. Samen voelden die als een
computer. Nu beslist alleen de designer, en een cue verandert alleen waar de muziek verandert.

```
muziek (music.gd) → verhaal (story.gd) → designer (designer.gd) → regisseur (director.gd) → rig
```

| Deel | Wat het doet |
|---|---|
| `scripts/show/music.gd` | Leest het luisteren of rekordbox: beat, deel van de track, build, drop, decks, mixen. |
| `scripts/show/story.gd` | Hoofdstuk (intro, groove, break, build, drop, peak, outro), frase van 8 maten, spanning, en hoeveel van de rig de avond heeft verdiend. |
| `scripts/show/designer.gd` | Kiest één cue tegelijk: wie leidt, wie steunt, figuur, ritme, beweging, kleuren, overgang. |
| `scripts/show/director.gd` | Speelt de cue op elke lamp, mengt twee cues bij een overgang, en doet washes, balken, set, trussen en zaal. |
| `scripts/show/figures.gd` | Woordenschat van het podium: torenfiguren, ritmes op de tel, stappen op de tel. |
| `scripts/show/looks.gd` | Woordenschat van de hal: posities, bewegingen, podiumrij, trussformaties, stijl per genre. |

## Het verhaal

- **Frases** tellen vanaf de echte grens in de muziek. Een nieuw hoofdstuk zet het raster opnieuw op zijn maatlijn.
  Met rekordbox is dat de frasegrens van rekordbox; met systeemaudio de maatlijn waar het deel begon.
- **Spanning** volgt het hoofdstuk: laag in een intro en break, groeiend in een lange groove, stijgend in een build,
  vol op de drop.
- **De avond** begint op 35%. Een drop die vier maten blijft staan geeft 20% erbij; tussen de drops zakt het langzaam
  terug. De eerste drop van een avond is dus niet de grootste. Strobes komen pas als de avond ze verdiend heeft.
- **Een nep-drop** (de kick komt in een lange break even terug) telt niet. Valt de muziek binnen vier maten terug
  naar de break, dan gaat de break verder in de cue waar hij was.

## Een cue

Een cue is een complete look: een leidende groep (hal, torens, podiumdak of podiumrij) met steun, een figuur, een
ritme voor de leider (chase, pomp, vasthouden), een beweging in stappen op de tel, kleuren uit het palet van de track
en een manier van binnenkomen.

Een cue leeft als een passage: frase 1 stelt hem voor, frase 2 ontwikkelt hem (het ritme komt erin, de steun gaat
omhoog), frase 3 varieert (gespiegeld, meer steun), daarna neemt een andere groep het over. Rustige genres houden een
cue langer vast, harde korter. Hoeveel groepen meedoen, bepaalt het verhaal.

| Hoofdstuk | Cue | Overgang |
|---|---|---|
| intro, outro | één groep, laag, één kleur | 4 of 8 tellen |
| groove, peak | leider met steun, ontwikkelt per frase | 2 tellen (rustige genres 4) |
| break | één zacht figuur in de andere kleur van de track | 4 tellen |
| build | zelfde figuur, strakker: beams smaller en hoger, pomp van kwarten naar zestienden, wit erbij | geen |
| drop | nieuwe leider, zoveel groepen als de avond verdiend heeft | op de tel |

Een drop die je ziet aankomen (rekordbox: frase "Chorus" binnen 8 tellen; anders build ≥ 75%) wordt voorbereid. De
koppen die hij nodig heeft en die nu donker zijn, gaan al naar hun plek. Op de tel staan ze klaar.

## Overgangen zoals op een lichttafel

- Een kop die vertrekt, dooft waar hij is. Een kop die binnenkomt, staat al op zijn plek.
- Een kop die in beide cues speelt, reist van het oude figuur naar het nieuwe.
- Een kop die ver moet, beweegt in het donker. Kleuren vloeien in ongeveer een halve seconde; bij een drop meteen.
- In een mix (rekordbox) krijgen de washes al de kleur van de volgende track. De koppen volgen als die het overneemt.

## Controle

- `tools/test_show_checks.gd`: het verhaal (frases vanaf de echte grens, spanning, drops verdienen meer, nep-drop) en
  de designer (alleen wisselen op een frase of hoofdstuk, drop op de tel, steeds een andere leider, niet meer groepen
  dan het verhaal toestaat, geen sparkle in de rustige stand).
- `tools/test_choreography.gd`: zeven genres, twee breaks en twee drops. Eis: geen zwarte zaal, minstens vijf cues en
  drie leiders, break < groove < drop in beamlicht, elke podiumgroep komt aan de beurt.
- `tools/measure_show.gd -- --trace`: drukt elke cue en elk hoofdstuk af van een set van zestien minuten.
- `--film=DIR`: drukt bij elk beeld het verhaal en de cue af.
