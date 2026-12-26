--[[
	Everything on a floor that does something: pads and lifts, drums that blow up, presses,
	the crane, the test engine. A device is an unseen part with the tag Gadgets.TAG that says
	what it is and where; client/GadgetFx draws it. This decides who gets hurt.

	The numbers are in shared/Gadgets.
]]

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Gadgets = require(ReplicatedStorage.Shared.Gadgets)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Broadcast = require(script.Parent.Broadcast)
local Characters = require(script.Parent.Characters)
local Fixtures = require(script.Parent.Fixtures)
local Guard = require(script.Parent.Guard)
local Hits = require(script.Parent.Hits)
local Mobs = require(script.Parent.Mobs)
local Safe = require(script.Parent.Safe)
local Structure = require(script.Parent.Structure)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local FLAT, UP = vec(1, 0, 1), Vector3.yAxis
local FEET = 3 -- from the middle of a body down to its soles
local SPARED = 0.9 -- seconds after the floor hurt a player before it does so again

local Devices = {}

local spared = setmetatable({}, { __mode = "k" }) -- [player] = until when

local function clock()
	return Workspace:GetServerTimeNow()
end

-- Hurting ------------------------------------------------------------------------------

-- Whoever hit an enemy last, or else whoever it was after: they lured it there.
local function rivalOf(mob)
	local best, latest
	for player, work in mob.attackers do
		if player.Parent and (not latest or work.at > latest) then
			best, latest = player, work.at
		end
	end
	return best or (if mob.target and mob.target.Parent then mob.target else nil)
end

local function hit(floor, mob, power, knock, by, how)
	how = how or { heavy = true }
	how.isPlain = true
	local damage = Levels.power(floor.info.level) * power * (if mob.boss then Gadgets.BOSS_SHARE else 1)
	Mobs.hurt(mob, damage, knock, if by and by.Parent then by else rivalOf(mob), how)
end

-- share is how much of their health it takes. Returns false if they were spared.
local function hurtPlayer(target, share, knock)
	if os.clock() < (spared[target.player] or 0) then
		return false
	end
	spared[target.player] = os.clock() + SPARED
	local _, humanoid = Characters.rootOf(target.player)
	return humanoid ~= nil and Characters.hurt(target.player, humanoid.MaxHealth * share, knock)
end

local function playersOn(floor)
	return Hits.playersIn(floor.number, Characters.rootOf)
end

-- Enemies of a floor that are inside(offset, mob), measured from the device.
local function eachMob(device, isInside, act)
	for _, mob in table.clone(Mobs.all) do
		if mob.area == device.floor.number and not mob.gone and isInside(device.frame:PointToObjectSpace(mob.root.Position), mob) then
			act(mob)
		end
	end
end

local function eachPlayer(device, isInside, act)
	for _, target in playersOn(device.floor) do
		if isInside(device.frame:PointToObjectSpace(target.root.Position)) then
			act(target)
		end
	end
end

local function awayFrom(position, from)
	local offset = (position - from) * FLAT
	return if offset.Magnitude > 0.5 then offset.Unit else Vector3.xAxis
end

return Devices
