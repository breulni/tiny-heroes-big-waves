# Publiceren — Tiny Heroes, Big Waves

Voor de eigenaar. Jij publiceert zelf. Teksten in het Engels kun je zo plakken.
Gecontroleerd op 30 december 2026. **[niet geverifieerd]** = niet in de officiële documentatie teruggevonden; kijk even wat je scherm zegt. Roblox verplaatst menu's vaak.

## 0. Eerst oplossen (vóór de game openbaar gaat)

De regels voor betaalde willekeurige items zijn streng (boete: game offline, account geschorst). In de code staan nu twee punten die je door Claude moet laten aanpassen:

- [ ] **Premium Pass geeft sterren** (25 per niveau) maar is niet gemarkeerd als `randomItem`. Spelers in beperkte regio's kunnen hem dus met Robux kopen en de sterren voor summons gebruiken.
- [ ] **Pity:** zodra de garantie actief is, moeten de getoonde percentages mee veranderen (common 0, rare 0, epic 87,5, legendary 12,5; bij Lucky: epic 84,6, legendary 15,4, afgerond). Nu staat er alleen een zin, de percentages blijven gelijk.

En: publiceer pas als de eindtest in `LOG.md` als geslaagd staat.

## 1. Winkelteksten

**Titel** (max. 50 tekens)

```
Tiny Heroes, Big Waves
```

Alternatieven:

```
Tiny Heroes, Big Waves [Tower Defense]
```
```
Tiny Heroes: Stop the Big Waves
```

**Beschrijving** (onder 1000 tekens; de limiet zelf is [niet geverifieerd])

```
Collect tiny heroes, place them along the path, and stop giant waves of monsters. Every hero evolves!

🛡️ 8 heroes, each with a job and a special attack: a baker, a fisher, a bee keeper, a blacksmith, a gardener, a pirate, a wizard and a baby dragon
✨ Upgrade during a run and evolve your heroes into giant Champions
🗺️ 3 maps: Sunny Village, Frozen Harbor and Volcano Path
🔥 Normal, Hard and Nightmare difficulty
🤝 Play solo or co-op with up to 4 players
♾️ Endless mode with a weekly leaderboard
🎁 Daily rewards, daily quests and a season pass

Summon new heroes with stars you earn by playing. Summon chances are always shown in the game, with a guaranteed Epic or better after a long streak without one. Stars can also be bought with Robux; summons are random. Paid random items are unavailable in some regions.

Can you protect the crystal?
```

**Genre:** Strategy, subgenre Tower Defense (kies wat de keuzelijst biedt; exacte namen [niet geverifieerd]).

**Tags:** Roblox heeft voor zover bekend geen vrij tagveld [niet geverifieerd]. Als er toch een is: `tower defense`, `strategy`, `co-op`, `heroes`, `collect`, `waves`.

Beloof nergens seizoenshelden: die komen later.

## 2. Icoon en thumbnails

Formaten: icoon vierkant, minstens 512×512. Thumbnails 1920×1080 (16:9), onder 3 MB, jpg of png.
Controleer na het genereren de tekst op spelfouten en of niets op een bekend personage lijkt. Een echte screenshot-achtige stijl helpt: als het plaatje veel mooier is dan de game, haken spelers snel af.

Plak deze stijlregel achter elke prompt:

```
Style: cute chunky low-poly toy figures built from simple blocks, cylinders and balls, big round heads, oval black eyes with a white glint, round mitten hands, short blocky boots, no fingers, bright saturated colors, high contrast, soft studio lighting. Original characters only, no logos, no watermark, not anime, not resembling any existing game or franchise.
```

**Icoon** (geen tekst)

```
Square game icon, extreme close-up of Baker Bram, a tiny cheerful baker: red body, white apron, tall white chef hat, holding a golden-orange loaf of bread raised like a weapon, determined grin. Behind him a huge violet blob monster with big eyes and one little fang looms and fills the background. Bright blue sky. One clear face, readable at thumbnail size. No text.
```

**Thumbnail 1 — BIG WAVES!**

