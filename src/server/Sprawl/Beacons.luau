--[[
	The beacons. Walking up to one lights it for good, and from then on its owner can travel
	there from the map, and stands up there after going down out in the Sprawl.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local City = require(ReplicatedStorage.Shared.Sprawl)
local Broadcast = require(script.Parent.Parent.Broadcast)
local Characters = require(script.Parent.Parent.Characters)
local Progression = require(script.Parent.Parent.Progression)
local Rivals = require(script.Parent.Parent.Rivals)
local Safe = require(script.Parent.Parent.Safe)

local STAND = 9 -- studs in front of it

local Beacons = {}

local home -- where the Bastion's own arrival point is

local function pointAt(beacon)
	return CFrame.lookAlong(beacon.at + Vector3.new(0, 3.8, -STAND), Vector3.zAxis)
end

-- Where to stand up after going down at a place: the last beacon on the way there that
-- they have lit, or nil for the Bastion.
function Beacons.after(player, place)
	local layout = City.layout()
	if not layout or not City.contains(place) then
		return nil
	end
	local best
	for _, beacon in layout.beacons do
		if beacon.at.Z < place.Z + 60 and Progression.hasLit(player, City.zones[beacon.zone].id) and (not best or beacon.at.Z > best.at.Z) then
			best = beacon
		end
	end
	return best and pointAt(best)
end

-- number is a district, or 0 for the Bastion.
function Beacons.travel(player, number)
	local layout = City.layout()
	if not layout or player:GetAttribute("Area") ~= 0 or not Characters.rootOf(player) or type(number) ~= "number" then
		return
	end
	local wait = City.SAFE_WAIT - math.min(Characters.sinceHurt(player), Rivals.sinceFight(player))
	if wait > 0 then
		Broadcast.to(player, "notice", string.format("You were just in a fight. Try again in %d s", math.ceil(wait)))
	elseif number == 0 then
		Characters.arrive(player, home())
	else
		for _, beacon in layout.beacons do
			if beacon.zone == number and Progression.hasLit(player, City.zones[number].id) then
				Characters.arrive(player, pointAt(beacon))
				return
			end
		end
	end
end

function Beacons.start(layout, toBastion)
	home = toBastion
	Safe.loop("Beacons", 0.4, function()
		for _, player in Players:GetPlayers() do
			local root = Characters.rootOf(player)
			if root and City.contains(root.Position) then
				for _, beacon in layout.beacons do
					if (root.Position - beacon.at).Magnitude < City.BEACON and Progression.light(player, City.zones[beacon.zone].id) then
						Broadcast.to(player, "beacon", beacon.zone)
						Characters.heal(player, 1)
					end
				end
			end
		end
	end)
end

return Beacons
