# Logboek

## 30 december 2026
Project opgezet door Muse op basis van het grondige marktonderzoek van 29 december 2026, waar Tiny Heroes, Big Waves nummer 3 was: tower defense met originele helden, hoge verdienste per speler in het genre, IP-risico vermeden met eigen beroepen en monsters als helden. Derde game naast Grow a Moon Farm, dat af is en op publicatie wacht, en Last Train Through the Fog, dat in een tweede sessie bouwt. Meteen als volledige game gestart omdat er nog veel Claude-usage over is tijdens de dubbele-usage-periode tot 4 januari 2027, geen prototype. Eigen repo en eigen Studio-place, sprintmodus met subagents, fase-branches, alles getest. Publiceren doet de eigenaar zelf.


## 30 december 2026, bouwsessie 1 (Claude Code, Opus 5.6)

### Fase 1: pad, golven en helden die vechten
**Gedaan**
- Studio-MCP gecontroleerd. De eigenaar wees Place1 aan als werkplaats: een lege, niet opgeslagen baseplate. Last Train stond ook open en is niet aangeraakt.
- Projectstructuur met Rojo, testharnas dat dezelfde specs buiten Studio (Lune) en in Studio kan draaien, balansbot.
- Simulatie op de server zonder Roblox-instanties: golven, monsters, plaatsen, aanvallen, munten, levens, winst en verlies, 1 tot 4 spelers.
- Kaart, helden, monsters, HUD, overzichtscamera, tutorial.
- Playtest: als iPhone 7 (kleinste scherm, touch-emulatie) binnen een minuut een held geplaatst en golf 1 gespeeld; daarna een volledige solo-run van 20 golven gewonnen via de echte remotes, zonder errors.

**Subagents** (elk in een eigen worktree, Sonnet tenzij anders vermeld)
- Wereld: drie kaarten, lobby en belichting. Helden: acht modellen in vier vormen. Monsters en effecten. HUD tijdens de run. Lobby, team en summon. Shop, daily, pass, endless-scherm en geluid.
- Tests voor de serversystemen: vond een echte bug in de vriendencheck. Security-review (Opus). Publicatieteksten: vond twee punten rond de regels voor betaalde willekeurige items.
- Opbrengst: zes grote onderdelen tegelijk klaar terwijl de hoofdsessie de simulatie, balans en server bouwde.

**Keuzes**
- MCP was niet voor dit project ingesteld. `.mcp.json` toegevoegd (zelfde server als bij Last Train); tijdens deze sessie liep het via een klein brugscript naar dezelfde StudioMCP.
- De wereld wordt uit code gebouwd (src/server/world) in plaats van met de hand in Studio. Place1 is niet opgeslagen; zo staat alles in git en is er niets te verliezen.
- Vaste plaatsingsplekken in plaats van vrij plaatsen: eerlijk, eenvoudig te controleren en met één duimtik te doen.
- Eén server heeft een lobby en meerdere runs tegelijk, elk in een eigen arena. Zo kan solo en co-op naast elkaar en ontmoeten spelers elkaar. Advies: 8 spelers per server.
- Overzichtscamera is standaard tijdens een run, met slepen en zoomen. Met "Walk" loop je rond met je avatar.
- Snelheidsknop is 1x of 1,25x. Bij 1,5x duurde een run 9,5 minuten, onder de ondergrens van 12.
- Verkopen geeft 50% terug. Tussen golven zit 12 seconden, voor golf 1 maximaal 45.
- Eerste held Baker Bram kan meteen evolueren, zodat elke nieuwe speler in de eerste run een evolutie ziet.
- Je kunt niet onbeperkt vasthouden of terugtrekken: monsters zijn daarna even immuun en bazen zijn grotendeels bestand.

**Geleerd**
- BillboardGuis werken alleen direct in PlayerGui, niet in een ScreenGui.
- De MCP-screenshot laat AlwaysOnTop-billboards weg. In het echte venster staan ze er wel.

### Fase 2: acht helden, summon en evolutie
**Gedaan**
- Alle acht helden met eigen aanval, vier zichtbare vormen en een speciale aanval die je zelf activeert.
- Summon op de server met zichtbare kansen, pity na 30, dubbele helden als evolutiemateriaal. Tijdens de garantie toont het scherm de echte kansen (epic 87,5%, legendary 12,5%).
- Opslag via ProfileStore (loleris, Apache 2.0, meegeleverd in src/server/lib) met sessie-locking.
- Team-scherm, evolutie ontgrendelen, traits.
- Balans met een bot die volledige runs speelt (`tools/matrix.sh`). "Power" is hoeveel extra monstergezondheid het team aankan; 1 is precies genoeg.

| Situatie | Power | Duur |
|---|---|---|
| Sunny Village Normal, starthelden, solo | 1,24 | 15,3 min |
| Zelfde, zonder speciale aanvallen | 1,08 | 16,3 min |
| Zelfde, op 1,25x snelheid | 1,24 | 12,2 min |
| Zelfde, 4 spelers | 1,30 | 14,9 min |
| Frozen Harbor Normal, starthelden | 1,10 | 17,8 min |
| Volcano Path Normal, starthelden | 1,18 | 15,4 min |
| Hard met volledig team | 1,10 tot 1,16 | 15,0 tot 17,5 min |
| Nightmare met topteam | 0,92 tot 1,18 | 17,7 tot 19,2 min |

De bot plaatst degelijk maar niet slim. Sunny Village op Nightmare vraagt dus betere plaatsing dan de bot doet; dat is bedoeld als uitdaging. Speciale aanvallen geven ongeveer 15% extra power, ruim onder de grens van een derde.

**Keuzes**
- Zeldzaamheid: Bram, Finn, Bea en Berta common; Gwen en Pip rare; Wisp epic; Dodo legendary.
- Evolutie: de Champion-vorm ontgrendel je één keer per held met kopieën en sterren. Daarna kost evolueren in een run 3,5x de plaatsingsprijs. Overbodige kopieën worden sterren.
- Nieuwe spelers krijgen 50 sterren, precies één summon.
- "Betere summon-kansen" bij hogere moeilijkheid: een gewonnen run op Hard geeft 1 en op Nightmare 2 Lucky Tickets, die een summon betere (ook zichtbare) kansen geven. Niet te koop.
- Verloren runs geven een klein beetje sterren (maximaal een kwart, naar rato van de gehaalde golven).

**Wat stuk ging en is opgelost**
- Veel Finns samen konden monsters eindeloos terugtrekken. Eén monster kan nu in totaal maximaal 70 studs terug.
- Vrienden konden kort meedoen om startmunten of dubbele beloningen te geven. Munten horen nu bij het aantal spelers op het moment dat een monster verschijnt, en alleen hele golven tellen mee.

### Fase 3, 4 en 5: maps, co-op, shop, graphics en lanceerklaar
Deze fases zijn grotendeels samen gebouwd, omdat dezelfde servercode alle drie draagt. Ze staan daarom samen op `fase-2-summon` in plaats van op drie aparte branches.

**Gedaan**
- Drie maps met eigen monsters en eindbaas, drie moeilijkheden, ontgrendelen per map, Endless met weekranglijst.
- Co-op tot 4 spelers met gedeelde munten en kristal, partijen in de lobby, joinen en vertrekken midden in een run. Helden van een vertrokken speler blijven staan.
- Shop, trait-reroll, extra teamplek, skins, daily, quest en battle pass. Alle aankopen worden op de server verwerkt.
- Graphics-ronde: bewegende helden en monsters, eigen effect per aanval, speelgoed-achtige maps en lobby, diepere knoppen en getekende iconen.
- Muziek per map met licentie van Roblox (APM), geluid per aanval, knop om alles stil te zetten.
- Screenshots voor de beoordeling op duidelijkheid staan in `screenshots/`, met toelichting in `screenshots/README.md`.

