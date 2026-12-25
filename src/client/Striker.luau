--[[
	A weapon that is clicked for a combo and held for a heavy hit: the fists, the rings and
	the longsword. A dash calls off a hit that has not landed yet, and any ability cuts
	short one that has.

	There are two ways to tell a click from a hold. The fists hit at once, and wind up a
	heavy hit if the button stays down. A weapon whose moves have a tap charges from the
	moment the button goes down and does nothing else until it is let go: within tap seconds
	that was a click, and after it the charge is let loose, however far it got. Either way
	one press is never more than one attack.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Weapons)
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
	body, action, charge) plays one of them, number 0 being the heavy one, and has to
	finish the action once it has landed.

	charging is the wind-up: its anim, the sound it makes, the sound of a full one if there
	is one, and onStart and onStop.

	ammo is for a weapon that can run out: wait() gives the seconds until there is
	something to throw, onEmpty() is a click with nothing there, and hasHeavy() says
	whether there is enough for the heavy hit.
]]
function Striker.new(moves, throw, charging, ammo)
	local self = setmetatable({
		moves = moves,
		throw = throw,
		charging = charging or { anim = "Charge", sound = "charge" },
		ammo = ammo,
		step = 1,
		busyUntil = 0, lastHit = 0,
		presses = 0, -- so an old press cannot start a charge
		held = false,
		charge = nil, chargedAt = 0, -- the wind-up of a heavy hit, while it lasts
		hasCharged = false, -- during this press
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

function Striker:strike(move, number, charge)
	local body = Bodies.mine()
	local action = body and ActionState.begin("attack", { strikes = true })
	if action then
		local lasts = if charge then select(2, Weapons.charged(move, charge)) else 1
		self.busyUntil = os.clock() + move.duration * lasts / Data.stats().pace
		self.lastHit = os.clock()
		self.throw(move, number, body, action, charge)
	end
end

function Striker:strikeNext()
	local combo = self.moves.combo
	if self.ammo and self.ammo.wait() > 0 then
		self.ammo.onEmpty()
		return
	end
	local number = self:upcoming()
	self.step = number % #combo + 1
	self:strike(combo[number], number)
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

-- The place in the combo of the hit that a click would be.
function Striker:upcoming()
	local combo = self.moves.combo
	return if os.clock() - self.lastHit > self.moves.reset + combo[self.step].duration / Data.stats().pace then 1 else self.step
end

-- How far the heavy hit is charged, from 0 to 1, or nil when it is not. A click has yet to
-- show whether it is one.
function Striker:charged()
	local tap = self.moves.tap
	if not self.charge or (tap and os.clock() - self.chargedAt < tap) then
		return nil
	end
	local time, pace = os.clock() - self.chargedAt, Data.stats().pace
	return if tap then Weapons.charge(self.moves, time, pace) else math.min(time / self.moves.chargeTime * pace, 1)
end

local function windUp(self, thisCharge)
	local charging, pace = self.charging, Data.stats().pace
	Sfx.play(charging.sound, 0.7)
	CameraFx.punchZoom(4)
	if charging.full then
		task.wait(self.moves.chargeTime / pace - (os.clock() - self.chargedAt))
		if self.charge == thisCharge then
			charging.onFull()
			Sfx.play(charging.full, 0.8)
		end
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
	local thisCharge = self.charge
	if not thisCharge then
		return
	end
	self.chargedAt, self.hasCharged = os.clock(), true
	body:play(self.charging.anim)
	if self.charging.onStart then
		self.charging.onStart()
	end
	-- A click should not sound like the start of something bigger.
	task.delay(self.moves.tap or 0, function()
		if self.charge == thisCharge then
			windUp(self, thisCharge)
		end
	end)
end

-- Fists --------------------------------------------------------------------------------

local function finishCharge(self, thisCharge)
	if not thisCharge.alive then
		return -- dodged, or knocked out, while winding up
	end
	local isFull = os.clock() - self.chargedAt >= self.moves.chargeTime / Data.stats().pace * 0.7
	ActionState.finish(thisCharge)
	if isFull then
		self.step = 1
		self:strike(self.moves.heavy, 0)
	end
end

local function pressAndHit(self, isWanted)
	if not self.charge then
		Combo.press("attack", self.next, self.left)
	end
	task.wait(self.moves.chargeAfter)
	while isWanted() and not ActionState.isFree("attack") do
		task.wait() -- a hit from before is still landing
	end
	if isWanted() then
		beginCharge(self)
	end
end

-- Weapons with a tap ---------------------------------------------------------------------

-- Charges for as long as the button is down: as soon as the hit before is over, and again
-- after anything that put a stop to it, such as a dash.
local function pressAndCharge(self, isWanted)
	self.hasCharged = false
	while isWanted() do
		if not self.charge and os.clock() >= self.busyUntil and ActionState.isFree("attack") and not Combo.isWaiting() then
			beginCharge(self)
		end
		task.wait()
	end
end

local function letLoose(self)
	local charge, wasCharging = self:charged(), self.charge ~= nil
	ActionState.finish(self.charge)
	if charge and (not self.ammo or self.ammo.hasHeavy()) then
		self.step = 1
		self:strike(self.moves.heavy, 0, charge)
	elseif wasCharging or not self.hasCharged then
		-- A click, or a hold that never got the chance to charge.
		Combo.press("attack", self.next, self.left)
	end
end

function Striker:press()
	if self.held then
		return
	end
	self.held = true
	self.presses += 1
	local thisPress = self.presses
	local function isWanted()
		return self.held and self.presses == thisPress
	end
	task.spawn(if self.moves.tap then pressAndCharge else pressAndHit, self, isWanted)
end

function Striker:release()
	if not self.held then
		return
	end
	self.held = false
	if self.moves.tap then
		letLoose(self)
	elseif self.charge then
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

-- Back to the start of the combo, for a weapon that has just been taken in hand.
function Striker:reset()
	self:cancel()
	self.step, self.busyUntil = 1, 0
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
