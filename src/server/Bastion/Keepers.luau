-- The people of the Bastion: knights in real armor who stand by their stations. Every
-- screen moves them, just as it moves players and enemies (see client/Bodies).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage.Shared.Gear)
local Layout = require(ReplicatedStorage.Shared.Bastion)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Broadcast = require(script.Parent.Parent.Broadcast)
local Fixtures = require(script.Parent.Parent.Fixtures)
local Outfit = require(script.Parent.Parent.Outfit)
local PlainBody = require(script.Parent.Parent.PlainBody)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local SUIT = rgb(36, 38, 44)
local METAL = Enum.Material.Metal

-- look is the way they face, set and rarity what they wear, and element what lights it up.
local LIST = {
	{ name = "Voss", role = "Quartermaster", at = vec(-79, 0, -219), look = vec(0, 0, 1), set = 3, rarity = 4, element = "Light", stance = "Folded" },
	{ name = "Hale", role = "Marshal", at = vec(-126, 0, -186), look = vec(1, 0, 0.2), set = 2, rarity = 3, element = "Rock", stance = "Katana", weapon = "Katana" },
	{ name = "Orrin", role = "Smith", at = vec(79, 0, -217), look = vec(0, 0, 1), set = 2, rarity = 4, element = "Fire", stance = "Smith", hasHammer = true },
	{ name = "Sable", role = "Archivist", at = vec(139.5, 1.7, -179.6), look = vec(-1, 0, -0.35), set = 1, rarity = 5, element = "Light", stance = "Channel" },
}

local Keepers = {}

local function nameTag(head, info)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size, gui.StudsOffsetWorldSpace = UDim2.fromOffset(200, 40), vec(0, 2.6, 0)
	gui.MaxDistance, gui.LightInfluence = 60, 0
	for index, text in { string.upper(info.name), info.role } do
		local label = Instance.new("TextLabel")
		label.Position, label.Size = UDim2.fromOffset(0, (index - 1) * 18), UDim2.new(1, 0, 0, 18)
		label.BackgroundTransparency = 1
		label.Font = if index == 1 then Enum.Font.Michroma else Enum.Font.BuilderSansMedium
		label.TextSize, label.Text = if index == 1 then 14 else 15, text
		label.TextColor3 = if index == 1 then rgb(236, 240, 244) else rgb(158, 168, 181)
		label.TextStrokeTransparency = 0.6
		label.Parent = gui
	end
	gui.Parent = head
end

local function hammer(body)
	local arm = body["Right Arm"]
	for _, piece in {
		{ "rod", vec(3, 0.24, 0.24), at(0, -1.05, -0.7) * CFrame.Angles(0, math.pi / 2, 0), rgb(66, 52, 42), Enum.Material.WoodPlanks },
		{ "octo", vec(0.9, 1.5, 0.9), at(0, -1.05, -2.1), rgb(116, 122, 132), METAL },
		{ "block", vec(0.96, 0.2, 0.96), at(0, -1.7, -2.1), rgb(70, 74, 82), METAL },
	} do
		local part = Shapes.part(piece[1], piece[2], { Name = "Hammer", Color = piece[4], Material = piece[5], Anchored = false, Massless = true })
		part.CFrame = arm.CFrame * piece[3]
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = arm, part, part
		part.Parent = body
	end
end

local function buildOne(folder, info)
	local body = PlainBody(SUIT)
	body.Name = info.role
	local humanoid = body:FindFirstChildOfClass("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false
	body.HumanoidRootPart.Anchored = true
	body:SetAttribute("Stance", info.stance)
	body:SetAttribute("Weapon", info.weapon)
	body:PivotTo(CFrame.lookAlong(info.at + vec(0, 3, 0), info.look))
	local items = {}
	for _, slot in Gear.SLOTS do
		items[slot] = { set = info.set, slot = slot, rarity = info.rarity, subs = {} }
	end
	Outfit.fit(body, items, info.element) -- waits for the models
	if info.hasHammer then
		hammer(body)
	end
	nameTag(body.Head, info)
	body.Parent = folder
	CollectionService:AddTag(body, "Keeper")
end

function Keepers.build(folder)
	for _, info in LIST do
		buildOne(folder, info)
	end
	-- The Marshal has no hall, so the prompt is on the ground in front.
	local spot = Shapes.part("block", Vector3.one, { Name = "Trim", CFrame = at(Layout.STATIONS.Skills + vec(0, 3, 0)), Transparency = 1, Parent = folder })
	Fixtures.prompt(spot, "Learn new skills", "Marshal", function(player)
		Broadcast.to(player, "station", "Upgrades", "Movement")
	end)
end

return Keepers
