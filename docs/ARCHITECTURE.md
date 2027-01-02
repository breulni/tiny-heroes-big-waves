# Architecture

Everything that matters is decided on the server. The client sends intentions and draws what the server tells it.

```
src/shared/config   numbers: heroes, monsters, maps, odds, balance
src/shared/models   HeroModels, MonsterModels: assemble the meshes from ReplicatedStorage.Models (client only draws them)
src/shared          pure helpers used on both sides (PathMath, Progress, ...)
src/server/run      RunSim (pure simulation, no Roblox instances) and RunService (hosts runs, replicates)
                    Combat, Waves, Abilities (monsters), Relics, Fighters (class heroes): the parts RunSim is made of
                    Bonds (what a hero does for defenders), Bosses and Strikes (attacks on the ground, the ward), RuleEngine
                    (rules of Hard and Nightmare), StateView (the run as clients see it). Contract: docs/FASE10.md
                    Avatars: reads where the avatars walk and dresses them
src/server/world    ArenaBuilder, LobbyBuilder: the 3D world, built from code
src/server          one file per system: PlayerData, Summon, Parties, Shop, Daily, BattlePass, Router
src/client          Store, Api, Main.client
src/client/world    RunView (monsters and heroes in 3D), Effects, Sound, Camera
src/client/ui       Kit (look and building blocks) and one file per screen
tests               specs, run with `lune run tools/test` and also inside Studio
tools               loader, test runner, balance bot
tools/models        prompts, mesh ids and the build of assets/Models.rbxm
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
  looks = { [lookId] = true },                    -- bought; earned ones follow from stats, see shared/Wardrobe
  builds = { [classId] = { xp, talents = { [talentId] = rank }, weapon, armor, amulet = itemId } },
  items = { [itemId] = level },                   -- gear won in battle, never sold
  wear = { [classId] = { weapon = lookId|nil, armor = lookId|nil } },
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
Energy, relics, targeting, stuns, the wave preview and all events are listed in `STYLE.md`.
The table is replaced on every change, so always read the newest value. `selection` in the Store holds
`{ kind = "place", heroId }`, `{ kind = "tower", towerId }` or nil; RunView shows slots and range rings from it.

### Store "result"
```
{ won, wave, totalWaves, mode, mapId, difficultyId, stars, luckyTickets, newBest, unlocked = text|nil, stats = { kills, damage, placed } }
```
### Store "fighting" and "events"
`fighting` is true while the player controls their own hero instead of looking at the map. `events` holds the last batch of run events for the interface.

### Store "screen"
Name of the open lobby screen: nil, "Play", "Team", "Summon", "Shop", "Daily", "Pass", "Endless", "HeroPick", "Wardrobe", "Hero".

## Client to server
`Api.request(action, payload)` returns `ok, resultOrMessage`. Actions:

| action | payload | result |
|---|---|---|
| place | heroId, slot | |
| upgrade | towerId | (level 3 to 4 is the evolution) |
| sell | towerId | |
| special | towerId | |
| target | towerId, mode = "first", "strong", "fast" or "near" | |
| overdrive | | WAR CRY, needs full energy |
| relic | index 1..3 | a vote; the most votes win |
| setClass | classId | the hero for the next mission |
| attack / skill | | skill returns { wait } in seconds |
| startWave | | (leader only) |
| setSpeed | speed | (leader only) |
| leaveRun | | |
| again | mapId (optional) | leader only, on the result screen; takes the whole team to that map |
| createParty | mapId, difficultyId, mode, privacy, solo = bool (solo starts at once) | |
| joinParty | partyId | |
| leaveParty / startParty | | |
| summon | lucky = bool or free = bool | { heroId, rarity, isNew, refund, pity = bool } |
| setTeam | team = { heroId } | |
| unlockChampion | heroId | |
| rerollTrait | heroId | { trait } |
| equipSkin | heroId, skinId or nil | |
| equipCrystal | skinId or nil | |
| buyLook | id of a look, or of a skin with source "stars" | |
| wearLook | classId, slot = "weapon" or "armor", id or nil | |
| learnTalent | classId, talentId | one point, server checks level and row |
| resetTalents | classId | gives all points back, free |
| equipItem | classId, slot = "weapon", "armor" or "amulet", itemId or nil | only what was won |
| claimDaily / claimQuest | | { stars } |
| claimPass | tier, premium = bool | |
| buy | productKey (opens the Robux prompt from the server) | |
| buyWithStars | itemKey | |
| endlessBoard | | { week, entries = { { rank, name, score } }, mine } |

There is no remote for walking: the server reads the position of the avatar, limits its speed and decides every hit.
`SeeThrough` clears what stands between the camera and the own hero (defenders go, their stone stays); `HeroMark` is the
ring, glow and outline of the own hero; `Glance` turns the camera to your own big attack when it lands out of view;
`Detail` decides what an old phone leaves out; `BossWarnings` draws what a boss winds up; `Comfort` holds the switches
for shaking, flashes and hit stop. `MonsterView` shifts monsters sideways for the eye only: hits are decided on the path.
Shared rules of a fight live in `config/Rules` and `config/WaveKinds`; `GroundRing` draws the ring under a hero, a
champion and a boss slam; `Shake` is camera shake.

## 3D conventions
- Maps are plain numbers in `config/Maps`: x, z in studs around the arena centre, ground surface at y = 0.
- Models face -Z and stand on y = 0. All parts are anchored with `CanCollide`, `CanQuery` and `CanTouch` off, so moving a
  model is one `PivotTo`. New meshes: add a prompt to `tools/models/manifest.luau`, run generate, then build.
