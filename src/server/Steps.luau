-- Keeps track of where a player is in the combo of a weapon, and refuses hits that
-- come faster than its animations allow.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Weapons)
local Progression = require(script.Parent.Progression)

local GRACE = 0.15

local Steps = {}

--[[
	moves is a weapon from Weapons with a combo and a heavy hit. The first argument of the
	request is which hit it is, or 0 for the heavy one, and the second how far that was
	charged, where it can be. Sets use.step, use.move and use.charge, or returns a reason
	to refuse.
]]
function Steps.take(use, moves)
	local record, step = use.record, use.args[1]
	local pace = Progression.stats(use.player).pace
	local move = if step == 0 then moves.heavy else moves.combo[step]
	if type(step) ~= "number" or not move then
		return "bad"
	end
	local now = os.clock()
	-- One early hit is network jitter; the debt carries over, so a stream of them is
	-- never faster than the animations allow.
	local nextPunch = record.nextPunch or 0
	local lasts = move.duration * 0.95 / pace
	use.charge = 1
	if now < nextPunch - GRACE then
		return "cooldown"
	elseif step == 0 and moves.tap then
		-- They cannot have begun to charge it before the last hit was over.
		local claimed = use.args[2]
		use.charge = math.min(if type(claimed) == "number" and claimed > 0 then claimed else 0, Weapons.charge(moves, now - nextPunch + GRACE, pace))
		lasts *= select(2, Weapons.charged(move, use.charge))
	elseif step == 0 and now - (record.punchedAt or 0) < moves.chargeAfter + moves.chargeTime * 0.6 / pace then
		return "cooldown"
	elseif step > 1 and step ~= (record.step or 0) + 1 then
		step, move = 1, moves.combo[1] -- skipped ahead in the combo
	end
	use.step, use.move = step, move
	record.punchedAt, record.step = now, step % #moves.combo
	record.nextPunch = math.max(now, nextPunch) + lasts
	return nil
end

return Steps
