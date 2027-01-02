# Taken — sprintmodus, werk van boven naar beneden

Geen dagindeling. Werk door tot de game lanceerbaar is. Taken met [parallel] delegeer je aan subagents die tegelijk werken, elk op een eigen branch of worktree. Commit na elke taak, push na elke fase op de fase-branch, vink af, schrijf in LOG.md. Main blijft speelbaar zonder errors en krijgt een fase pas na geslaagde playtest en akkoord van de eigenaar. Alles testen: unittests voor serverlogica, playtest met muis en touch, multiplayer waar relevant. Stop alleen als je vastloopt of als een fase af is voor een playtest.

## Fase 1: pad, golven en helden die vechten
- [x] [model: sonnet, effort: low] Controleer dat de Roblox Studio MCP-verbinding werkt: lees de open place en rapporteer wat erin staat. Dit is een eigen place, los van Grow a Moon Farm en Last Train Through the Fog.
- [x] [model: opusplan, effort: medium] Zet de projectstructuur op: src/server, src/client, src/shared, tests/, met Rojo-projectbestand dat naar Studio synct. Server is baas over alle spelstaat.
- [x] [model: opus, effort: high] Run-state op de server: map, moeilijkheid, golfnummer, munten, kristallevens, win- en verliesvoorwaarden, schalen met aantal spelers 1 tot 4.
- [x] [model: sonnet, effort: medium] [parallel] Bouw in Studio map 1 Sunny Village: pad met bochten, plaatsingsplekken langs het pad, kristal aan het einde, spawn en lobby-hoek. Herkenbaar en kleurrijk op een screenshot.
- [x] [model: opus, effort: high] Golf- en monstersysteem: monsters spawnen, lopen het pad af, gezondheid en snelheid per type, schade aan kristal, munten bij verslaan. Alles server-side, client toont alleen.
- [x] [model: opusplan, effort: medium] Held plaatsen en aanvallen: vier starthelden uit GAME.md, reikwijdte, aanvalstempo en schade per held, plaatsing alleen op vrije plekken, server valideert munten en plek.
- [x] [model: sonnet, effort: medium] [parallel] Basis-HUD: munten, kristallevens, golfnummer, heldenbalk om te plaatsen, knop om golf te starten en te versnellen. Leesbaar op klein scherm, touch-knoppen onder de duim.
- [x] [model: sonnet, effort: medium] Playtest fase 1: nieuwe speler plaatst binnen een minuut een held en ziet golf 1 verslagen worden. Muis en touch, geen errors. Commit, push fase-branch, LOG.md.

## Fase 2: acht helden, summon en evolutie
- [x] [model: sonnet, effort: medium] [parallel] De overige vier helden uit GAME.md met eigen aanvallen: vertraging, gebiedsschade, kettingbliksem, vuuradem. Lage poly modellen, evolutie zichtbaar groter.
- [x] [model: opus, effort: high] Summon-systeem op de server: sterren uitgeven, kansen zoals in GAME.md en zichtbaar in de UI, pity na 30 summons, dubbele helden worden evolutie-materiaal. Client kan uitkomst niet beïnvloeden.
- [x] [model: opusplan, effort: medium] Upgrades tijdens de run en evolutie bij niveau 3, speciale aanval per held met cooldown die de speler handmatig activeert.
- [x] [model: opus, effort: high] Opslag met DataStore en sessie-locking: helden, sterren, voortgang, statistieken. Nooit opslaan zonder lock.
- [x] [model: sonnet, effort: medium] [parallel] Team-scherm: helden verzameling bekijken, team van 5 samenstellen, zeldzaamheid en evolutie zichtbaar.
- [x] [model: opusplan, effort: medium] Balansronde map 1: run van 12 tot 18 minuten, golf 1 zacht, golf 20 baas zwaar maar haalbaar met starthelden op Normal.
- [x] [model: sonnet, effort: medium] Playtest fase 2: summon voelt spannend, evolutie voelt als beloning, volledige run solo winnen en verliezen getest. Commit, push fase-branch, LOG.md.

