-- Buying skills, ranks and evolved forms with Shards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Broadcast = require(script.Parent.Broadcast)
local Profile = require(script.Parent.Profile)
local Progression = require(script.Parent.Progression)
local Training = require(script.Parent.Training)
local Wallet = require(script.Parent.Wallet)

local Shop = {}

-- rank is the one the player saw on their screen, so that two quick clicks can
-- never buy a second, dearer rank by accident.
function Shop.buy(player, id, rank)
	local data = Profile.get(player)
	local item = type(id) == "string" and Catalog.list[id]
	local step = data and item and Catalog.nextStep(data.owned, id)
	if not step or step.rank ~= rank then
		return
	end
	if Catalog.problem(data.owned, id, Training.level(player, item.track)) or not Wallet.spend(player, step.price) then
		return
	end
	data.owned[id] = step.rank
	if item.element == id then
		Catalog.awaken(data.owned, id)
		Progression.refresh(player, false) -- its rank is part of their damage
	end
	Progression.share(player, "owned")
	Broadcast.to(player, "bought", id, step.rank)
end

return Shop
