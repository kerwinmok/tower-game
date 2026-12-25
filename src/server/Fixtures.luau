-- Things that both the lobby and the Spire are furnished with: prompts, doorways and signs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Buildings = require(script.Parent.Buildings)

local newPart = Buildings.newPart
local rgb, vec = Color3.fromRGB, Vector3.new
local PAINT, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon
local SHARP = 24 -- pixels per stud on a sign

local Fixtures = {}

-- "Hold F" next to a part. It is drawn by the client's hud/Prompt.
function Fixtures.prompt(part, action, object, callback)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	local eyeLevel = Instance.new("Attachment") -- doors are tall, and their middle is off the screen up close
	eyeLevel.Position = vec(0, 4 - part.Size.Y / 2, 0)
	eyeLevel.Parent = part
	prompt.Parent = eyeLevel
	prompt.Triggered:Connect(callback)
	return prompt
end

-- A glowing doorway standing on the floor. Returns the glowing part.
function Fixtures.door(folder, cframe, color)
	local steel, dark = rgb(92, 98, 108), rgb(40, 43, 50)
	local function trim(size, offset, tone, material)
		Shapes.part("block", size, { Name = "Trim", CFrame = cframe * offset, Color = tone, Material = material or PAINT, Parent = folder })
	end
	for side = -1, 1, 2 do
		newPart("Post", vec(2.4, 15, 3), cframe * CFrame.new(side * 6.4, 7.5, 0), steel, PAINT, folder)
		trim(vec(1, 15.6, 3.8), CFrame.new(side * 7.6, 7.8, 0), dark)
		trim(vec(2.6, 2.6, 3.4), CFrame.new(side * 5.4, 13.6, 0) * CFrame.Angles(0, 0, math.pi / 4), dark)
		trim(vec(0.3, 11, 3.2), CFrame.new(side * 5.3, 6, 0), color, NEON)
	end
	newPart("Lintel", vec(16.4, 2.4, 3.6), cframe * CFrame.new(0, 16.2, 0), steel, PAINT, folder)
	trim(vec(8, 0.4, 3.8), CFrame.new(0, 16.2, 0), color, NEON)
	trim(vec(15.4, 0.3, 5), CFrame.new(0, 0.15, 0), dark, Enum.Material.DiamondPlate)
	local glow = newPart("Doorway", vec(10.4, 15, 0.4), cframe * CFrame.new(0, 7.5, 0), color, Enum.Material.ForceField, folder)
	glow.CanCollide, glow.CastShadow = false, false
	local sheet = newPart("Sheet", vec(10.4, 15, 0.2), cframe * CFrame.new(0, 7.5, 0), color, PAINT, folder)
	sheet.CanCollide, sheet.CanQuery, sheet.CastShadow, sheet.Transparency = false, false, false, 0.72
	return glow
end

-- Words across one side of a part. size is the height of the letters in studs.
function Fixtures.text(part, face, text, size, color)
	local gui = part:FindFirstChildOfClass("SurfaceGui")
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = SHARP
		gui.LightInfluence, gui.MaxDistance = 0.2, 260
		gui.Parent = part
	end
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Michroma
	label.TextColor3 = color
	label.TextSize = size * SHARP
	label.Text = text
	label.TextWrapped = true
	label.Parent = gui
	return label
end

return Fixtures
