-- Keeps track of where a player is in the combo of a weapon, and refuses hits that
-- come faster than its animations allow.

local Progression = require(script.Parent.Progression)

local GRACE = 0.15

local Steps = {}

-- moves is a weapon from Weapons with a combo and a heavy hit. isFar is whether to use
-- what some hits have instead when nobody is close. Returns the move and its number.
function Steps.move(moves, step, isFar)
	if step == 0 then
		return moves.heavy, 0
	end
	local move = moves.combo[step]
	if move and isFar and move.far then
		return moves.combo[move.far], move.far
	end
	return move, step
end

-- The first argument of the request is which hit it is, or 0 for the heavy one, and the
-- second whether nobody is close. Sets use.step, use.move and use.number, or returns a
-- reason to refuse.
function Steps.take(use, moves)
	local record, step = use.record, use.args[1]
	local pace = Progression.stats(use.player).pace
	if type(step) ~= "number" or not Steps.move(moves, step) then
		return "bad"
	end
	local now = os.clock()
	-- One early hit is network jitter; the debt carries over, so a stream of them is
	-- never faster than the animations allow.
	local nextPunch = record.nextPunch or 0
	if now < nextPunch - GRACE then
		return "cooldown"
	elseif step == 0 and now - (record.punchedAt or 0) < moves.chargeAfter + moves.chargeTime * 0.6 / pace then
		return "cooldown"
	elseif step > 1 and step ~= (record.step or 0) + 1 then
		step = 1 -- skipped ahead in the combo
	end
	use.step = step
	use.move, use.number = Steps.move(moves, step, use.args[2] == true)
	record.punchedAt, record.step = now, step % #moves.combo
	record.nextPunch = math.max(now, nextPunch) + use.move.duration * 0.95 / pace
	return nil
end

return Steps
