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

## De twist: BECOME your heroes
Eén zin: "Place your heroes. Then BECOME them." Een speler neemt een eigen geplaatste held over, loopt er zelf mee rond over de hele
arena, slaat met STRIKE en ontwijkt de klap van een baas. De server bepaalt alles; de client stuurt alleen een richting.
- `Api.request("possess", { towerId = id })`, `Api.request("release", {})`, `Api.request("strike", {})`.
- `towers[id].driver` = userId of nil. `run.strikeIn` staat niet in de stand: na een gelukte strike is de volgende pas na
  `Balance.STRIKE_COOLDOWN` seconden mogelijk.
- Events: `possess` {tower, user}, `release` {tower, user}, `strike` {tower, x, z, radius, targets}, `windup` {id, radius, time} (de
  baas haalt uit voor een slam: toon een rode cirkel op de grond, wie eruit loopt ontwijkt de klap).
- `client/world/Possess.luau` (hoofdsessie) doet besturing, camera en positie: `Possess.active()` -> towerId of nil,
  `Possess.start(towerId)`, `Possess.stop()`, `Possess.frame(towerId)` -> CFrame, isMoving of nil voor elke bestuurde held (ook die van
  teamgenoten). Store-sleutel `possess` = towerId van je eigen held of nil, voor de HUD.
- Knoppen (hud): FIGHT als grote gouden knop linksonder en in TowerPanel, en tijdens besturen rechtsonder STRIKE, de special van de held, WAR CRY
  en een kleine LEAVE; de heldenbalk verdwijnt dan. Links onder blijft vrij voor de duimstick.
