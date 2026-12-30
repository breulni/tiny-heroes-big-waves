-- Sound effects built from the few files that ship with every Roblox client, pitched into small jingles.
-- Music comes from APMOfficial, the library Roblox licenses for use in every experience.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sound = {}

-- Asset ids of looping tracks. 0 = no track.
local MUSIC = {
	Lobby = 9046598930, -- Watching the Garden Grow (a)
	SunnyVillage = 9046273838, -- Frolic Little Pets A
	FrozenHarbor = 1844137908, -- Winter Sparkles (b)
	VolcanoPath = 1838617399, -- Drums Of War
}
local MUSIC_VOLUME = 0.25
local FADE = TweenInfo.new(1)
local VOICES = 2

local TICK = "rbxasset://sounds/volume_slider.ogg"
local THUD = "rbxasset://sounds/action_jump_land.mp3"
local HOP = "rbxasset://sounds/action_jump.mp3"
local BOOM = "rbxasset://sounds/impact_explosion_03.mp3"
local SPLASH = "rbxasset://sounds/impact_water.mp3"
local OUCH = "rbxasset://sounds/ouch.ogg"

-- A note is { file, pitch, volume, delay, max length }.
local RECIPES = {
	click = { { TICK, 1, 0.5 } },
	place = { { THUD, 1.2, 0.7 }, { TICK, 0.8, 0.4, 0.05 } },
	upgrade = { { TICK, 1, 0.6 }, { TICK, 1.25, 0.6, 0.08 }, { TICK, 1.5, 0.6, 0.16 } },
	evolve = {
		{ BOOM, 1.8, 0.3 },
		{ TICK, 0.75, 0.6 },
		{ TICK, 1, 0.6, 0.1 },
		{ TICK, 1.25, 0.6, 0.2 },
		{ TICK, 1.5, 0.7, 0.3 },
		{ TICK, 2, 0.7, 0.42 },
	},
	coin = { { TICK, 2, 0.35 }, { TICK, 2.5, 0.35, 0.06 } },
	hit = { { THUD, 2.2, 0.2, 0, 0.2 } },
	special = { { HOP, 0.6, 0.8 }, { BOOM, 1.5, 0.4, 0.08, 0.8 } },
	wave = { { TICK, 0.7, 0.7 }, { TICK, 0.7, 0.7, 0.18 }, { TICK, 1.05, 0.8, 0.36 } },
	boss = { { BOOM, 0.55, 0.7 }, { TICK, 0.5, 0.8, 0.25 }, { TICK, 0.47, 0.8, 0.55 } },
	leak = { { SPLASH, 0.8, 0.6, 0, 0.7 }, { TICK, 0.5, 0.6 } },
	win = {
		{ TICK, 1, 0.7 },
		{ TICK, 1.25, 0.7, 0.14 },
		{ TICK, 1.5, 0.7, 0.28 },
		{ TICK, 2, 0.8, 0.46 },
		{ TICK, 1.5, 0.6, 0.62 },
		{ TICK, 2, 0.8, 0.76 },
	},
	lose = { { TICK, 1, 0.7 }, { TICK, 0.8, 0.7, 0.25 }, { TICK, 0.63, 0.7, 0.5 }, { TICK, 0.5, 0.8, 0.8 } },
	summon = {
		{ SPLASH, 1.6, 0.4, 0, 0.6 },
		{ TICK, 1.2, 0.5, 0.1 },
		{ TICK, 1.6, 0.6, 0.22 },
		{ TICK, 2.4, 0.6, 0.34 },
	},
	reward = { { TICK, 1.5, 0.6 }, { TICK, 2, 0.7, 0.1 }, { TICK, 2.5, 0.6, 0.2 } },
	error = { { OUCH, 0.7, 0.3, 0, 0.3 }, { TICK, 0.5, 0.6 } },
}
local MIN_GAP = { hit = 1 / 8, coin = 0.1 }

local folder, sfxFader, musicFader, musicPlayer, musicName
local muted = false
local voices = {}
local lastPlayed = {}

local function wire(source, target)
	local w = Instance.new("Wire")
	w.SourceInstance = source
	w.TargetInstance = target
	w.Parent = target
end

local function newPlayer(asset, fader)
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
	wire(player, fader)
	return player
end

local function newFader(output)
	local fader = Instance.new("AudioFader")
	fader.Parent = folder
	wire(fader, output)
	return fader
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
	sfxFader = newFader(output)
	musicFader = newFader(output)
	for name, notes in RECIPES do
		voices[name] = {}
		for i, note in notes do
			local pool = { next = 1 }
			for v = 1, VOICES do
				local player = newPlayer(note[1], sfxFader)
				player.PlaybackSpeed = note[2]
				player.Volume = note[3]
				pool[v] = { player = player, serial = 0 }
			end
			voices[name][i] = pool
		end
	end
end

local function playNote(pool, length)
	local voice = pool[pool.next]
	pool.next = pool.next % VOICES + 1
	voice.serial += 1
	local serial = voice.serial
	pcall(function()
		voice.player:Stop()
		voice.player.TimePosition = 0
		voice.player:Play()
	end)
	if length then
		task.delay(length, function()
			if voice.serial == serial then
				pcall(voice.player.Stop, voice.player)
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
		for i, note in notes do
			local pool = voices[name][i]
			if note[4] and note[4] > 0 then
				task.delay(note[4], playNote, pool, note[5])
			else
				playNote(pool, note[5])
			end
		end
	end)
end

function Sound.music(name: string?)
	if name == musicName then
		return
	end
	musicName = name
	pcall(function()
		local old = musicPlayer
		musicPlayer = nil
		if old then
			TweenService:Create(old, FADE, { Volume = 0 }):Play()
			task.delay(FADE.Time, old.Destroy, old)
		end
		local id = name and MUSIC[name]
		if not id or id == 0 then
			return
		end
		build()
		musicPlayer = newPlayer("rbxassetid://" .. id, musicFader)
		musicPlayer.Looping = true
		musicPlayer.Volume = 0
		musicPlayer:Play()
		TweenService:Create(musicPlayer, FADE, { Volume = MUSIC_VOLUME }):Play()
	end)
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
