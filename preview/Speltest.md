# Speltest van versie 0.2.0

Getest op 13 december 2026 met Godot 4.7.2, Forward+ via Vulkan, NixOS en een NVIDIA GeForce RTX 4070 Laptop GPU. De releases zijn gebouwd uit een schone kopie zonder geïmporteerde Godot-cache.

## Besturing

De 133 automatische controles in `tests/regression.gd` slaagden, ook bij het bouwen van de downloads. Ze gebruiken gesimuleerde toetsen en muisklikken.

- Met **W en S** bleef de horizontale positie van het rode vizier gelijk. Met **A en D** bleef de verticale positie gelijk. Bij loslaten bleven beide vizieren op hun schermpositie terwijl de camera draaide. De proef omvatte ook diagonalen, de beeldhoeken en een korte toetsaanslag tijdens een lange beweging.
- In de opname met toetsweergave bewoog het vizier achtereenvolgens 383 naar links, 311 omhoog, 502 naar rechts en 407 omlaag, gemeten in logische beeldpunten op een canvas van 1600 × 900. De afwijking op de andere as was telkens nul. Met Shift en A ging het vervolgens 89 beeldpunten naar links in 26 videobeelden.
- De terugprojectie van het doel op het water kwam binnen 0,1 logisch beeldpunt uit bij het vizier. Een bewust naast het schip geplaatst salvo bleef missen na het terugzetten van het vizier. Bij het volgende gecentreerde salvo raakten alle drie de bommen het stilstaande schip.
- Bij alle 44 kanonnen begonnen de bom en het vuurspoor bij de opening. De eerste beweging volgde de richting van de loop. Na de terugslag keerde de loop terug naar zijn beginpositie.
- De vaartest controleerde het optrekken vanuit stilstand, doorvaren en remmen. Een zachte botsing gaf geen schade, een rechte botsing op volle snelheid 29 punten. Aanhoudend contact deed geen extra schade.
- Andere tests controleerden onder meer de kapiteinskeuze, het verzamelen en verlopen van de rum, het repareren tot maximaal 100 punten, zes zwemmende eendjes, de overgang naar avondrood, de muziekkeuze, de pauze en het bewaren van medailles.

### Toetsen buiten de testmodus

De uitgepakte Linux-versie is ook via een gewone spelstart in een eigen virtueel X11-scherm gestart. De test stuurde toetsen naar het spelvenster en zocht het rode vizier terug in de beelden van 1248 × 702 pixels. Na elke toets is gewacht op drie verschillende beelden met een stabiele vizierpositie.

| Toets | Gemeten beweging | Afwijking op de andere as |
| --- | --- | --- |
| W | 94 pixels omhoog | 1 pixel |
| A | 94 pixels naar links | 0 pixels |
| S | 95 pixels omlaag | 1 pixel |
| D | 95 pixels naar rechts | 0 pixels |

Dit was een afzonderlijke invoerproef op een virtueel scherm met softwarematige Vulkan-weergave. De snelheidsmetingen onderaan zijn op de NVIDIA-kaart uitgevoerd.

## 488 proefduels

| Reeks | Aantal | Wat is getest? |
| --- | ---: | --- |
| Rum en eenden | 240 | 180 computerduels en 60 solorondes met een stilliggend schip dat vuurt |
| Klassiek | 80 | Dezelfde opzet zonder drijvende bonussen |
| Varende speler | 168 | Een toetsenbordscript bestuurt elk van de twee kapiteins 28 keer op elk van de drie niveaus |

Alle rondes eindigden binnen de tijdslimieten van de tests. In de eerste reeks duurde een duel 30,7 tot 83,5 spelseconden. De geteste punten op beide schepen bleven bij de camerasteekproeven binnen het beeld. Van de 240 duels telden er 195 ramschade. De Kraken greep 300 keer een schip. In 232 gevallen kwam het schip weer los.

De tests draaien versneld met vaste beginwaarden. Afhankelijk van de test staan de grafische effecten uit of worden ze overgeslagen. De uitslagen zijn bedoeld om fouten en vastlopers te vinden. Ze voorspellen geen winstkansen voor menselijke spelers.

## Pakketten en modellen

- Beide archieven zijn uitgepakt in afzonderlijke mappen met spaties in de naam. In de zelfstandige Linux-versie en in de Windows-versie onder Wine werkten WASD, R, de twee openingsvaten en alle drie de spelstanden. Beide spelers gebruikten Vulkan op de RTX 4070. Er is geen test op een fysieke Windows-installatie uitgevoerd.
- Blender 5.2.3 opende alle 17 bewerkbare modellen. De controle omvat onder meer de ingepakte texturen, 22 vertrekpunten per schip, de bemanning en het skelet van de Kraken met 128 botten.
- De menu’s en het duel zijn in Godot bekeken op 956 × 598, 1600 × 900 en 2100 × 900. De [acht 4K-beelden](4K/) zijn apart gerenderd op 3840 × 2160.

## Beeldsnelheid en geluid

De meting gebruikte X11 met 2560 × 1370 renderpixels en 4× MSAA. VSync en de beeldlimiet waren uitgeschakeld. Bij normaal spelen is de limiet 90 beelden per seconde. De tabel toont het gemiddelde aantal beelden per seconde op de testcomputer.

| Fragment | Tropenzon | Avondrood |
| --- | ---: | ---: |
| Hoofdmenu | 155,8 | 159,9 |
| Duel | 158,1 | 148,4 |
| Nadering van de Kraken | 153,6 | 145,7 |
| Greep | 146,0 | 140,7 |

De volledige geluidsmix van de nieuwe kijkopname meet −18,5 LUFS geïntegreerd, met een werkelijke piek van −3,8 dBTP. De opname van de vorige versie mat −24,3 LUFS. De meting omvat muziek, stemmen, water en speleffecten.

## Opnamen

- [Vrij richten met WASD](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.2.0/WASD.mp4) toont de actieve richting, loslaten, fijn richten met Shift, terugzetten met R, vuren met Spatie en varen met de pijltjes. Het balkje met de ingedrukte toetsen is alleen voor de demonstratie toegevoegd.
- [Met Bram op avontuur](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.2.0/Kapiteins.mp4) toont de Kapiteinshut en een soloduel met gesimuleerde toetsen. De eerste ram volgt rond 00:16. Tijdens het varen wordt het avond. Rond 00:41 grijpt de Kraken Bram. Hij ontsnapt en Zora wint met nog drie punten over.
- [Salvo van dichtbij](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.2.0/Salvo.mp4) toont vier camerastandpunten. De eerste drie salvo’s vertrekken op halve snelheid en het laatste op normale snelheid.
- [Cinematic Battle met muziek](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.2.0/De-Kraken.mp4) toont een automatisch duel. Rond 00:30 grijpt de Kraken de Blauwe Storm. Zora ontsnapt en haar schip zinkt bij de tweede ontmoeting.

De opdrachten om de tests te herhalen staan in de [projecthandleiding](../README.md#bouwen-en-testen).
