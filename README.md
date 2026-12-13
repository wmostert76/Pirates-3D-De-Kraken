# Pirates 3D – De Kraken

Vaar met de Rode Draak of de Blauwe Storm door een tropische lagune. Richt je salvo, ram je tegenstander en ontsnap aan de tentakels van de Kraken. Speel solo, met z’n tweeën aan één toetsenbord of kijk naar een automatisch duel met een draaiende camera.

## Download het volledige spel

| Systeem | Download | Start na het uitpakken |
| --- | --- | --- |
| Windows 64-bit | [Pirates 3D voor Windows](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/latest/download/Pirates-3D-Windows-x86_64.zip) | Dubbelklik op `Pirates3D.exe`. |
| Linux 64-bit | [Pirates 3D voor Linux](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/latest/download/Pirates-3D-Linux-x86_64.tar.gz) | Start `./Start-Pirates.sh`. |

**Pak de hele map uit** en laat `Pirates3D.pck` bij het programma staan. De downloads bevatten de speler, de schepen, de zee, de muziek en alle drie de spelstanden. Na het downloaden kun je offline spelen. Je hebt een x86-64-pc met een Vulkan-driver nodig. Op NixOS gebruikt het startscript `steam-run` als dat beschikbaar is. De GitHub-knop **Code → Download ZIP** geeft je de broncode voor Godot en Blender.

![De Kraken duikt op tussen de piratenschepen](preview/kraken.jpg)

[Salvo van dichtbij](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.1.0/Salvo.mp4) · [Richten en rammen](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.1.0/Richten-en-rammen.mp4) · [Cinematic Battle met geluid](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.1.0/De-Kraken.mp4) · [Zes 4K-beelden](preview/4K/) · [Speltest](preview/Speltest.md)

## Spelen

Gebruik in het hoofdmenu de muis of kies direct met een cijfertoets. Bij de eerste start kan de voorbereiding van de shaders wat langer duren.

| Toets | Spelstand | Wie vaart er? |
| --- | --- | --- |
| 1 | Eén speler | Jij bestuurt de Rode Draak tegen de computer. |
| 2 | Twee spelers | Twee spelers delen één toetsenbord en één camera. |
| 3 | Cinematic Battle | Twee computergestuurde kapiteins nemen het tegen elkaar op. |

| Actie | Rode Draak | Blauwe Storm |
| --- | --- | --- |
| Versnellen en remmen | W en X | ↑ en ↓ |
| Sturen | Q en E | ← en → |
| Vizier naar links en rechts | A en D | J en L |
| Vizier omlaag en omhoog | S en F | K en I |
| Vizier terug op het schip | R | O |
| Salvo afvuren | Spatie | Enter |

![Het vizier van de Rode Draak en de voorspelde positie van de Blauwe Storm](preview/richten.jpg)

**Richten**

Je vizier begint op het andere schip en volgt diens positie. Met ASDF verschuif je het vizier ten opzichte van dat schip. De camera draait dan langzamer. Een korte tik geeft een kleine correctie. Houd een toets vast om verder te richten. De gouden ruit voorspelt waar het schip zal zijn als je bommen landen. Een draai of snelheidsverandering kan die voorspelling doorkruisen.

**Vuren**

De strook over het water toont welke kanonnen aan de beurt zijn en waar hun bommen zullen landen. Vaar met je zijkant naar de tegenstander voor een salvo van drie. Vooruit of achteruit vuur je er twee. De lopen draaien mee met het vizier. Bij het afvuren verdwijnen de richtlijnen even en zie je elke bom uit de loop komen. Het vuurspoor volgt de baan van de bom. Na het afvuren ligt de bestemming van dat salvo vast. Houd de vuurtoets ingedrukt om na het herladen weer te schieten.

**Rammen**

