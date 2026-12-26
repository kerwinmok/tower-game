--[[
	The weapons on the stands in the Bastion's armory, turning slowly, each with its name and
	what it still takes to own it. They are made here and not by the server, as everyone sees
	their own prices.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Bastion = require(ReplicatedStorage.Shared.Bastion)
local Elements = require(ReplicatedStorage.Shared.Elements)
local GearModel = require(ReplicatedStorage.Shared.GearModel)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local BowRig = require(script.Parent.BowRig)
local Data = require(script.Parent.Data)
local Glow = require(script.Parent.Glow)
local RingRig = require(script.Parent.RingRig)
local Sight = require(script.Parent.Sight)
local Sword = require(script.Parent.Sword)
local Ui = require(script.Parent.Ui)
local UpgradeRow = require(script.Parent.pages.UpgradeRow)
local create = require(script.Parent.Create)

local vec = Vector3.new
local NEAR = 130 -- studs from which they turn
local REACH = 5 -- studs from the middle of a stand to the end of what turns on it
local HEIGHT = 3.3 -- of the middle of each one above its stand
local TURN = 0.5 -- radians a second
local BIG = { Fists = 2, Katana = 1.45, Rings = 1.45, Bow = 1.35 } -- times their real size

local Exhibits = {}

local parts, places, stands = {}, {}, {} -- every part, and { its stand, where it is on that }
local labels = {}

-- Each of these fills folder, and returns { [part] = where it is from the middle }.
local MAKE = {
	Fists = function(folder)
		local model = GearModel.display({ set = 3, slot = "Gloves", rarity = 4, subs = {} })
		local middle = model:GetBoundingBox()
		local pieces = {}
		for _, part in model:GetChildren() do
			pieces[part] = CFrame.new(middle.Position):ToObjectSpace(part.CFrame)
			part.Parent = folder
		end
		model:Destroy()
		return pieces
	end,
	Katana = function(folder)
		local grip = CFrame.Angles(math.rad(62), 0, 0) * CFrame.new(0, 0, 1.2)
		local pieces = {}
		for part, offset in Sword.new(folder, true).pieces do
			pieces[part] = grip * offset
		end
		return pieces
	end,
	Rings = RingRig.display,
	Bow = BowRig.display,
}

local function label(name, position)
	local spot = create("Part", { Name = "Sign", Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = Vector3.one * 0.1, CFrame = CFrame.new(position + vec(0, HEIGHT + 4.6, 0)) }, Glow.folder)
	local gui = create("BillboardGui", { Size = UDim2.fromOffset(220, 44), MaxDistance = 70, LightInfluence = 0 }, spot)
	labels[name] = {
		name = Ui.label({ Size = UDim2.new(1, 0, 0, 20), Font = Ui.HEAD, TextSize = 15, TextStrokeTransparency = 0.6, Text = string.upper(Loadout.weapons[name].name or name) }, gui),
		state = Ui.label({ Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 18), TextSize = 16, TextStrokeTransparency = 0.6 }, gui),
	}
end

local function refresh()
	for name, shown in labels do
		local missing = UpgradeRow.missing(name)
		shown.state.Text = missing or "Owned"
		shown.state.TextColor3 = if missing then Ui.GOLD else Ui.GREEN
	end
end

local function turn()
	if (Workspace.CurrentCamera.CFrame.Position - Bastion.STATIONS.Weapons).Magnitude > NEAR then
		return
	end
	local now = os.clock()
	local seen, frames, turned = {}, {}, {}
	for name, position in Bastion.STANDS do
		turned[name] = Sight.sees(position + vec(0, HEIGHT, 0), REACH) and CFrame.new(position + vec(0, HEIGHT + 0.12 * math.sin(now * 1.4 + position.X), 0)) * CFrame.Angles(0, now * TURN + position.X, 0)
	end
	for index, stand in stands do
		if turned[stand] then
			table.insert(seen, parts[index])
			table.insert(frames, turned[stand] * places[index])
		end
	end
	Workspace:BulkMoveTo(seen, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Exhibits.start()
	local folder = create("Folder", { Name = "Exhibits" }, Glow.folder)
	for name, position in Bastion.STANDS do
		label(name, position)
		task.spawn(function() -- some of them wait for their models
			for part, place in MAKE[name](folder, Elements.list.Light) do
				part.Size *= BIG[name]
				table.insert(parts, part)
				table.insert(places, place.Rotation + place.Position * BIG[name])
				table.insert(stands, name)
			end
		end)
	end
	Data.onChange(refresh)
	refresh()
	RunService.PreRender:Connect(turn)
end

return Exhibits
