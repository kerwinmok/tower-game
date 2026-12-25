-- The quick blast of each element, from the free hand. It fits between punches and
-- cuts, and stuns whatever it hits.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elements = require(ReplicatedStorage.Shared.Elements)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Slash = require(script.Parent.Slash)
local Striker = require(script.Parent.Striker)
local View = require(script.Parent.View)

local FLAT = Vector3.new(1, 0, 1)

local player = Players.LocalPlayer

local Weave = {}

function Weave.info()
	return Elements.list[Data.element].weave
end

-- What its cooldown is kept under.
function Weave.id()
	return Data.element .. "Weave"
end

-- Seconds until it can be used.
function Weave.left()
	local _, left = Abilities.readiness(Weave.id())
	return left
end

function Weave.use()
	local body = Bodies.mine()
	if not body or not ActionState.canBegin("weave") then
		return
	end
	local name, info, pace = Data.element, Weave.info(), Data.stats().pace
	local origin, direction, hit = View.aim(info.reach)
	local isUsed = Abilities.use("Weave", {
		cost = info.energy, cooldown = info.cooldown, rank = Data.rank(name), key = Weave.id(),
	}, origin, direction, name)
	if not isUsed then
		return
	end
	local seconds = info.duration / pace
	local target, to
	if info.width then -- runs along the ground
		local way = if (direction * FLAT).Magnitude > 0.05 then (direction * FLAT).Unit else body.root.CFrame.LookVector
		target = Combo.onLine(body.root.Position, way, info.reach, info.width)[1]
		to = target and target.position
	else
		target = Combo.target(origin, direction, info.reach, info.angle)
		to = target and target.Position
	end
	local chained = Combo.spend()
	ActionState.begin("weave", { duration = seconds })
	Striker.flow(seconds)
	Slash.flow(seconds)
	body:play(info.anim, pace)
	View.swing(0.16)
	CameraFx.punchZoom(3)
	to = to or (if hit then hit.Position else origin + direction * info.reach)
	ElementFx.weave(name, {
		player = player, isMine = true, isFirstPerson = View.firstPerson, root = body.root,
		origin = origin, direction = direction, to = to, delay = info.hitAt / pace, hasHit = target ~= nil, chained = chained,
	})
end

-- Somebody else's. to is where the enemy it hit was, if it hit one.
function Weave.seen(who, name, origin, direction, to, chained)
	local body = Bodies.of(who.Character)
	if who == player or not body then
		return
	end
	local info = Elements.list[name].weave
	body:play(info.anim, Elements.list[name].pace)
	ElementFx.swing(who, 0.16)
	ElementFx.weave(name, {
		player = who, isMine = false, root = body.root,
		origin = origin, direction = direction, to = to or origin + direction * info.reach, delay = info.hitAt, hasHit = to ~= nil, chained = chained,
	})
end

return Weave
