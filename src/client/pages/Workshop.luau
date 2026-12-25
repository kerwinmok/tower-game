-- What the pages of the Smith and the Enchanter share: work is only done at their stations,
-- so these know whether you are there and what your money is worth.

local Client = script.Parent.Parent
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Data = require(Client.Data)
local Ui = require(Client.Ui)

local player = Players.LocalPlayer

local Workshop = {}

function Workshop.isAt(station)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and player:GetAttribute("Area") == 0 and Bastion.isAt(root.Position, station)
end

-- A line along the bottom of a page for whoever opened it somewhere else. Returns a
-- function that shows or hides it, and says whether they are at the station.
function Workshop.notice(station, text, position, size, parent)
	local plate, line = Ui.plate({ Name = "Away", Position = position, Size = size }, 10, parent)
	line(Ui.ORANGE)
	Ui.label({ Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), TextSize = 15, TextColor3 = Ui.ORANGE, TextXAlignment = Enum.TextXAlignment.Left, Text = text }, plate)
	return function()
		local isHere = Workshop.isAt(station)
		plate.Visible = not isHere
		return isHere
	end
end

-- Puts a price, or a reason there is none, on a button made with Ui.button and Ui.shard.
function Workshop.price(button, shard, label, price, isAllowed)
	local isOpen = price ~= nil and isAllowed and Data.shards() >= price
	shard.Visible = price ~= nil
	button.Text = if price then string.format("     %s   %s", Ui.number(price), label) else label
	button.BackgroundColor3 = if isOpen then Ui.BUY else Ui.RAISED
	button.TextTransparency = if isOpen then 0 else 0.45
	button.AutoButtonColor = isOpen
	return isOpen
end

return Workshop
