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
