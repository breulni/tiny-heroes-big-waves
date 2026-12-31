# Stijlgids en afspraken fase 6 (dark heroic fantasy)

Dit bestand is de afspraak tussen iedereen die aan de herstijling werkt. Teksten in de game zijn Engels.

## Beeld
- **Dark heroic fantasy**, geen speelgoed. Denk aan een fantasyfilm-poster: schemering, staal, vuur, magie. Wel leesbaar op een
  goedkope telefoon: donkere wereld, maar het pad, de plekken en de monsters blijven altijd duidelijk zichtbaar.
- Modellen zijn echte meshes met textuur uit `ReplicatedStorage.Models` (repo: `assets/Models.rbxm`, lijst in
  `tools/models/manifest.luau`). Gebruik `require(Shared.Models)`: `Models.place(parent, "House1", cframe, scale, shadow)`,
  `Models.clone("hero/BakerBram/3")`, `Models.has(key)`. Props staan op y = 0 en kijken naar -Z.
- Verboden: ronde ballen als bomen, pastel, snoepkleuren, cartoonogen, bolle letters (FredokaOne), smileys, confetti.
- Grond en pad blijven Parts met Roblox-materialen (Cobblestone, Ground, Slate, Basalt, Snow, Mud, Grass donker).

| Rol | Kleur |
|---|---|
| Inkt (UI-achtergrond) | 14, 15, 22 |
| Paneel | 24, 26, 36 |
| Paneel licht | 38, 41, 56 |
| Rand (oud goud) | 176, 138, 74 |
| Goud (knop, beloning) | 255, 190, 70 |
| Vuur (actie, gevaar) | 255, 98, 40 |
| Bloedrood (schade, sluiten) | 200, 44, 48 |
| Kristal (speler, veilig) | 80, 200, 255 |
| Gif (genezing, ok) | 110, 210, 90 |
| Schaduwpaars (Shattered Crown) | 150, 90, 255 |
| Tekst | 240, 236, 226; gedempt 168, 166, 176 |

- Letters: `Kit.fontTitle` (Grenze Gotisch) alleen voor korte, grote titels en banners; `Kit.fontBold` (Oswald) voor knoppen en
  cijfers; `Kit.font` (Titillium) voor de rest. `paper` en `paperDark` in `Kit.colors` zijn nu donkere panelen; tekst is `text` of
  `muted`, randen `edge`, `crystal` voor de speler. `ink` is voor randen en achtergronden, nooit voor tekst.
- Knoppen: donker metaal met gouden rand, actieknop vuur- of goudverloop. Hoeken strak (4 tot 8), geen bolle pillen.
- Knoppen tijdens het spelen blijven minstens 44 echte pixels op een telefoon.

## Licht per plek
Village: zonsondergang met warme ramen. Frostbreak: poolnacht met noorderlicht-blauw. Dragonfire: rode as-schemering.
Shattered Crown: paarse storm. Lobby: blauwe avond met goud licht. Pad en plekken hebben altijd genoeg contrast.

## Afspraken server naar client
Store-sleutel `run` (volledige stand):
- `energy` 0..1 en `overdriveLeft` (seconden). Actie `Api.request("overdrive", {})`. In de UI heet dit **WAR CRY**.
- `relics` = lijst relic-ids van deze run. `relicChoice` = nil of `{ options = {id, id, id}, left = seconden, votes = { [userIdText] = index } }`.
  Kiezen: `Api.request("relic", { index = 1..3 })`. Tijdens de keuze staat de voorbereiding stil. Config: `config/Relics`.
- `preview` = lijst `{ monster = id, count = n }` van de golf die nu komt of loopt.
- `towers[id].targeting` = "first" | "strong" | "fast" | "near". Wijzigen: `Api.request("target", { towerId = id, mode = "strong" })`.
- `towers[id].stunnedLeft` seconden dat een held verlamd is (0 = niet).
- `lastStand` = true als Last Stand al gebruikt is.
- `speed` mag 1, 1.5 of 2 zijn (`Balance.SPEEDS`). `earlyBonus` = munten die je nu krijgt als je de golf meteen start.
- `openPaths` = lijst van open poorten.

`runDelta`: coins, lives, energy.

Events (via `RunView`, veld `t`):
- bestaand: spawn, attack, special, death, leak, place, upgrade, sell, wave, cleared, over.
- `overdrive` {duration}; `gate` {path, opensIn = 2 waarschuwing | 0 breekt nu open}
- `relic` {id}; `early` {coins}; `lastStand` {} (kristal slaat alles terug)
- `slam` {id, towers = {..}, duration} baas verlamt helden; `summon` {id}; `enrage` {id}; `revive` {id};
  `shieldBreak` {id}; `split` {id}; `zap` {id} (Storm Totem); `burst` {id, radius} (Ember Heart); `execute` {id}