Je vertrekt uit stilstand. Houd W ongeveer 5,6 seconden vast voor volle vaart en laat los om door te varen. Houd X vast om af te remmen en daarna achteruit te varen. Zodra de vaartmeter ‘Ram’ toont, kun je met je boeg schade veroorzaken. Een rechte botsing op volle vaart kost je tegenstander tot 29 van zijn 100 punten. Als beide boegen elkaar op snelheid raken, kunnen beide schepen schade oplopen. Wie tegen het andere schip blijft duwen, krijgt geen extra treffers.

**De Kraken** kondigt zich aan met een schaduw en een waarschuwing. De eerste schaduw verschijnt na 17 tot 24 seconden, daarna kan hij om de 26 tot 39 seconden terugkeren. Zodra hij je grijpt, laat je de vuurtoets los. Druk opnieuw bij elke volgende gemarkeerde arm zodra het herladen klaar is. Elk raak schot vult een ruitje. Raak drie tentakels binnen acht seconden om los te komen. Het andere schip kan tijdens de greep geen nieuwe bommen afvuren.

Met **Esc** of **P** pauzeer je. Gebruik **V** voor een rustigere camera, **H** voor een vrij beeld, **F11** voor volledig scherm, **M** voor alle geluiden en **N** voor de muziek. Ook bij verborgen interface blijf je de aanwijzingen voor je eigen ontsnapping zien. Godot bewaart je keuzes voor camera en geluid in `user://preferences.cfg`.

## Het project openen

- Open `project.godot` in Godot 4.7 of gebruik `godot --editor --path .`. Druk op **F5** om te spelen. Het script van `scenes/lagoon.tscn` bouwt de wereld op zodra het spel draait. Tijdens het spelen zie je de objecten in de externe scèneboom.
- Open `blender/dragon.blend`, `blender/storm.blend` en `blender/kraken.blend` in Blender. De afbeeldingen zijn ingepakt. Materiaalvoorbeeld toont de kleuren en zeilen. De Kraken heeft acht armen met elk zestien botten. Godot stuurt het skelet tijdens de greep aan.
- Na handmatig modelleren exporteer je naar de gelijknamige GLB in `models/`. Behoud objectnamen, materiaalnamen, vertexkleuren en het skelet. Behoud op elk schip de 22 objecten met het voorvoegsel `Mount_` en de bijbehorende onderliggende `Port_`-objecten. De eerste draaien mee met het vizier en bewegen bij de terugslag. De tweede markeren de vertrekpunten van de bommen. Laat de bijbehorende `.glb.import` staan. Het importscript `scripts/paint_import.gd` verzorgt de kleurweergave.
- De spelregels staan in `scripts/battle.gd`, `ship.gd` en `kraken.gd`. De simulatie rekent met 60 stappen per seconde. `scripts/director.gd` houdt beide schepen in beeld en volgt de bommen en Kraken. Het spel is ingesteld op maximaal 90 beelden per seconde met 4× MSAA. Op de achtergrond zakt de limiet naar 30 en pauzeert het spel vanzelf, behalve bij Cinematic Battle.

## Water uit Strand 3D NVIDIA

De golfberekening uit Strand 3D NVIDIA is overgezet naar `shaders/coast.gdshaderinc`. De shaders `lagoon.gdshader` en `foam.gdshader` verwerken de tropische diepte, branding, nat zand, terugstromend water en achterblijvend schuim. Twee afwisselende buffers houden het schuim tussen beelden vast. Boeggolven, inslagen, de armen en de draaikolk werken door in het water. `scripts/reflection.gd` levert de spiegeling van de bewegende modellen.

