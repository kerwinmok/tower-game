--[[
	A weapon that is clicked for a combo and held for a heavy hit: the fists and the
	rings. A dash calls off a hit that has not landed yet, and any ability cuts short
	one that has.
]]

local Players = game:GetService("Players")

local ActionState = require(script.Parent.ActionState)
local Bodies = require(script.Parent.Bodies)
local CameraFx = require(script.Parent.CameraFx)
local Combo = require(script.Parent.Combo)
local Data = require(script.Parent.Data)
local Sfx = require(script.Parent.Sfx)

local Striker = {}
Striker.__index = Striker

local all = {}

--[[
	moves is a weapon from Weapons with a combo and a heavy hit. throw(move, number,
	body, action) plays one of them, number 0 being the heavy one, and has to finish
	the action once it has landed. charging is the pose and the sound of the wind-up.
	isFar(move) says whether to use what some hits have instead when nobody is close.

	ammo is for a weapon that can run out: wait() gives the seconds until there is
	something to throw, onEmpty() is a click with nothing there, and hasHeavy() says
	whether there is enough for the heavy hit.
]]
function Striker.new(weapon, moves, throw, charging, isFar, ammo)
	local self = setmetatable({
		weapon = weapon,
		moves = moves,
		throw = throw,
		charging = charging or { anim = "Charge", sound = "charge" },
		isFar = isFar,
		ammo = ammo,
		step = 1,
		busyUntil = 0, lastHit = 0,
		presses = 0, -- so an old press cannot start a charge
		held = false,
		charge = nil, chargedAt = 0, -- the wind-up of a heavy hit, while it lasts
	}, Striker)
	-- Combo tells keys apart by these, so there has to be only one of each.
	self.next = function()
		self:strikeNext()
	end
	self.left = function()
		return math.max(self.busyUntil - os.clock(), if ammo then ammo.wait() else 0)
	end
	table.insert(all, self)
	return self
end

function Striker:strike(move, number, isFar)
	local body = Bodies.mine()
	local action = body and ActionState.begin("attack", { strikes = true })
	if action then
		self.busyUntil = os.clock() + move.duration / Data.stats().pace
		self.lastHit = os.clock()
		self.throw(move, number, body, action, isFar)
	end
end

function Striker:strikeNext()
	local combo = self.moves.combo
	if self.ammo and self.ammo.wait() > 0 then
		self.ammo.onEmpty()
		return
	end
	if os.clock() - self.lastHit > self.moves.reset + combo[self.step].duration / Data.stats().pace then
		self.step = 1
	end
	local number = self.step
	self.step = number % #combo + 1
	local move = combo[number]
	local isFar = move.far ~= nil and self.isFar(move)
	self:strike(if isFar then combo[move.far] else move, number, isFar)
end

-- An ability is about to take this long. The next hit comes right after it, and once
-- all but the last of the combo have landed that is the first one again.
function Striker.flow(seconds)
	for _, self in all do
		self.busyUntil, self.lastHit = os.clock() + seconds, os.clock()
		if self.step == #self.moves.combo then
			self.step = 1
		end
	end
end

local function finishCharge(self, thisCharge)
	if not thisCharge.alive then
		return -- dodged, or knocked out, while winding up
	end
	local isFull = os.clock() - self.chargedAt >= self.moves.chargeTime / Data.stats().pace * 0.7
	ActionState.finish(thisCharge)
	if isFull and (not self.ammo or self.ammo.hasHeavy()) then
		self.step = 1
		self:strike(self.moves.heavy, 0)
	elseif isFull then
		self:strikeNext()
	end
end

local function beginCharge(self)
	local body = Bodies.mine()
	if self.charge then
		return
	end
	self.charge = body and ActionState.begin("attack", {
		onStop = function()
			self.charge = nil
			body:stop(self.charging.anim)
			if self.charging.onStop then
				self.charging.onStop()
			end
		end,
	})
	if self.charge then
		self.chargedAt = os.clock()
		body:play(self.charging.anim)
		Sfx.play(self.charging.sound, 0.7)
		CameraFx.punchZoom(4)
		if self.charging.onStart then
			self.charging.onStart()
		end
	end
end

function Striker:press()
	self.held = true
	self.presses += 1
	local thisPress = self.presses
	if not self.charge then
		Combo.press("attack", self.next, self.left)
	end
	task.delay(self.moves.chargeAfter, function()
		local function isWanted()
			local character = Players.LocalPlayer.Character
			return self.held and self.presses == thisPress and character and character:GetAttribute("Weapon") == self.weapon
		end
		while isWanted() and not ActionState.isFree("attack") do
			task.wait() -- a hit from before is still landing
		end
		if isWanted() then
			beginCharge(self)
		end
	end)
end

function Striker:release()
	self.held = false
	if self.charge then
		-- Always let the wind-up finish, so a quick release still lands.
		local left = self.moves.chargeTime / Data.stats().pace - (os.clock() - self.chargedAt)
		task.delay(math.max(left, 0), finishCharge, self, self.charge)
	end
end

-- Lets go of everything: a menu opened, or the weapon was put away.
function Striker:cancel()
	self.held = false
	Combo.clear()
	ActionState.finish(self.charge)
end

function Striker.start()
	ActionState.onReset(function()
		for _, self in all do
			self.held = false
			self.step, self.busyUntil = 1, 0
		end
	end)
end

return Striker
