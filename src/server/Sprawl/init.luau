--[[
	Puts the Sprawl together. The streets and the landmarks are there from the start, but a
	building is only put up once somebody comes near, and cleared away again when everyone
	has left: further out, every screen draws a plain copy of its own (client/FarCity). So a
	city this big never costs more than the few blocks around each player.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BuildingStyles = require(ReplicatedStorage.Shared.BuildingStyles)
local City = require(ReplicatedStorage.Shared.Sprawl)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Buildings = require(script.Parent.Buildings)
local Characters = require(script.Parent.Characters)
local Collapse = require(script.Parent.Collapse)
local Safe = require(script.Parent.Safe)
local Beacons = require(script.Beacons)
local Landmarks = require(script.Landmarks)
local Packs = require(script.Packs)
local Streets = require(script.Streets)

local COMES, GOES = 185, 265 -- studs from the nearest player
local FLAT = Vector3.new(1, 0, 1)

local Sprawl = {}

-- Has to be known before anyone arrives.
function Sprawl.choose()
	Workspace:SetAttribute("CitySeed", Random.new():NextInteger(1, 2 ^ 30))
end

local function nearest(spots, position)
	local best = math.huge
	for _, spot in spots do
		best = math.min(best, ((spot - position) * FLAT).Magnitude)
	end
	return best
end

local function watch(folder, lots)
	Safe.loop("Sprawl", 0.25, function()
		local spots = {}
		for _, player in Players:GetPlayers() do
			local root = Characters.rootOf(player)
			if root and City.contains(root.Position + Vector3.zAxis * COMES) then
				table.insert(spots, root.Position)
			end
		end
		local missing = {}
		for index, lot in lots do
			local away = nearest(spots, lot.at)
			if lot.building then
				if away > GOES and not lot.building.busy then
					Collapse.discardAll(lot.building)
					Buildings.remove(lot.building)
					lot.building = nil
				end
			elseif away < COMES then
				table.insert(missing, { index = index, lot = lot, away = away })
			end
		end
		table.sort(missing, function(a, b)
			return a.away < b.away
		end)
		for _, entry in missing do -- one at a time, so nobody notices
			local lot = entry.lot
			local frame, style = City.building(lot)
			lot.building = Buildings.add({
				style = style, floors = lot.floors, scale = 1 + City.levelAt(lot.at) * 0.16, folder = folder, cframe = frame, name = "Lot" .. entry.index,
			})
			task.wait()
		end
	end)
end

-- Where someone stands up who went down out there. Nil if it should be the Bastion.
Sprawl.pointAfter = Beacons.after

function Sprawl.start(toBastion)
	Shapes.load()
	local layout = City.layout()
	local folder, lots = Instance.new("Folder"), Instance.new("Folder")
	folder.Name, lots.Name = "Sprawl", "Lots"
	folder.Parent, lots.Parent = Buildings.map, folder
	local buildings = {}
	for index, lot in layout.lots do
		if lot.kind == "Building" then
			buildings[index] = lot
			assert(BuildingStyles.styles[lot.style], lot.style)
		end
	end
	watch(lots, buildings)
	Streets.build(folder, layout, task.wait)
	Landmarks.build(folder, layout)
	Beacons.start(layout, toBastion)
	Packs.start(layout)
end

return Sprawl
