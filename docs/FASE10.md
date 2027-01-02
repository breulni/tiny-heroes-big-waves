# Fase 10 en 11: ontwerp en afspraken

Afspraak tussen iedereen die aan fase 10 (gameplay) en fase 11 (beeld) werkt. Teksten in de game zijn Engels. De server beslist
alles; de client tekent alleen wat hieronder staat. Nieuwe velden zijn altijd extra: een client die ze niet kent, blijft werken.

**Tijd:** elke `time` en `duration` in een event is speltijd, net als vroeger: deel door `run.speed`. Elke `...Left` in de run-state is al
in echte seconden. Wat op de grond wordt aangekondigd en de ward tellen op de server in echte seconden, zodat iemand op 2x evenveel tijd
heeft om weg te lopen; gedeeld door `run.speed` klopt dat in het event ook.

## A. Samenspel: elke held versterkt de verdedigers
Cijfers staan per klasse in `config/Classes` onder `bond`.

| Held | Wat hij doet | Wat de verdedigers ermee doen |
|---|---|---|
| Warrior, SUNDER | De zware derde klap laat monsters wankelen (kort vastgehouden) en breekt ze open, 4 s. Earthbreaker: 6 s. | Opengebroken monsters krijgen 30% meer schade van verdedigers (`bond.bonus`; 40% was na meting te sterk). |
| Mage, IGNITE | Zijn vuur (bolt en Meteor) raakt een monster met gif of vlammen van een verdediger (Bea, Cinderwing). | De rest van het gif ontploft in één keer (1,5 keer) op alles binnen 7 studs. Daarna is het gif weg. Per bolt ontploft één monster, per Meteor hoogstens 6: die met het meeste gif. |
| Ranger, MARK | De zware derde pijl markeert het voorste doel, 5 s, één doel per Ranger. Arrow Storm markeert het sterkste monster in de regen. | Iedere verdediger die het doel kan raken schiet erop, wat hij ook gekozen had, met 15% meer schade. |
| Paladin, LIGHT | Bestaat al: aura en Holy Ground. | 15% tot 45% meer schade. |

Elke `bond` heeft `id` (`sunder`, `light`, `ignite`, `mark`), `name` en `text` om te tonen. Vecht de held vanzelf (`blow.auto`), dan
SUNDERt en MARKt hij niet: de derde klap is van de speler. Bea vergiftigt nu met elke steek; haar totale schade is gelijk gebleven.
Twee Warriors tellen niet op; de laatste krijgt de bonus op zijn naam.

De extra schade door samenspel telt per speler in `players[].bond` en komt in het resultaat als `team[].bond`.

## B. Golven met een karakter
`Waves.character(mapId, wave)` (server; de client krijgt het via `run.character`) geeft een id; `WaveKinds.title(id, mapId)` de naam om te tonen; `config/WaveKinds` heeft naam, tip en wie het beste antwoord is.

| id | Naam | Wat er komt | Beste antwoord |
|---|---|---|---|
| horde | Horde | de gewone mix | samen |
| rush | Stampede | bijna alleen snelle monsters, kort na elkaar | defenders |
| wall | Shield Wall | tanks in gesloten rij vooraan, de rest erachter. De tanks hebben een schildmuur: verdedigers doen er 35% schade op, de held breekt hem (4 keer schade op het schild) | hero |
| wings | Winged Escort | vliegers boven een tank (alleen op maps met vliegers) | defenders |
| pincer | Pincer | twee open poorten tegelijk, in twee stoten | both |
| mini | Champion | mini-baas met gevolg | hero |
| final | naam van de baas | eindbaas | both |

Minstens om de drie golven komt er een `hero`-golf en een `defenders`-golf. De totale gezondheid van een golf blijft ongeveer gelijk aan die van v13.

## C. Hard en Nightmare: een regel per map
`config/Rules`: `Rules.of(mapId, difficultyId)` geeft nil of `{ id, name, text, strong = bool, ... }`. Normal en Endless hebben geen regel.

| Map | id | Regel op Hard | Nightmare |
|---|---|---|---|
| Duskfall Village | roots | Grasping Roots: vanaf golf 2 grijpen wortels tijdens een golf geregeld een verdediger (die met de meeste schade, nooit twee keer dezelfde na elkaar). Hij doet niets tot een held er 1 s naast staat of ertegen slaat, of tot 14 s voorbij zijn. Dichtbij is 8 studs, een klap mag tot 12 (elke klap met de knop telt, ook zonder monster). Aan het einde van de golf laten ze los. | twee tegelijk |
| Tombs of the Sun Kings | sandstorm | Sandstorm: om de andere golf een zandstorm. Verdedigers zien 35% minder ver, behalve binnen 24 studs van een held. | elke golf vanaf 2, 45% |
| The Abyss Gate | shift | Shifting Gates: halverwege een golf verspringt de rest van de golf naar een andere open poort, 3 s vooraf aangekondigd. | twee keer per golf |
| de andere vier | | volgen pas als deze drie goed zijn | |

Maps met een regel krijgen minder extra levens via `tune`, zodat ze ongeveer even moeilijk blijven als nu. Op Nightmare heeft elke
eindbaas een derde fase.

