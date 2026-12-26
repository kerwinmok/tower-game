--[[
	Who lives in the Sprawl. A pack waits on each open lot and at some of the crossings, and
	only exists while somebody is near. Once it is beaten the place stays quiet for a while.
	The bosses work the same way, but take far longer to come back.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local City = require(ReplicatedStorage.Shared.Sprawl)
local Broadcast = require(script.Parent.Parent.Broadcast)
local Characters = require(script.Parent.Parent.Characters)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Mobs = require(script.Parent.Parent.Mobs)
local Progression = require(script.Parent.Parent.Progression)
local Safe = require(script.Parent.Parent.Safe)
local Wallet = require(script.Parent.Parent.Wallet)

local COMES, GOES = 150, 235 -- studs from the nearest player
local CLOSE = 34 -- never appears closer than this
local AGAIN, BOSS_AGAIN = 40, 240 -- seconds until they are back
local MOST = 54 -- enemies at once, for the whole city
local SPREAD = 9
local OWNED_ALREADY = 1500 -- Shards for someone who already has what a boss gives

local FLAT = Vector3.new(1, 0, 1)
local random = Random.new()

local Packs = {}

local function pick(weights)
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local left = random:NextNumber() * total
	for name, weight in weights do
		left -= weight
		if left <= 0 then
			return name
		end
	end
	return next(weights)
end

local function nearest(position)
	local best = math.huge
	for _, player in Players:GetPlayers() do
		local root = player:GetAttribute("Area") == 0 and Characters.rootOf(player)
		if root then
			best = math.min(best, ((root.Position - position) * FLAT).Magnitude)
		end
	end
	return best
end

local alive = 0

local function add(place, typeName, level, position, options)
	options.onDeath = function(mob, credited)
		alive -= 1
		place.mobs[mob] = nil
		if not next(place.mobs) then
			place.readyAt = os.clock() + place.again
		end
		if place.onBeaten then
			place.onBeaten(credited)
		end
	end
	local mob = Mobs.spawn(typeName, level, position, options)
	if mob then
		alive += 1
		place.mobs[mob] = true
	end
end

local function fill(place)
	if place.boss then
		local boss = place.boss
		add(place, boss.type, boss.level, boss.at, {
			title = boss.title, size = boss.size, toughness = boss.toughness, notice = boss.room, loot = City.zones[boss.zone].loot, rests = true,
		})
		return
	end
	local zone = City.zones[place.zone]
	local level = City.levelAt(place.at)
	local count = random:NextInteger(zone.pack[1], zone.pack[2])
	for index = 1, count do
		local angle = (index + random:NextNumber(-0.3, 0.3)) / count * math.pi * 2
		local spot = place.at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(4, SPREAD)
		add(place, pick(zone.mobs), math.max(level + random:NextInteger(-1, 1), 1), spot, { loot = zone.loot })
	end
end

local function empty(place)
	for mob in table.clone(place.mobs) do
		if mob.state ~= "idle" then
			return
		end
	end
	for mob in table.clone(place.mobs) do
		Mobs.remove(mob)
		alive -= 1
	end
	place.mobs = {}
end

function Packs.start(layout)
	local places = {}
	for _, pack in layout.packs do
		table.insert(places, { at = pack.at, zone = pack.zone, mobs = {}, readyAt = 0, again = AGAIN })
	end
	for _, boss in layout.bosses do
		local place = { at = boss.at, boss = boss, mobs = {}, readyAt = 0, again = BOSS_AGAIN }
		place.onBeaten = function(credited)
			for _, player in credited do
				Broadcast.to(player, "bossBeaten", boss.title)
				if boss.gives and not Progression.find(player, boss.gives) then
					Wallet.earn(player, OWNED_ALREADY, true)
				end
			end
		end
		table.insert(places, place)
	end
	Safe.loop("Packs", 0.5, function()
		local now = os.clock()
		for _, place in places do
			local away = nearest(place.at)
			if next(place.mobs) then
				if away > GOES then
					empty(place)
				end
			elseif away < COMES and away > (if place.boss then 0 else CLOSE) and now > place.readyAt and alive < MOST then
				fill(place)
			end
		end
	end)
end

return Packs
