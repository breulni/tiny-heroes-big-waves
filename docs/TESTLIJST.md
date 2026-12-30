# Testlijst voor de eigenaar

Ongeveer 30 minuten. Schrijf op wat raar, saai of onduidelijk is; dat kan Claude niet voor je voelen.

## Starten
1. Open **Place1** in Roblox Studio (staat klaar) en druk op **Play** (F5). Stoppen is Shift+F5.
2. Is Place1 dicht? Open dan `TinyHeroes-test.rbxl` in de projectmap. Dat is dezelfde game. Dat bestand maak je opnieuw met `rojo build test.project.json -o TinyHeroes-test.rbxl`.
3. Je begint elke keer als nieuwe speler: zolang de game niet op Roblox staat, wordt niets bewaard.

Telefoon nabootsen: boven het speelveld staat een apparaatkeuze ("Current device"). Kies bijvoorbeeld iPhone 7 of iPhone 14.

## Sneller testen
Alleen in Studio. Klik tijdens het spelen op het tabblad **Server** en plak een regel in de Command Bar onderaan (Enter om uit te voeren):

| Wat | Regel |
|---|---|
| Alle kaarten, helden en 5000 sterren | `game.ServerStorage.Dev:Invoke("unlock")` |
| Spel 5x sneller | `workspace:SetAttribute("TestSpeed", 5)` |
| Weer normaal | `workspace:SetAttribute("TestSpeed", nil)` |
| Naar golf 19 springen (tussen twee golven) | `game.ServerStorage.Dev:Invoke("set", {wave = 19})` |
| 5000 munten | `game.ServerStorage.Dev:Invoke("set", {coins = 5000})` |
| Expres bijna verliezen | `game.ServerStorage.Dev:Invoke("set", {lives = 1})` |
| Shop mét sterrenbundels (Studio toont standaard de versie voor landen waar dat niet mag) | `game.ServerStorage.Dev:Invoke("policy", false)` |

## 1. Eerste minuut (als nieuwe speler, zonder hulpregels)
- [ ] Is zonder uitleg duidelijk wat je moet doen?
- [ ] Heb je binnen een minuut een held geplaatst en golf 1 zien sneuvelen?
- [ ] Voelt plaatsen, upgraden en een speciale aanval lekker?

## 2. Een hele run
- [ ] Speel Sunny Village op Normal helemaal uit op normale snelheid (12 tot 18 minuten). Spannend tot het einde? Te makkelijk of te moeilijk?
- [ ] Laat Baker Bram evolueren (niveau 3, dan EVOLVE). Voelt dat als een beloning?
- [ ] Bekijk het eindscherm en klik op "Play again".

## 3. Lobby
- [ ] Summon een held met je eerste 50 sterren.
- [ ] Team, Daily, Pass, Endless en Shop openen en sluiten. In Studio kosten aankopen niets: ze worden nagebootst.

## 4. De andere kaarten (eerst `unlock`)
- [ ] Frozen Harbor en Volcano Path een paar golven. Is alles goed te zien?
- [ ] Endless een paar golven.

## 5. Geluid
- [ ] Past de muziek bij lobby, dorp, haven en vulkaan? Niet te hard? (Claude kan dit niet horen.)
- [ ] Werkt de luidsprekerknop links in beeld? Die zet alles uit tot je stopt met spelen.

## 6. Telefoonformaat
- [ ] Kies iPhone 7 en speel een paar golven met de muis als vinger. Alles leesbaar en goed te raken?

## 7. Samen spelen
- [ ] In Studio: tabblad **Test**, kies 2 spelers en start. Venster 1 maakt een party, venster 2 joint.

## Klaar?
Stuur je opmerkingen naar Claude of Muse. Daarna volgt [PUBLISH.md](PUBLISH.md): de game privé op Roblox zetten en opslaan en aankopen echt testen.