## Fase 3: drie maps, moeilijkheden en co-op
- [x] [model: sonnet, effort: medium] [parallel] Map 2 Frozen Harbor met twee paden en map 3 Volcano Path met kort pad, elk eigen monsters: snel, bepantserd, vliegend.
- [x] [model: opusplan, effort: medium] Moeilijkheden Normal, Hard en Nightmare met beloningen uit GAME.md, ontgrendelen per map.
- [x] [model: opus, effort: high] Co-op tot 4 spelers: gedeelde munten en kristal, elk plaatst eigen helden, joinen en vertrekken midden in een run zonder vastlopende staat, golven schalen mee.
- [x] [model: opusplan, effort: medium] Endless modus met groeiende golven en wekelijkse leaderboard.
- [x] [model: sonnet, effort: medium] [parallel] Einde-run-scherm: gewonnen of verloren, golven gehaald, sterren verdiend, meteen opnieuw met hetzelfde team.
- [x] [model: opus, effort: high] Multiplayer-test fase 3: vol team van 4, speler vertrekt met geplaatste helden, speler joint midden in een golf, co-op munten kloppen. Geen errors.
- [x] [model: sonnet, effort: medium] Playtest fase 3: alle drie maps solo en co-op, muis en touch. Commit, push fase-branch, LOG.md.

## Fase 4: shop, dagelijkse terugkeer en afwerking
- [x] [model: opus, effort: high] Robux-shop uit GAME.md: sterrenbundels, trait-reroll, 2x sterren, extra team-slot, skins, private server. Server-side verwerkt, test-aankopen werken, alles ook gratis haalbaar.
- [x] [model: opusplan, effort: medium] Dagelijkse beloning tot dag 7 en dagelijkse quest met sterren, server bepaalt dag en voortgang, geen client-vervalsing.
- [x] [model: sonnet, effort: medium] [parallel] Battle pass basis: seizoensspoor met gratis en betaalde cosmetica en sterren, geen exclusieve kracht.
- [x] [model: sonnet, effort: medium] [parallel] Graphics-ronde: helden- en monstermodellen, effecten per aanval, belichting per map. Vlot houden op een gsm.
- [x] [model: sonnet, effort: medium] [parallel] Mobiele UI-controle: plaatsen, upgraden en speciale aanvallen met touch, alles leesbaar op klein scherm, geen knoppen onder Roblox-UI.
- [x] [model: opus, effort: high] Anti-cheat-ronde: vervalste verzoeken testen voor munten, sterren, summon, schade, upgrades en aankopen. Server weigert alles wat niet klopt.
- [x] [model: sonnet, effort: medium] Volledige playtest fase 4: eerste minuut begrijpelijk, run spannend tot golf 20, shop eerlijk, geen errors. Commit, push fase-branch, LOG.md.

## Fase 5: lanceerbaar
- [x] [model: sonnet, effort: medium] Lobby en teams vormen: map en moeilijkheid kiezen, snel joinen bij vrienden, private servers werken, lege servers sluiten netjes.
- [ ] [model: sonnet, effort: low] [parallel] Klaarzetten voor publicatie: titel, beschrijving, icoon en thumbnail volgens THUMBNAIL.md. Publiceren doet de eigenaar zelf. *(Teksten, stappenplan en beeldprompts staan in docs/PUBLISH.md. De beelden zelf moeten nog gemaakt worden.)*
- [x] [model: opus, effort: high] Laatste multiplayer-stresstest: vol team van 4 op Nightmare en endless, spelers die joinen en vertrekken op de slechtste momenten, run afmaken zonder vastlopende staat of errors.
- [x] [model: sonnet, effort: medium] Eindplaytest en LOG.md: wat getest is, wat nog niet, bekende zwakke plekken, advies voor de eerste update na launch, bijvoorbeeld eerste seizoensheld.