```
Wide 16:9. One tiny hero, Blacksmith Berta (blue outfit, brown leather apron, bright orange-red hair, cyan goggles on her forehead, oversized steel hammer), stands with her back foot braced, holding the hammer like a shield against an enormous wave of monsters ten times her size: violet blobs, fast orange long-eared critters, walking tree stumps with red mushrooms on their heads. Green grass, dirt path, blue sky. Huge bold text "BIG WAVES!" at the top, white with thick dark outline.
```

**Thumbnail 2 — EVOLVE THEM!**

```
Wide 16:9, split growth from left to right. Left: Dragon Pup Dodo as a small chubby orange baby dragon with cream belly, teal wings and a piece of white eggshell on its head. Arrow of golden light. Right: the same dragon fully evolved and giant, orange with cream belly, big spread teal wings, golden horns, glowing yellow flame in its mouth, standing on a glowing ring. Dramatic golden light burst between them. Huge bold text "EVOLVE THEM!".
```

**Thumbnail 3 — STOP THE BOSS!**

```
Wide 16:9. A row of tiny heroes along a winding dirt path, seen from behind and slightly above: Fisher Finn (yellow outfit and bucket hat, teal boots, fishing rod with red float), Bee Keeper Bea (orange and honey-yellow, wide brimmed hat with dark netting, little striped bees around her), Pirate Pip (crimson outfit, dark three-cornered hat, eyepatch, small iron cannon), Wizard Wisp (floating purple robe and hood, dark face with glowing cyan eyes, cyan magic orb firing lightning), Gardener Gwen (green outfit, leafy green hair, pink flower, blue watering can). On the horizon a gigantic old boss monster: plum-colored body, teal mossy shell with mushrooms, white beard, small golden crown. Huge bold text "STOP THE BOSS!".
```

Uploaden (Creator Dashboard → je game → **Configure → Places** → de startplace):
- **Icon** → Image → Change → Save Changes.
- **Thumbnails** → upload alle drie. Vanaf 2 actieve kan Roblox zelf testen welke beter werkt ("personalization", 2 tot 5).

THUMBNAIL.md wil elke variant een week meten: dat kan ook handmatig.

## 3. Stappenplan

### 3.1 Je account
- [ ] Kijk op https://create.roblox.com/settings/eligibility/publishing-permissions wat je account mag.
- [ ] Voor **alle leeftijden** (nodig: onze spelers zijn vooral jong) vraagt Roblox nu: leeftijds-/ID-verificatie (18+: identiteitsbewijs), 2-stapsverificatie, account in goede staat, en twee maanden op rij Roblox Plus of Premium **of** een terugbetaalbare publicatiekost van 1000 Robux. De game moet ook de Kids/Select-keuring halen en de score Minimal, Mild of Moderate krijgen. Zonder dit bereik je alleen 16+ en vertrouwde vrienden.

### 3.2 Place opslaan (privé)
- [ ] Zorg dat de laatste code uit de repo via Rojo in Place1 staat (vraag het Claude als je twijfelt).
- [ ] Studio, met Place1 open: **File → Publish to Roblox**, nieuwe experience, naam en beschrijving invullen, opslaan. Nieuwe games zijn standaard privé. Zet hem nog niet openbaar.
- [ ] Studio: **File → Experience Settings → Security → Enable Studio Access to API Services** aan → Save. Daarmee test je opslaan. Let op: Studio gebruikt dan dezelfde opslag als de echte game. Zet dit na de lancering weer uit, of test in een aparte kopie.
- [ ] Test: speel, verdien sterren, stop, start opnieuw: staan ze er nog?

### 3.3 Instellingen in het Creator Dashboard
- [ ] **Max. spelers per server: 8** (twee teams van 4): **Configure → Places** → startplace → **Access** → Maximum Visitor Count → Save.
- [ ] **Apparaten: Phone, Tablet, Computer en Console** aanvinken (vermoedelijk bij de Audience- of Configure-instellingen; exacte plek [niet geverifieerd]). VR niet. **Console is nog niet met een controller getest:** test dat eerst of laat Console voorlopig uit.
- [ ] **Genre:** **Publish settings → Game details**.