De stroming, rimpels en het schuim zijn procedureel gemaakt. De lucht en het zand zijn afkomstig van [Poly Haven](https://polyhaven.com/license) onder CC0. De gebruikte bronnen uit Strand zijn [Table Mountain 2](https://polyhaven.com/a/table_mountain_2_puresky), [Sand 02](https://polyhaven.com/a/sand_02), [Coast Sand 02](https://polyhaven.com/a/coast_sand_02) en [Damp Beach Sand](https://polyhaven.com/a/damp_beach_sand). De lettertypen Figtree en Fraunces vallen onder de [SIL Open Font License](ui/OFL.txt). De speldownloads bevatten de [Godot-licentie](packaging/GODOT-LICENSE.txt) en [vermeldingen voor onderdelen van Godot](packaging/GODOT-COPYRIGHT.txt).

## Bouwen en testen

Getest op NixOS met Godot 4.7.2, Forward+ via Vulkan en Blender 5.2.3 LTS. Gebruik vanuit de projectmap de volgende opdrachten.

```bash
./build.sh
godot --headless -s tests/league.gd -- 96
blender -b --factory-startup --python-exit-code 1 -t 4 --python tests/check_blends.py
```

De bouwstap importeert de bronnen, test de bediening en het spelverloop, schrijft `release/Pirates3D.pck` en opent het pakket kort zonder venster. De andere opdrachten simuleren 96 duels en controleren de tien Blender-bestanden. Het archief `release/Pirates-3D-Data.tar.gz` bevat alleen speldata en een startscript voor ontwikkelaars met Godot. Je kunt vanuit de uitgepakte map `godot --main-pack Pirates3D.pck` gebruiken.

Met `./build-release.sh` bouw je de twee zelfstandige speldownloads en `release/SHA256SUMS.txt`. Gebruik op Linux Godot 4.7.2 met de bijbehorende exporttemplates voor Linux en Windows, GNU tar en Python 3. Je kunt alle drie de standen testen in de uitgepakte versie met `./Start-Pirates.sh -- --test-duels` of `Pirates3D.exe -- --test-duels`.

Voor een grafische controle op NixOS met NVIDIA kun je de volgende opdrachten gebruiken.

```bash
mkdir -p /tmp/kraken
./start-nvidia.sh --display-driver x11 -s tests/screens.gd
./start-nvidia.sh --display-driver wayland --maximized --disable-vsync --max-fps 0 -s tests/throughput.gd
./start-nvidia.sh --display-driver x11 --audio-driver Dummy -s tests/gallery.gd
./release/start-nvidia.sh --display-driver wayland --audio-driver Dummy -s "$PWD/tests/packed.gd"
```

De eerste opdracht schrijft beelden naar `/tmp/kraken/`. De tweede meet de beeldsnelheid zonder de gebruikelijke limiet. De derde maakt 4K-beelden zonder spelmeters in `/tmp/kraken/4k/`. De vierde controleert de drie spelstanden vanuit het gebouwde pakket. `tests/record.gd` speelt de kijkstand opnieuw af. `tests/aim_demo.gd` speelt een soloduel met gesimuleerde toetsen. Gebruik voor de opnamen `--fixed-fps 30`. Voor een inspectie van het vuren kun je `./start-nvidia.sh --display-driver x11 --write-movie /tmp/Salvo.avi --fixed-fps 30 -s tests/salvo.gd -- movie` draaien. Dit toont vier camerastandpunten, met het vertrek van de eerste drie salvo’s op halve snelheid.

## Bronmateriaal opnieuw maken

Alle materialen, 3D-modellen en geluiden zijn al aanwezig. **Maak eerst een kopie van je handmatige wijzigingen.** De volgende hulpmiddelen overschrijven de bijbehorende uitvoer.

- `./blender/make.sh ships` genereert beide schepen opnieuw. Andere groepen zijn `kraken`, `islands` en `props`. Zonder argument bouwt het script alle tien Blender-bestanden met hun GLB-versies.
- `python3 blender/paint.py` maakt de doeken, vlaggen en houttextuur met NumPy en ImageMagick. Voer dit voor de Blender-generatie uit als je de illustraties hebt aangepast.
- `python3 audio/studio/compose.py` maakt de muziek, omgevingsgeluiden en effecten met NumPy en FFmpeg.
