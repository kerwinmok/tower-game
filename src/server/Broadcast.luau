-- Sends effects to the players who can see them. Floors cannot see each other,
-- so a fight on one never costs anything on another.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Floors = require(ReplicatedStorage.Shared.Floors)

local fx = ReplicatedStorage.Remotes.Fx

local Broadcast = {}

function Broadcast.area(area, kind, ...)
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Area") == area then
			fx:FireClient(player, kind, ...)
		end
	end
end

-- To everyone in the same part of the world as this position.
function Broadcast.at(position, kind, ...)
	Broadcast.area(Floors.areaAt(position), kind, ...)
end

function Broadcast.to(player, kind, ...)
	fx:FireClient(player, kind, ...)
end

return Broadcast
