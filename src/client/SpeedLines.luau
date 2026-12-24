--[[
	The streaks of wind across the screen during Blitz Run.

	Each streak drifts the way the world really passes by: outwards when running
	ahead, inwards when backing away, and straight across when strafing. The
	middle of the screen is kept clear.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Quality = require(script.Parent.Quality)
local create = require(script.Parent.Create)

local COUNT = 30
local CLEAR = 0.5 -- of the half-height of the screen, around the crosshair

local SpeedLines = {}

local gui
local lines = {}

function SpeedLines.start()
	gui = create("ScreenGui", { Name = "SpeedLines", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 2, Enabled = false },
		Players.LocalPlayer:WaitForChild("PlayerGui"))
	for index = 1, COUNT do
		local frame = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Visible = false,
		}, gui)
		create("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.75, 0.15), NumberSequenceKeypoint.new(1, 0.6),
			}),
		}, frame)
		lines[index] = { frame = frame, life = 0, at = Vector2.zero, age = 1 }
	end
end

-- Screen positions here run from -1 to 1 up the screen, and wider across it.
local function restart(line, aspect)
	repeat
		line.at = Vector2.new((math.random() * 2 - 1) * aspect * 1.05, math.random() * 2 - 1)
	until line.at.Magnitude > CLEAR
	line.age = 0
	line.life = 0.12 + math.random() * 0.16
	line.width = 1.5 + math.random() * 2.5
	line.near = 0.6 + math.random() * 0.8 -- closer air rushes by faster
end

-- strength is 0 to 1, and velocity is the player's, in the world.
function SpeedLines.update(strength, velocity, dt)
	local speed = velocity.Magnitude
	if strength <= 0.02 or speed < 4 then
		if gui.Enabled then
			gui.Enabled = false
		end
		return
	end
	gui.Enabled = true

	local camera = Workspace.CurrentCamera
	local screen = camera.ViewportSize
	local half = screen.Y / 2
	local aspect = screen.X / screen.Y
	local zoom = math.tan(math.rad(camera.FieldOfView) / 2)
	local way = camera.CFrame:VectorToObjectSpace(velocity / speed)
	local ahead, right, up = -way.Z, way.X, way.Y

	local used = math.round(COUNT * math.clamp(Quality.now.particles + 0.1, 0.4, 1))
	for index, line in lines do
		line.age += dt / line.life
		if line.age >= 1 or line.at.Magnitude < CLEAR * 0.8 then
			restart(line, aspect)
		end
		-- How a still point in the world slides over the screen as we move.
		local flow = Vector2.new(-right / zoom + line.at.X * ahead, up / zoom + line.at.Y * ahead)
		local rush = flow.Magnitude
		local isShown = index <= used and rush > 0.12
		line.frame.Visible = isShown
		if isShown then
			line.at += flow * dt * 3.2 * line.near * strength
			local length = math.clamp(rush * 0.42 * line.near, 0.08, 0.6) * strength
			local fade = math.sin(math.clamp(line.age, 0, 1) * math.pi)
			line.frame.Position = UDim2.fromOffset(screen.X / 2 + line.at.X * half, half + line.at.Y * half)
			line.frame.Size = UDim2.fromOffset(length * half, line.width * screen.Y / 900)
			line.frame.Rotation = math.deg(math.atan2(flow.Y, flow.X))
			line.frame.BackgroundTransparency = 1 - 0.75 * fade * strength
		end
	end
end

return SpeedLines