**Keuzes**
- Endless speelt elke week één vaste map, zodat de ranglijst eerlijk vergelijkt.
- Wie midden in een run joint, neemt een bescheiden bedrag munten mee; de golven schalen vanaf de volgende monsters mee.
- Aan een solo-run kunnen alleen vrienden meedoen. Een partij kan open of alleen voor vrienden zijn.
- Sterrenbundels, reroll en 2x sterren zijn verborgen in landen waar Roblox betaalde willekeurige items niet toelaat (PolicyService). Bij twijfel geldt de strenge versie.
- Koopt iemand iets wat die al heeft, dan komt er 2,5 ster per Robux voor in de plaats.
- De geluidsknop onthoudt de keuze alleen tijdens de sessie.
- Op telefoons gebruikt de interface de vrije ruimte naast de Roblox-knoppen, zodat er geen plaatsingsplek bedekt is.

**Wat stuk ging en is opgelost**
- De lobby werd tijdens een run uit het geheugen gehaald. Daarna waren de heldenbeelden en de "Open shop"-knoppen weg. De lobby blijft nu geladen.
- Na een run keek de camera in de lobby opzij. De Roblox-camera onthoudt een eigen hoek; die nemen we nu kort over.
- De spelerslijst lag op pc over de knop Leave, en je kon door dialogen heen klikken. Pips speciale aanval had een veel te grote explosie.
- Volcano Path was te druk en te fel om monsters te zien. De ondergrond is nu rustig en donker, met lava aan de randen.
- De rij speciale aanvallen bedekte de helden onderaan het pad. De camera laat daar nu ruimte.

**Subagents**
- Review van de clientcode: 12 bevindingen, allemaal opgelost.
- Drie graphics-agents, elk in een eigen worktree: helden/monsters/effecten, interface, maps/lobby/licht. Samengevoegd zonder conflicten van betekenis.

**Getest**
- 136 unittests (gedraaid buiten Studio met Lune), waaronder willekeurig spelen en vervalste verzoeken: allemaal geslaagd.
- Co-op-test met 3 echte clients: 72 van 72 controles goed.
- Stresstest met 4 clients op Nightmare en Endless: 26 van 26 goed. Er werd 23 keer midden in een run vertrokken en teruggekomen; beide runs liepen vanzelf af (Nightmare gewonnen, Endless verloren in golf 38).
- Ook bekeken op iPhone 16 Pro en iPad 9: niets onder de camera-uitsparing of buiten beeld.
- Eerste minuut met echte kliks: held geplaatst na ongeveer 8 seconden.
- Op pc en als iPhone 7: plaatsen, upgraden, evolueren, speciale aanvallen, winnen, verliezen, opnieuw spelen, summon, team, reroll, daily, pass, endless, shop met nagebootste aankoop.
- Prestaties op deze pc: 60 beelden per seconde in golf 18. Op een echte telefoon is dat nog niet gemeten.

**Nog niet getest (kan pas met een opgeslagen game, of met de eigenaar)**
- Echt opslaan: Place1 staat niet op Roblox, dus de opslag draait op een nepversie. De sessie-locking zelf komt van ProfileStore.
- Echte aankopen: de product-ID's moeten nog aangemaakt worden.
- Een echte telefoon of tablet (alleen nagebootst), een controller en console. Knijpen om te zoomen.
- Of de muziek mooi past: Claude kan niet luisteren.
- Echte vrienden, private servers en de weekranglijst op echte servers.

**Bekende zwakke plekken**
- Sunny Village op Nightmare vraagt slimme plaatsing; mogelijk te zwaar voor jonge spelers. Kijk naar het winstpercentage.
- Acht helden is weinig om te verzamelen. Hoe snel spelers ze allemaal hebben, weten we pas uit de cijfers.
- Verwijderverzoeken (RTBF) voor de weekranglijst moeten met de hand, zie `docs/PUBLISH.md`.

**Advies voor de eerste update**
Een seizoensheld met een eigen taak die nu ontbreekt, bijvoorbeeld een held die andere helden versterkt, samen met een nieuw seizoen in de pass. Gratis haalbaar via het gratis spoor. Beslis pas na een week cijfers uit ANALYTICS.md: eerst het vertrek in de eerste minuut, dan pas nieuwe inhoud.

**Alleen de eigenaar kan dit**
Place1 opslaan op Roblox, leeftijd/ID verifiëren, producten aanmaken en ID's doorgeven, icoon en thumbnails maken met de prompts, vragenlijst invullen en publiceren. Stappen staan in `docs/PUBLISH.md`, de testlijst in `docs/TESTLIJST.md`.

## 30 december 2026, dashboard voor de gsm (Claude Code, Opus 5.6)
- Artifact "Agents aan het werk" gemaakt: toont welke sessies bezig zijn of wachten, wat elke subagent doet, eindrapporten, een tijdlijn en de voortgang per game.
- `tools/dashboard/collect.ps1` leest alleen mee met de lokale sessiebestanden, TASKS.md en git van de games. Een Haiku-subagent zet de stand in het artifact. Herstarten kan met `/dashboard`.
- Keuze: geen hooks in de algemene instellingen, want die zouden in alle lopende sessies ingrijpen en het is niet gedocumenteerd of ze bij de artifact-server kunnen.
- Beperking: het dashboard volgt alleen zolang de pc aan staat en de sessie met de volger open is. Na 12 minuten zonder nieuws zegt de pagina dat zelf.
- De bestanden zelf zitten in commit d51ea12, omdat een andere sessie op dezelfde branch ze meenam.
- Subagents: een voor onderzoek naar hooks, een als volger.
- Uitbreiding: de laatste testbeelden staan nu ook op het dashboard. `collect.ps1` haalt Studio-opnames en ingelezen gameschermen uit de sessiebestanden, verkleint ze en bewaart er zes per sessie. Werkbeelden zoals texturen vallen weg op hun vorm; dat is een vuistregel, geen zekerheid.
- De sessie "Meerdere repos in VS Code" voegde toe dat sessies uit de gedeelde map `Documents\Roblox` meetellen en altijd een game krijgen.
- De testbeelden staan per game in een eigen rij, de game met het nieuwste beeld bovenaan.
- Nieuw ontwerp voor het dashboard: robotjes voor de agents die nu werken, en per game een poster in eigen kleur met het drukste recente testbeeld. Sessies staan nu bij hun game.

## 30 december 2026, fase 6: stoer, sneller, en word je held (Claude Code, Opus 5.6)
**Aanleiding.** De eigenaar speelde en vond het "te kinderachtig" en "een kinderspel", de golven te lang, map 1 "heel easy", en wilde meer ingangen, nieuwe maps na winst en onderzoek naar wat populair is. Gekozen: stoere fantasy, zelfde beroepen maar stoerder.

**Onderzoek, kort** (volledig in GAME.md)
- "Fantasy tower defense" alleen is geen reden om te klikken. Spellen die doorbreken hebben één zin die blijft hangen. De onze: **Place your heroes. Then BECOME them.**
- Een sessie duurt meestal zo'n 10 minuten, dus runs zijn nu korter: map 1 duurt ongeveer 5 tot 7 minuten in plaats van 12 tot 18. Dat wijkt bewust af van de oude regel in CLAUDE.md; GAME.md is aangepast.
- Realistisch goed resultaat: 1.000 tot 5.000 spelers tegelijk. Stopregel: minder dan 8% komt de dag erna terug, of sessies korter dan 7 minuten, na twee verbeterrondes.

