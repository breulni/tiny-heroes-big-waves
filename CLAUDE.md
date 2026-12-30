# Tiny Heroes, Big Waves — regels voor Claude Code

## Project
Roblox tower defense met originele mini-helden. Spelers verzamelen helden, plaatsen ze langs een pad en houden golven monsters tegen die naar hun kristal lopen. Helden evolueren zichtbaar, runs duren 12 tot 18 minuten, solo en co-op tot 4 spelers. Internationale game, alle teksten in de game in het Engels. Documentatie en logboek in het Nederlands.

Lees bij elke sessie eerst GAME.md (ontwerp en balans), TASKS.md (taken in volgorde) en LOG.md (wat er al gebeurde).

Dit is de derde game van de studio. Grow a Moon Farm en Last Train Through the Fog lopen parallel in eigen repo's en eigen Studio-places. Raak die repo's en places nooit aan vanuit deze sessie.

## Modelkeuze (Muse delegeert, jij voert uit)
Muse bepaalt per taak welk model en welke effort nodig zijn en schrijft dat in TASKS.md bij de taak, bijvoorbeeld [model: sonnet, effort: low]. Volg die aanduiding:
- Standaardmodus is opusplan: Opus plant, Sonnet bouwt.
- Zware taken (architectuur, golf- en gevechtslogica op de server, co-op state, opslag, hardnekkige bugs): Opus 5.6, effort medium of high.
- Routinetaken (helden en maps toevoegen, UI, geluid, kleine fixes): Sonnet 5.6, effort low of medium.
- Staat er geen aanduiding bij een taak, gebruik dan opusplan met effort medium.
- Werk in korte sessies per taak. Begin elke sessie met CLAUDE.md, GAME.md, TASKS.md en LOG.md lezen in plaats van een lange oude sessie voort te zetten; dat spaart limiet.
- Loop je vast op een taak met Sonnet, escaleer dan naar Opus voor die taak en noteer dat in LOG.md.

## Werkwijze
- Sprintmodus, geen dagindeling. Werk TASKS.md af van boven naar beneden, fase per fase, tot de game lanceerbaar is. Stop alleen als je vastloopt of als een fase af is voor een playtest door de eigenaar.
- Gebruik de Roblox Studio MCP-server om de open place te lezen, scripts te schrijven en playtests te starten.
- Code leeft als bestanden in src/ en synct via Rojo naar Studio. De wereld en modellen bouw je in Studio via MCP.
- Commit na elke afgeronde taak met een korte Engelse commitboodschap. Werk per fase op een eigen fase-branch, bijvoorbeeld fase-1-pad, nooit rechtstreeks op main.
- Push naar GitHub na elke afgeronde fase, zodat Muse de voortgang, LOG.md en je keuzes kan meelezen en het dashboard kan bijwerken.
- Main blijft altijd de versie die speelt zonder errors. Een fase-branch gaat pas naar main nadat de playtest van die fase geslaagd is en de eigenaar het resultaat heeft gezien.
- Vink de taak af in TASKS.md en schrijf in LOG.md wat je deed, wat er stuk ging, welke keuzes je maakte en wat je leerde. Keuzes en aannames horen in dezelfde commit als het werk waar ze bij horen.
- Publiceer nooit naar de live game. Werk in de test-place. Publiceren doet de eigenaar zelf.

## Definitie van klaar
Een taak is pas klaar als:
1. De playtest in Studio start zonder errors in de output.
2. De serverlogica unittests heeft die slagen, inclusief randgevallen.
3. De functie werkt op pc én met mobiele besturing (touch-knoppen waar nodig).
4. De functie werkt met meerdere spelers tegelijk waar dat relevant is: joinen en vertrekken midden in een run, een speler die vertrekt met geplaatste helden, co-op munten delen.
5. Er geen manier is voor de client om munten, sterren, helden, schade, golfvoortgang of opslag te vervalsen. Probeer in gedachten wat een cheater zou sturen en zorg dat de server het afwijst.
6. De wijziging gecommit is en LOG.md bijgewerkt.

## Harde regels
- De server is altijd de baas: golven, monstergezondheid, schade, munten, sterren, summon-uitkomsten, upgrades en opslag worden alleen op de server beslist. De client stuurt alleen intenties ("plaats deze held hier", "activeer speciale aanval"), nooit bedragen of uitkomsten.
- Opslag via DataStore met sessie-locking (ProfileStore of gelijkwaardig). Nooit opslaan zonder lock. Bewaar helden, sterren, voortgang per map en moeilijkheid, dagelijkse beloning en statistieken.
- Geen pay-to-win. Alles wat te koop is, is ook gratis haalbaar, alleen trager. Summon-kansen altijd zichtbaar in de game, pity-systeem zoals in GAME.md, geen betaalde held die gratis onbereikbaar is.
- Solo moet speelbaar zijn. Golfsterkte en munten schalen mee met het aantal spelers. Een solo-speler die goed plaatst, moet map 1 op Normal kunnen winnen met de starthelden.
- Geen bestaande franchises, personages of logo's. Alle helden, monsters en namen origineel, geen anime, geen verwijzingen naar bestaande tower defense games.
- Geen wachtwoorden, sleutels of tokens in de repo.
- Kleine, leesbare modules. Eén systeem per bestand. Namen in het Engels, commentaar alleen waar het waarom niet uit de code blijkt.
- Bij twijfel over ontwerp of balans: volg GAME.md. Staat het er niet in, kies de simpelste optie en noteer de keuze in LOG.md.

## Subagents en parallel werken
Je mag en moet subagents ruim inzetten om sneller te werken. De eigenaar wil tempo, zeker tijdens de dubbele-usage-periode tot 4 januari 2027, en heeft expliciet gevraagd om meer subagents.
- Taken in TASKS.md met [parallel] delegeer je aan subagents die tegelijk werken, elk op een eigen branch of worktree, zodat ze elkaar niet overschrijven.
- Gebruik subagents ook voor onderzoek, code-review en het schrijven van tests terwijl jij doorbouwt aan de hoofdtaak.
- Geef elke subagent een afgebakende taak met een duidelijke definitie van klaar, het model en de effort uit TASKS.md, en de relevante regels uit dit bestand.
- Jij blijft verantwoordelijk voor het geheel: voeg het werk samen, draai de playtest, los conflicten op en commit pas als alles samen werkt zonder errors.
- Rapporteer in LOG.md welke subagents je hebt ingezet, waarvoor, en wat het opleverde.
- Zet geen subagents in op dezelfde bestanden tegelijk. Splits het werk op bestanden of systemen, niet op dezelfde code.
