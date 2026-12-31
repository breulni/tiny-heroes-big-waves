# Tiny Heroes, Big Waves — ontwerp

*Fase 6 (30 december 2026): na de eerste test door de eigenaar ("te kinderachtig", "sneller", "de waves duren te lang") omgebouwd van schattig naar duistere heroïsche fantasy. Wat hieronder staat is de huidige versie.*

## Hook
**Place your heroes. Then BECOME them.**

Je zet helden langs het pad zoals in elke tower defense, maar op elk moment kruip je in één van hen: je loopt zelf rond over het slagveld, slaat monsters terug en ontwijkt de klap van de eindbaas. Dat is de ene zin die op de thumbnail te zien moet zijn. "Fantasy tower defense" alleen is geen reden om te klikken: zie het onderzoek onderaan.

## Kernloop
1. Kies een map op de wereldkaart en een moeilijkheid, solo of co-op met 2 tot 4 spelers.
2. Plaats helden langs het pad met munten uit de run. Ze vallen vanzelf aan.
3. **FIGHT**: één tik op de grote knop linksonder en je bent zelf een van je helden. Lopen, STRIKE, met één tik naar je volgende held wisselen, de speciale aanval, en WAR CRY die het hele team versnelt.
4. Na golf 3, 7, 11 en 15 kiest iedereen één van drie **relieken**, zodat elke run anders loopt.
5. Na de laatste golf: sterren, een nieuwe map en na je eerste run een gratis held.

Een run op map 1 duurt 5 tot 7 minuten, op de latere maps 10 tot 14 (zonder versnellen). De oude 12 tot 18 minuten waren te lang: de gemiddelde Roblox-sessie is ongeveer 10 minuten.

## Helden, origineel, geen franchise
Zelfde beroepen als eerst, maar als krijgers. Vier vormen per held, elke vorm zichtbaar groter en gevaarlijker.

| Held | Rol | Zeldzaamheid | Laatste vorm |
|---|---|---|---|
| Bram Blackoven | brandende broden, schade in een gebied | common | Oven Titan |
| Finn Deephook | harpoen, trekt terug en vertraagt | common | Lord of the Abyss |
| Bea Hivemother | gifzwermen over meerdere monsters | common | Queen of Venom |
| Berta Forgebreaker | **jager**, snelle hamer, sterk tegen pantser | common | Iron Colossus |
| Gwen Thornveil | **jager**, wortels houden monsters vast | rare | Wrath of the Wild |
| Pip Blackpowder | kanon met lange reikwijdte | rare | Terror of the Tides |
| Wisp Stormcaller | kettingbliksem | epic | Living Storm |
| Cinderwing | **jager**, vuuradem in een kegel | legendary | Sky Tyrant |

**Jagers** blijven niet op hun plek. Ze lopen zelf op monsters af, binnen een vaste afstand van huis (34 tot 48 studs), en lopen terug als het rustig is. Laat je zelf een jager los, dan is dat zijn nieuwe huis; andere helden gaan terug naar hun plek. Precies drie van de acht helden jagen: als iedereen loopt, doet plaatsen er niet meer toe. Ze bereiken meer monsters en doen daarom minder schade per slag (Berta en Cinderwing ongeveer de helft).

## Maps
Een map komt vrij zodra je de vorige op Normal wint. Op de latere maps breken onderweg extra poorten open, zodat monsters van meer kanten komen.

| Map | Golven | Startmunten | Nieuw |
|---|---|---|---|
| Duskfall Village | 10 | 500 | één pad, leert het spel |
| Frostbreak Harbor | 15 | 550 | twee paden, ijsschilden, zeer snelle monsters |
| Dragonfire Pass | 20 | 600 | tweede poort halverwege, pantser, vliegers, monsters die in tweeën breken |
| The Shattered Crown | 20 | 700 | drie kanten, doden die weer opstaan |
| Blackwater Mire | 20 | 800 | 1,4x zo groot, 44 plekken, drie poorten, bruten die in drenkelingen uiteenvallen |
| Tombs of the Sun Kings | 20 | 900 | 1,9x zo groot, 52 plekken, lange wegen, snelle en vliegende monsters, zwaar pantser |
| The Abyss Gate | 20 | 1000 | 2,4x zo groot, 60 plekken, vier poorten in de hoeken, kristal in het midden, alle krachten samen |

De drie laatste maps hebben grotere hordes (10, 25 en 40% meer monsters) en betalen 15, 30 en 50% meer sterren. De camera toont eerst alleen de wegen die in gebruik zijn en zoomt uit als er een poort gaat openbreken.

- Monsterkrachten: schild, opstaan, splitsen, oproepen, grondklap die helden verlamt (rode cirkel: loop eruit), razernij.
- **Last Stand** op Normal en Hard: één keer per run, bij 5 levens, gooit het kristal alles terug.
- **Hulp voor wie vastzit:** wie nog nooit won, krijgt op map 1 Normal na elke nederlaag 12% zwakkere monsters, tot drie keer. De eerste poging blijft even zwaar.
- Moeilijkheden: Normal, Hard, Nightmare. **Endless** wisselt per week van map en heeft een weekranglijst.
- Co-op: munten en kristal gedeeld, 10% extra sterren per teamgenoot die minstens de helft meespeelt.