**Gedaan**
- Alle helden, monsters en decor zijn nieuwe 3D-modellen (99), gemaakt met de generator in Studio. `tools/models` maakt ze opnieuw uit een lijst met omschrijvingen.
- Vier maps en de lobby in donkere fantasy. Frostbreak Harbor, Dragonfire Pass en The Shattered Crown krijgen tijdens de run extra ingangen.
- Je kunt een geplaatste held worden: zelf lopen, slaan en de speciale aanval richten, op toetsenbord, touch en controller. De server beslist over positie, bereik en schade.
- Relieken kiezen tussen golven, monsters met eigen krachten, War Cry, Last Stand, doelkeuze, NEXT MAP na winst voor het hele team.
- Interface, effecten, camera en geluid opnieuw.
- Heldenmodellen en monsters die voor de camera staan terwijl jij een held bent, worden glazig.

**Keuzes**
- Wie nog nooit won, krijgt op map 1 Normal na elke nederlaag 12% zwakkere monsters, tot drie keer. Een testspeler met slordige plaatsing verloor in golf 8; zonder hulp haakt zo iemand af. Een eerste poging blijft even zwaar, want de eigenaar vond map 1 te makkelijk.
- Map 1 op Nightmare kreeg een eigen factor (0,85). Door de korte map kunnen helden daar minder groeien en was hij zwaarder dan de laatste map.
- Drie monsters werden door Roblox afgekeurd en zijn milder omschreven: Scamper, WalrusWarden en MagmaShell.

**Wat stuk ging en is opgelost**
- Zwakke modellen (onder andere Bram, Finn en de eerste eindbaas) opnieuw gemaakt.
- Studio-vensters lopen vol bij veel testrondes; het voorbeeldvenster wordt nu regelmatig opnieuw geopend.

**Subagents** (elk in een eigen worktree)
- Interface buiten het gevecht, lobby, gevechtsscherm, arena's 1 en 2, arena's 3 en 4, effecten en camera. Alles samengevoegd zonder conflicten van betekenis.
- De effecten-agent mat 58 tot 60 beelden per seconde met 20 helden en 47 monsters op deze pc. De telefoonsimulatie draait op dezelfde pc en zegt dus niets over een echte telefoon.

**Balans** (testspeler, `tools/matrix.sh`; 1,00 = net genoeg)
| Map | Starters Normal | Sterk team Hard | Sterkste team Nightmare |
|---|---|---|---|
| Duskfall Village | 1,57 | 1,27 | 1,10 |
| Frostbreak Harbor | 1,16 | 1,16 | 1,05 |
| Dragonfire Pass | 1,21 | 1,30 | 1,27 |
| The Shattered Crown | 1,21 (vol team) | 1,21 | 1,08, verloren in golf 15 |

**Getest**
- 158 unittests geslaagd (buiten Studio met Lune), selene 0 fouten.
- Co-op met 3 echte clients: 92 van 92 controles goed, waaronder elkaars held niet kunnen overnemen, samen een reliek kiezen en samen naar de volgende map.
- Stresstest met 4 clients op Nightmare en Endless: 26 van 26 goed, 12 keer vertrokken en teruggekomen. Nightmare gewonnen, Endless verloren in golf 42.
- Volledige eerste run via de echte knoppen en verzoeken: slordig spel verliest in golf 8, redelijk spel wint in 5,5 minuten met 6 levens over. Daarna gratis held en volgende map.
- Alle menu's en een baasgolf bekeken op pc en iPhone 7 (nagebootst); de vier maps als held. Geen fouten in de console.

**Nog niet getest**
- Een echte telefoon: framerate, touch-besturing van de held en opwarming. Dit is het grootste risico, want de nieuwe modellen zijn zwaarder.
- Een echte controller, echt opslaan en echte aankopen.
- Of de muziek en geluiden passen: Claude kan niet luisteren.
- Een echte tablet (nagebootste iPad bekeken: lobby, wereldkaart, helden, shop, map 1 van boven en als held).

**Bekende zwakke plekken**
- Acht helden is weinig om te verzamelen.
- Sommige modellen zijn matig van dichtbij: lavarotsen, grafstenen, banieren, walvisbotten.
- Frostbreak Harbor heeft op Nightmare weinig marge (1,05) en The Shattered Crown wordt daar door de testspeler verloren. De testspeler wordt zelf geen held; een mens heeft dus meer kans.
- De naam "Tiny Heroes, Big Waves" past niet meer bij de stijl. Voorstellen staan in `docs/PUBLISH.md`; de eigenaar kiest.

**Testplace bijgewerkt (30 december 2026, op vraag van de eigenaar, om op de gsm te testen)**
- De privé-place Tiny-Heroes-Test bevat nu de nieuwe code en alle 99 modellen, opgeslagen als versie 4. De oude testhulp is eruit. Versie 3 is de vorige stand.
- Versie 4 is op vraag van de eigenaar gepubliceerd in deze privé-testplace. De place is nog altijd privé; er is niets openbaar gezet.
- Schaduwen staan nu expliciet uit in het project; in een place uit het Studio-sjabloon stonden ze aan.
- In zo'n place is de grond lichter dan in ons testbestand, vermoedelijk door de nieuwere standaardtexturen van Roblox. Nog bij te stellen.

## Fase 7: grotere maps, moeilijker, coolere helden (nacht van 30 op 31 december 2026)

Aanleiding: de eigenaar speelde alle maps op de gsm. "Het is leuk", "draaide heel vlot". Vraag: extra maps die steeds groter worden, meer startmunten, iets moeilijker, coolere animaties.

**Gebouwd (hoofdsessie)**
- Drie maps: Blackwater Mire (188 × 112 studs, 44 plekken, 3 poorten), Tombs of the Sun Kings (220 × 128, 52 plekken, 3 poorten) en The Abyss Gate (252 × 144, 60 plekken, 4 poorten, kristal in het midden). Een gewone map is 156 × 96.
- 15 nieuwe monsters op bestaande krachten, grotere hordes per map (`crowd`), meer sterren per latere map (`stars`).
- Startmunten per map: 500, 550, 600, 700, 800, 900, 1000 (was overal 350).
- Camera: toont alleen de wegen die in gebruik zijn en zoomt uit, één golf voor een poort openbreekt. Wie zelf schuift of zoomt, houdt zijn beeld.
- Helden splitsen: `tools/models/segment.luau` haalt een heldenmodel uit elkaar in romp, armen en benen, zodat ze echt kunnen lopen en uithalen. Klaar voor Bram (4 vormen) en Bea (vorm 1).

**Keuzes**
- De maps zijn moeilijker gemaakt via `hpScale` en `tune` (per moeilijkheid) in plaats van met nieuwe regels. `nightmareScale` is vervangen door `tune`.
- Monsters op de drie grote maps lopen sneller, anders duurt een golf te lang.
- Monsters zonder eigen model dragen tijdelijk een bestaand model in een andere kleur (`STAND_INS` in `tools/models/build.luau`). Zodra het echte model bestaat, neemt dat het over.

**Balans** (testspeler die zelf geen held wordt; 1,00 = net genoeg)
| Map | Normal | Hard | Nightmare |
|---|---|---|---|
| Duskfall Village | 1,33 (starters) | 1,18 | 1,16 |
| Frostbreak Harbor | 1,18 (starters) | 1,16 | 0,98 |
| Dragonfire Pass | 1,03 (starters) | 1,10 | 1,08 |
| The Shattered Crown | 1,16 (vol team) | 1,10 | 1,10 |
| Blackwater Mire | 1,16 (vol team) | 1,18 | 1,08 |
| Tombs of the Sun Kings | 1,16 (vol team) | 1,13 | 1,03 |
| The Abyss Gate | 1,21 (vol team) | 1,10 | 1,10 |

