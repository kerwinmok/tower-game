-- The name, level and health bar floating over each enemy. Plates are reused as
-- enemies come and go.

local CollectionService = game:GetService("CollectionService")

local Cinema = require(script.Parent.Cinema)
local Pool = require(script.Parent.Pool)
local create = require(script.Parent.Create)

local Nameplates = {}

local home
local areHidden = false -- during camera shots
local shown = {} -- [model] = plate

local plates = Pool.new(40, function()
	local gui = create("BillboardGui", { Name = "Nameplate", Size = UDim2.fromOffset(130, 30), MaxDistance = 70, LightInfluence = 0, Enabled = false }, home)
	local title = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
		TextSize = 12, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5,
	}, gui)
	local back = create("Frame", {
		Position = UDim2.new(0.1, 0, 0, 19), Size = UDim2.new(0.8, 0, 0, 6),
		BackgroundColor3 = Color3.fromRGB(30, 30, 38), BorderSizePixel = 0,
	}, gui)
	local fill = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 90, 70), BorderSizePixel = 0 }, back)
	return { gui = gui, title = title, fill = fill }
end)

local function remove(model)
	local plate = shown[model]
	if plate then
		shown[model] = nil
		plate.signal:Disconnect()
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
	plate.title.Text = string.format("%s  LV %d", model:GetAttribute("Title"), model:GetAttribute("Level"))
	plate.gui.StudsOffsetWorldSpace = Vector3.new(0, 2.2 * model:GetScale(), 0)
	plate.gui.Adornee, plate.gui.Enabled = head, true
	local function refresh(health)
		plate.fill.Size = UDim2.fromScale(math.clamp(health / humanoid.MaxHealth, 0, 1), 1)
		plate.gui.Enabled = health > 0 and not areHidden
	end
	plate.refresh = function()
		refresh(humanoid.Health)
	end
	plate.signal = humanoid.HealthChanged:Connect(refresh)
	refresh(humanoid.Health)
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