## Fase 6: stoer, sneller, en word je held
Aanleiding: de test van de eigenaar ("te kinderachtig", "sneller", "de waves duren te lang", "map 1 is heel easy", "we zoeken Roblox hits").
- [x] [model: opus, effort: high] Onderzoek naar wat op Roblox werkt; conclusies in GAME.md.
- [x] [model: opus, effort: high] Serverlogica: kortere maps, relieken, monsterkrachten, doelkeuze, War Cry, Last Stand, BECOME, gratis eerste held, co-op-bonus.
- [x] [model: opus, effort: medium] [parallel] 3D-modellen voor helden, monsters en decor.
- [x] [model: opus, effort: medium] [parallel] Vier arena's en lobby in de nieuwe stijl.
- [x] [model: opus, effort: medium] [parallel] Interface: gevechtsscherm, wereldkaart, resultaat, summon, relieken.
- [x] [model: opus, effort: medium] [parallel] Effecten, camera, geluid, heldbesturing.
- [x] [model: opus, effort: high] Samenvoegen, playtest op pc, telefoon en tablet, co-op- en stresstest.
- [x] [model: sonnet, effort: low] Docs, publicatieteksten, screenshots, testbestand.

## Fase 7: grotere maps, moeilijker, coolere helden
Aanleiding: de eigenaar speelde alle maps op de gsm ("het is leuk", "draaide heel vlot") en vroeg extra maps die steeds groter worden, meer startmunten, wat moeilijker en coolere animaties.
- [x] [model: opus, effort: high] Drie grotere maps in de config, 15 monsters, startmunten per map, kaartgrootte per map op server en client, balans.
- [x] [model: opus, effort: medium] [parallel] 38 nieuwe 3D-modellen (de Marsh Leaper houdt een geleend model, zie LOG.md).
- [x] [model: opus, effort: medium] [parallel] Arena's Blackwater Mire en Tombs of the Sun Kings.
- [x] [model: opus, effort: medium] [parallel] Arena The Abyss Gate.
- [x] [model: opus, effort: medium] [parallel] Wereldkaart met zeven plekken.
- [x] [model: opus, effort: medium] [parallel] Heldenanimaties: uithalen, sprongen, draaislagen, landing.
- [x] [model: opus, effort: medium] Camera voor grote maps.
- [x] [model: opus, effort: medium] Muziek voor de drie nieuwe maps.
- [x] [model: opus, effort: medium] Testplace bijgewerkt (versie 5, privé).
- [x] [model: opus, effort: high] Samenvoegen, playtest op pc en nagebootste telefoon.
- [x] [model: opus, effort: high] Co-op-test met drie vensters, uiterlijk met alle texturen.
- [ ] [model: opus, effort: high] Stresstest met vier vensters (vraagt ongeveer 6 GB vrij geheugen).

## Fase 8: vecht zelf mee
Aanleiding: de eigenaar speelde fase 7 ("wel nice"), had niet ontdekt dat je zelf een held kunt zijn, en wil een paar helden die kunnen lopen in plaats van vast te zitten aan hun plek.
- [x] [model: opus, effort: high] FIGHT-knop altijd in beeld, wisselen van held, uitleg voor wie nog nooit zelf vocht.
- [x] [model: opus, effort: high] Drie jagers (Berta, Gwen, Cinderwing) op de server, met unittests en nieuwe balans.
- [x] [model: opus, effort: medium] Jagers tonen: lopen, draaien, merkteken op de kaart en in het heldenscherm.
- [x] [model: opus, effort: medium] Test met twee spelers en op een nagebootste telefoon.
- [ ] [model: opus, effort: high] Co-op-test met drie en stresstest met vier vensters, zodra er 6 GB geheugen vrij is.
- [x] [model: opus, effort: medium] Testplace bijgewerkt (versie 6, privé).