**Account geweigerd (30 december, rond 23:45)**
- Tijdens het maken van de modellen weigerde Roblox plots elke aanvraag van het account met "User is moderated". Vlak daarvoor was één beschrijving, een knielend demonenbeeld, afgekeurd. Of dat de oorzaak is, is niet zeker: ook andere projecten gebruiken dit account.
- Meteen gestopt met modellen maken en uploaden. Beschrijvingen met demonen en schedels zijn herschreven. Er wordt niets meer gemaakt tot de eigenaar het bericht op roblox.com heeft gelezen.
- Gevolg: 7 van de 39 nieuwe modellen bestaan (decor); 32 ontbreken, waaronder alle 15 monsters.

**Subagents**
- Abyss Gate: arena met gloeiende scheuren, leegte rondom en vier poorten. Bij het samenvoegen maakte ik de scheuren dunner en zwakker, ze leken op wegen.
- Moeras en woestijn: twee arena's binnen het onderdelenbudget (421 en minder), met lichtbundels en nevel in plaats van losse onderdelen.
- Wereldkaart: een reis langs zeven plekken die steeds groter worden, met slot en sterren per plek.
- Heldenanimaties: zie hieronder.

**Moeras bijgewerkt (hoofdsessie)**
- De eerste versie was op het telefoonscherm één groene vlek met een oever van halve cirkels. Nu: donkerblauw water, warme modder, lichte wegen, lantaarnlicht langs de weg en een grillige oever. Groen blijft alleen over bij de poorten en de heks.
- Geleerd: beoordeel een arena op het beeld van de telefoon tijdens een golf, niet van dichtbij in de editor.

**Heldenanimaties (subagent, samengevoegd)**
- Elke held vecht in reeksen van slagen met een zwaardere afsluiter, met lichtbogen, uithalen en natrillen. Plaatsen is een inslag, evolueren het grootste moment. De spelregels en het moment van de schade zijn gelijk gebleven.
- Sneller dan voorheen: 0,47 ms per beeld met 32 helden (was 1,26 ms), gemeten op deze pc.
- Alleen Bram (alle vormen) en Bea (vorm 1) hebben losse armen en benen; de andere helden bewegen als één geheel tot het account weer werkt.
- Op de grote maps worden helden groter getekend (`figures`), behalve de held waarmee je zelf loopt: die vulde anders het scherm.

**Testspeler verbeterd, balans opnieuw**
- De test met willekeurig spel dekte maar drie maps. Op alle zeven vond hij twee dingen: een gesplitst monster kon net voorbij het einde van zijn weg verschijnen (opgelost), en willekeurig klikken won Tombs of the Sun Kings 21 van de 36 keer op Normal.
- Oorzaak: de testspeler zette zijn helden bij één weg en liet de tweede onbewaakt. Daardoor leek de map moeilijk en stonden de monsters veel te zwak. Hij probeert nu vier manieren om wegen te bewaken en telt de beste.
- Daarna bijgesteld: Tombs (`hpScale` 0,21 naar 0,36), The Shattered Crown (0,52 naar 0,68) en Blackwater Mire (0,54 naar 0,57). De tabel hierboven is de nieuwe stand.
- Controle: ruim 1000 willekeurige potjes met komende en gaande spelers zonder fout tegen de regels. Willekeurig klikken wint op de drie nieuwe maps nu 3 van de 324 keer.
- Geleerd: meet balans nooit met één speelstijl.

**Stand aan het eind van de nacht**
- Getest op het samengevoegde geheel: 160 unittests, 1000 willekeurige potjes, een versnelde run op The Abyss Gate van golf 1 tot de overwinning (pc) en gevechten op moeras en woestijn (iPhone 7 nagebootst, 60 fps met 12 helden op 2x). Geen scriptfouten.
- Niet getest: co-op met meerdere echte vensters (te weinig vrij geheugen, dat risico nam ik niet met andere Studio-vensters open), het uiterlijk met alle texturen, specials van alle helden met het echte model, en een echte telefoon.
- Daarom nog niet naar main en niet naar de testplace.

**Als het account weer werkt, in deze volgorde**
1. De 32 ontbrekende modellen maken (`tools/models/generate.luau`), daarna de andere 24 heldvormen splitsen (`tools/models/segment.luau`) en `lune run tools/models/build`.
2. Alles op beeld nalopen met texturen, vooral de monsters met een geleend model, de poort van The Abyss Gate en de losse armen.
3. Co-op- en stresstest, eigen muziek voor de drie nieuwe maps.
4. Na akkoord van de eigenaar: testplace bijwerken.

## 31 december 2026: account terug, modellen af (Claude Code, Opus 5.6)

**Waarom het account dicht ging**
- De eigenaar stuurde het bericht van Roblox: "seksuele content", met een plaatje van één model. Dat was het beeld "kneeling horned demon statue" voor The Abyss Gate. De modelgenerator maakte daar zelf een knielende vrouw met een bijna bloot lijf van. De fout zat in onze beschrijving: een mensfiguur zonder een woord over kleding.
- Nagekeken: alle 402 onderdelen die in de game zitten, zijn goedgekeurd.

**Wat dit moet voorkomen**
- Alle beschrijvingen herschreven: alleen pantser, stof en materiaal. Beelden zijn nu een stenen helm of een stenen gezicht in plaats van een figuur.
- `tools/models/safety.luau`: lijst met woorden die nooit verstuurd worden. `lune run tools/models/check` controleert alles.
- `generate.luau` stopt helemaal bij de eerste weigering en laat `STOPPED.txt` achter. Weigering binnen enkele seconden: alleen de tekst, niets gemaakt. Weigering later: het plaatje, en dan eerst de eigenaar vragen.
- De andere 24 heldvormen worden niet gesplitst. Losse lichaamsdelen uploaden is het risico niet waard; de helden bewegen als één geheel ook goed.

**Gemaakt**
- 14 monsters en 17 decorstukken. De Marsh Leaper werd twee keer op de tekst geweigerd en houdt een geleend model in een andere kleur.
- Eigen muziek voor de drie maps (APMOfficial): Threat Of Death, Foundation Of An Empire A, Domination A. Claude kan niet luisteren, dus de eigenaar moet oordelen.
- Heksenhut, totems, tempel en steenkoppen donkerder; het moeras iets lichter.

**Getest**
- 160 unittests. Gevechten op alle drie de maps op een nagebootste iPhone 7, met alle texturen.
- Co-op met drie vensters: 87 van 92 goed. Twee controles verwachtten nog het oude startgeld (test aangepast, leest het nu uit de config), drie zagen een melding van Studio over texturen. In de logboeken staat geen enkele scriptfout. De test is na die aanpassing niet opnieuw gedraaid: het geheugen liep vol omdat er ook vensters van andere games openstonden.
- Niet gedaan: de stresstest met vier vensters, om dezelfde reden.
- Geleerd: controleer het vrije geheugen vlak voor een test met meerdere vensters, niet erna. Vier vensters vragen ongeveer 6 GB.

**Testplace bijgewerkt (31 december 2026, met akkoord van de eigenaar)**
- Tiny-Heroes-Test staat op versie 5 en is gepubliceerd: code gelijk aan deze branch, 138 modellen. Door Roblox goedgekeurd, zichtbaarheid nog steeds privé. Versie 4 is de vorige stand.
- Eén keer gestart in Studio: lobby goed, geen scriptfouten.
- De branch gaat naar main zodra de eigenaar deze versie heeft gespeeld.