- spawn heeft bij kinderen `dist` en `parent`.
Snapshot-vlaggen per monster: 1 vertraagd, 2 vastgehouden, 4 brandt, 8 schild, 16 razend.

Kaarten: `Maps.defs[id].opensAt = { [padindex] = golf }`. De arena heeft per extra poort een model `Spawn` met attribuut `Path`; is hij
nog dicht, dan staat er een model `Seal` met attribuut `Path` voor dat de client laat ontploffen bij `gate` met `opensIn = 0`.

Resultaat (`result`): zoals voorheen plus `nextMap` (id van de net vrijgespeelde kaart of nil), `team` = lijst `{ name, userId, damage, kills }`,
`relics`, `freeSummon` (true als er een gratis gegarandeerd nieuwe held klaarstaat), `wavesShort`.
`profile.freeSummons` = aantal gratis oproepen met gegarandeerd een nieuwe held: `Api.request("summon", { free = true })`.

## Klassehelden (fase 9)
De speler vecht zelf mee met de eigen avatar in het harnas van een klasse. Verdedigers staan stil. De server bepaalt alles; de client
stuurt alleen "ik val aan" en "speciale aanval". Waar de held staat leest de server van de avatar af, met een maximale snelheid.
- `Api.request("setClass", { classId })` buiten een missie, `Api.request("attack")`, `Api.request("skill")` -> `{ wait }`.
- Attributen op de speler: `Hero` (klasse), `HeroHealth` (0 tot 1), `HeroDown`.
- Events: `blow` {user, step, x, z, targets, damage}, `skill` {user, id, x, z, targets, damage}, `rain` {user, x, z, targets, damage},
  `down` {user, x, z}, `up` {user}. `windup` {id, radius, time} is de rode cirkel van een baas: wie eruit loopt ontwijkt de klap.
- `client/world/Fight.luau` doet camera, toetsen en de aanval; `FighterView` en `FighterFx` tekenen hem. Store-sleutel `fighting` = true
  zolang je je held bestuurt.
- `blow.auto` = true als de held uit zichzelf aanviel (`Classes.AUTO_AFTER`, `AUTO_SLOWER`; de server beslist dat).
- Knoppen: ATTACK rechtsonder (ingedrukt houden), speciale aanval ernaast, levensbalk in het midden, BUILD rechtsboven. Links onder
  blijft vrij voor de duimstick. Op de kaart staat daar de gouden FIGHT-knop.
- Harnas: `shared/models/Gear.luau` hangt losse stukken aan elke avatar. Alleen harnas en wapens, nooit een lichaam.
- Looks: `config/Looks` zegt wat er is, `Wardrobe` wie het heeft, `server/Closet` koopt en draagt. `models/Weapons` en `models/Extras` bouwen wapens, hoorns, capes en vleugels uit losse onderdelen; `config/Finishes` geeft de kleuren. Nieuw wapen: een vorm in `Weapons`, een regel in `Looks`.
- Elke wapensoort heeft drie eigen slagen (`STYLES` in `FighterView`), even snel en even sterk. Attribuut `HeroWeapon` zegt welk wapen iemand draagt.
- Gebeurtenis `blow` heeft bij een eigen slag `streak`: treffers op rij. `ui/ComboMeter` toont ze, `Classes.STREAKS` geeft de rangen.
- Levels, talenten en uitrusting: `config/Talents`, `config/Items`, `shared/Build` rekent ze uit, `server/Training` geeft ervaring en voorwerpen en controleert elke keuze. `Build.class(data, classId)` geeft de klasse met alle bonussen erin; `Fighters` vecht daarmee via `fighter.class` en `fighter.mods`. Het scherm is `ui/HeroScreen`.
- Uiterlijk: `Wardrobe.outfit(data, classId)`: eerst de look, dan de gewonnen uitrusting, anders de standaard.
- Klassen zonder eigen meshes (Paladin, Mage) staan in `STANDARD` in `Gear`: losse onderdelen uit `Weapons` en `Extras`, de Paladin met de platen van de Warrior in een andere kleur.
- Event `rain` heeft `id` van de speciale aanval en `left`: hoeveel er nog komen. Event `saved` {user, x, z}: de held overleeft een dodelijke klap (talent Last Breath).
- `tower.blessed`: hoeveel harder een verdediger slaat in het licht van een Paladin. Twee lichten tellen niet op.
- Eerste gevecht: `firstBattle` in `world/Fight` zet een nieuwe speler meteen in het gevecht en start golf 1; `ui/Tutorial` wijst daarna naar BUILD.
