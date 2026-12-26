--[[
	Everything on a floor that moves or can be used, as it looks on this screen: lifts,
	presses, the crane, the test engine, the pulse of the core. Each is an unseen part with the
	tag Gadgets.TAG (see server/Devices), and what moves is worked out from the shared clock,
	so nothing has to be sent while it does.

	Pads and lifts also carry the player's own body from here, and the wind pulls at it.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Floors = require(ReplicatedStorage.Shared.Floors)
local Gadgets = require(ReplicatedStorage.Shared.Gadgets)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local ActionState = require(script.Parent.ActionState)
local CameraFx = require(script.Parent.CameraFx)
local Data = require(script.Parent.Data)
local FireFx = require(script.Parent.FireFx)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Messages = require(script.Parent.hud.Messages)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local Throw = require(script.Parent.Throw)
local Tongues = require(script.Parent.Tongues)
local Ui = require(script.Parent.Ui)
local WorldFx = require(script.Parent.WorldFx)
local create = require(script.Parent.Create)

local vec, rgb, at = Vector3.new, Color3.fromRGB, CFrame.new
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local UP, FLAT = Vector3.yAxis, vec(1, 0, 1)
local LYING = CFrame.Angles(0, 0, math.pi / 2) -- a rod, standing up
local HEAT, CORE = rgb(230, 100, 30), rgb(246, 168, 76)
local WARN = rgb(255, 84, 52)
local READY, RESTING = rgb(134, 214, 150), rgb(150, 52, 40)
local STEEL, IRON, DARK = rgb(120, 128, 138), rgb(74, 70, 70), rgb(38, 41, 47)
local SEEN = 260 -- studs from which any of it is worth moving
local PAD_WAIT = 0.6 -- seconds after landing before a pad works again
local BUBBLES = 0.16 -- seconds between bubbles in a lake of metal

local player = Players.LocalPlayer
local folder = create("Folder", { Name = "Gadgets" }, Glow.folder)

local GadgetFx = {}

local items = {} -- [part] = what is drawn for it
local told = {} -- hints this player has seen

local function clock()
	return Workspace:GetServerTimeNow()
end

local function body()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root, humanoid
end

local function hint(kind, text)
	if not told[kind] then
		told[kind] = true
		Messages.toast(text, Ui.GOLD)
	end
end

-- Building blocks -------------------------------------------------------------------------

local function solid(item, shape, size, color, material, transparency)
	local part = Shapes.part(shape, size, { Name = "Gadget", Color = color, Material = material or METAL, Parent = item.folder })
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = transparency or 0
	return part
end

-- A circle that can change its size, out of curves. With isWall it stands up like a fence.
local function circle(item, width, color, isWall)
	local arcs = {}
	for index = 1, 6 do
		local from, to = create("Attachment", {}, item.holder), create("Attachment", {}, item.holder)
		arcs[index] = {
			from = from, to = to, first = CFrame.Angles(0, (index - 1) * math.pi / 3, 0), second = CFrame.Angles(0, index * math.pi / 3, 0),
			beam = create("Beam", {
				Attachment0 = from, Attachment1 = to, Width0 = width, Width1 = width, FaceCamera = not isWall, Segments = 10, LightEmission = 1, LightInfluence = 0,
				Brightness = 2, Color = ColorSequence.new(color), Transparency = NumberSequence.new(if isWall then 0.4 else 0.1), Enabled = false,
			}, item.holder),
		}
	end
	return arcs
end

local BEND = 4 / 3 * math.tan(math.pi / 12) -- how a curve has to bulge to be a sixth of a circle
local STANDING = CFrame.Angles(math.pi / 2, 0, 0) -- turns the width of a curve upright

local function setCircle(arcs, position, radius, isWall)
	for _, arc in arcs do
		arc.beam.Enabled = radius ~= nil
		if radius then
			local out = vec(0, 0, -radius)
			local middle = at(position)
			-- Curves leave along the attachments' sideways direction.
			local from, to = middle * arc.first * at(out) * CFrame.Angles(0, math.pi, 0), middle * arc.second * at(out) * CFrame.Angles(0, math.pi, 0)
			arc.from.WorldCFrame, arc.to.WorldCFrame = if isWall then from * STANDING else from, if isWall then to * STANDING else to
			arc.beam.CurveSize0, arc.beam.CurveSize1 = BEND * radius, BEND * radius
		end
	end
end

local function tint(arcs, color, transparency)
	for _, arc in arcs do
		arc.beam.Color = ColorSequence.new(color)
		arc.beam.Transparency = NumberSequence.new(transparency)
	end
end

-- Seconds since a device was switched on, or nil if it is resting.
local function since(part, now)
	local from = part:GetAttribute("At")
	return from and now - from
end

return GadgetFx