## Fase 8: vecht zelf mee (31 december 2026)
**Waarom**
- De eigenaar vroeg om zelf als held te kunnen vechten. Dat kon al sinds fase 6, maar het zat achter een tik op een held en een knop in een zijpaneel, met uitleg na golf 2 die na 7 seconden verdween. Les: de hook van de game mag nooit verstopt zitten.
- Daarna: "dan zit je vast aan die toren, ik wil een paar heroes die ook kunnen bewegen". De eigenaar wil ook altijd eerst kritische feedback op een idee, dan pas bouwen.

**Keuzes**
- FIGHT staat linksonder: die hoek was leeg, en na de tik zit de duim meteen op de loopstick. Het vakje met de volgende golf staat er nu boven. De knop neemt de held die je het laatst was, anders die waar je het meest aan uitgaf. Toets R; tijdens het vechten wisselt R naar de volgende held.
- De uitleg verschijnt bij iedereen die nog nooit zelf vocht, hoeveel runs hij ook speelde (`stats.fights`).
- Precies drie van de acht helden jagen (een unittest bewaakt dat). Lopen ze allemaal, dan is plaatsen niets meer waard. Bestaande helden, dus geen nieuwe beelden en geen risico voor het account.
- Een jager houdt zijn prooi tot die dood is of te ver van huis, anders rent hij heen en weer. Losgelaten door een speler woont hij waar hij stond. Zijn plek blijft bezet.
- Berta en Cinderwing doen ongeveer de helft van hun vroegere schade per slag: met alleen draken hield de bot op map 1 monsters met 3,7 keer zoveel leven tegen. Hard en Nightmare opnieuw afgesteld: het sterkste team haalt 1,05 tot 1,33 met 1 speler (vier spelers op de vulkaan 1,98, was 1,53).

**Gevonden en opgelost**
- STRIKE wachtte per held, niet per speler. Loslaten en opnieuw nemen gaf meteen een nieuwe slag. Nu per speler, op de server.
- Snapshots houden rekening met lopende helden en blijven onder de limiet van 1000 bytes.
- Decor vlak voor de camera verdwijnt zolang je een held bent; bij de poort zat er een steen voor je neus.

**Getest**
- 165 unittests, waaronder willekeurige runs op alle maps met de regel dat alleen jagers van hun plek mogen.
- Nagebootste iPhone 7: 60 beelden per seconde op The Abyss Gate met negen jagers.
- Nieuwe test met twee spelers (`duo`): 26 van 26 goed.
- Niet gedaan: de co-op-test met drie vensters. Bij de start zakte het vrije geheugen onder 200 MB, dus afgebroken; er stond ook een venster van een andere game open. Een echte telefoon is ook nog niet getest.
- Geen subagents ingezet: alles raakte dezelfde paar bestanden.

**Testplace bijgewerkt (31 december 2026, met akkoord van de eigenaar)**
- Tiny-Heroes-Test staat op versie 6 en is gepubliceerd: code gelijk aan deze branch. Door Roblox goedgekeurd, nog steeds privé. Versie 5 is de vorige stand.
- Nog bij te stellen: de vulkaan op Nightmare is met vier spelers en het sterkste team makkelijker geworden (1,98, was 1,53).

## Fase 9, stap 1: Warrior en Ranger (31 december 2026)
**Gedaan**
- Voor elke missie kies je een held. Je eigen Roblox-avatar krijgt het harnas en het wapen van die klasse, loopt met de gewone Roblox-besturing en vecht met ATTACK (ingedrukt houden) en een speciale aanval. Zodra de eerste golf komt, sta je vanzelf op het slagveld. BUILD en FIGHT wisselen tussen kaart en held.
- Een geplaatste held overnemen en de drie jagers zijn weg. Verdedigers staan weer stil, met de balans van fase 7 als begin.
- Zeven modellen gemaakt, alleen harnas en wapens. Niets geweigerd.

**Keuzes**
- In de game heet de speler "hero" en heten de geplaatste figuren "defenders". Anders is "hero" twee dingen tegelijk. In de code blijft het heroId, om opgeslagen gegevens niet te breken.
- Schade van een held is een deel van de levenspunten van een gewoon monster in die golf, zodat hij nooit nutteloos of te sterk wordt.
- De server leest waar de avatar staat en laat de held daar met een maximale snelheid naartoe gaan. Teleporteren levert dus niets op.
- `Controls.luau` zet lopen aan en uit voor beide soorten Roblox-besturing. Zie "Waarom lopen niet lukte".

**Balans**
- Met een held werd het spel 1,3 tot 2 keer makkelijker, dus de monsters zijn per map 19 tot 37% taaier. Een extra speler telt voor 100% mee (was 75%). De testspeler wint alles, met op Normal een marge van 1,27 tot 1,98 en op Nightmare van 1,03 tot 1,76. De testspeler vecht zonder pauze; een mens heeft minder marge.
- Bekend: de Ranger scoort op de late maps wat hoger dan de Warrior.

**Getest**
- 168 unittests. Twee spelers met echte verzoeken: 36 controles, ook teleporteren, dubbel aanvallen, een gesloten klasse, neergaan en vertrekken midden in een gevecht.
- Nagebootste iPhone 7: lopen met de duimstick voor en tijdens een golf, ATTACK ingedrukt houden, speciale aanval, knock-out, BUILD. 60 beelden per seconde op The Abyss Gate, gemeten op de pc.
- Stuk en opgelost: harnas bleef aan na een missie; haar en hoed bleven onzichtbaar.
- Nog niet: de echte gsm, en drie of vier spelers tegelijk.
- Geen subagents ingezet: server, besturing en knoppen hingen te nauw samen.

**Waarom lopen niet lukte op de gsm (opgelost)**
- De echte testplace gebruikt de nieuwe besturing van Roblox (`Workspace.PlayerScriptsUseInputActionSystem`): `PlayerModule` zit daar in StarterPlayer in plaats van in PlayerScripts. Versie 6 zocht op de oude plek, vond niets en liep dus nooit. Het testbestand op de pc had de oude besturing, daarom was de fout daar niet te zien.
- Gevonden toen de nieuwe versie in de echte testplace niet vanzelf naar de held ging. Beide projectbestanden zetten de instelling nu op Enabled, zodat het testbestand hetzelfde doet als de echte place.
- Les: test besturing altijd ook in de echte testplace, niet alleen in het gebouwde bestand.

**Testplace bijgewerkt (31 december 2026, met akkoord van de eigenaar)**
- Tiny-Heroes-Test staat op versie 9 en is gepubliceerd: code gelijk aan deze branch, door Roblox goedgekeurd, nog steeds privé. Versie 7 en 8 zijn bewaard maar nooit gepubliceerd; versie 6 is de vorige stand.
- In die place getest op een nagebootste iPhone 7: duimstick, ATTACK, speciale aanval, BUILD en FIGHT, en met het toetsenbord op de kaart, als held en in de lobby.

**"Hij vliegt precies" (test van de eigenaar op de gsm, 31 december 2026)**
- Lopen lukt nu op de echte gsm, maar de held leek te vliegen. Gemeten oorzaken: de zwaardanimatie van Roblox zet ook de benen vast in spreidstand, dus wie liep en aanviel gleed over de grond. En na een knock-out hing de avatar boven de grond.
- `AvatarPose.luau` tekent eigen zwaaien op alleen armen en bovenlijf: drie slagen en een grondslag voor de Warrior, boog spannen en een schot omhoog voor de Ranger. De benen rennen met en zonder aanval nu gelijk (gemeten). Tijdens het lopen draait alleen het bovenlijf naar het monster; sta je stil, dan draait de hele held.
- Knock-out: voeten op de grond en voorovergebogen. De hint zonder verdedigers wijst in het gevecht nu naar BUILD.

