-- Sound effects and music. Effects are layers: a heavy file that ships with every Roblox client, so there is always a
-- sound, plus hits from APMOfficial, the library Roblox licenses for use in every experience. Music is from there too.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sound = {}

-- Looping tracks, all by APMOfficial.
local MUSIC = {
	Lobby = 1843501729, -- Mythic Mountain - Underscore
	SunnyVillage = 9038840193, -- Army Of The Undead B
	FrozenHarbor = 9038840522, -- Chasing Leviathan A
	VolcanoPath = 9038842020, -- Dragons Attack B
	ShatteredCrown = 9038837344, -- March To The Valley Of Death A
	BlackMire = 9043121516, -- Threat Of Death
	SunTombs = 1846738140, -- Foundation Of An Empire A
	AbyssGate = 1846799749, -- Domination A
	Boss = 9038839421, -- Storm The Fortress A
}
-- Always well below the effects; between waves it sinks to a rumour.
local MOODS = { calm = 0.045, battle = 0.12, boss = 0.13, silent = 0 }
local FADE = TweenInfo.new(1.8, Enum.EasingStyle.Sine)

-- ships with Roblox
local TICK = "rbxasset://sounds/volume_slider.ogg"
local THUD = "rbxasset://sounds/action_jump_land.mp3"
local WHOOSH = "rbxasset://sounds/action_jump.mp3"
local BOOM = "rbxasset://sounds/impact_explosion_03.mp3"
local SPLASH = "rbxasset://sounds/impact_water.mp3"
local WIND = "rbxasset://sounds/action_falling.ogg"
-- APMOfficial
local DEEP = "rbxassetid://1843025542" -- Deep Impact
local SLAMMER = "rbxassetid://1843023251" -- Slammer
local RUMBLE = "rbxassetid://1843023670" -- Rumble Slam
local THUNDER = "rbxassetid://1843024889" -- Thunderklap
local STORM = "rbxassetid://1843023322" -- Storm Hit
local METAL = "rbxassetid://1837829122" -- HIT-Metal Hit 01
local ANVIL = "rbxassetid://1837829215" -- HIT-Metal Hit 11
local RING = "rbxassetid://1837829540" -- HIT-Metallic Ring Hit 14
local THUMP = "rbxassetid://1837830324" -- BOOM-Simple Ambient Thump 05
local SUB = "rbxassetid://1837830179" -- BOOM-Sub Boom 15
local GRIND = "rbxassetid://1837834951" -- ONESHOT FX-Dark Metal Grind
local SWIPE = "rbxassetid://1837834066" -- REVERSE QUICK SWIPE-Boom Swipe 05
local HORN = "rbxassetid://1846987124" -- Tuba Tone K
local BRAAM = "rbxassetid://131557850414701" -- Juggernaut Braam
local HIT = "rbxassetid://1843054136" -- Orchestra Hit C

