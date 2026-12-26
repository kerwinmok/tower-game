-- Everything a player's screen may ask for that is not an attack.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Floors = require(ReplicatedStorage.Shared.Floors)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local SettingsInfo = require(ReplicatedStorage.Shared.SettingsInfo)
local TestStages = require(ReplicatedStorage.Shared.TestStages)
local Sprawl = require(ReplicatedStorage.Shared.Sprawl)
local Abilities = require(script.Parent.Abilities)
local Beacons = require(script.Parent.Sprawl.Beacons)
local Bow = require(script.Parent.Bow)
local Characters = require(script.Parent.Characters)
local Devices = require(script.Parent.Devices)
local Guard = require(script.Parent.Guard)
local Inventory = require(script.Parent.Inventory)
local Loadouts = require(script.Parent.Loadouts)
local Outfit = require(script.Parent.Outfit)
local Profile = require(script.Parent.Profile)
local Progression = require(script.Parent.Progression)
local Rivals = require(script.Parent.Rivals)
local Safe = require(script.Parent.Safe)
local Shop = require(script.Parent.Shop)
local Smithy = require(script.Parent.Smithy)
local Tower = require(script.Parent.Tower)
local Training = require(script.Parent.Training)
local Vitals = require(script.Parent.Vitals)
local Wallet = require(script.Parent.Wallet)

local Requests = {}

-- Each entry: how many a second are listened to, how many at once, and the work.
local kinds = {
	-- The screen is ready to receive this player's progress.
	hello = { 1, 3, function(player)
		Progression.share(player)
	end },

	run = { 6, 8, function(player, isRunning)
		local isBusy = os.clock() < Abilities.recordOf(player).busyUntil
		if isRunning ~= true then
			Vitals.setRunning(player, false)
		elseif not isBusy and Characters.rootOf(player) and Progression.has(player, "Run") then
			Vitals.setRunning(player, true)
		end
	end },

	hold = { 5, 5, Loadouts.hold },
	draw = { 8, 8, Bow.draw },

	travel = { 2, 3, function(player, number)
		local root = Characters.rootOf(player)
		if type(number) == "number" and root and Tower.gate and ((root.Position - Tower.gate.Position).Magnitude < 60 or Bastion.isAt(root.Position, "Floors")) then
			Tower.send(player, number)
		end
	end },

	reset = { 0.2, 1, function(player)
		if Characters.rootOf(player) then
			Characters.knockOut(player, nil, true)
		end
	end },

	spend = { 8, 12, Progression.spendPoints },
	respec = { 1, 2, Progression.resetPoints },
	dash = { 5, 5, Progression.chooseDash },
	roll = { 0.5, 1, Loadouts.roll },
	pvp = { 2, 3, Rivals.set },
	beacon = { 1, 2, Beacons.travel },

	buy = { 4, 4, Shop.buy },
	wear = { 5, 5, Inventory.wear },
	takeOff = { 5, 5, Inventory.takeOff },
	salvage = { 4, 4, Inventory.salvage },
	reroll = { 4, 4, Inventory.reroll },
	temper = { 6, 6, Smithy.temper },
	fuse = { 2, 3, Smithy.fuse },
	enchant = { 4, 4, Smithy.enchant },

	-- They stepped on a pad, which their own machine throws them from.
	pad = { 1, 2, function(player, index)
		local pad, root = Bastion.PADS[index], Characters.rootOf(player)
		if pad and root and (root.Position - pad.at).Magnitude < Bastion.PAD + 14 then
			Guard.expect(player, pad.high + (pad.to - pad.at).Magnitude)
		end
	end },

	launch = { 2, 3, Devices.launched },

	settings = { 1, 4, function(player, raw)
		local data = Profile.get(player)
		if data then
			data.settings = SettingsInfo.clean(raw)
		end
	end },
}

-- Testing shortcuts. The published game never listens for them.
if RunService:IsStudio() then
	local random = Random.new()
	kinds.testStage = { 10, 10, function(player, index)
		local stage = TestStages[index]
		if stage then
			Progression.become(player, stage, Mastery.total(stage.mastery))
			Progression.openFloor(player, stage.floor or 1)
			player:SetAttribute("TestStage", index)
			Wallet.setUp(player)
			Training.setUp(player)
			Outfit.dress(player, player.Character)
			Abilities.refresh(player)
			Vitals.fill(player)
		end
	end }
	kinds.imbue = { 3, 4, Loadouts.imbue }
	kinds.testRolls = { 2, 2, Progression.giveRolls }
	-- As if they had been born with another element.
	kinds.testElement = { 3, 3, function(player, name)
		local data = Profile.get(player)
		if data and Elements.list[name] then
			Loadouts.imbue(player, name)
		end
	end }
	kinds.testGear = { 2, 2, function(player, count)
		for _ = 1, math.clamp(tonumber(count) or 0, 0, Gear.BAG) do
			Inventory.give(player, Gear.roll(random:NextInteger(1, #Gear.SETS), true, false, random))
		end
	end }
	-- One item of a chosen set and rarity, dropped in front of the player.
	kinds.testDrop = { 3, 3, function(player, set, rarity)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and Gear.SETS[set] and Gear.RARITIES[rarity] then
			local item = Gear.roll(set, true, false, random)
			item.rarity, item.subs = rarity, {}
			for _ = 1, Gear.RARITIES[rarity].subs do
				Gear.addSub(item, random)
			end
			Inventory.give(player, item, root.Position + root.CFrame.LookVector * 9)
		end
	end }
	kinds.testFloor = { 2, 2, function(player, number)
		if type(number) == "number" and Floors.list[number] then
			Progression.openFloor(player, number)
			Tower.send(player, number)
		end
	end }
	-- To a place in the Sprawl, looking away from the city.
	kinds.testPlace = { 4, 4, function(player, x, z)
		if type(x) == "number" and type(z) == "number" then
			Characters.arrive(player, CFrame.lookAlong(Vector3.new(x, 4, z), Vector3.zAxis))
		end
	end }
	-- Straight to the boss of the floor they are on: one hit opens the Seal.
	kinds.testBoss = { 2, 2, function(player)
		Tower.skipWaves(player:GetAttribute("Area"))
	end }
end

function Requests.start()
	ReplicatedStorage.Remotes.Ask.OnServerEvent:Connect(function(player, name, ...)
		local kind = type(name) == "string" and kinds[name]
		if kind and Guard.allow(player, "ask " .. name, kind[1], kind[2]) then
			Safe.call("Request " .. name, kind[3], player, ...)
		end
	end)
end

return Requests
