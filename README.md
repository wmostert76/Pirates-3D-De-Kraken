# Pirates 3D – De Kraken

Kies Bram Brulbaard of Zora Zeeschuim en hijs de zeilen. Tussen de tropische eilanden drijven rumvaten, zwemt een admiraal met een snavel en loert er iets met acht armen onder de kiel.

## Download het volledige spel

| Systeem | Download | Start na het uitpakken |
| --- | --- | --- |
| Windows 64-bit | [Pirates 3D voor Windows](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/latest/download/Pirates-3D-Windows-x86_64.zip) | Dubbelklik op `Pirates3D.exe`. |
| Linux 64-bit | [Pirates 3D voor Linux](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/latest/download/Pirates-3D-Linux-x86_64.tar.gz) | Start `./Start-Pirates.sh`. |

**Pak de hele map uit** en laat `Pirates3D.pck` bij het programma staan. De downloads bevatten de speler, de modellen, de zee, alle muziek en alle drie de spelstanden. Je kunt offline spelen. Gebruik een x86-64-pc met een geschikte Vulkan-driver. Op NixOS gebruikt het startscript `steam-run` als dat beschikbaar is. De GitHub-knop **Code → Download ZIP** geeft je de bewerkbare bronnen voor Godot en Blender.

![De Rode Draak, de Blauwe Storm en de Kraken bij avondrood](preview/avondrood.jpg)

[WASD in 16 seconden](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.2.0/WASD.mp4) · [Met Bram op avontuur](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.2.0/Kapiteins.mp4) · [Salvo van dichtbij](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.2.0/Salvo.mp4) · [Cinematic Battle met muziek](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.2.0/De-Kraken.mp4) · [4K-beelden](preview/4K/) · [Speltest](preview/Speltest.md)

## Aan boord

Druk op **1** voor een soloduel. Vaar met de **pijltjes**, richt het rode vizier met **WASD** en vuur met **Spatie**. Vaar aan het begin recht vooruit om het eerste rumvat mee te pakken. Als je verdwaalt met je vizier, druk je op **R**.

| Hoofdmenu | Spelstand | Wie vaart er? |
| --- | --- | --- |
| 1 | Eén speler | Kies vooraf met A of D voor Bram of Zora. De andere kapitein wordt door de computer bestuurd. |
| 2 | Twee spelers | Speler 1 bestuurt de Rode Draak en speler 2 de Blauwe Storm. Je deelt een toetsenbord en een camera. |
| 3 | Cinematic Battle | Twee computerkapiteins spelen een volledig duel. Druk op H om de spelmeters te verbergen. |

| Actie | Solo en speler 1 | Speler 2 |
| --- | --- | --- |
| Versnellen en remmen | Z en X | ↑ en ↓ |
| Sturen | Q en E | ← en → |
| Vizier omhoog en omlaag | W en S | I en K |
| Vizier naar links en rechts | A en D | J en L |
| Fijn richten | Houd Shift vast | Houd U vast |
| Vizier terug op het schip | R | O |
| Salvo afvuren | Spatie | Enter |

In solo werken ook de pijltjestoetsen om te varen, ongeacht je kapitein. De eerste keer dat het spel start, kan het voorbereiden van de shaders wat langer duren.

![WASD bestuurt het rode vizier, los van het schip en de draaiende camera](preview/richten.jpg)

### Richten en vuren

Het vizier volgt eerst het andere schip. Zodra je **WASD** gebruikt, beweegt het vrij over het scherm. Twee toetsen tegelijk laten je schuin richten. Laat de toetsen los en het vizier blijft op die plek in beeld, ook als de camera draait. Een korte tik geeft een kleine correctie. Houd een toets langer vast om sneller te bewegen. De gouden ruit voorspelt waar het schip zal zijn als je bommen landen. Een kruis in het vizier betekent dat je op je eigen schip richt en het salvo geblokkeerd is.

De strook over het water toont welke kanonnen aan de beurt zijn en waar hun bommen zullen landen. Vaar met je zijkant naar de tegenstander voor een salvo van drie. Vooruit of achteruit vuur je er twee. Bij het afvuren vervagen de richtlijnen even en zie je elke bom bij de opening van een kanon verschijnen. Na het afvuren ligt de bestemming van dat salvo vast. Houd de vuurtoets ingedrukt om steeds na het herladen weer te schieten.

### Rammen en ontsnappen

Je vertrekt uit stilstand. Houd **Z** ongeveer 5,6 seconden vast voor volle vaart en laat los om door te varen. Houd **X** vast om af te remmen en daarna achteruit te varen. Zodra de vaartmeter ‘Ram’ toont, kun je met je boeg schade veroorzaken. Een rechte botsing op volle vaart kost je tegenstander tot 29 van zijn 100 punten. Als beide boegen elkaar op snelheid raken, kunnen beide schepen schade oplopen. Wie blijft duwen, krijgt geen extra treffers.

