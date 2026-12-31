# Testlijst voor de eigenaar

Ongeveer 25 minuten. Schrijf op wat raar, saai of onduidelijk is; dat kan Claude niet voor je voelen.

## Starten
Open `TinyHeroes-test.rbxl` in de projectmap en druk op **Play** (F5). Stoppen is Shift+F5. Je begint elke keer als nieuwe speler; er wordt niets bewaard.

Zit je liever in **Tiny-Heroes-Test**? Laat Claude die eerst bijwerken: de nieuwe modellen komen niet vanzelf mee.

Telefoon nabootsen: boven het speelveld staat een apparaatkeuze ("Current device"). Kies bijvoorbeeld iPhone 7.

## Besturing als je een held bent
| | Pc | Gsm |
|---|---|---|
| Lopen | WASD | duim links |
| Kijken | rechtermuisknop slepen | rechts slepen |
| STRIKE | spatie of klik | knop |
| Speciale aanval | Q | knop |
| WAR CRY | E | knop |
| Aanvallen | spatie of linkermuisknop, ingedrukt houden | ATTACK |
| Kaart / vechten | R | BUILD / FIGHT |

## 1. Eerste minuut (als nieuwe speler)
- [ ] Is zonder uitleg duidelijk wat je moet doen? Heb je binnen 20 seconden iets gedaan?
- [ ] **Kies je held** (Warrior of Ranger) en start de eerste golf. Loop met de duimstick naar de monsters en houd ATTACK ingedrukt. Voelt dat goed? Zou je dit aan een vriend tonen?
- [ ] Is de stijl nu stoer genoeg?

## 2. Een hele run
- [ ] Speel Duskfall Village op Normal uit (ongeveer 5 minuten). Te makkelijk, te moeilijk, te lang?
- [ ] Laat Bram evolueren. Voelt dat als een beloning?
- [ ] Kies de relieken na golf 3 en 7. Snap je wat ze doen?
- [ ] Ontwijk de rode cirkel van een baas.
- [ ] Neem na afloop je gratis held en ga door naar de volgende map.

## 3. De andere maps
Klik tijdens het spelen op het tabblad **Server** en plak een regel in de Command Bar onderaan:

| Wat | Regel |
|---|---|
| Alle maps en helden, 5000 sterren | `game.ServerStorage.Dev:Invoke("unlock")` |
| Naar golf 9 springen (tussen twee golven) | `game.ServerStorage.Dev:Invoke("set", {wave = 9})` |
| 5000 munten | `game.ServerStorage.Dev:Invoke("set", {coins = 5000})` |
| Expres bijna verliezen | `game.ServerStorage.Dev:Invoke("set", {lives = 1})` |
| Spel 5x sneller | `workspace:SetAttribute("TestSpeed", 5)` |
| Weer normaal | `workspace:SetAttribute("TestSpeed", nil)` |
| Shop met sterrenbundels | `game.ServerStorage.Dev:Invoke("policy", false)` |

- [ ] Speel een paar golven op elke map. Is alles goed te zien? Welke map is de mooiste, welke de saaiste?

## 4. Telefoon, geluid, samen
- [ ] iPhone 7: een paar golven, ook als held. Alles te raken met een duim?
- [ ] Past de muziek? Claude kan dit niet horen. Het geluid van de Studio-vensters staat gedempt; zet het aan in de Volumemixer van Windows.
- [ ] Tabblad **Test**, 2 spelers: venster 1 maakt een party, venster 2 joint.

## Klaar?
Stuur je opmerkingen naar Claude. Daarna volgt [PUBLISH.md](PUBLISH.md).
