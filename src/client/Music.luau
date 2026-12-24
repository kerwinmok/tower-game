-- Background music for the city, the floors and the bosses. Free tracks from APM
-- Music on the Creator Store.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent.Settings)
local create = require(script.Parent.Create)

local TRACKS = {
	City = { id = 1847863308, volume = 0.35 },
	Floor = { id = 1847044986, volume = 0.4 },
	Boss = { id = 1838626086, volume = 0.5 },
}
local FADE = TweenInfo.new(1.6)

local Music = {}

local players = {}
local current

local function wanted()
	local area = Players.LocalPlayer:GetAttribute("Area") or 0
	if area == 0 then
		return "City"
	end
	local floor = Workspace.Map:FindFirstChild("Floor" .. area)
	return if floor and floor:GetAttribute("Stage") == "boss" then "Boss" else "Floor"
end

local function switchTo(name)
	if current == name then
		return
	end
	current = name
	for track, player in players do
		if track == name then
			player:Play()
			TweenService:Create(player, FADE, { Volume = TRACKS[track].volume }):Play()
		else
			local fade = TweenService:Create(player, FADE, { Volume = 0 })
			fade.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed and current ~= track then
					player:Stop()
				end
			end)
			fade:Play()
		end
	end
end

function Music.start()
	local output = create("AudioDeviceOutput", { Name = "MusicOutput" }, SoundService)
	local master = create("AudioFader", { Name = "MusicVolume" }, SoundService)
	create("Wire", { SourceInstance = master, TargetInstance = output }, master)
	for name, track in TRACKS do
		local player = create("AudioPlayer", { Name = name, Asset = "rbxassetid://" .. track.id, Looping = true, Volume = 0 }, SoundService)
		create("Wire", { SourceInstance = player, TargetInstance = master }, player)
		players[name] = player
	end
	Settings.watch("music", function(volume)
		master.Volume = volume
	end)
	task.spawn(function()
		while true do
			switchTo(wanted())
			task.wait(0.5)
		end
	end)
end

return Music