**De held valt ook vanzelf aan (vraag van de eigenaar, 31 december 2026)**
- "Ik wil ook dat hij als je niet manueel vecht hij zelf aanvalt naar de monsters in range." De server doet dat, een seconde na de laatste eigen aanval, ook als de speler op de kaart kijkt.
- Keuze: vanzelf is 1,6 keer trager en zonder de zware derde klap, ongeveer de helft van de schade. Anders is ATTACK zinloos.
- Doorgerekend met een Warrior die nooit op een knop drukt: de meeste maps op Normal net gewonnen, map 1 met de starthelden net verloren (0,96), en Hard en Nightmare vaak verloren. Met zelf vechten wint dezelfde testspeler alles.
- 170 unittests. Gespeeld op een nagebootste iPhone 7: vanzelf, op de kaart, ATTACK vasthouden en weer loslaten.
- Test met twee spelers: 38 controles, ook dat je de ander ziet rennen en zwaaien. Die test vond dat een druk op ATTACK vlak na een automatische slag geweigerd werd; de eigen slag gaat nu altijd voor.
- Tiny-Heroes-Test staat op versie 10 en is gepubliceerd, met akkoord van de eigenaar. Vooraf in die place gespeeld op een nagebootste iPhone 7: duimstick, vanzelf aanvallen, ATTACK en de speciale aanval. Nog steeds privé.

**Reliëf, speciale aanvallen vanzelf en minder golven (vragen van de eigenaar, 31 december 2026)**
- "Kan je de maps ook wat relief geven? Bergen, lava,... als een ranged op een berg staat is zijn range wat grooter." Advies was eerst alleen de vulkaan; de eigenaar koos "doe de rest ook", dus alle zeven maps.
- "De special skills van de toren moeten ook automatisch kunnen gaan. Misschien iets minder sterk." Gebeurt na 4 seconden, met 65% van de schade. Telt niet mee voor de dagopdracht.
- "Zijn er ook niet wat teveel waves?" Van 10/15/20/20/20/20/20 naar 8/10/12/12/15/15/15. Poorten en relikwieën komen vroeger, sterren per golf iets omhoog zodat map 1 evenveel betaalt als voorheen.
- `shared/Terrain` beslist op de server en tekent op de client met dezelfde getallen. `world/Relief` bouwt de heuvels en haalt decor weg dat in de weg staat. `world/Footing` toont wat de grond met je held doet.
- Balans: met de extra kracht en minder golven werd alles te makkelijk (marge tot 2,75), dus de monsters zijn sterker. Nu Normal 1,4 tot 1,8 en Nightmare 1,2 tot 1,7. Wie nooit op een knop drukt, verliest op map 1 vaak nipt.
- Fouten gevonden door de nieuwe tests: wie maar 2 van de 8 golven meedeed kreeg een hele overwinning (nu telt meedoen vanaf golf 2), en de lava lag tegen de startplek van de vulkaan (rivier verlegd).
- 176 unittests, 38 controles met twee spelers. Gespeeld op een nagebootste iPhone 7: toren op een berg, zelf de berg op, lava, ijs, water, speciale aanvallen vanzelf.
- Niet gemeten: beeldsnelheid op een echte gsm. Elke map kreeg 44 tot 66 extra onderdelen.
- Tiny-Heroes-Test staat op versie 11 en is gepubliceerd, met akkoord van de eigenaar. Vooraf map 1 in die place gespeeld op een nagebootste iPhone 7: berg op, vanzelf aanvallen, speciale aanvallen vanzelf, 60 beelden per seconde op de pc. Nog steeds privé.

**Skins en combo's (vragen van de eigenaar, 31 december 2026)**
- "Steek in alle games veel skins. Geen pay 2 win maar veel skins", "Ja, zeker verschillende soorten zwaarden etc" en "En misschien combos?"
- Honderd nieuwe looks: 42 wapens (10 soorten zwaarden, bijlen en hamers, 7 soorten bogen), 20 harnassen met hoorns, kroon, cape of vleugels, 32 skins voor verdedigers en 6 kristallen. 52 verdien je door te spelen, 48 koop je met sterren. Geen enkele kost Robux, dus ook geen nieuwe producten om in te stellen.
- Nieuw scherm Wardrobe: passen voor je koopt. Bereikbaar vanuit de lobby en vanuit de heldenkeuze. In de lobby zien anderen nu wat je draagt. Een melding toont wat je net verdiende.
- Wapens zijn uit losse onderdelen gebouwd, dus niets nieuw gegenereerd en niets langs de moderatie.
- Combo's: elke wapensoort heeft drie eigen slagen, en treffers op rij tellen op met een teller in beeld. Bonus 5, 10 of 15%, alleen als je zelf aanvalt. Bewust geen knopreeksen: te druk op een gsm met torens erbij. De bonus hangt nooit aan een skin.
- Verdiende looks worden niet opgeslagen maar volgen uit de statistieken. Zo kan niemand er een vervalsen en raakt er geen kwijt.
- Balans opnieuw gemeten: alles gewonnen, bijna gelijk aan hiervoor (Warrior 1,2 tot 1,7, Ranger 1,3 tot 1,9 op de gewone teams).
- 188 unittests, 46 controles met twee spelers, ook looks dragen die niet van jou zijn en of de ander ze ziet. Gespeeld op een nagebootste iPhone 7: passen, kopen, dragen, vechten met zwaard, hamer en boog.
- Stuk en opgelost: de comboteller stond over WAR CRY.
- Niet gemeten: beeldsnelheid op een echte gsm. Geen subagents ingezet: model, opslag en schermen hingen aan dezelfde lijst.

