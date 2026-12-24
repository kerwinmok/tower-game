--[[
	Limits what a cheating player can get away with.

	allow() caps how often each kind of request is listened to. The movement check
	gives everyone a distance allowance that refills at their top speed; dashes,
	leaps and being knocked back top it up. Someone who runs out of it was moving
	impossibly fast and goes back to where they last made sense.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Floors = require(ReplicatedStorage.Shared.Floors)
local Safe = require(script.Parent.Safe)

local CHECK_EVERY = 0.2
local SLACK = 1.3 -- of top speed
local SAVED = 2.5 -- seconds of running that can build up, for laggy connections
local SPARE = 16 -- studs on top of that
local ARRIVE = 2.5 -- seconds a player's machine has to catch up after a teleport
local FLAT = Vector3.new(1, 0, 1)

local Guard = {}

-- Set by Main: a player's top speed, their root if they are up, and how to move them.
Guard.topSpeed = nil
Guard.rootOf = nil
Guard.place = nil

local buckets = {}
local tracks = {}

function Guard.allow(player, key, perSecond, burst)
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local now = os.clock()
	local bucket = mine[key]
	if not bucket then
		bucket = { tokens = burst, at = now }
		mine[key] = bucket
	end
	bucket.tokens = math.min(bucket.tokens + (now - bucket.at) * perSecond, burst)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- The player is about to be moved this far by something other than running.
function Guard.expect(player, distance)
	local track = tracks[player]
	if track then
		track.extra = math.min(track.extra + distance * 1.25 + 4, 240)
		track.extraUntil = os.clock() + 2.5
	end
end

local function newTrack(cframe, strikes)
	return { good = cframe, last = cframe.Position, credit = SPARE, extra = 0, extraUntil = 0, strikes = strikes or 0 }
end

-- The server is putting the player here.
function Guard.moved(player, cframe)
	local track = newTrack(cframe, tracks[player] and tracks[player].strikes)
	track.arriveBy = os.clock() + ARRIVE
	tracks[player] = track
end

local function check(player, dt)
	local root = Guard.rootOf(player)
	if not root then
		tracks[player] = nil
		return
	end
	local position = root.Position
	local track = tracks[player]
	if not track then
		tracks[player] = newTrack(root.CFrame)
		return
	end

	-- Until their machine reports the new place, it still sends the old one.
	if track.arriveBy then
		if ((position - track.last) * FLAT).Magnitude < 40 and math.abs(position.Y - track.last.Y) < 40 then
			track.arriveBy = nil
			track.last = position
		elseif os.clock() > track.arriveBy then
			track.strikes += 1
			Guard.place(player, track.good)
		end
		return
	end

	local top = Guard.topSpeed(player)
	local moved = ((position - track.last) * FLAT).Magnitude
	local rose = math.max(position.Y - track.last.Y - 14, 0) -- a jump and a kerb are fine
	track.last = position
	track.credit = math.min(track.credit + top * SLACK * dt, top * SAVED + SPARE) - moved - rose
	if track.credit < 0 and os.clock() < track.extraUntil then
		local used = math.min(-track.credit, track.extra)
		track.extra -= used
		track.credit += used
	end

	local isWrongFloor = Floors.areaAt(position) ~= player:GetAttribute("Area")
	if track.credit < 0 or isWrongFloor then
		track.strikes += 1
		Guard.place(player, track.good)
	elseif track.credit > SPARE / 2 then
		track.good = root.CFrame
	end
end

-- How often this player has been moved back.
function Guard.strikes(player)
	return tracks[player] and tracks[player].strikes or 0
end

function Guard.start()
	Players.PlayerRemoving:Connect(function(player)
		buckets[player], tracks[player] = nil, nil
	end)
	Safe.loop("Guard", CHECK_EVERY, function(dt)
		for _, player in Players:GetPlayers() do
			check(player, dt)
		end
	end)
end

return Guard
