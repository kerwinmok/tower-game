-- Street Fists: click for a four-hit combo, hold for a heavy punch.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elements = require(ReplicatedStorage.Shared.Elements)
local Fists = require(ReplicatedStorage.Shared.Weapons).Fists
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Cinema = require(script.Parent.Cinema)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)
local Striker = require(script.Parent.Striker)
local View = require(script.Parent.View)

local FLAT = Vector3.new(1, 0, 1)

-- Camera kick (pitch, yaw, roll) as each punch is thrown.
local KICKS = {
	Jab = Vector3.new(-0.3, 0.9, 0.6),
	Cross = Vector3.new(-0.4, -1.3, -0.9),
	Hook = Vector3.new(-0.2, -1.8, 1.8),
	Uppercut = Vector3.new(2.6, -0.6, -1),
	FlashKick = Vector3.new(-0.4, -2.6, 2.8),
	HammerFist = Vector3.new(-3, 0, 0),
	Haymaker = Vector3.new(-1.2, -3, -2.6),
}

local CLOSE = 5 -- studs from an enemy that a punch steps up to
local STEP_REACH, STEP_ANGLE, STEP_SPEED = 13, 40, 36

local function connect(isHeavy, number)
	local element = Elements.of(Data.element)
	local reach = Fists.range * Data.stats().reach + 1
	local origin, direction, hit = View.aim(reach)
	Abilities.send("Punch", nil, origin, direction, number)
	ElementFx.punch(origin, direction, if hit then hit.Distance else reach, element, isHeavy)
	local position, isMob = Combo.touch(origin, direction, reach, 50, hit)
	if not position then
		return
	elseif isMob then
		Combo.landed()
	end
	-- The last punch of the combo lands harder than the ones before it.
	local isBig = isHeavy or number == #Fists.combo
	Sfx.play(if isBig then "thump" elseif isMob then "gut" else "punch", if isHeavy then 1.1 else 0.85, 0.94 + number * 0.05)
	Sfx.play("hit" .. element.name, if isBig then 1 else 0.6)
	ElementFx.hit(position, element, isBig, direction)
	CameraFx.shake((if isHeavy then 0.5 elseif isBig then 0.34 else 0.18) * element.weight)
	CameraFx.punchZoom((if isHeavy then -8 elseif isBig then -5 else -2.5) * element.weight)
	local body = Bodies.mine()
	if body then
		body:freeze((if isHeavy then 0.09 elseif isBig then 0.07 else 0.04) * element.weight)
	end
end

-- body and action come from Striker, once it is clear that the punch can start.
local function throw(move, number, body, action)
	local isHeavy = number == 0
	local element, pace = Elements.of(Data.element), Data.stats().pace
	local animation = if number == #Fists.combo then element.finisher else move.anim
	body:play(animation, pace)
	View.swing(0.2 / pace)
	Sfx.play(if isHeavy then "heavySwing" else "swing", if isHeavy then 0.9 else 0.55, (0.95 + number * 0.04) * (0.6 + 0.4 * pace))
	Sfx.play("swing" .. element.name, if isHeavy then 0.9 else 0.5)
	local kick = KICKS[animation]
	CameraFx.kick(kick.X, kick.Y, kick.Z)

	if isHeavy and Settings.get("cutscenes") then -- a glimpse from the side
		Cinema.play({
			{ start = 0, finish = 0.15, ease = "out", fov = { 72, 62 }, from = Vector3.new(7, 0.6, -1), lookAt = Vector3.new(0, 1, -5) },
		}, body.root.CFrame, { quiet = true, weight = if View.firstPerson then 0.16 else 0.35, enter = 0.05 })
	end

	-- A step in, so punches carry weight: up to the enemy in view, or a small one.
	local root = body.root
	if CameraFx.grounded then
		local origin, look = View.aim(STEP_REACH)
		local target, distance = Combo.target(origin, look, STEP_REACH, STEP_ANGLE)
		if target and not isHeavy then
			local way = ((target.Position - root.Position) * FLAT).Unit
			root.AssemblyLinearVelocity += way * math.clamp((distance - CLOSE) * 5.5, 0, STEP_SPEED)
		else
			root.AssemblyLinearVelocity += root.CFrame.LookVector * (if isHeavy then 34 else 11)
		end
	end
	task.delay(move.hitAt / pace, function()
		if action.alive then -- not dodged out of, or knocked out
			ActionState.finish(action)
			connect(isHeavy, number)
		end
	end)
end

return Striker.new("Fists", Fists, throw)