### 3.4 Vragenlijst inhoud (Maturity & Compliance)
**Publish settings → Content ratings → Get a rating.** Naam, beschrijving en genre moeten eerst ingevuld zijn. Zonder score kan niemand spelen. Eerlijk invullen:
- [ ] Geweld: licht, cartoonesk, geen bloed.
- [ ] Digitale aankopen: **ja**.
- [ ] **Betaalde willekeurige items: JA.** Sterren zijn met Robux te koop en worden voor willekeurige summons gebruikt; ook trait-reroll is willekeurig. Kansen staan in de game, en de game verbergt dit voor spelers in beperkte regio's (PolicyService) — na de fix uit punt 0.
- [ ] Ruilen van items met andere spelers: nee. Geen gokken, geen vrije teksten van spelers, geen reclame.

Test ook in Studio met **Test → Player Emulator** (beperkte regio): geen sterrenbundels, reroll of 2x sterren te koop. [plek van de knop niet geverifieerd]

### 3.5 Producten aanmaken (18 stuks)
De experience moet eerst op Roblox staan (privé mag).
- **Developer product:** je game → **Monetization → Developer Products → Create developer product** → naam, beschrijving, icoon (max. 512×512), prijs → Save. ID kopiëren: muis op het product → **⋯ → Copy Asset ID**.
- **Game pass:** **Monetization → Passes → Create pass** → naam, beschrijving, icoon → Create. Zet hem daarna **te koop** met de prijs (instellingen van de pass, Sales [niet geverifieerd]). ID kopiëren via **⋯ → Copy Asset ID**.

Plak elk ID in `src/shared/config/Products.luau`, in plaats van de `0`. Of stuur de lijst met namen en ID's gewoon naar Claude.

| key | naam | type | Robux | korte beschrijving (plakken) | ID invullen bij |
|---|---|---|---|---|---|
| Stars1 | Handful of Stars | developer product | 99 | 250 stars. Summons are random, odds shown in game. | `defs.Stars1`, `id = 0` |
| Stars2 | Bag of Stars | developer product | 299 | 850 stars. Summons are random, odds shown in game. | `defs.Stars2` |
| Stars3 | Chest of Stars | developer product | 999 | 3200 stars. Summons are random, odds shown in game. | `defs.Stars3` |
| Reroll | Trait Reroll | developer product | 49 | 1 reroll token for a random hero trait, equal chances. | `defs.Reroll` |
| PremiumPass | Premium Pass | **developer product** | 499 | Unlocks the premium track this season: skins and stars. | `defs.PremiumPass` |
| DoubleStars | 2x Stars | **game pass** | 299 | Double stars from every run, forever. | `defs.DoubleStars` |
| TeamSlot | Extra Team Slot | **game pass** | 199 | Bring 6 heroes instead of 5. | `defs.TeamSlot` |
| Skin_BramChocolate | Chocolate Bram | developer product | 99 | Cosmetic skin for Baker Bram. No extra power. | `SKIN_IDS.BramChocolate` |
| Skin_FinnCoral | Coral Finn | developer product | 99 | Cosmetic skin for Fisher Finn. No extra power. | `SKIN_IDS.FinnCoral` |
| Skin_BeaMidnight | Midnight Bea | developer product | 99 | Cosmetic skin for Bee Keeper Bea. No extra power. | `SKIN_IDS.BeaMidnight` |
| Skin_BertaCopper | Copper Berta | developer product | 99 | Cosmetic skin for Blacksmith Berta. No extra power. | `SKIN_IDS.BertaCopper` |
| Skin_GwenAutumn | Autumn Gwen | developer product | 149 | Cosmetic skin for Gardener Gwen. No extra power. | `SKIN_IDS.GwenAutumn` |
| Skin_PipGhost | Ghost Ship Pip | developer product | 149 | Cosmetic skin for Pirate Pip. No extra power. | `SKIN_IDS.PipGhost` |
| Skin_WispSunset | Sunset Wisp | developer product | 199 | Cosmetic skin for Wizard Wisp. No extra power. | `SKIN_IDS.WispSunset` |
| Skin_DodoFrost | Frost Dodo | developer product | 399 | Cosmetic skin for Dragon Pup Dodo. No extra power. | `SKIN_IDS.DodoFrost` |
| Skin_CrystalRuby | Ruby Crystal | developer product | 99 | Cosmetic crystal color. | `SKIN_IDS.CrystalRuby` |
| Skin_CrystalEmerald | Emerald Crystal | developer product | 99 | Cosmetic crystal color. | `SKIN_IDS.CrystalEmerald` |
| Skin_CrystalGolden | Golden Crystal | developer product | 199 | Cosmetic crystal color. | `SKIN_IDS.CrystalGolden` |

