# Architecture

Everything that matters is decided on the server. The client sends intentions and draws what the server tells it.

```
src/shared/config   numbers: heroes, monsters, maps, odds, balance
src/shared/models   HeroModels, MonsterModels: build low poly models from parts (client only draws them)
src/shared          pure helpers used on both sides (PathMath, Progress, ...)
src/server/run      RunSim (pure simulation, no Roblox instances) and RunService (hosts runs, replicates)
src/server/world    ArenaBuilder, LobbyBuilder: the 3D world, built from code
src/server          one file per system: PlayerData, Summon, Parties, Shop, Daily, BattlePass, Router
src/client          Store, Api, Main.client
src/client/world    RunView (monsters and heroes in 3D), Effects, Sound, Camera
src/client/ui       Kit (look and building blocks) and one file per screen
tests               specs, run with `lune run tools/test` and also inside Studio
tools               loader, test runner, balance bot
```

Pure modules never touch Roblox services, so the same specs run in Lune and in Studio.

## Server to client
`Push` RemoteEvent: `(channel, data)`. Main.client puts these in the Store under the same key.

### Store "profile"
```
{
  stars, luckyTickets, rerollTokens, pity, summons,
  heroes = { [heroId] = { copies = n, champion = bool, trait = traitId|nil, skin = skinId|nil } },
  team = { heroId, ... }, teamSlots = 5|6,
  wins = { [mapId] = { [difficultyId] = true } },
  daily = { day = 1..7, canClaim = bool },
  quest = { id, text, progress, goal, stars, claimed },
  pass = { season, xp, premium = bool, claimedFree = { [tierString] = true }, claimedPremium = {...} },
  skins = { [skinId] = true }, crystalSkin = skinId|nil,
  stats = { runs, wins, bestEndless, ... },
  flags = { doubleStars = bool, randomItemsRestricted = bool },
}
```
### Store "lobby"
```
{ parties = { { id, leader = userId, leaderName, members = { { userId, name } }, mapId, difficultyId,
                mode = "story"|"endless", privacy = "open"|"friends", state = "forming"|"running", wave } },
  myParty = partyId | nil, endlessMap = mapId }
```
### Store "run" (nil when not in a run)
```
{ runId, mapId, difficultyId, mode, origin = Vector3, leader = userId,
  phase = "prep"|"wave"|"won"|"lost", wave, totalWaves (nil in endless), prepLeft (seconds or nil),
  coins, lives, maxLives, speed, players = { { userId, name } },
  towers = { [towerId] = { id, heroId, slot, owner = userId, ownerName, level = 1..4, spent, trait, skin,
                           readyAt = client os.clock() when the special is ready } } }
```
The table is replaced on every change, so always read the newest value. `selection` in the Store holds
`{ kind = "place", heroId }`, `{ kind = "tower", towerId }` or nil; RunView shows slots and range rings from it.

### Store "result"
```
{ won, wave, totalWaves, mode, mapId, difficultyId, stars, luckyTickets, newBest, unlocked = text|nil, stats = { kills, damage, placed } }
```
### Store "screen"
Name of the open lobby screen: nil, "Play", "Team", "Summon", "Shop", "Daily", "Pass", "Endless".

## Client to server
`Api.request(action, payload)` returns `ok, resultOrMessage`. Actions:

| action | payload | result |
|---|---|---|
| place | heroId, slot | |
| upgrade | towerId | (level 3 to 4 is the evolution) |
| sell | towerId | |
| special | towerId | |
| startWave | | (leader only) |
| setSpeed | speed | (leader only) |
| leaveRun | | |
| again | | (leader only, on the result screen) |
| createParty | mapId, difficultyId, mode, privacy, solo = bool (solo starts at once) | |
| joinParty | partyId | |
| leaveParty / startParty | | |
| summon | lucky = bool | { heroId, rarity, isNew, refund, pity = bool } |
| setTeam | team = { heroId } | |
| unlockChampion | heroId | |
| rerollTrait | heroId | { trait } |
| equipSkin | heroId, skinId or nil | |
| equipCrystal | skinId or nil | |
| claimDaily / claimQuest | | { stars } |
| claimPass | tier, premium = bool | |
| buy | productKey (opens the Robux prompt from the server) | |
| buyWithStars | itemKey | |
| endlessBoard | | { week, entries = { { rank, name, score } }, mine } |

## 3D conventions
- Maps are plain numbers in `config/Maps`: x, z in studs around the arena centre, ground surface at y = 0.
- Models are built facing -Z with their PrimaryPart `Root` (invisible, 1x1x1) at foot level, all parts anchored,
  `CanCollide`, `CanQuery` and `CanTouch` off, so moving a model is one `PivotTo`.
