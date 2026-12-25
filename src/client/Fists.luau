-- Street Fists: click for a four-hit combo, hold for a heavy punch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Elements = require(ReplicatedStorage.Shared.Elements)
local Fists = require(ReplicatedStorage.Shared.Weapons).Fists
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Cinema = require(script.Parent.Cinema)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)
local View = require(script.Parent.View)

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

local Controller = {}

local step = 1
local busyUntil, lastPunch = 0, 0
local queued = false
local press = 0 -- counts presses, so an old press cannot start a charge
local held = false
local charge, chargedAt = nil, 0 -- the wind-up of a heavy punch, while it lasts

local function connect(isHeavy, number)
	local element = Elements.of(Data.element)
	local reach = Fists.range * Data.stats().reach + 1
	local origin, direction, hit = View.aim(reach)
	Abilities.send("Punch", nil, origin, direction, number)
	ElementFx.punch(origin, direction, if hit then hit.Distance else reach, element, isHeavy)
	if not hit then
		return
	end
	-- The last punch of the combo lands harder than the ones before it.
	local isBig = isHeavy or number == #Fists.combo
	local isMob = hit.Instance:IsDescendantOf(Workspace.Mobs)
	Sfx.play(if isBig then "thump" elseif isMob then "gut" else "punch", if isHeavy then 1.1 else 0.85, 0.94 + number * 0.05)
	Sfx.play("hit" .. element.name, if isBig then 1 else 0.6)
	ElementFx.hit(hit.Position, element, isBig, direction)
	CameraFx.shake((if isHeavy then 0.5 elseif isBig then 0.34 else 0.18) * element.weight)
	CameraFx.punchZoom((if isHeavy then -8 elseif isBig then -5 else -2.5) * element.weight)
	local body = Bodies.mine()
	if body then
		body:freeze((if isHeavy then 0.09 elseif isBig then 0.07 else 0.04) * element.weight)
	end
end

local function throw(move, number)
	local body = Bodies.mine()
	if not body or not ActionState.canBegin("attack") then
		return
	end
	local isHeavy = number == 0
	local element, pace = Elements.of(Data.element), Data.stats().pace
	local animation = if number == #Fists.combo then element.finisher else move.anim
	busyUntil = os.clock() + move.duration / pace
	lastPunch = os.clock()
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

	-- A small step in, so punches carry weight and reach a moving target.
	local root = body.root
	if CameraFx.grounded then
		root.AssemblyLinearVelocity += root.CFrame.LookVector * (if isHeavy then 34 else 11)
	end
	task.delay(move.hitAt / pace, function()
		if not ActionState.isDown() then
			connect(isHeavy, number)
		end
	end)
end

local function nextPunch()
	if os.clock() - lastPunch > Fists.reset + Fists.combo[step].duration / Data.stats().pace then
		step = 1
	end
	local number = step
	step = step % #Fists.combo + 1
	throw(Fists.combo[number], number)
end

local function jab()
	if charge then
		return
	end
	local wait = busyUntil - os.clock()
	if wait <= 0 then
		nextPunch()
	elseif not queued then
		queued = true -- remember one early click
		task.delay(wait, function()
			if queued then
				queued = false
				nextPunch()
			end
		end)
	end
end

local function finishCharge(thisCharge)
	if not thisCharge.alive then
		return -- dodged, or knocked out, while winding up
	end
	local isFull = os.clock() - chargedAt >= Fists.chargeTime / Data.stats().pace * 0.7
	ActionState.finish(thisCharge)
	if isFull then
		step = 1
		throw(Fists.heavy, 0)
	end
end

local function beginCharge()
	local body = Bodies.mine()
	charge = body and ActionState.begin("attack", {
		onStop = function()
			charge = nil
			body:stop("Charge")
		end,
	})
	if charge then
		chargedAt = os.clock()
		body:play("Charge")
		Sfx.play("charge", 0.7)
		CameraFx.punchZoom(4)
	end
end

function Controller.press()
	held = true
	press += 1
	local thisPress = press
	jab()
	task.delay(Fists.chargeAfter, function()
		local character = Players.LocalPlayer.Character
		if held and press == thisPress and character and character:GetAttribute("Weapon") ~= "Katana" then
			beginCharge()
		end
	end)
end

function Controller.release()
	held = false
	if charge then
		-- Always let the wind-up finish, so a quick release still lands.
		task.delay(math.max(Fists.chargeTime / Data.stats().pace - (os.clock() - chargedAt), 0), finishCharge, charge)
	end
end

-- Lets go of everything: a menu opened, or the weapon was put away.
function Controller.cancel()
	held, queued = false, false
	ActionState.finish(charge)
end

function Controller.start()
	ActionState.onReset(function()
		held, queued = false, false
		step, busyUntil = 1, 0
	end)
end

return Controller
