-- Using the element your attacks are imbued with: its move, and changing to
-- another one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Abilities = require(script.Parent.Abilities)
local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Data = require(script.Parent.Data)
local ElementFx = require(script.Parent.ElementFx)
local Glow = require(script.Parent.Glow)
local Sfx = require(script.Parent.Sfx)
local View = require(script.Parent.View)

local AIM = 20 -- studs ahead that a move is aimed at
local SWAP_EVERY = 0.35 -- the server does not listen any faster

local player = Players.LocalPlayer

local Element = {}

local swappedAt = 0

local function animationFor(name, model)
	local hasSword = Bodies.hasSword(model)
	if name == "Light" then
		return if hasSword then "LightFlurry" else "LightBarrage", hasSword
	elseif name == "Fire" then
		return if hasSword then "FireThrowLeft" else "FireThrow", hasSword
	end
	return "RockBrace", hasSword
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
	local animation, hasSword = animationFor(name, body.model)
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
	action = ActionState.begin("skill", {
		duration = tuning.duration,
		onStop = function()
			body:stop(animation)
		end,
	})
	body:play(animation)
	if name == "Light" and hasSword then
		View.swish(tuning.duration)
	else
		View.swing(tuning.duration)
	end
	CameraFx.punchZoom(if name == "Rock" then 7 else 4)
	ElementFx.cast(name, {
		player = player, isMine = true, isFirstPerson = View.firstPerson, isLeft = name == "Fire" and hasSword,
		root = body.root, origin = origin, direction = direction, tuning = tuning,
		isAlive = function()
			return action.alive or os.clock() >= action.ends -- ran its course, rather than being cut short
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
	local animation, hasSword = animationFor(name, body.model)
	body:play(animation)
	task.delay(tuning.duration, body.stop, body, animation)
	if name == "Light" and hasSword then
		Bodies.swish(body.model, tuning.duration)
	else
		ElementFx.swing(who, tuning.duration)
	end
	ElementFx.cast(name, {
		player = who, isMine = false, isLeft = name == "Fire" and hasSword,
		root = body.root, origin = origin, direction = direction, tuning = tuning,
		isAlive = function()
			return body.root.Parent ~= nil and not body.isDown
		end,
	})
end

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
		Glow.motes(body.root.Position + body.root.CFrame.LookVector * 4, element.color, 12, 0.6, 12)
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