**Levels, talenten, uitrusting, Paladin en Mage (stap 2 tot 4, vraag van de eigenaar, 31 december 2026)**
- "Nee doe verder met de rest daarna zal ik testen." Niets gepubliceerd; versie 11 blijft staan tot de eigenaar akkoord geeft.
- **Levels:** per held, tot 20. Elke golf en elke overwinning geeft ervaring, meer op zwaardere standen en latere maps. De server telt, de client kan niets melden.
- **Talenten:** drie takken van vier per held, 19 punten voor 30 plaatsen, gratis opnieuw te kiezen. De laatste van een tak doet iets bijzonders, zoals een tweede meteoor of één keer een dodelijke klap overleven.
- **Uitrusting:** 32 wapens en harnassen en 6 amuletten. Eén voorwerp per gewonnen gevecht. Zichtbaar op de avatar, een look gaat eroverheen. Niets is te koop.
- **Paladin:** verdedigers in zijn licht slaan 15% harder, plus Holy Ground. **Mage:** ontploffende schoten en Meteor. Modellen uit losse onderdelen: niets gegenereerd, dus niets langs de moderatie. Beide kregen ook 19 looks.
- **Eerste minuut:** een nieuwe speler staat meteen voor de monsters en bouwt pas na een paar klappen. Doorgerekend: elke held houdt golf 1 alleen vol (12 tot 17 van de 20 levens over). Voorstel uit een andere sessie van de eigenaar.
- Helden starten nu voor het kristal in plaats van erachter, zodat je de weg ziet.
- **Balans:** de testspeler wint alles. Paladin 1,27 tot 1,89, Mage 1,27 tot 1,89. De Mage was op map 1 eerst veel te sterk (2,28), dus zijn ontploffingen zijn kleiner en raken hoogstens 5 monsters. Vier Mages samen hebben het op map 1 nog ruim (2,39). Een volgroeide held maakt het makkelijker maar niet gratis: met 40% taaiere monsters verliest level 20 The Abyss Gate op Nightmare nog.
- **Getest:** 204 unittests, ook punten vervalsen, uitrusting dragen die niet van jou is en kapotte opslag. Op een nagebootste iPhone 7: eerste minuut, talenten, uitrusting, heldenkeuze, gevecht met beide nieuwe helden, eindscherm met voorwerp.
- **Stuk en opgelost:** voorwerp stond over de sterrenbalk en de naam van de nieuwe map; ontploffingen van de Mage verblindden het scherm; uitrusting was op een gsm onleesbaar, nu staat de uitleg in een balk onderaan.
- **Getest met meer spelers:** Paladin en Mage met twee 38 controles, Warrior en Ranger met twee 46, en met drie spelers 97, alles geslaagd. Ook vals spelen met punten en uitrusting.
- **Les:** Studio-tests met meerdere spelers van twee games op dezelfde pc stoppen elkaar, met een leeg resultaat. Nu één tegelijk op de hele pc, met een slotmap. Een test zonder resultaat lag één keer niet daaraan maar vermoedelijk aan te weinig geheugen: hij bleef hangen. De test heeft nu een tijdslimiet en meldt waar hij vastzat.
- Geen subagents ingezet, behalve de dashboardvolger: opslag, gevecht en schermen hingen aan dezelfde regels.
- **Winkelbeelden:** icoon en drie thumbnails in `assets/store`, gefotografeerd in Studio met de echte modellen op Dragonfire Pass en Duskfall Village. De tekst staat er achteraf op. Het zijn opstellingen, geen momentopnames uit een gevecht. Bewust alleen gepantserde figuren, vanwege de eerdere blokkade. Studio geeft beelden van 1452 breed, dus ze zijn iets vergroot.
- Test met vier spelers: 26 controles, alles geslaagd, met spelers die midden in een gevecht weggaan en terugkomen.
- **Stuk en opgelost in de testplace:** na het verlaten van een gevecht was de lobby soms seconden leeg. De camera keek naar de oude plek tot de nieuwe avatar geladen was. De speler staat nu eerst in de lobby. Nagebootst met een avatar die zes seconden laadt. De fout zat ook in versie 11.
- **Tiny-Heroes-Test staat op versie 13 en is gepubliceerd**, met akkoord van de eigenaar ("publiceer als je klaar bent"). Nog steeds privé. Vooraf in die place gespeeld op een nagebootste iPhone 7 met Warrior en Mage. Versie 12 is bewaard maar nooit gepubliceerd.
- Niet getest: laden van een oude opslag in de echte place (Studio mag daar niet bij de opslag; de unittests dekken het wel) en een echte gsm.
- **Pc-crash om 17:05:** Windows meldt een hardwarefout (0x124), dezelfde als op 18 december. Niets verloren.
- Dashboardvolger viel stil: door die crash bestond één metabestand van een subagent alleen nog uit nulbytes, en `collect.ps1` stopte daarop. Onleesbare metabestanden worden nu overgeslagen; die ene subagent ontbreekt dus op het dashboard. Het bestand zelf is niet aangeraakt.

## 1 januari 2027: de eigenaar speelde de game uit
- Alle maps op Normal uitgespeeld op een echte iPhone. Oordeel: "Ik vind Tiny heroes leuk". De voortgang stond er nog bij het terugkomen, dus opslaan werkt in de echte place.
- Niet bekend: of alle vier de klassehelden, talenten en uitrusting geprobeerd zijn. Die test blijft open.
- Aandachtspunt: na Normal voelde de game "uitgespeeld". Het eindscherm toont dan alleen de regel "Next: Hard, for ... stars", en Hard is vooral 45% meer levens voor de monsters. Idee voor de eerste update na de lancering: een echt slotmoment en iets nieuws op Hard.
- Dashboardvolger: een meting langer dan 3 minuten ging naar de achtergrond en maakte de hoofdsessie telkens wakker. `collect.ps1 -MaxWait 120` stopt nu op tijd met `WAIT` en telt verder vanaf de vorige momentopname. Getest op een kopie: `WAIT` en `READY` komen allebei.
- **Model per subagent:** de eigenaar zag dat bijna alle subagents op Opus 5.6 draaiden. Oorzaak: de vensters gaven geen `model` mee, en dan erft een subagent het model van het venster. Het venster kiest nu zelf haiku, sonnet of opus op basis van moeilijkheid. Vastgelegd in de gedeelde `Roblox/CLAUDE.md` (geldt voor alle games) en hier. De vier open vensters op deze pc kregen het als bericht.
- **Dashboard:** het model staat als label bij elke robot, elk venster en elke subagent die bezig is. Het komt uit het gesprek zelf, dus het is het model dat echt antwoordde, niet het gevraagde. Bekeken op gsm-formaat met nagebootste gegevens.

## Fase 10, stap 1: eerst kijken (2 januari 2027, nacht, Claude Code, Opus 5.6)
De code is gelijk aan de testplace (versie 13). Branch `fase-10-samenspel`.

**Beelden.** 24 stuks in `screenshots/voor/`: Duskfall Village (Warrior), Tombs (Ranger), Abyss Gate (Mage), elk bouwen, vechten, speciale aanval en eindbaas, op pc en op iPhone 7-formaat. De opstelling staat vast in `tools/studio/clientdev/Scenes.luau`, zodat de nabeelden dezelfde zijn. Studio toont dan een monsterleven van 30 keer en zet de klok stil. De Meteor op pc viel net buiten beeld. In de gsm-reeks van Tombs en Abyss staat de bazenbalk van het vorige beeld er nog; dat komt door de opstelling.

**Nulmeting, nagebootste iPhone 7** (driehoeken / tekenopdrachten, overal 60 fps, traagste beeld 18 tot 22 ms; gemeten op de pc, dus geen echte gsm):

| Map | Bouwen | Vechten, 12 monsters | Volle golf, 30 monsters |
|---|---|---|---|
| Duskfall Village | 221.416 / 121 | 215.217 / 141 | 216.466 / 213 |
| Tombs of the Sun Kings | 194.506 / 139 | 103.468 / 97 | 114.450 / 104 |
| The Abyss Gate | 199.692 / 544 | 136.390 / 353 | 147.507 / 379 |

De grens is 20% meer.

**Keuzes per golf** (code en drie gespeelde runs van de testspeler, geen mens):
- BUILD: één keer plaatsen of één tot twee keer upgraden per golf, met 6 s tussen golven. De vooruitblik toont wat er komt, maar geen golf vraagt een ander antwoord dan de vorige. Om de vijf golven een reliek: de enige echte keuze.
- FIGHT: één keuze, wanneer je de speciale aanval gebruikt (elke 12 tot 15 s), en War Cry ongeveer om de twee golven. Waar je staat maakt alleen voor de Paladin uit. In golven van 20 tot 50 s is er tussen twee speciale aanvallen dus 12 tot 15 s niets te beslissen.
- Hard en Nightmare: dezelfde golven met meer levens. De testspeler wint ze met bijna evenveel levens over als Normal.

**Cijfers van de aparte beoordelaar** (sonnet, zag alleen beelden en STYLE.md): leesbaarheid 5, sfeer 5,5, omgeving 5, monsters 5, held 3,5, effecten 4. De bouwoverzichten zijn het sterkst.

**Grootste gameplayproblemen**
1. Bouwen en zelf vechten raken elkaar niet (behalve bij de Paladin).
2. Elke golf voelt hetzelfde; de vooruitblik verandert niets aan wat je doet.
3. Hard en Nightmare zijn alleen hogere cijfers.
4. Een eindbaas heeft één aanval en geen omslag.
5. Na The Abyss Gate op Normal gebeurt er niets bijzonders.

