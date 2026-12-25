--[[
	How basic hits and abilities flow into each other. Hits that land one after
	another build a chain. The next ability spends it to hit harder, and cuts short
	what was left of the attack it came out of.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Weapons)

local EARLY = 0.9 -- network jitter: the next attack may come this much sooner

local Chain = {}

local chains = {} -- [player] = { hits }

local function set(player, hits)
	local chain = { hits = hits }
	chains[player] = chain
	player:SetAttribute("Chain", hits)
	if hits > 0 then
		task.delay(Weapons.Chain.lasts, function()
			if chains[player] == chain then
				set(player, 0)
			end
		end)
	end
end

-- A basic attack hit an enemy.
function Chain.add(player)
	local chain = chains[player]
	set(player, math.min((if chain then chain.hits else 0) + 1, Weapons.Chain.most))
end

-- Gives an ability its use.power, which multiplies its damage, and use.chained,
-- the number of hits that came before it.
function Chain.spend(use)
	local chain = chains[use.player]
	use.chained = if chain then chain.hits else 0
	use.power = 1 + use.chained * Weapons.Chain.perHit
	if use.chained > 0 then
		set(use.player, 0)
	end
end

-- An ability that takes this long has started: the next punch or cut comes right
-- after it. Only the last cut of the katana has to be waited out.
function Chain.flow(use, seconds)
	local record, soonest = use.record, os.clock() + seconds * EARLY
	record.nextPunch = soonest
	local swing = Weapons.Katana.swings[record.swing]
	if record.readyAt.Slash and not (swing and swing.isLast) then
		record.readyAt.Slash = math.min(record.readyAt.Slash, soonest)
	end
end

function Chain.start()
	Players.PlayerRemoving:Connect(function(player)
		chains[player] = nil
	end)
end

return Chain