**De Kraken** kondigt zich aan met een schaduw en een waarschuwing. De eerste schaduw verschijnt na 17 tot 24 seconden, daarna kan hij om de 26 tot 39 seconden terugkeren. Zodra hij je grijpt, laat je de vuurtoets los. Het vizier wijst de kwetsbare arm aan. Druk na het herladen opnieuw voor elke volgende arm. Elk raak schot vult een ruitje. Raak drie tentakels binnen acht seconden om los te komen. Het andere schip kan tijdens de greep geen nieuwe bommen afvuren.

![De Kraken grijpt een van de twee schepen](preview/kraken.jpg)

### In de Kapiteinshut

Druk op **T** in het hoofdmenu of tijdens een pauze. Kies vóór een duel uit drie niveaus voor de tegenstander, wissel van kapitein of schakel over op **Klassiek** voor een duel zonder extra’s op het water.

- **Rum** laat je bemanning 7,5 seconden sneller herladen. Kijk omhoog als Koko van het vat opvliegt.
- **Admiraal Kwak** repareert tot negen schadepunten en stuurt een escorte van drie kleine eendjes mee.
- **Het scheepslogboek** houdt je beste ram en vijf andere prestaties bij. De zes medailles krijg je in uitgespeelde duels met menselijke spelers. Bij twee spelers tellen jullie prestaties samen.
- **De muziek** volgt het menu, het duel en de Kraken. Je kunt ook zelf een van de vier nummers kiezen. De praatwolkjes en stemmen hebben elk hun eigen schakelaar.
- **Koko** heeft in het hoofdmenu een eigen knop. Tik eens vijf keer op **B**.

![Kapitein Zora, Koko en Admiraal Kwak in de Kapiteinshut](preview/kapiteinshut.jpg)

Met **Esc** of **P** pauzeer je. Gebruik **G** voor avondrood of tropenzon, **V** voor een rustigere camera, **H** voor een vrij beeld en **F11** voor volledig scherm. **M** bedient alle geluiden, **N** de muziek en **− / +** het muziekvolume. Ook met verborgen spelmeters blijf je de aanwijzingen voor je eigen ontsnapping zien. Godot bewaart je keuzes en je logboek lokaal in `user://preferences.cfg`.

## Het project openen

- Open `project.godot` in Godot 4.7 of gebruik `godot --editor --path .`. Druk op **F5** om te spelen. Het script van `scenes/lagoon.tscn` bouwt de wereld op zodra het spel draait. Tijdens het spelen zie je de objecten in de externe scèneboom.
- Open `blender/dragon.blend`, `blender/storm.blend` en `blender/kraken.blend` in Blender. De afbeeldingen zijn ingepakt. Materiaalvoorbeeld toont de kleuren en zeilen. De Kraken heeft acht armen met elk zestien botten. Godot stuurt het skelet tijdens de greep aan.
- Na handmatig modelleren exporteer je naar de gelijknamige GLB in `models/`. Behoud objectnamen, materiaalnamen, vertexkleuren en het skelet. Behoud op elk schip de 22 objecten met het voorvoegsel `Mount_` en de bijbehorende onderliggende `Port_`-objecten. De eerste draaien mee met het vizier en bewegen bij de terugslag. De tweede markeren de vertrekpunten van de bommen. Laat de bijbehorende `.glb.import` staan. Het importscript `scripts/paint_import.gd` verzorgt de kleurweergave.
- De spelregels staan in `scripts/battle.gd`, `ship.gd`, `kraken.gd` en `loot.gd`. De simulatie rekent met 60 stappen per seconde. `scripts/director.gd` houdt beide schepen in beeld en volgt de bommen en Kraken. Het spel is ingesteld op maximaal 90 beelden per seconde met 4× MSAA. Op de achtergrond zakt de limiet naar 30 en pauzeert het spel vanzelf, behalve bij Cinematic Battle.

## Water uit Strand 3D NVIDIA

De golfberekening uit Strand 3D NVIDIA is overgezet naar `shaders/coast.gdshaderinc`. De shaders `lagoon.gdshader` en `foam.gdshader` verwerken de tropische diepte, branding, nat zand, terugstromend water en achterblijvend schuim. Twee afwisselende buffers houden het schuim tussen beelden vast. Boeggolven, inslagen, de armen en de draaikolk werken door in het water. `scripts/reflection.gd` levert de spiegeling van de bewegende modellen.