-- A note is { file, pitch, volume, delay, max length }.
local RECIPES = {
	click = { { THUD, 1.7, 0.25, 0, 0.1 }, { TICK, 0.6, 0.3 } },
	place = { { THUMP, 1, 0.55, 0.12, 0.9 }, { THUD, 0.6, 0.8, 0.15 } },
	upgrade = { { ANVIL, 1.15, 0.4, 0, 1.2 }, { THUD, 0.55, 0.7 } },
	evolve = {
		{ WIND, 0.8, 0.5, 0, 1 },
		{ DEEP, 1, 0.9, 0.95 },
		{ BOOM, 0.55, 0.7, 1 },
		{ HIT, 0.8, 0.4, 1 },
	},
	coin = { { RING, 1.5, 0.14, 0, 0.35 } },
	step = { { THUD, 0.75, 0.3, 0, 0.16 } },
	impact = { { THUD, 0.8, 0.3, 0, 0.2 } },
	impact_heavy = { { THUD, 0.5, 0.6 }, { THUMP, 1.2, 0.3, 0, 0.5 } },
	death = { { THUD, 0.6, 0.35 }, { BOOM, 1.3, 0.12, 0, 0.35 } },
	burn = { { WIND, 1.5, 0.22, 0, 0.45 }, { BOOM, 1.1, 0.12, 0, 0.4 } },

	attack_BakerBram = { { WHOOSH, 0.5, 0.45 }, { BOOM, 0.95, 0.32, 0.3, 0.8 } },
	attack_FisherFinn = { { WHOOSH, 0.7, 0.4 }, { METAL, 1.5, 0.18, 0.08, 0.35 } },
	attack_BeeKeeperBea = { { WIND, 2.2, 0.16, 0, 0.28 } },
	attack_BlacksmithBerta = { { ANVIL, 0.9, 0.22, 0, 0.5 }, { THUD, 0.45, 0.6 } },
	attack_GardenerGwen = { { THUD, 0.4, 0.55 }, { GRIND, 1.4, 0.14, 0, 0.5 } },
	attack_PiratePip = { { BOOM, 0.7, 0.6, 0, 1.4 }, { SUB, 1.2, 0.35, 0, 0.9 } },
	attack_WizardWisp = { { THUNDER, 1.7, 0.2, 0, 0.45 }, { THUD, 1.6, 0.25, 0, 0.1 } },
	attack_DragonPupDodo = { { WIND, 1.1, 0.35, 0, 0.5 }, { BOOM, 0.8, 0.14, 0, 0.5 } },

	charge = { { SWIPE, 1, 0.4, 0, 1 }, { WIND, 0.9, 0.3, 0, 0.5 } },
	special_GiantLoaf = { { BOOM, 0.45, 1 }, { SLAMMER, 0.9, 0.9 }, { SUB, 0.8, 0.6 } },
	special_BigCatch = { { SPLASH, 0.5, 0.9 }, { RUMBLE, 0.9, 0.7 } },
	special_QueensSwarm = { { WIND, 2.4, 0.4, 0, 4.4 }, { WIND, 1.7, 0.3, 0, 4.4 }, { THUMP, 0.8, 0.5 } },
	special_AnvilDrop = { { ANVIL, 0.6, 0.9 }, { BOOM, 0.5, 0.9 }, { SLAMMER, 1, 0.7 } },
	special_BrambleWall = { { GRIND, 0.8, 0.6 }, { RUMBLE, 1, 0.6 } },
	special_Broadside = {
		{ BOOM, 0.65, 0.7 },
		{ BOOM, 0.72, 0.7, 0.12 },
		{ BOOM, 0.6, 0.7, 0.24 },
		{ BOOM, 0.7, 0.7, 0.36 },
		{ SLAMMER, 0.9, 0.6, 0.48 },
	},
	special_Thunderstorm = { { THUNDER, 0.8, 0.9 }, { STORM, 0.9, 0.6, 0.3 }, { THUNDER, 1.1, 0.5, 0.6 } },
	special_Inferno = { { WIND, 0.6, 0.8, 0, 1.4 }, { BOOM, 0.5, 0.8 }, { RUMBLE, 0.9, 0.5 } },
	strike = { { SLAMMER, 1.25, 0.5, 0, 1.2 }, { THUD, 0.38, 1 }, { BOOM, 0.8, 0.45, 0, 0.9 } },
	blow_heavy = { { SUB, 0.65, 0.55, 0, 0.7 }, { THUD, 0.28, 0.9 }, { SLAMMER, 0.75, 0.35, 0, 0.6 } },
	swing_Warrior = { { WHOOSH, 0.62, 0.5 }, { METAL, 1.7, 0.1, 0.02, 0.25 } },
	swing_Ranger = { { WHOOSH, 1.25, 0.4 }, { THUD, 1.5, 0.3, 0, 0.12 } },
	skill_Earthbreaker = { { SLAMMER, 0.85, 0.9 }, { BOOM, 0.5, 0.9 }, { RUMBLE, 0.9, 0.7 } },
	skill_ArrowStorm = { { SWIPE, 1.2, 0.6, 0, 1 }, { WIND, 1.3, 0.5, 0, 2.4 } },
	swing_Paladin = { { WHOOSH, 0.7, 0.5 }, { METAL, 1.3, 0.12, 0.02, 0.3 } },
	swing_Mage = { { WHOOSH, 1.05, 0.35 }, { WIND, 1.9, 0.3, 0, 0.3 } },
	skill_HolyGround = { { ANVIL, 1.35, 0.6 }, { SWIPE, 0.9, 0.6, 0, 1.2 }, { THUMP, 0.8, 0.6 } },
	skill_Meteor = { { SWIPE, 0.7, 0.8, 0, 1 }, { WIND, 0.6, 0.8, 0, 0.9 } },
	rain = { { WHOOSH, 1.5, 0.3 }, { THUMP, 1.5, 0.2, 0.12, 0.4 } },

	wave = { { HORN, 0.9, 0.45, 0, 2.2 }, { THUMP, 0.9, 0.5 } },
	boss = { { BRAAM, 0.9, 0.7, 0, 5 }, { DEEP, 0.8, 0.7 } },
	stomp = { { THUD, 0.32, 0.75 }, { THUMP, 0.7, 0.35, 0, 0.8 } },
	windup = { { SWIPE, 0.8, 0.5, 0, 1.2 }, { WIND, 0.5, 0.4, 0, 1 } },
	slam = { { BOOM, 0.45, 0.9 }, { SLAMMER, 0.8, 0.8 } },
	stun = { { METAL, 0.8, 0.4, 0, 1.2 } },
	horde = { { HORN, 0.6, 0.4, 0, 2 }, { RUMBLE, 0.8, 0.4 } },
	enrage = { { BRAAM, 1.2, 0.6, 0, 3 }, { BOOM, 0.5, 0.5 } },
	revive = { { WIND, 0.6, 0.4, 0, 0.9 }, { SUB, 0.7, 0.4 } },
	shield = { { RING, 0.9, 0.35, 0, 0.9 }, { METAL, 1.6, 0.25, 0, 0.5 } },
	roots = { { GRIND, 0.7, 0.55, 0, 1 }, { THUD, 0.35, 0.7 } },
	roots_break = { { METAL, 0.6, 0.3, 0, 0.5 }, { BOOM, 1.4, 0.3, 0, 0.5 }, { RING, 1.1, 0.3, 0.05, 0.8 } },
	storm = { { WIND, 0.5, 0.6, 0, 2.5 }, { RUMBLE, 0.6, 0.35 } },
	ward_up = { { SWIPE, 0.6, 0.6, 0, 1.2 }, { RING, 0.55, 0.45, 0.2, 1.2 }, { SUB, 0.9, 0.4 } },
	ward_break = {
		{ BOOM, 0.6, 0.8 },
		{ RING, 1.3, 0.5, 0, 1 },
		{ METAL, 0.7, 0.4, 0.05, 0.8 },
		{ SUB, 0.7, 0.7 },
	},
	bond_sunder = { { METAL, 0.7, 0.35, 0, 0.6 }, { SUB, 1.3, 0.25, 0, 0.5 } },
	bond_ignite = { { BOOM, 1.15, 0.45, 0, 0.9 }, { WIND, 1.6, 0.35, 0, 0.5 } },
	bond_mark = { { RING, 1.35, 0.3, 0, 0.6 }, { SWIPE, 1.6, 0.25, 0, 0.5 } },
	zap = { { THUNDER, 1, 0.6 } },
	burst = { { BOOM, 0.85, 0.4, 0, 0.9 } },
	execute = { { METAL, 1.2, 0.35, 0, 0.6 }, { WHOOSH, 0.6, 0.4 } },
	boss_fall = { { DEEP, 0.7, 0.9 }, { GRIND, 0.7, 0.5 } },
	boss_blast = { { BOOM, 0.4, 1 }, { SLAMMER, 0.7, 1 }, { SUB, 0.7, 0.8 } },

	overdrive = { { HORN, 0.75, 0.8, 0, 3 }, { HORN, 1.12, 0.45, 0.12, 2.6 }, { SLAMMER, 0.9, 0.5 } },
	gate_warn = { { GRIND, 0.6, 0.7 }, { RUMBLE, 0.7, 0.5 } },
	gate_open = { { BOOM, 0.4, 1 }, { SLAMMER, 0.8, 0.9 }, { BRAAM, 0.8, 0.5, 0.2, 4 } },
	lastStand = { { DEEP, 0.7, 1 }, { STORM, 0.7, 0.8 }, { HIT, 0.7, 0.5 } },
	relic = { { RING, 0.6, 0.5 }, { DEEP, 1.1, 0.5 } },
	early = { { HORN, 1.1, 0.4, 0, 1.2 }, { RING, 1.2, 0.25, 0.1, 0.8 } },
	possess = { { SWIPE, 1.2, 0.5, 0, 1 }, { DEEP, 1.1, 0.7, 0.1 }, { HIT, 1, 0.3, 0.1, 2 } },
	leak = { { BOOM, 0.6, 0.6, 0, 1.2 }, { RING, 0.5, 0.4 } },
	win = { { HIT, 1, 0.7 }, { HORN, 1, 0.6, 0.35 }, { HIT, 1.2, 0.6, 0.9 }, { DEEP, 1, 0.6, 0.9 } },
	lose = { { BRAAM, 0.65, 0.7 }, { DEEP, 0.6, 0.8 } },
	summon = { { WIND, 0.7, 0.5, 0, 0.9 }, { DEEP, 1, 0.6, 0.7 }, { RING, 0.8, 0.35, 0.7 } },
	reward = { { RING, 0.9, 0.4, 0, 1.4 }, { THUMP, 1, 0.5 } },
	error = { { THUD, 0.45, 0.6, 0, 0.2 }, { THUD, 0.38, 0.6, 0.13, 0.2 } },
}
local MIN_GAP = {
	impact = 0.07,
	impact_heavy = 0.14,
	death = 0.09,
	burn = 0.11,
	coin = 0.28,
	stun = 0.4,
	burst = 0.12,
	roots = 0.4,
	roots_break = 0.3,
	bond_sunder = 0.5,
	bond_ignite = 0.25,
	bond_mark = 0.5,
	shield = 0.12,
	stomp = 0.2,
	attack_BeeKeeperBea = 0.22,
	attack_BlacksmithBerta = 0.13,
	attack_DragonPupDodo = 0.18,
	attack_WizardWisp = 0.16,
	attack_BakerBram = 0.16,
	attack_FisherFinn = 0.14,
	attack_GardenerGwen = 0.2,
	attack_PiratePip = 0.16,
}
local VOICES = { [THUD] = 6, [BOOM] = 5, [WIND] = 4, [THUMP] = 3 }
local PITCH_DRIFT = 0.07 -- the same blow never sounds exactly the same twice

