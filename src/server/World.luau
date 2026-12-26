--[[
	Which part of the world this server is. The city with the Bastion is one, and each floor
	of the Spire is a server of its own with nothing else in it, so that nobody's machine
	carries more than what they can see.

	They all run this same game. A server learns what it is from the first player who is sent
	to it (see Travel), and tells every screen with the Floor attribute of the Workspace.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Floors = require(ReplicatedStorage.Shared.Floors)

local World = {
	floor = 0, -- 0 for the city
}

-- What the server this player came from sent along, if they came from one of ours.
-- Players can change it, so nothing that is worth anything may depend on it.
function World.sentWith(player)
	local ok, joined = pcall(player.GetJoinData, player)
	local isOurs = ok and joined and (joined.SourceGameId == game.GameId or RunService:IsStudio())
	local sent = isOurs and joined.TeleportData
	return if type(sent) == "table" then sent else {}
end

-- Has to be done before anything is built. Waits for somebody to arrive, unless this is a
-- server that anyone can join.
function World.decide()
	-- Studio leaves these empty, even for a server that somebody was sent to.
	local isReserved = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
	if isReserved or RunService:IsStudio() then
		local first = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
		local floor = World.sentWith(first).floor
		World.floor = if type(floor) == "number" and Floors.list[floor] then floor else 0
	end
	Workspace:SetAttribute("Floor", World.floor)
end

return World
