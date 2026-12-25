--[[
	Sound effects. All of them are free ones published by Pro Sound Effects.

	A fixed set of sound players is used over and over. When all are busy the
	oldest one is cut off, and no sound may stack more than a few times.
]]

local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent.Settings)
local create = require(script.Parent.Create)

local SOUNDS = {
	swing = { id = 9114156391, volume = 0.7, speed = 1.7 },
	slice = { id = 9113224751, volume = 0.55, speed = 1.5 },
	burst = { id = 9114156829, volume = 0.8, speed = 1.1 },
	leap = { id = 9114159111, volume = 0.8, speed = 0.9 },
	boom = { id = 9114361856, volume = 1.4, speed = 0.75 },
	crash = { id = 9116477061, volume = 1.3, speed = 0.9 },
	rubble = { id = 9118661726, volume = 0.9, speed = 1.1 },
	glass = { id = 9120369181, volume = 0.5, speed = 1.6 },
	wind = { id = 9119462099, volume = 0, speed = 1.2 },
	punch = { id = 9113520887, volume = 1, speed = 1.05 },
	thump = { id = 9113572282, volume = 1.3, speed = 0.85 },
	gut = { id = 9113513576, volume = 1, speed = 1 },
	crack = { id = 9120826936, volume = 0.9, speed = 0.8 },
	vanish = { id = 9114156829, volume = 0.7, speed = 2.1 },
	sheathe = { id = 9119747269, volume = 1.1, speed = 1.5 },
	click = { id = 9125921121, volume = 1.4, speed = 1 },
	glint = { id = 9119747269, volume = 0.5, speed = 3 },
}
local MOST_AT_ONCE = 4 -- of the same sound
local SHORTEST_GAP = 0.03

local Sfx = {}

local output, master
local near, far = {}, {} -- players for our own sounds, and for sounds in the world
local lastPlayed = {}

local function wire(from, to)
	create("Wire", { SourceInstance = from, TargetInstance = to }, from)
end

local function prepare(voices, name, volume)
	local now = os.clock()
	if now - (lastPlayed[name] or 0) < SHORTEST_GAP then
		return nil
	end
	local best, same = nil, 0
	for _, voice in voices do
		local isBusy = voice.player.IsPlaying
		if isBusy and voice.name == name then
			same += 1
		end
		if not best or (best.player.IsPlaying and (not isBusy or voice.started < best.started)) then
			best = voice
		end
	end
	if same >= MOST_AT_ONCE then
		return nil
	end
	lastPlayed[name] = now
	local sound = SOUNDS[name]
	best.name, best.started = name, now
	best.player:Stop()
	best.player.Asset = "rbxassetid://" .. sound.id
	best.player.Volume = sound.volume * (volume or 1)
	best.player.PlaybackSpeed = sound.speed * (0.94 + math.random() * 0.12)
	best.player.TimePosition = 0
	return best
end

-- Heard at full volume, for the player's own actions.
function Sfx.play(name, volume)
	local voice = prepare(near, name, volume)
	if voice then
		voice.player:Play()
	end
end

-- Heard from a place in the world.
function Sfx.playAt(name, position, volume)
	local voice = prepare(far, name, (volume or 1) * Settings.get("sfx"))
	if voice then
		voice.spot.WorldPosition = position
		voice.player:Play()
	end
end

function Sfx.loop(name)
	local player = create("AudioPlayer", {
		Asset = "rbxassetid://" .. SOUNDS[name].id, PlaybackSpeed = SOUNDS[name].speed, Looping = true, Volume = 0,
	}, SoundService)
	wire(player, master)
	player:Play()
	return player
end

function Sfx.start()
	output = create("AudioDeviceOutput", { Name = "SfxOutput" }, SoundService)
	master = create("AudioFader", { Name = "SfxVolume" }, SoundService)
	wire(master, output)
	Settings.watch("sfx", function(volume)
		master.Volume = volume
	end)
	for _ = 1, 10 do
		local player = create("AudioPlayer", {}, SoundService)
		wire(player, master)
		table.insert(near, { player = player, started = 0 })
	end
	for _ = 1, 14 do
		local spot = create("Attachment", { Name = "SoundSpot" }, Workspace.Terrain)
		local player = create("AudioPlayer", {}, spot)
		local emitter = create("AudioEmitter", {}, spot)
		emitter:SetDistanceAttenuation({ [0] = 1, [30] = 0.9, [120] = 0.45, [320] = 0 })
		wire(player, emitter)
		table.insert(far, { player = player, spot = spot, started = 0 })
	end
end

return Sfx