local folder, sfxFader, musicFader
local tracks = {} -- [name] = AudioPlayer
local place, playing = nil, nil
local mood = "calm"
local muted = false
local voices = {} -- [file] = { next, { player, serial } ... }
local lastPlayed = {}

local function wire(source, target)
	local w = Instance.new("Wire")
	w.SourceInstance = source
	w.TargetInstance = target
	w.Parent = target
end

local function newPlayer(asset, output)
	local player = Instance.new("AudioPlayer")
	-- AssetId is the older name of the same property.
	if not pcall(function()
		(player :: any).Asset = asset
	end) then
		pcall(function()
			(player :: any).AssetId = asset
		end)
	end
	player.Parent = folder
	wire(player, output)
	return player
end

local function add(class, values, output)
	local item = Instance.new(class)
	for key, value in values do
		pcall(function()
			(item :: any)[key] = value
		end)
	end
	item.Parent = folder
	wire(item, output)
	return item
end

local function build()
	if folder then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "GameAudio"
	folder.Parent = SoundService
	local output = Instance.new("AudioDeviceOutput")
	output.Parent = folder
	-- More body, less click, and twenty blows at once stay below the ceiling.
	local compressor =
		add("AudioCompressor", { Threshold = -16, Ratio = 5, Attack = 0.004, Release = 0.12 }, output)
	local equalizer = add("AudioEqualizer", { LowGain = 5, MidGain = 0, HighGain = -4 }, compressor)
	sfxFader = add("AudioFader", {}, equalizer)
	musicFader = add("AudioFader", {}, output)
	for _, notes in RECIPES do
		for _, note in notes do
			local file = note[1]
			if not voices[file] then
				local pool = { next = 1 }
				for v = 1, VOICES[file] or 2 do
					pool[v] = { player = newPlayer(file, sfxFader), serial = 0 }
				end
				voices[file] = pool
			end
		end
	end
