-- Starts the game's systems and rebuilds buildings once they are left alone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local GearModel = require(ReplicatedStorage.Shared.GearModel)
local Abilities = require(script.Parent.Abilities)
local Bastion = require(script.Parent.Bastion)
local Broadcast = require(script.Parent.Broadcast)
local Buildings = require(script.Parent.Buildings)
local BurnZones = require(script.Parent.BurnZones)
local Chain = require(script.Parent.Chain)
local Characters = require(script.Parent.Characters)
local City = require(script.Parent.City)
local Collapse = require(script.Parent.Collapse)
local Guard = require(script.Parent.Guard)
local Mobs = require(script.Parent.Mobs)
local Orbs = require(script.Parent.Orbs)
local Profile = require(script.Parent.Profile)
local Progression = require(script.Parent.Progression)
local Requests = require(script.Parent.Requests)
local Safe = require(script.Parent.Safe)
local Sprawl = require(script.Parent.Sprawl)
local Style = require(script.Parent.Style)
local Tower = require(script.Parent.Tower)
local Training = require(script.Parent.Training)
local Travel = require(script.Parent.Travel)
local Vitals = require(script.Parent.Vitals)
local Wallet = require(script.Parent.Wallet)
local World = require(script.Parent.World)
require(script.Parent.Combat)
require(script.Parent.Forms)
require(script.Parent.Katana)
require(script.Parent.Rings)

local STOREY = 12

Characters.spawnPoint = function(player, fellAt)
	local floor = player:GetAttribute("Area") or 0
	if floor ~= 0 then
		return Tower.spawnPoint(floor)
	end
	return fellAt and Sprawl.pointAfter(player, fellAt) or Bastion.spawnPoint()
end
Guard.rootOf = Characters.rootOf
Guard.place = Characters.place
Guard.topSpeed = function(player)
	local owned = Progression.owned(player)
	local base = if Vitals.isFast(player) then Catalog.blitzSpeed(owned) else Catalog.runSpeed(owned)
	return base * Progression.stats(player).speed
end

World.decide()
if World.floor == 0 then
	Sprawl.choose()
end
GearModel.load()
Profile.start()
Travel.start()
if World.floor == 0 then
	City.start()
	Bastion.start()
	task.spawn(Safe.call, "Sprawl", Sprawl.start, Bastion.spawnPoint) -- takes a few seconds, and nobody has to wait
end
Collapse.start()
Tower.start(Bastion.spawnPoint)
Vitals.start()
Wallet.start()
Training.start()
Style.start()
Chain.start()
Abilities.start()
Requests.start()
Mobs.start()
BurnZones.start()
Orbs.start()
Characters.start()
Guard.start()

-- Is anyone inside this building? With a storey, only that part of it counts.
local function isOccupied(building, storey)
	local function isInside(position)
		if not Buildings.contains(building, position) then
			return false
		end
		local height = position.Y - building.cframe.Y
		return not storey or (height > storey * STOREY - 4 and height < (storey + 1) * STOREY + 4)
	end
	for _, player in Players:GetPlayers() do
		local root = Characters.rootOf(player)
		if root and isInside(root.Position) then
			return true
		end
	end
	for _, mob in Mobs.all do
		if mob.area == building.area and isInside(mob.root.Position) then
			return true
		end
	end
	return false
end

local function rebuild(building)
	building.busy = true
	Collapse.clear(building, Buildings.volume(building))
	task.wait(Config.Collapse.FadeTime + 0.1)
	if building.removed then
		return
	end
	building.model:Destroy()
	Buildings.construct(building, isOccupied)
	if not building.removed then
		Broadcast.at(building.cframe.Position, "rebuilt", building.cframe, building.size)
	end
end

Safe.loop("Rebuild", 1, function()
	for _, building in table.clone(Buildings.all) do
		local isDue = building.damaged and os.clock() - building.lastHit > Config.Collapse.RebuildAfter
		if isDue and not building.busy and not isOccupied(building) then
			task.spawn(Safe.call, "Rebuild", rebuild, building)
		end
	end
end)