## E. Eindbazen: drie aanvallen, een omslag en een moment voor de held
Elke eindbaas heeft `attacks` in `config/Monsters`. Alles wordt minstens 0,9 s op de grond aangekondigd. Ze komen om de beurt.
- `slam`: cirkel om de baas (bestaat).
- `line`: een baan op de grond, van de baas naar de dichtste held (of de drukste verdediger). Wie erin staat wordt geraakt, verdedigers verlamd.
- `spots`: drie tot vijf cirkels, één onder elke held, de rest op verdedigers.

Omslag: bij 50% leven stopt de baas en trekt een **WARD** op (10% van zijn leven). Verdedigers doen er 20% schade op, de held 5 keer
zoveel. Breekt hij binnen 9 s, dan wankelt de baas 3 s en krijgt hij zo lang 50% meer schade van iedereen. Breekt hij niet, dan
verlamt hij alle verdedigers binnen 45 studs voor 3 s. Daarna is hij in fase 2: aanvallen komen 25% sneller. Nightmare: bij 25% nog
een keer, fase 3.

Zo is het gebouwd (cijfers in `Balance.WARD`):
- "5 keer zoveel" is 5 keer wat een verdediger doet: de held doet zijn volle schade op de ward. In proefspelen duurt breken 1,5 tot 7,5 s.
- Eén grote klap slaat de ward nooit over: het leven zakt niet onder 50% (of 25%) voor de ward gestaan heeft. Opstaan (revive) komt daarna.
- Achter de ward staat de baas stil, valt hij niet aan, roept hij niets op en doet aanraken geen pijn. Vlag 2 (held) staat dan ook aan.
- Een aangekondigde aanval komt altijd, ook als de baas intussen vastgehouden wordt. Was hij al vast, dan begint hij er niet aan.
- De cirkel van `slam` loopt met de baas mee, `line` en `spots` liggen stil.
- Alle eindbazen houden `def.slam` (dezelfde tabel als hun slam in `attacks`).

## Snapshot-vlaggen (per monster, byte)
1 slow, 2 held, 4 burn, 8 shield, 16 enraged, **32 sundered**, **64 marked**, **128 braced** (schildmuur of ward staat nog).

## Nieuwe events (veld `t`)
- `sunder` { user, targets = {id}, time }
- `ignite` { user, id, x, z, radius, targets = {id}, damage }
- `mark` { user, id, time }
- `brace` { id } schildmuur staat; `braceBreak` { id, user } gebroken (user = nil als verdedigers het deden)
- `windup` krijgt `shape`: nil (de cirkel van een slam) { id, radius, time }; "line" { id, x, z, toX, toZ, width, time };
  "spots" { id, spots = { {x, z} }, radius, time }. `slam` volgt zoals vroeger bij de cirkel, nu ook met `radius`; `strike` { id, shape, towers = {id}, duration } bij de andere twee.
- `ward` { id, time } baas trekt de ward op; `wardBreak` { id, user, time } gebroken, hij wankelt `time` s; `wardFail` { id, towers = {id}, duration }
- `phase` { id, phase = 2 | 3 } meteen na `wardBreak` of `wardFail`
- `rooted` { tower, time }; `freed` { tower, user } (user = nil: vanzelf los, of de golf is voorbij). Een verkochte verdediger geeft geen `freed`.
- `storm` { on = bool, time } bij `on = false` is time 0
- `shift` { from = pad, to = pad, time } de poort verspringt over `time` s. Alles wat daarna nog komt, komt uit `to`; `from` is de poort waar het meeste uit zou komen
- `wave` krijgt `character`

## Nieuwe velden in `run`
- `character` id van de golf die komt of loopt; `nextCharacter` van die erna (nil na de laatste)
- `rule` id of nil; `stormLeft` seconden (0 = geen storm)
- `towers[id].rootedLeft` seconden (0 = vrij), `towers[id].near` = true als de verdediger in een storm scherp ziet dankzij een held
- `players[].bond` extra schade door samenspel
- resultaat: `team[].bond`; `firstWin` = true als deze map op deze moeilijkheid nog niet gewonnen was

## D. Finale
Wie The Abyss Gate op Normal wint, ziet voor het resultaat een korte finale (hoogstens 8 s, overal tikken slaat hem over): de eigen
held en de gebruikte verdedigers bij het kristal, daarna één kaart "HARD CHANGES THE RULES" met per map de regel uit `config/Rules`.

## F. De klap
Alleen bij de speler zelf: 0,04 s stilstaan in de slag van de held en van wat hij raakt (zware klap 0,07 s), nooit in lopen of camera.
Terugslag, geluid en schudden in dezelfde frame als de treffer. Instellingen (bewaard, `profile.settings`): `shake`, `flash`,
`hitstop`, elk aan of uit. Actie `Api.request("setSetting", { key, on = bool })`.

## Wie werkt waar
- Server: `src/server/run`, `src/shared/config`, `src/server/Main|PlayerData|Progress|Rewards`, `tests`, `tools/balance.luau`.
- Gevecht tonen: `src/client/world` behalve CameraRig, SlotView, HeroView, AvatarPose, Ambience.
- Interface: `src/client/ui`.
- Wereld, licht, camera, modellen: `src/server/world`, `src/shared/config/MapLighting`, `src/shared/models` en de uitzonderingen hierboven.
