-- Shards. The only place a player's balance ever changes.

local Players = game:GetService("Players")

local Profile = require(script.Parent.Profile)
local Style = require(script.Parent.Style)

local Wallet = {}

local parts = {} -- [player] = the part of a Shard earned so far

local function publish(player, data)
	player:SetAttribute("Shards", data.shards)
end

-- isFighting adds the bonus for fighting well. Returns the whole Shards added.
function Wallet.earn(player, amount, isFighting)
	local data = Profile.get(player)
	if not data or amount <= 0 or player.Parent ~= Players then
		return 0
	end
	amount = amount * (if isFighting then 1 + Style.bonus(player) else 1) + (parts[player] or 0)
	local whole = math.floor(amount)
	parts[player] = amount - whole
	if whole > 0 then
		data.shards += whole
		publish(player, data)
	end
	return whole
end

-- Returns false, and takes nothing, if they can't afford it.
function Wallet.spend(player, price)
	local data = Profile.get(player)
	if not data or price < 0 or data.shards < price then
		return false
	end
	data.shards -= price
	publish(player, data)
	return true
end

function Wallet.setUp(player)
	local data = Profile.get(player)
	if data then
		publish(player, data)
	end
end

function Wallet.start()
	Players.PlayerRemoving:Connect(function(player)
		parts[player] = nil
	end)
end

return Wallet