## Balans
Alle getallen staan in `src/shared/config`. `lune run tools/balance matrix` speelt elke map met een bot die niet zelf vecht.
- Startmunten per map, van 500 tot 1000 (tabel hierboven); elke extra speler brengt 65% mee. Niveau 2 kost 1,5x en niveau 3 kost 2,5x de plaatsingsprijs, de laatste vorm 2,5x.
- Kristal 20 levens: gewoon monster 1, mini-baas (elke 5e golf) 5, eindbaas alles.
- Richtlijn map 1, Normal, solo met starthelden: wie één held laat evolueren (rond minuut 2,5) en speciale aanvallen gebruikt, wint in 5 tot 6 minuten. Wie breed speelt wint met verlies. Wie geen speciale aanvallen gebruikt en niet evolueert, verliest. De oude versie was volgens de eigenaar te makkelijk.
- Sterren per gewonnen run van 15 golven: Normal 30, Hard 60, Nightmare 120, kortere maps naar verhouding minder. Verloren run: tot 60% naar verhouding van de gehaalde golven.
- Summon kost 50 sterren, kansen zichtbaar in de game: common 70%, rare 22%, epic 7%, legendary 1%. Pity: na 30 summons zonder epic of beter is de volgende gegarandeerd epic of beter.
- Actief spelen loont merkbaar, rustig spelen blijft mogelijk.

## Verdienmodel, geen pay-to-win
Alles is gratis haalbaar, betalen versnelt of versiert alleen.
- Summon-pack met sterren: 99, 299 en 999 Robux voor sterrenbundels. Kansen altijd zichtbaar, pity blijft gelden.
- Trait-reroll 49 Robux, ook met sterren te betalen.
- 2x sterren pas 299 Robux.
- Extra team-slot 199 Robux, ook met sterren.
- Battle pass per seizoen 499 Robux, cosmetica en sterren, geen exclusieve kracht.
- Helden-skins en kristal-skins 99 tot 399 Robux.
- Private server 99 Robux.

Geen betaalde held die gratis onbereikbaar is, geen kansen verbergen, geen trading van helden tegen Robux.

## Dagelijkse terugkeer en sessies
- Dagelijkse beloning die oploopt tot dag 7, dagelijkse quest, wekelijkse endless-ranglijst.
- Seizoensheld elke maand, oude seizoenshelden komen later in de gewone summon.
- Twee runs plus team- en summon-tijd geven een sessie van 15 tot 25 minuten.

## Wat het onderzoek zegt (30 december 2026)
- Bestaande tower defense met alleen "fantasy" blijft klein: de best vergelijkbare game piekte op ongeveer 3.700 gelijktijdige spelers en zakte naar 1.300. Een draai die je in één zin en één beeld snapt, groeide in drie weken van 0 naar 54.000.
- Originele tower defenses houden na hun piek 5.000 tot 17.000 spelers over. Realistisch goed resultaat voor ons: 1.000 tot 5.000. Een hit is mogelijk, niet waarschijnlijk.
- De eerste minuten beslissen: actie binnen 20 seconden, eerste evolutie binnen 3 minuten, geen lange uitleg, 2x snelheid gratis, goed te spelen op een gsm.
- Roblox kijkt naar doorspelen, snel vertrek (onder 1 en 3 minuten), speeldagen in vier weken en samen spelen.
- Nieuwe games zijn eerst alleen voor 16+. Voor jongere spelers moet de eigenaar zich verifiëren en moeten genoeg betrokken spelers de game gespeeld hebben. Zie `docs/PUBLISH.md`.
- Bewust niet gebouwd: ruilen, PvP, clans, een AFK-kamer, kansen van 0,01%.

## Mijlpalen
1. Fase 1 tot 5: kernspel, helden en opslag, maps en co-op, shop en dagelijkse beloning, lanceerbaar. Af.
2. Fase 6: stoere stijl, kortere runs, BECOME, relieken, monsterkrachten, vierde map.
3. Fase 7: drie grotere maps (zeven in totaal), 15 nieuwe monsters, meer startmunten, moeilijker, heldenanimaties en een wereldkaart.
4. Fase 8: FIGHT-knop, wisselen van held en drie jagers die zelf lopen.

## Stopcriteria na launch
- Dag 7: bounce onder 60 seconden en retentie dag 1 bekijken. Dag 1 onder 5% en sessie onder 5 minuten betekent kernloop stuk, één keer groot fixen, anders stoppen. Dag 1 vanaf 10% is mediaan, vanaf 15% sterk, dan pas ads overwegen.
- Dag 14: minder dan 100 dagelijkse spelers ondanks thumbnails en een update betekent parkeren.
- Dag 30: gemiddeld minder dan 50 gelijktijdige spelers en geen groei betekent stoppen, energie naar de volgende game.