end

local function playNote(note)
	local pool = voices[note[1]]
	local voice = pool[pool.next]
	pool.next = pool.next % #pool + 1
	voice.serial += 1
	local serial = voice.serial
	local player = voice.player
	pcall(function()
		player:Stop()
		player.PlaybackSpeed = note[2] * (1 + (math.random() - 0.5) * 2 * PITCH_DRIFT)
		player.Volume = note[3]
		player.TimePosition = 0
		player:Play()
	end)
	local length = note[5]
	if length then
		task.delay(length, function()
			if voice.serial == serial then
				TweenService:Create(player, TweenInfo.new(0.12), { Volume = 0 }):Play()
			end
		end)
	end
end

function Sound.start()
	local ok, err = pcall(build)
	if not ok then
		warn("Sound unavailable:", err)
	end
end

function Sound.play(name: string)
	local notes = RECIPES[name]
	if muted or not notes then
		return
	end
	local now = os.clock()
	if now - (lastPlayed[name] or -math.huge) < (MIN_GAP[name] or 0.05) then
		return
	end
	lastPlayed[name] = now
	pcall(function()
		build()
		for _, note in notes do
			if note[4] and note[4] > 0 then
				task.delay(note[4], playNote, note)
			else
				playNote(note)
			end
		end
	end)