Samen 16 developer products en 2 game passes.

Zolang een ID `0` is, zegt de live game "Coming soon". In Studio wordt een aankoop dan nagebootst zonder Robux.

- [ ] Na het invullen: code opnieuw syncen en **File → Publish to Roblox**.
- [ ] Test elk type één keer in de privé-game (dit kan echte Robux kosten): sterrenbundel en game pass, en controleer of je het krijgt en het na opnieuw joinen nog hebt.

### 3.6 Analytics
Niets aan te zetten: de game stuurt zelf gegevens (onboarding, summons, aankopen, sterren). Ze komen alleen van een gepubliceerde place en verschijnen onder **Analytics** in het Dashboard, soms pas na een dag [vertraging niet geverifieerd].

### 3.7 Recht op vergetelheid (RTBF)
Je game → **Configurations → Data stores manager → RTBF Deletion → Create Template**:
- [ ] Type **Standard Key**, Data Store `PlayerData_v1`, Key Pattern `User_{UserId}`, Scope `global`. Controleer het voorbeeld → Create.
- [ ] De wekelijkse ranglijst staat in ordered data stores `EndlessWeek_<weeknummer>` met dezelfde sleutel `User_{UserId}`. Een sjabloon geldt per storenaam, dus deze kun je niet in één keer afdekken. Krijg je een verwijderverzoek van Roblox, vraag dan Claude om die sleutels te wissen.

### 3.8 Testen met een vriend (nog privé)
- [ ] Geef je vriend toegang: **Publish settings → Manage Audience → Manage access**, tabblad **Playtest** (of als Playtester/Collaborator).
- [ ] Speel samen: party maken en joinen, co-op run, één vertrekt halverwege en joint opnieuw, munten kloppen, opslaan klopt. Ook één keer op een gsm.

### 3.9 Openbaar maken
- [ ] Punt 0 klaar, vragenlijst ingevuld, icoon en thumbnails goedgekeurd door moderatie.
- [ ] Doelpubliek op **Public** zetten (Manage Audience), "Friends" uit. Of via **File → Publish → Continue** en de vragen volgen.
- [ ] **Private servers (kan pas als de game openbaar is):** **Audience → Advanced Settings → Private Servers** → **Allow private servers** aan, **Requires Robux** aan, **99** → Save Changes. Later de prijs veranderen stopt alle lopende abonnementen. (Roblox Plus-leden krijgen ze gratis; jij krijgt dan tot 100 Robux per lid per maand.)

## 4. Het eerste uur na publicatie

- [ ] Join met een ander account of laat een vriend joinen: staat de game er, laadt hij, gsm en pc.
- [ ] Speel de eerste minuut als nieuwe speler: held geplaatst binnen een minuut, golf 1 verslagen.
- [ ] Developer Console (in de game **F9**, of typ `/console`) → Server: geen rode fouten. Let op `analytics`, `leaderboard`, data store en `ProfileStore`.
- [ ] Opslag: verlaten en opnieuw joinen, sterren en helden staan er nog.
- [ ] Eén goedkope aankoop (99 Robux): komt aan en blijft.
- [ ] Private server is te koop en werkt.
- [ ] Error report en Performance in het Dashboard bekijken; blijf de eerste uren kijken naar spelers, sessieduur en vertrek binnen 60 seconden (cijfers lopen achter).
- [ ] Meldingen/moderatieberichten in je Roblox-inbox checken.
- [ ] Iets stuk dat geld of opslag raakt? Zet de game op privé, laat het fixen, publiceer opnieuw.

## Bronnen
- https://create.roblox.com/docs/production/publishing/publish-experiences-and-places
- https://create.roblox.com/docs/production/promotion/content-maturity
- https://create.roblox.com/docs/production/monetization/paid-random-items
- https://create.roblox.com/docs/production/monetization/developer-products
- https://create.roblox.com/docs/production/monetization/passes
- https://create.roblox.com/docs/production/monetization/private-servers
- https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten
- https://create.roblox.com/docs/production/publishing/experience-icons
- https://create.roblox.com/docs/production/publishing/thumbnails
