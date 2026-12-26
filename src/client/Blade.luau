--[[
	The longsword of the rings: a combo of four cuts by clicking, and a long lunge by
	holding. A key turns the rings into it and back; how that looks is in RingRig.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local moves = require(ReplicatedStorage.Shared.Weapons).RingBlade
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Arsenal = require(script.Parent.Arsenal)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Glow = require(script.Parent.Glow)
local Recoil = require(script.Parent.Recoil)
local RingRig = require(script.Parent.RingRig)
local Rings = require(script.Parent.Rings)
local Sfx = require(script.Parent.Sfx)
local Striker = require(script.Parent.Striker)
local View = require(script.Parent.View)

local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local CLOSE = 7 -- studs from an enemy that a cut steps up to
local LUNGE, LUNGE_TIME = 13, 0.22 -- studs a full lunge goes, and how long that takes
local FORMS_IN, FREE_IN = 0.42, 0.24 -- seconds to change form, and until they can strike

local player = Players.LocalPlayer

local Blade = {}

-- The cut itself: a wide blade of light, in the plane the sword went through.
local function arc(origin, direction, move, reach, element, isMine)
	local frame = CFrame.lookAlong(origin - UP * 0.9, direction) * CFrame.Angles(0, 0, math.rad(move.cut))
	local isBig, weight = move.isLast, element.weight
	local wide = math.rad(if isBig then 88 else 72)
	local size = math.min(reach, 24)
	Glow.arc(frame, wide, 5, size * 0.8, (if isBig then 2.6 else 1.7) * weight, 0.16 / element.pace, element.neon)
	Glow.arc(frame, wide * 0.92, 4.6, size * 0.76, (if isBig then 0.8 else 0.5) * weight, 0.13 / element.pace, element.pale)
	if move.lunge > 60 then -- the lunge leaves a line all along the way
		local flat = (direction * FLAT).Unit
		Glow.streak(origin + flat * reach * 0.45 - UP * 1.2, flat, reach * 0.9, 0.5, 0.12, element.pale)
		Glow.dust(origin - UP * 3.6, 10, 5, 24, Vector2.new(70, 70))
	elseif isBig then
		Glow.ring(origin + (direction * FLAT).Unit * 5 - UP * 4, 9, 0.9, 0.28, element.neon)
		Glow.dust(origin + (direction * FLAT).Unit * 5 - UP * 4, 9, 4, 22, Vector2.new(80, 80))
	end
	if not isMine then
		Sfx.playAt(if isBig then "bladeHeavy" else "bladeSwing", origin, 0.9)
		Sfx.playAt("swing" .. element.name, origin, 0.7)
	end
end

-- body and action come from Striker, once it is clear that the cut can start.
local function strike(move, number, body, action, charge)
	local element, stats = Elements.of(Data.element), Data.stats()
	local pace, root = stats.pace, body.root
	local isHeavy = number == 0
	local share = if isHeavy then 0.55 + 0.45 * charge else 1
	local longer = if isHeavy and Catalog.isEvolved(Data.owned, "RingBlade") then move.evolvedReach else 1
	local reach = move.reach * longer * stats.reach + 1
	body:play(move.anim, pace)
	CameraFx.kick(-0.3 * move.kick, -0.4 * move.kick * math.sign(move.cut), 0.5 * move.kick * math.sign(move.cut))
	task.delay(math.max(move.hitAt - 0.05, 0) / pace, function()
		if action.alive then
			RingRig.swish(body.model, 0.17 / pace)
			Sfx.play(if move.isLast then "bladeHeavy" else "bladeSwing", 1, (0.96 + 0.03 * number) * (0.6 + 0.4 * pace))
			Sfx.play("swing" .. element.name, 0.8)
		end
	end)

	-- Steps up to whoever is in view. The lunge always goes, and further with more charge.
	local origin, direction = View.aim(reach)
	local target, distance = Combo.target(origin, direction, reach + 8, 40)
	if isHeavy or (target and CameraFx.grounded) then
		local way = if target then (target.Position - root.Position) * FLAT else direction * FLAT
		local speed = if isHeavy then 0 else math.clamp((distance - CLOSE) * 6, 0, move.lunge)
		if isHeavy then
			local far = LUNGE * share
			Recoil.lunge(root, way, if target then math.clamp(distance - 4, 0, far) else far, LUNGE_TIME / pace)
		elseif way.Magnitude > 0.1 then
			root.AssemblyLinearVelocity += way.Unit * speed
		end
	end
	if move.anim == "BladeFall" and CameraFx.grounded then
		root.AssemblyLinearVelocity += UP * 14
	end

	task.delay(move.hitAt / pace, function()
		if not action.alive then -- dodged out of, or knocked out
			return
		end
		ActionState.finish(action)
		local hit
		origin, direction, hit = View.aim(reach)
		Abilities.send("BladeStrike", nil, origin, direction, number, charge)
		arc(origin, direction, move, reach, element, true)
		local position, isMob = Combo.touch(origin, direction, reach, move.angle, hit)
		if isMob then
			Combo.landed()
		end
		local weight = element.weight * share
		CameraFx.kick(0.7 * move.kick, 0.9 * move.kick * math.sign(move.cut), -1.1 * move.kick * math.sign(move.cut))
		if position then
			ElementFx.hit(position, element, move.isLast == true, direction)
			Glow.sparks(position, element.pale, if move.isLast then 16 else 8)
			Sfx.play("bladeHit", if move.isLast then 1.1 else 0.8, 0.97 + 0.03 * number)
			Sfx.play("hit" .. element.name, if move.isLast then 1 else 0.7)
			body:freeze((if move.isLast then 0.13 else 0.06) * weight)
			CameraFx.punchZoom((if move.isLast then -12 else -6) * weight)
			CameraFx.shake((if move.isLast then 0.6 else 0.26) * weight)
		elseif move.isLast then
			CameraFx.shake(0.28 * weight)
		end
	end)
end

Blade.striker = Striker.new(moves, strike, {
	anim = "BladeCharge",
	sound = "bladeCharge",
	full = "bladeFull",
	onFull = function()
		CameraFx.shake(0.1)
		RingRig.swish(player.Character, 0.2)
	end,
})

function Blade.toggle()
	if not ActionState.canBegin("skill") then
		return
	end
	local isUsed = Arsenal.toggle()
	if isUsed then
		Rings.pool:recall() -- they come as fast as light, and count as home already
		Rings.striker:reset()
		Blade.striker:reset()
		ActionState.begin("skill", { duration = FORMS_IN, frees = FREE_IN })
		Striker.flow(FREE_IN)
		CameraFx.punchZoom(5)
		CameraFx.kick(-0.8, 0.6, -1)
	end
end

-- Somebody else's.
function Blade.struck(who, number, pace, direction, reach)
	local body = Bodies.of(who.Character)
	if who == player or not body then
		return
	end
	local move = if number == 0 then moves.heavy else moves.combo[number]
	body:play(move.anim, pace)
	RingRig.swish(who.Character, 0.3 / pace)
	arc(body.root.Position + UP * 1.5, direction, move, reach, ElementFx.of(who), false)
end

function Blade.start()
	-- For everyone, ourselves too: the moment the rings lock together, or break apart.
	RingRig.onFormed = function(who, isBlade)
		local body = Bodies.of(who.Character)
		if not body then
			return
		end
		local element, middle = ElementFx.of(who), body.root.Position + body.root.CFrame.LookVector * 2
		body:play(if isBlade then "BladeForm" else "BladePart")
		Sfx.playAt(if isBlade then "bladeForm" else "bladePart", middle, 1)
		Glow.sparks(middle, element.pale, if isBlade then 14 else 8)
		if isBlade then
			task.wait(0.1)
			Glow.halo(middle, 4, 0.35, 0.2, element.neon)
			RingRig.swish(who.Character, 0.25)
		end
	end
end

return Blade