## Fase 9: kies je held
Aanleiding: "Voeg aparte Hero's toe die je moet selecteren voor de missie. ik denk aan warrior, paladin, mage, ranger. Met eigen equipment en talentree. Dat zijn de heroes die kunnen rondlopen. De towers moeten niet bewegen" en "Voeg ook xp toe zodat we kunnen customizen".
- [x] [model: opus, effort: high] Stap 1, server: Warrior en Ranger volgen de avatar, aanval, speciale aanval, neergaan. Overnemen en jagers weg. Unittests.
- [x] [model: opus, effort: high] Stap 1, client: heldenkeuze, harnas op de eigen avatar, camera, knoppen, effecten, geluid.
- [x] [model: opus, effort: high] Stap 1: balans opnieuw, test met twee spelers en valsspeler, nagebootste iPhone 7.
- [x] [model: opus, effort: high] Stap 1: in de privé-testplace gezet (versie 10, met akkoord).
- [x] Stap 1: test door de eigenaar op de gsm. *(1 januari 2027: alle maps op Normal uitgespeeld op een iPhone.)*
- [x] [model: opus, effort: high] Reliëf op alle maps (heuvels met bereik, lava, ijs, water, drijfzand), speciale aanvallen vanzelf, minder golven, balans opnieuw.
- [x] Reliëf in de privé-testplace gezet (versie 11, met akkoord).
- [x] [model: opus, effort: high] Skins: veel skins voor klassehelden, verdedigers en kristal. Alleen uiterlijk, een groot deel gratis te verdienen. *(Vraag van de eigenaar, doorgestuurd vanuit het Fish the Deep-venster op 31 december 2026: "Steek in alle games veel skins. [...] Geen pay 2 win maar veel skins". Bestaande modellen met andere kleuren en materialen, geen nieuwe generaties.)*
- [x] [model: opus, effort: high] Combo's: eigen slagen per wapensoort, treffers op rij met een kleine bonus voor wie zelf vecht. *(Vraag van de eigenaar, 31 december 2026: "En misschien combos?")*
- [x] [model: opus, effort: high] Stap 2: ervaring, levels en een talentenboom per klasse.
- [x] [model: opus, effort: high] Stap 3: uitrusting (wapen, harnas, amulet) die je wint en op je avatar ziet.
- [x] [model: opus, effort: high] Stap 4: Paladin en Mage.
- [x] [model: opus, effort: medium] Eerste minuut: een nieuwe speler vecht eerst zelf en zet daarna de eerste verdediger.
- [x] Alles van stap 2 tot 4, skins en combo's in de privé-testplace gezet (versie 13, met akkoord).
- [ ] Test door de eigenaar op de gsm: vier helden, talenten, uitrusting, eerste minuut.

## Fase 10: samenspel en karakter (gameplay)
Aanleiding: na de test van de eigenaar op 1 januari 2027 ("Ik vind Tiny heroes leuk") voelde de game na Normal uitgespeeld, en bouwen en zelf vechten stonden los van elkaar. Ontwerp en afspraken: `docs/FASE10.md`.
- [x] Stap 1: nulmeting, screenshots in `screenshots/voor/`, cijfers van een aparte beoordelaar, problemen in LOG.md.
- [x] A. Wisselwerking per klasse met de verdedigers (Sunder, Ignite, Mark).
- [x] B. Golven met een karakter en een vooruitblik die dat toont.
- [x] C. Hard en Nightmare: een regel per map, eerst Duskfall Village, Tombs of the Sun Kings en The Abyss Gate.
- [x] D. Finale na The Abyss Gate op Normal.
- [x] E. Eindbazen met drie aanvallen, een omslag en een ward die de held breekt.
- [x] F. De klap: stilstaan, terugslag, geluid, camera; schudden, flitsen en stilstaan uit te zetten.
- [x] Balans voor en na, unittests, speelrondes, test met twee spelers.

## Fase 11: fantasyfilm-poster (beeld)
- [x] Duskfall Village helemaal: wereldrand, licht, weg, plekken, monsters, speciale aanvallen, held, evolutie, knoppen.
- [x] Hetzelfde recept op de andere zes maps.
- [x] Screenshots in `screenshots/na/` en een blinde vergelijking, vier rondes. Het doel (8 of meer per onderdeel) is niet gehaald: cijfers in LOG.md.
- [x] Privé-testplace bijgewerkt (versie 14).
- [ ] Oordeel van de eigenaar na een kwartier spelen op de gsm; daarna pas naar main.
