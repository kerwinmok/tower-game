-- Which district of the Sprawl you are in, and the place on the map you want to be led to.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sprawl = require(ReplicatedStorage.Shared.Sprawl)

local EVERY = 0.4 -- seconds between looks

local player = Players.LocalPlayer

local Zone = {
	now = nil, -- one of Sprawl.zones, or nil anywhere else
	number = 0, -- which one, or 0
	way = nil, -- where the mark on the screen points: { at, name }
}

local listeners = {}

-- Calls fn(zone) whenever you walk into another one, with nil for the old city.
function Zone.onChange(fn)
	table.insert(listeners, fn)
end

function Zone.position()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

function Zone.start()
	task.spawn(function()
		while true do
			local position = Zone.position()
			if position then
				local zone, number = nil, nil
				if (player:GetAttribute("Area") or 0) == 0 then
					zone, number = Sprawl.zoneAt(position)
				end
				if zone ~= Zone.now then
					Zone.now, Zone.number = zone, number or 0
					for _, fn in listeners do
						task.spawn(fn, zone)
					end
				end
			end
			task.wait(EVERY)
		end
	end)
end

return Zone
