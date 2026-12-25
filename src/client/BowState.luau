--[[
	How every bow is being held right now: how far it is drawn, whether it is turned flat or
	aimed at the sky, and how much it still shakes from a shot. BowRig draws it from this,
	and the first-person arms follow it.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local bow = require(ReplicatedStorage.Shared.Weapons).Bow

local BowState = {}

local acts = {} -- [model] = what it is doing

--[[
	kind is "draw", "loose", "volley", "rain" or "horizon". amount is the seconds a full draw
	takes, or for a loose shot how far it had been drawn.
]]
function BowState.play(model, kind, amount)
	acts[model] = { kind = kind, started = os.clock(), amount = amount or 1 }
end

function BowState.stop(model, kind)
	if acts[model] and (not kind or acts[model].kind == kind) then
		acts[model] = nil
	end
end

local function smooth(value)
	value = math.clamp(value, 0, 1)
	return value * value * (3 - 2 * value)
end

-- After the string is let go: it snaps past where it rests, and rings out.
local function ring(since)
	return math.sin(since * 92) * math.exp(-since * 13) * 0.14, math.exp(-since * 8)
end

-- draw 0 to 1; nocked: is there an arrow on it; kick 0 to 1 after a shot.
function BowState.of(model)
	local state = { draw = 0, flat = 0, up = 0, kick = 0, held = 0, nocked = false, big = 0 }
	local act = acts[model]
	if not act then
		return state
	end
	local time = os.clock() - act.started
	if act.kind == "draw" then
		local pulled = math.clamp((time - 0.05) / act.amount, 0, 1)
		state.draw, state.nocked = 1 - (1 - pulled) ^ 1.7, true
		state.held = smooth(time / 0.1)
		state.waited = time - act.amount
	elseif act.kind == "loose" then
		local wobble, kick = ring(time)
		state.draw, state.kick = wobble * act.amount, kick * (0.35 + 0.65 * act.amount)
		state.held = 1 - smooth((time - 0.12) / 0.22)
		if time > 0.7 then
			acts[model] = nil
		end
	else
		local releaseAt = if act.kind == "horizon" then bow.horizonTiming.releaseAt else bow[act.kind].drawFor
		local lasts = if act.kind == "horizon" then bow.horizonTiming.duration else bow[act.kind].duration
		if time < releaseAt then
			state.draw, state.nocked, state.held = smooth(time / releaseAt), true, smooth(time / 0.1)
		else
			state.draw, state.kick = ring(time - releaseAt)
			state.held = 1 - smooth((time - releaseAt - 0.2) / 0.2)
		end
		local pose = smooth(time / math.min(releaseAt, 0.14)) * (1 - smooth((time - lasts + 0.24) / 0.22))
		if act.kind == "volley" then
			state.flat = pose
		elseif act.kind == "rain" then
			state.up = pose
		else
			state.big = pose
		end
		if time > lasts + 0.1 then
			acts[model] = nil
		end
	end
	return state
end

return BowState
