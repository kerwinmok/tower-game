--[[
	Dashes. The move plays at once here, and the server decides whether it counts.
	Which animation is used depends on the way it goes compared with where the
	body is facing.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Dashes = require(ReplicatedStorage.Shared.Dashes)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local CharacterFx = require(script.Parent.CharacterFx)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Sfx = require(script.Parent.Sfx)
local View = require(script.Parent.View)
local Walls = require(script.Parent.Walls)

local FLAT = Vector3.new(1, 0, 1)
local VANISH = 0.07 -- seconds of wind-up before a blink
local GOLD = Color3.fromRGB(255, 226, 130)

local Dash = {}

local function sideOf(root, direction)
	local way = root.CFrame:VectorToObjectSpace(direction)
	if math.abs(way.X) > math.abs(way.Z) then
		return if way.X > 0 then "Right" else "Left"
	end
	return if way.Z < 0 then "Forward" else "Back"
end

local function animationFor(name, side)
	if name == "Blink" then
		return "Blink"
	elseif name == "Evade" and (side == "Left" or side == "Right") then
		return "Evade" .. side
	elseif name == "RockDash" and side == "Forward" then
		return "Ram"
	end
	return "Dash" .. side
end

local function playOn(body, name, side)
	local dash = Dashes.list[name]
	body:play(animationFor(name, side), if dash.blink then 1 else math.clamp(0.2 / dash.duration, 0.6, 1.5))
end

-- Vanishing in one place and turning up in another.
local function blinkEffects(model, from, to)
	Glow.ghost(model, GOLD, 0.45)
	Glow.ring(from - Vector3.yAxis * 1.5, 6, 0.8, 0.25, GOLD)
	Glow.sparks(from, GOLD, 20)
	Sfx.playAt("vanish", from, 1)
	for index = 0, 3 do -- thin lines racing along the path
		local offset = Vector3.new((math.random() - 0.5) * 2.4, (index - 1.5) * 1.1, (math.random() - 0.5) * 2.4)
		Glow.streak((from + to) / 2 + offset, (to - from).Unit, (to - from).Magnitude, 0.12, 0.05, GOLD)
	end
	task.delay(0.06, function()
		Glow.ring(to - Vector3.yAxis * 1.5, 9, 1, 0.3, GOLD)
		Glow.ring(to, 5, 0.6, 0.2, Color3.new(1, 1, 1))
		Glow.flash(to, GOLD, 26, 5, 0.25)
		Sfx.playAt("arrive", to, 0.9)
	end)
end

local function hide(model, duration)
	local function set(amount)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = amount
			end
		end
	end
	Frames.run(duration, function()
		set(1)
	end, function()
		set(if model == Players.LocalPlayer.Character and View.firstPerson then 1 else 0)
	end)
end

local function runBlink(body, root, to)
	local action = ActionState.begin("dash", { duration = VANISH + 0.16 })
	if not action then
		return
	end
	CameraFx.punchZoom(-9)
	task.wait(VANISH)
	if not action.alive or not root.Parent then
		return
	end
	local from = root.Position
	blinkEffects(body.model, from, to)
	hide(body.model, 0.07)
	root.CFrame = CFrame.new(to) * root.CFrame.Rotation
	root.AssemblyLinearVelocity = Vector3.zero
	CameraFx.punchZoom(20)
	CameraFx.shake(0.25)
end

-- Straight through whatever is in the way, if the dash is strong enough for it.
local function smash(root, name, dash, direction)
	local breaks = dash.breaks
	if not breaks then
		return
	end
	local damage, reach = Data.wallPower("Fists", name) * breaks.damage, dash.distance + 3
	local walls, far = Walls.through(root.Position + Dashes.HEIGHTS[1], direction, reach, damage, breaks.walls)
	if not walls[1] or not walls[1].breaks then
		return
	end
	Walls.open(root.Position, direction, if far < reach and walls[#walls].breaks then far + 2 else far - 0.5, damage, dash.duration + 0.5)
	for _, wall in walls do
		task.delay(wall.distance / dash.distance * dash.duration * 0.8, function()
			if not wall.breaks then
				return
			end
			Glow.dust(wall.position, 10, 5, 20, Vector2.new(70, 70))
			Glow.halo(wall.position, 7, 0.5, 0.22, Color3.new(1, 1, 1))
			Sfx.play("thump", 1)
			CameraFx.shake(0.4)
			CameraFx.kick(-1.6, 0, (math.random() - 0.5) * 5)
			CameraFx.punchZoom(-6)
		end)
	end
end

local function runDash(body, root, humanoid, name, direction, side)
	local dash = Dashes.list[name]
	local action = ActionState.begin("dash", { duration = dash.duration })
	if not action then
		return
	end
	local way = root.CFrame:VectorToObjectSpace(direction)
	local size = dash.distance / 14
	local push = if name == Dashes.START then 0.4 else 1 -- the plain one is a hop, not a launch
	CameraFx.punchZoom((if side == "Back" then -5 else 6 + 3 * size) * push)
	CameraFx.kick(way.Z * 1.6 * push, 0, -way.X * (3 + size) * push)
	Sfx.play("dash", 0.6 + 0.12 * size, 1.15 - 0.08 * size)
	if Sfx.has("dash" .. name) then
		Sfx.play("dash" .. name, 0.9)
	end
	CharacterFx.dash(body.model, name)
	ElementFx.dash(root, name, direction)
	smash(root, name, dash, direction)

	-- Fast out of the gate, easing off so the total comes to the full distance.
	-- The extra tenth is what the ground takes away.
	local speed = dash.distance / dash.duration * 1.1
	local started = os.clock()
	while action.alive and root.Parent do
		local progress = math.min((os.clock() - started) / dash.duration, 1)
		root.AssemblyLinearVelocity = direction * speed * (1.4 - 0.8 * progress)
			+ Vector3.yAxis * math.clamp(root.AssemblyLinearVelocity.Y, -8, 4)
		RunService.PreSimulation:Wait()
	end
	if root.Parent then
		local keep = humanoid.MoveDirection * humanoid.WalkSpeed
		root.AssemblyLinearVelocity = Vector3.new(keep.X, root.AssemblyLinearVelocity.Y, keep.Z)
	end
end

-- Which dash that is: the chosen one, the one of the element in use, or the plain one.
function Dash.id()
	return Dashes.idOf(Data.dash, Data.element, Data.owned)
end

-- The dash in use, evolved if it has been.
function Dash.current()
	return Dashes.of(Dash.id(), Catalog.isEvolved(Data.owned, Dash.id()))
end

function Dash.cost()
	return Dash.current().energy * Data.stats().dashCost * Catalog.dashCost(Data.rank(Dash.id()))
end

function Dash.use()
	local body = Bodies.mine()
	local humanoid = body and body.model:FindFirstChildOfClass("Humanoid")
	if not humanoid or not ActionState.canBegin("dash") then
		return
	end
	local name = Dash.id()
	local dash = Dash.current()
	local root = body.root
	local direction = humanoid.MoveDirection * FLAT
	if direction.Magnitude < 0.1 then
		-- Standing still: an evade goes back, anything else goes ahead.
		direction = root.CFrame.LookVector * FLAT * (if name == "Evade" then -1 else 1)
	end
	direction = direction.Unit

	local from, to = root.Position, nil
	if dash.blink then
		to = Dashes.blinkTo(from, direction, dash.distance)
		if not to then
			Abilities.onBlocked("room", "Dash")
			return
		end
	end
	local key = "Dash " .. name
	if dash.charges == 2 and Abilities.readiness(key) < 1 then
		key ..= " 2"
	end
	local isUsed = Abilities.use("Dash", {
		cost = Dash.cost(),
		cooldown = dash.cooldown,
		rank = Data.rank(name),
		key = key,
		undo = function()
			if to and root.Parent then -- the server says it never happened
				root.CFrame = CFrame.new(from) * root.CFrame.Rotation
			end
		end,
	}, direction, name, from)
	if not isUsed then
		return
	end

	local side = sideOf(root, direction)
	playOn(body, name, side)
	if to then
		runBlink(body, root, to)
	else
		runDash(body, root, humanoid, name, direction, side)
	end
end

-- Moves on to the next dash the player owns, and returns its name.
function Dash.next()
	local at = table.find(Dashes.ORDER, Data.dash) or 1
	for step = 1, #Dashes.ORDER - 1 do
		local name = Dashes.ORDER[(at + step - 1) % #Dashes.ORDER + 1]
		if Data.has(if name == "Element" then Data.element .. "Dash" else name) then
			Data.set("dash", name)
			Data.ask("dash", name)
			return Catalog.nameOf(Data.owned, Dash.id())
		end
	end
	return nil
end

-- Somebody else's dash.
function Dash.seen(who, name, direction, from, to)
	local body = Bodies.of(who.Character)
	if who == Players.LocalPlayer or not body then
		return
	end
	playOn(body, name, sideOf(body.root, direction))
	if to then
		blinkEffects(body.model, from, to)
		hide(body.model, 0.12)
	else
		CharacterFx.dash(body.model, name)
		ElementFx.dash(body.root, name, direction)
		Sfx.playAt(if Sfx.has("dash" .. name) then "dash" .. name else "dash", body.root.Position, 0.8)
	end
end

return Dash