**Grootste beeldproblemen**
1. De held verdwijnt: klein, witte ledematen, geen ring, verdrinkt in monsters en schildbollen.
2. Effecten branden wit uit of vullen het scherm met blokken (Earthbreaker, treffers, schilden).
3. De camera zit te laag en te dicht: een verdediger of baas vult een kwart van het beeld.
4. De wereld is op heldhoogte kaal: vlakke grond, scherpe driehoeken als bergen, weg en plekken als platte tegels.
5. Monsters lopen in één rij door elkaar en lijken op elkaar; de baas valt niet op.

Dit past bij de stappen van de opdracht, met één verschil in volgorde: held, effecten en camera gaan voor de wereldrand, omdat ze op elke map tegelijk winst geven. De camera stond niet in de opdracht, maar is volgens de beoordelaar een van de drie grootste zwaktes.

## Fase 10 en 11: gebouwd (2 januari 2027, nacht, Claude Code, Opus 5.6)
Branch `fase-10-wereld` bevat beide fasen: het beeld leunt overal op de nieuwe gameplay, dus twee gescheiden branches gaven alleen conflicten. Afwijking van de opdracht, terug te draaien per commit.

**Gameplay.** Vier wisselwerkingen (Sunder, Light, Ignite, Mark), golven met een karakter en een kaart die zegt wie het beste antwoord is, Hard- en Nightmare-regels op Duskfall Village, Tombs en The Abyss Gate, eindbazen met drie aanvallen en een ward, een finale na The Abyss Gate op Normal, en een klap met stilstand, terugslag, geluid en camera. Schudden, flitsen en stilstaan zijn elk uit te zetten en worden bewaard. Oude opslag blijft werken (test in `tests`). Uitleg in `GAME.md`, afspraken in `docs/FASE10.md`.

**Beeld.** De wereld is terrein met een gelaagde rand, licht uit één richting, wegen met een stoeprand, duidelijke bouwplekken, een grotere held met ring, lamp en omtrek, monsters en verdedigers met een lichte vulling, grote herkenbare speciale aanvallen, en een camera die meekijkt naar je eigen grote aanval. Richtlijnen in `docs/STYLE.md`.

**Balans** (bot die meevecht, kracht waarbij hij nog net wint; 1,0 is precies genoeg). Voor en na gemeten met `tools/balance matrix`, ook Hard en Nightmare, per klasse. Na: Duskfall Normal met starthelden Warrior 1,94, Paladin 1,50, Mage 1,98, Ranger 1,98. Hard en Nightmare liggen tussen 1,03 en 1,72. Eén rij verliest: Mage op Tombs Hard met een gouden team; de eindbaas beslist daar, en een beetje sterker of zwakker wint de bot wel. De Paladin blijft solo de zwakste op Duskfall Hard (1,03). De bot zegt niets over plezier.

**Gespeeld.** Een zelfspelende test (echte client, 3x snelheid, levens bijgevuld) speelde Duskfall, Tombs en Abyss Gate uit op Normal en Hard zonder scriptfouten; Abyss Hard op een nagebootste iPhone 7. Met echte muisklikken: NEXT MAP, verdediger plaatsen, START, ATTACK, instellingen, BUILD. Met echte tikken: BUILD, plaatsen, FIGHT, ATTACK vasthouden, PLAY HARD. Multiplayertests: duo 46, heldentest 38, co-op met drie spelers 97 controles, alles geslaagd.

**Nagebootste iPhone 7**, 60 fps op alle maps (driehoeken / tekenopdrachten; tussen haakjes de grens van 20% boven de nulmeting):

| Map | Bouwen | 12 monsters | 30 monsters |
|---|---|---|---|
| Duskfall Village | 172k / 134 (266k / 145) | 160k / 134 (258k / 169) | 219-238k / 253-265 (260k / 256) |
| Tombs of the Sun Kings | 215k / 154 (233k / 167) | 113k / 104 (124k / 116) | 120-136k / 113-124 (137k / 125) |
| The Abyss Gate | 214k / 499 (240k / 653) | 122k / 334 (164k / 424) | 152-157k / 359-360 (177k / 455) |

De kolom met 30 monsters is na de laatste ronde opnieuw gemeten, de andere twee zijn van ronde 3. Duskfall komt met 30 monsters op de drukste momenten tot 9 tekenopdrachten (ruim 3%) boven de grens; de rest zit eronder.

**Wat stuk ging.** De lichte stand verborg losse onderdelen, waardoor halve muren zweefden: verberg hele voorwerpen. Losse randstenen langs de weg lazen van boven als gruis: een dichte stoeprand werkt. De comboteller stond tijdens de pauze over de golfkaart. De tip over ATTACK wees naar WAR CRY. Een aangekondigde baan bleef liggen als de baas intussen stierf.

**Blinde beoordeling.** Een verse agent kreeg elke ronde de beelden door elkaar, zonder te weten wat oud of nieuw was. Cijfers nieuw / oud. Het doel van 8 is in vier rondes op geen enkel onderdeel gehaald.

| Onderdeel | Ronde 1 | Ronde 2 | Ronde 3 | Ronde 4 |
|---|---|---|---|---|
| Leesbaarheid | 5,5 / 4,5 | 5 / 4,5 | 5,5 / 4,5 | 6 / 3,5 |
| Sfeer | 7 / 5,5 | 7 / 5,5 | 6,5 / 5,5 | 6,5 / 6,5 |
| Omgeving | 6,5 / 5 | 6 / 5 | 6 / 5 | 5,5 / 6 |
| Monsters en bazen | 5,5 / 7 | 6 / 6,5 | 5,5 / 6 | 6 / 6,5 |
| Held | 4,5 / 4 | 5,5 / 4 | 5 / 3,5 | 5 / 3 |
| Effecten | 4 / 5 | 5,5 / 3,5 | 5 / 4 | 5,5 / 4 |
| Interface | 7 / 6,5 | 5,5 / 6,5 | 6 / 5,5 | 6,5 / 5,5 |

Nieuw wint elke ronde in totaal; held, effecten en leesbaarheid gaan het meest vooruit. Monsters en bazen scoren in alle vier de rondes iets lager dan vroeger, omgeving in de laatste ronde ook. Resterende kritiek: de held mag nog groter, het terrein oogt vlak, het hoofd van de baas zit achter zijn levensbalk, verdedigers op de voorgrond nemen plaats in, het bouwbeeld is schematisch. `screenshots/na/abyss-4-baas-gsm.jpg` is een seconde later genomen dan gepland, omdat de textuur van de baas in die scène even laadde.

**Na ronde 4 opnieuw gespeeld** op een nagebootste iPhone 7: Duskfall, Tombs en Abyss Gate op Hard, alle drie gewonnen zonder scriptfouten. Langste beeldje 22, 21 en 81 ms. Gevonden en opgelost: bazen schoven opzij (een veld had dezelfde naam als de voetstapteller), een eindbaas was kort beige (texturen laden nu vóór de golf), een verborgen verdediger liet een zwarte schijf achter, de eerste tips lagen over het menu en over de comboteller.

**Privé-testplace** Tiny-Heroes-Test staat op versie 14 (gepubliceerd, zichtbaarheid nagekeken: privé). In die place zelf nagespeeld met tikken: lobby, held kiezen, vechten, bouwen, menu.

**Niet getest:** een echte gsm, een echt mens (of het leuk is weten we dus niet), een bestaande opslag in de echte place (wel in unittests), en de vier andere maps op Hard met een eigen regel (die zijn er nog niet). De multiplayertests (duo 46, helden 38, co-op met drie spelers 97 controles) zijn op de eindversie opnieuw gedraaid: alles geslaagd.

**Subagents:** één op opus (serverlogica van fase 10: samenspel, golven, regels, bazen, tests) in een eigen worktree; een nieuwe op sonnet per blinde beoordelingsronde. De rest in het hoofdvenster.