end

local function track(name)
	if not tracks[name] and MUSIC[name] then
		build()
		local player = newPlayer("rbxassetid://" .. MUSIC[name], musicFader)
		player.Looping = true
		player.Volume = 0
		tracks[name] = player
	end
	return tracks[name]
end

local function refresh()
	pcall(function()
		local wanted = if mood == "boss" then "Boss" else place
		if wanted ~= playing then
			local old = playing and tracks[playing]
			if old then
				TweenService:Create(old, FADE, { Volume = 0 }):Play()
				local name = playing
				task.delay(FADE.Time, function()
					if playing ~= name then
						old:Stop()
					end
				end)
			end
			playing = wanted
			local new = wanted and track(wanted)
			if new then
				new:Play()
			end
		end
		local current = playing and tracks[playing]
		if current then
			local volume = if place == "Lobby" then 0.1 else MOODS[mood]
			TweenService:Create(current, FADE, { Volume = volume }):Play()
		end
	end)
end

-- The track of a map or the lobby.
function Sound.music(name: string?)
	if name ~= place then
		place, mood = name, "calm"
		refresh()
	end
end

-- "calm" between waves, "battle", "boss" while one is alive, "silent" when a run is over.
function Sound.mood(name: string)
	if name ~= mood then
		mood = name
		refresh()
	end
end

function Sound.setMuted(value: boolean)
	muted = value == true
	pcall(function()
		build()
		sfxFader.Volume = if muted then 0 else 1
		musicFader.Volume = if muted then 0 else 1
	end)
end

function Sound.isMuted(): boolean
	return muted
end

return Sound
