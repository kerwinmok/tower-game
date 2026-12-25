-- The name, role and health bar floating over each enemy, with a second bar for a shield
-- (pale) or armor (amber) that has to be broken first. Plates are reused.

local CollectionService = game:GetService("CollectionService")

local MobTypes = require(game:GetService("ReplicatedStorage").Shared.MobTypes)
local Cinema = require(script.Parent.Cinema)
local Pool = require(script.Parent.Pool)
local create = require(script.Parent.Create)

local Nameplates = {}

local home
local areHidden = false -- during camera shots
local shown = {} -- [model] = plate

local plates = Pool.new(40, function()
	local gui = create("BillboardGui", { Name = "Nameplate", Size = UDim2.fromOffset(140, 40), MaxDistance = 90, LightInfluence = 0, Enabled = false }, home)
	local title = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.BuilderSansBold,
		TextSize = 12, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5,
	}, gui)
	local back = create("Frame", {
		Position = UDim2.new(0.1, 0, 0, 19), Size = UDim2.new(0.8, 0, 0, 6),
		BackgroundColor3 = Color3.fromRGB(30, 30, 38), BorderSizePixel = 0,
	}, gui)
	local fill = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 90, 70), BorderSizePixel = 0 }, back)
	local guard = create("Frame", {
		Position = UDim2.new(0.1, 0, 0, 27), Size = UDim2.new(0.8, 0, 0, 3), BackgroundColor3 = Color3.fromRGB(30, 30, 38), BorderSizePixel = 0, Visible = false,
	}, gui)
	local guardFill = create("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, guard)
	return { gui = gui, title = title, fill = fill, guard = guard, guardFill = guardFill }
end)

local function remove(model)
	local plate = shown[model]
	if plate then
		shown[model] = nil
		for _, signal in plate.signals do
			signal:Disconnect()
		end
		plate.gui.Enabled, plate.gui.Adornee = false, nil
		plates:give(plate)
	end
end

local function add(model)
	local head = model:WaitForChild("Head", 5)
	local humanoid = model:WaitForChild("Humanoid", 5)
	if not head or not humanoid or model:GetAttribute("Boss") or not CollectionService:HasTag(model, "Mob") then
		return -- bosses get the big bar at the top of the screen
	end
	remove(model)
	local plate = plates:take()
	if not plate then
		return
	end
	shown[model] = plate
	local kind, title = MobTypes[model.Name], string.upper(model:GetAttribute("Role") or model:GetAttribute("Title"))
	plate.title.Text = if kind and kind.dummy then title else string.format("%s  %d", title, model:GetAttribute("Level"))
	plate.gui.StudsOffsetWorldSpace = Vector3.new(0, 2.2 * model:GetScale(), 0)
	plate.gui.Adornee, plate.gui.Enabled = head, true
	local function refresh(health)
		plate.fill.Size = UDim2.fromScale(math.clamp(health / humanoid.MaxHealth, 0, 1), 1)
		plate.gui.Enabled = health > 0 and not areHidden
	end
	plate.refresh = function()
		refresh(humanoid.Health)
	end
	local function refreshGuard()
		local shield, plates = model:GetAttribute("Shield"), model:GetAttribute("Plates")
		plate.guard.Visible = shield ~= nil or plates ~= nil
		plate.guardFill.Size = UDim2.fromScale(math.clamp(shield or plates or 0, 0, 1), 1)
		plate.guardFill.BackgroundColor3 = if shield then Color3.fromRGB(196, 214, 232) else Color3.fromRGB(255, 190, 90)
	end
	plate.signals = {
		humanoid.HealthChanged:Connect(refresh),
		model:GetAttributeChangedSignal("Shield"):Connect(refreshGuard),
		model:GetAttributeChangedSignal("Plates"):Connect(refreshGuard),
	}
	refresh(humanoid.Health)
	refreshGuard()
end

function Nameplates.start(parent)
	Cinema.onChange(function(isPlaying)
		areHidden = isPlaying
		for _, plate in shown do
			plate.refresh()
		end
	end)
	home = create("Folder", { Name = "Nameplates" }, parent)
	CollectionService:GetInstanceAddedSignal("Mob"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Mob"):Connect(remove)
	for _, model in CollectionService:GetTagged("Mob") do
		task.spawn(add, model)
	end
end

return Nameplates