De stroming, rimpels en het schuim zijn procedureel gemaakt. De lucht en het zand zijn afkomstig van [Poly Haven](https://polyhaven.com/license) onder CC0. De gebruikte bronnen uit Strand zijn [Table Mountain 2](https://polyhaven.com/a/table_mountain_2_puresky), [Sand 02](https://polyhaven.com/a/sand_02), [Coast Sand 02](https://polyhaven.com/a/coast_sand_02) en [Damp Beach Sand](https://polyhaven.com/a/damp_beach_sand). De lettertypen Figtree en Fraunces vallen onder de [SIL Open Font License](ui/OFL.txt). De speldownloads bevatten de [Godot-licentie](packaging/GODOT-LICENSE.txt) en [vermeldingen voor onderdelen van Godot](packaging/GODOT-COPYRIGHT.txt).

## Bouwen en testen

Getest op NixOS met Godot 4.7.2, Forward+ via Vulkan en Blender 5.2.3 LTS. Gebruik vanuit de projectmap de volgende opdrachten.

```bash
./build.sh
godot --headless -s tests/league.gd -- 240
godot --headless -s tests/league.gd -- 80 classic
godot --headless -s tests/sailing.gd -- 28
blender -b --factory-startup --python-exit-code 1 -t 4 --python tests/check_blends.py
```

De bouwstap importeert de bronnen, test de bediening en het spelverloop, schrijft `release/Pirates3D.pck` en opent het pakket kort zonder venster. De andere opdrachten simuleren duels met en zonder bonussen, sturen beide kapiteins met toetsen op drie moeilijkheidsgraden en controleren de zeventien Blender-bestanden. Het archief `release/Pirates-3D-Data.tar.gz` bevat alleen speldata en een startscript voor ontwikkelaars met Godot. Je kunt vanuit de uitgepakte map `godot --main-pack Pirates3D.pck` gebruiken.

Met `./build-release.sh` bouw je de twee zelfstandige speldownloads en `release/SHA256SUMS.txt`. Gebruik op Linux Godot 4.7.2 met de bijbehorende exporttemplates voor Linux en Windows, GNU tar en Python 3. Je kunt WASD, het terugzetten van het vizier, het verzamelen van rum en de drie spelstanden testen in de uitgepakte versie met `./Start-Pirates.sh -- --test-duels` of `Pirates3D.exe -- --test-duels`.

Voor een grafische controle op NixOS met NVIDIA kun je de volgende opdrachten gebruiken.

```bash
mkdir -p /tmp/kraken
./start-nvidia.sh --display-driver x11 -s tests/screens.gd
./start-nvidia.sh --display-driver wayland --maximized --disable-vsync --max-fps 0 -s tests/throughput.gd
./start-nvidia.sh --display-driver x11 --audio-driver Dummy -s tests/gallery.gd
./release/start-nvidia.sh --display-driver wayland --audio-driver Dummy -s "$PWD/tests/packed.gd"
```

De eerste opdracht schrijft beelden naar `/tmp/kraken/`. De tweede meet de beeldsnelheid zonder de gebruikelijke limiet. De derde maakt 4K-beelden zonder spelmeters in `/tmp/kraken/4k/`. Voeg bij de derde opdracht `-- evening` toe voor de avondversie. De vierde controleert de drie spelstanden vanuit het gebouwde pakket. `tests/record.gd` speelt de kijkstand opnieuw af. `tests/sight.gd` demonstreert het schermvizier met toetsweergave en `tests/aim_demo.gd` speelt een soloduel met gesimuleerde toetsen. Voeg bij die laatste `-- 75 tour` toe voor de rondleiding en de overgang naar avondrood. Gebruik voor de opnamen `--fixed-fps 30`. Voor een inspectie van het vuren kun je `./start-nvidia.sh --display-driver x11 --write-movie /tmp/Salvo.avi --fixed-fps 30 -s tests/salvo.gd -- movie` draaien. Dit toont vier camerastandpunten, met het vertrek van de eerste drie salvo’s op halve snelheid.

## Bronmateriaal opnieuw maken

Alle materialen, 3D-modellen en geluiden zijn al aanwezig. **Maak eerst een kopie van je handmatige wijzigingen.** De volgende hulpmiddelen overschrijven de bijbehorende uitvoer.

- `./blender/make.sh ships` genereert beide schepen opnieuw. Andere groepen zijn `kraken`, `islands`, `props` en `crew`. Zonder argument bouwt het script alle zeventien Blender-bestanden met hun GLB-versies.
- `python3 blender/paint.py` maakt de doeken, vlaggen en houttextuur met NumPy en ImageMagick. Voer dit voor de Blender-generatie uit als je de illustraties hebt aangepast.
- `python3 audio/studio/compose.py` maakt Het tij, omgevingsgeluiden en effecten met NumPy en FFmpeg. `python3 audio/studio/crew.py` maakt de komische stemmen en geluiden van de bemanning.
- `python3 audio/studio/tavern.py` maakt de drie nieuwe stukken De Scheve Ton, Alle hens en Acht armen. Hiervoor heb je NumPy, FFmpeg, TiMidity++ en FreePats (20060219) nodig. Zet de omgevingsvariabele `FREEPATS` op de map met `freepats.cfg`. De partituurbestanden in MIDI staan in `audio/studio/`. De speler gebruikt de meegeleverde Ogg-opnamen.
- De geschilderde gezichten en voorwerpen in `ui/captains.png` en `ui/koko.png` zijn met beeldgeneratie gemaakt. De geanimeerde modellen voor het dek en de hut staan afzonderlijk in de Blender-bestanden.
