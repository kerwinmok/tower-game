-- Sends effects to the players who can see them. Floors cannot see each other,
-- so a fight on one never costs anything on another.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Floors = require(ReplicatedStorage.Shared.Floors)

local fx = ReplicatedStorage.Remotes.Fx

local FAR = 340 -- studs across the open world from which nobody would see it

local Broadcast = {}

function Broadcast.area(area, kind, ...)
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Area") == area then
			fx:FireClient(player, kind, ...)
		end
	end
end

-- To everyone in the same part of the world as this position, and in the open world only to
-- those who are near enough to see it.
function Broadcast.at(position, kind, ...)
	local area = Floors.areaAt(position)
	if area ~= 0 then
		Broadcast.area(area, kind, ...)
		return
	end
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if player:GetAttribute("Area") == 0 and (not root or (root.Position - position).Magnitude < FAR) then
			fx:FireClient(player, kind, ...)
		end
	end
end

function Broadcast.to(player, kind, ...)
	fx:FireClient(player, kind, ...)
end

return Broadcast
