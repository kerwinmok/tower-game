-- Using the element your attacks are imbued with: its move, and changing to
-- another one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Glow = require(script.Parent.Glow)
local Sfx = require(script.Parent.Sfx)
local Slash = require(script.Parent.Slash)
local Striker = require(script.Parent.Striker)
local View = require(script.Parent.View)

local AIM = 20 -- studs ahead that a move is aimed at
local SWAP_EVERY = 0.35 -- the server does not listen any faster

local player = Players.LocalPlayer

local Element = {}

local swappedAt = 0

-- The animation of a move, and whether it is done with the left hand: some weapons fill
-- the right one.
local function animationFor(tuning, model)
	local isLeft = Loadout.of(model:GetAttribute("Weapon")).castsLeft == true and tuning.animLeft ~= nil
	return if isLeft then tuning.animLeft else tuning.anim, isLeft
end

local function lightUp(who, tuning, isLeft)
	local isMine = who == player
	if tuning.swishes and isLeft then
		if isMine then
			View.swish(tuning.duration)
		else
			Bodies.swish(who.Character, tuning.duration)
		end
	elseif isMine then
		View.swing(tuning.duration)
	else
		ElementFx.swing(who, tuning.duration)
	end
end

-- The move of the element in use, evolved if it has been.
function Element.move()
	return Elements.moveOf(Data.element, Catalog.isEvolved(Data.owned, Element.moveId()))
end

function Element.moveId()
	return Data.element .. "Move"
end

function Element.use()
	local body = Bodies.mine()
	if not body or not ActionState.canBegin("skill") then
		return
	end
	local name, id, tuning = Data.element, Element.moveId(), Element.move()
	local origin, direction = View.aim(AIM)
	local animation, isLeft = animationFor(tuning, body.model)
	local action
	local isUsed = Abilities.use("Element", {
		cost = tuning.energy, cooldown = tuning.cooldown, rank = Data.rank(id), key = id,
		undo = function()
			ActionState.finish(action)
		end,
	}, origin, direction, name)
	if not isUsed then
		return
	end
	local chained = Combo.spend()
	Striker.flow(tuning.frees)
	Slash.flow(tuning.frees)
	action = ActionState.begin("skill", {
		duration = tuning.duration, frees = tuning.frees,
		onStop = function()
			body:stop(animation)
		end,
	})
	body:play(animation)
	lightUp(player, tuning, isLeft)
	CameraFx.punchZoom(tuning.zoom)
	ElementFx.chained(body.root.Position + body.root.CFrame.LookVector * 3, Elements.of(name), chained)
	ElementFx.cast(name, {
		player = player, isMine = true, isFirstPerson = View.firstPerson, isLeft = isLeft,
		root = body.root, origin = origin, direction = direction, tuning = tuning,
		isAlive = function()
			return action.alive or os.clock() >= action.frees -- ran its course, rather than being cut short
		end,
	})
end

-- Somebody else's.
function Element.seen(who, name, isEvolved, origin, direction)
	local body = Bodies.of(who.Character)
	if who == player or not body then
		return
	end
	local tuning = Elements.moveOf(name, isEvolved)
	local animation, isLeft = animationFor(tuning, body.model)
	body:play(animation)
	task.delay(tuning.duration, body.stop, body, animation)
	lightUp(who, tuning, isLeft)
	ElementFx.cast(name, {
		player = who, isMine = false, isLeft = isLeft,
		root = body.root, origin = origin, direction = direction, tuning = tuning,
		isAlive = function()
			return body.root.Parent ~= nil and not body.isDown
		end,
	})
end

-- Changes to another one at once. Only for tests: everyone else has to roll for it.
function Element.imbue(name)
	if name == Data.element or not Data.has(name) or os.clock() - swappedAt < SWAP_EVERY then
		return
	end
	swappedAt = os.clock()
	player:SetAttribute("Element", name) -- shows at once here; the server tells everyone else
	Data.set("element", name)
	Data.ask("imbue", name)
	local body, element = Bodies.mine(), Elements.of(name)
	if body then
		Glow.ring(body.root.Position - Vector3.yAxis * 2.4, 9, 1, 0.3, element.neon)
		Glow.motes(body.root.Position + body.root.CFrame.LookVector * 4, element.glow, 12, 0.6, 12)
	end
	Sfx.play("imbue" .. name, 0.9)
end

-- Moves on to the next element the player has awakened. Returns whether there is one.
function Element.next()
	local at = table.find(Elements.ORDER, Data.element) or 1
	for step = 1, #Elements.ORDER - 1 do
		local name = Elements.ORDER[(at + step - 1) % #Elements.ORDER + 1]
		if Data.has(name) then
			Element.imbue(name)
			return true
		end
	end
	return false
end

return Element
