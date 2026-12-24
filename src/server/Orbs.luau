-- Healing orbs that enemies sometimes drop. The server decides who picks one up;
-- each screen draws them.

local Players = game:GetService("Players")

local Floors = require(game:GetService("ReplicatedStorage").Shared.Floors)
local Broadcast = require(script.Parent.Broadcast)
local Characters = require(script.Parent.Characters)
local Safe = require(script.Parent.Safe)

local HEAL = 0.18 -- of full health
local REACH = 7
local LASTS = 20

local Orbs = {}

local orbs = {} -- [id] = { position, area, expires }
local nextId = 0

function Orbs.drop(position)
	nextId += 1
	orbs[nextId] = { position = position, area = Floors.areaAt(position), expires = os.clock() + LASTS }
	Broadcast.at(position, "orb", nextId, position, LASTS)
end

function Orbs.start()
	Safe.loop("Orbs", 0.15, function()
		if next(orbs) == nil then
			return
		end
		for _, player in Players:GetPlayers() do
			local root, humanoid = Characters.rootOf(player)
			if root and humanoid.Health < humanoid.MaxHealth then
				for id, orb in orbs do
					if (orb.position - root.Position).Magnitude < REACH then
						orbs[id] = nil
						Characters.heal(player, HEAL)
						Broadcast.area(orb.area, "orbTaken", id, player)
					end
				end
			end
		end
		for id, orb in orbs do
			if os.clock() > orb.expires then
				orbs[id] = nil
			end
		end
	end)
end

return Orbs
