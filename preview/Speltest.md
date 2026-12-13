# Speltest op 13 december 2026

De bijgewerkte versie van Pirates 3D draaide op NixOS met Godot 4.7.2, Wayland en Forward+ via Vulkan. Het spel is via de snelkoppeling op het bureaublad geopend. De GPU-proceslijst bevestigde dat Godot op de NVIDIA GeForce RTX 4070 Laptop GPU draaide.

## Spelverloop

- Alle 76 automatische controles slaagden, ook na een nieuwe import zonder Godot-cache. De invoertests gebruiken gesimuleerde toetsen en muisklikken.
- Het vizier bewoog bij alle vier de richttoetsen onafhankelijk van het roer. Een bewust naast het schip geplaatst salvo bleef missen nadat het vizier tijdens de vlucht was teruggezet. In de volgende test raakten alle drie de bommen het stilstaande schip.
- Bij alle 44 kanonnen (22 per schip) begonnen bom en vuurspoor bij de opening. De eerste beweging volgde de richting van de loop. Na de terugslag keerde de loop terug naar zijn beginpositie. De tien Blender-bestanden en de 128 botten van de Kraken zijn gecontroleerd.
- De vaartest controleerde het optrekken vanuit stilstand, doorvaren en remmen. Een zachte botsing gaf geen schade, een rechte botsing op volle snelheid 29 punten. Aanhoudend contact deed geen extra schade.
- Alle 96 duels eindigden binnen de testtijd. De 72 computerduels en 24 gesimuleerde solorondes duurden 30,9 tot 84,5 spelseconden. De geteste punten op beide schepen bleven binnen de beeldrand. In 87 duels ontstond ramschade. De Kraken greep 124 keer een schip. In 107 gevallen kwam het schip weer los.
- Na uitpakken in een aparte map werkten alle drie de spelstanden vanuit het Linux-pakket. Beide schepen vuurden en liepen schade op.

## Snelheid

De test gebruikte 4× MSAA op 2560 × 1370 renderpixels via X11. VSync en de beeldlimiet waren voor de meting uitgeschakeld. Bij normaal spelen is de limiet 90 beelden per seconde.

| Fragment | Gemiddelde beelden per seconde |
| --- | ---: |
| Hoofdmenu | 155,0 |
| Duel | 153,4 |
| Nadering van de Kraken | 148,1 |
| Greep | 141,4 |

## Opnamen

[Salvo](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.1.0/Salvo.mp4) toont het afvuren van dichtbij en vanuit vogelvlucht. De eerste drie salvo’s vertrekken op halve snelheid en het laatste op normale snelheid.

[Richten en rammen](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.1.0/Richten-en-rammen.mp4) toont een soloduel met gesimuleerde toetsaanslagen. Het vizier beweegt rond 00:04 en de eerste ram volgt rond 00:07.

[De Kraken](https://github.com/wmostert76/Pirates-3D-De-Kraken/releases/download/v0.1.0/De-Kraken.mp4) toont een automatisch duel. Rond 00:30 grijpt de Kraken de Rode Draak. Rond 00:36 ontsnapt het schip. Rond 00:50 zinkt de Rode Draak en wint de Blauwe Storm.

De zes losse beelden in de map [4K](4K/) zijn in Godot gerenderd op 3840 × 2160. De opdrachten om de tests te herhalen staan in de [projecthandleiding](../README.md#bouwen-en-testen).
