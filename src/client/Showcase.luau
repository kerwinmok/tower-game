-- 3D pictures for menus: small ones of an item, and one of your own body that turns.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GearModel = require(ReplicatedStorage.Shared.GearModel)
local Limbs = require(ReplicatedStorage.Shared.Limbs)
local R6Animator = require(ReplicatedStorage.Shared.R6Animator)
local R6Poses = require(ReplicatedStorage.Shared.R6Poses)
local Actor = require(script.Parent.Actor)
local create = require(script.Parent.Create)

local vec = Vector3.new

local FOV = 25
local ICON_SIDE = vec(0.55, 0.32, -1) -- where an item is seen from; its front is -Z
local LIGHT = vec(-0.6, -0.7, -1) -- where light goes, seen from the camera
local IDLE_TURN, REST = 0.45, 2.5 -- radians a second, and seconds without a drag before it turns by itself
local DRAG = 0.012 -- radians a pixel
local TALL, WIDE = 4, 2.75 -- how far a body in gear reaches from its middle

local Showcase = {}

local bodies, latest = setmetatable({}, { __mode = "k" }), 0

-- Tells one of your bodies from the next one.
local function bodyNumber(character)
	if not bodies[character] then
		latest += 1
		bodies[character] = latest
	end
	return bodies[character]
end

local function newView(properties, parent)
	properties.BackgroundTransparency = 1
	properties.Ambient, properties.LightColor = Color3.fromRGB(196, 199, 212), Color3.fromRGB(255, 250, 242)
	local view = create("ViewportFrame", properties, parent)
	local camera = create("Camera", { FieldOfView = FOV }, view)
	view.CurrentCamera = camera
	return view, camera
end

local function look(view, camera, frame)
	camera.CFrame = frame
	view.LightDirection = frame:VectorToWorldSpace(LIGHT)
end

-- Puts the camera on one side of a model, as near as it can be with all of it showing.
local function fit(view, camera, model, side, aspect)
	local turn = CFrame.lookAt(side, Vector3.zero).Rotation
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			for corner = 0, 7 do
				local way = vec(corner % 2, corner // 2 % 2, corner // 4) - Vector3.one / 2
				local point = turn:PointToObjectSpace(part.CFrame * (part.Size * way))
				low, high = low:Min(point), high:Max(point)
			end
		end
	end
	local half = (high - low) / 2
	local distance = math.max(half.X / aspect, half.Y) / math.tan(math.rad(FOV / 2)) + half.Z
	look(view, camera, turn * CFrame.new((low + high) / 2 + vec(0, 0, distance)))
end

--[[
	A picture of one item. Returns a function that changes it: item, or nil for
	nothing. The picture may appear a moment later, while the models load.
]]
function Showcase.icon(properties, aspect, parent)
	local view, camera = newView(properties, parent)
	local shown, model
	return function(item)
		local key = item and string.format("%d %s %d %s", item.set, item.slot, item.rarity, tostring(Players.LocalPlayer:GetAttribute("Element")))
		if key == shown then
			return
		end
		shown = key
		if model then
			model:Destroy()
			model = nil
		end
		if item then
			task.spawn(function()
				local made = GearModel.display(item, true)
				if shown ~= key then
					made:Destroy()
					return
				end
				model = made
				fit(view, camera, made, ICON_SIDE, aspect)
				made.Parent = view
			end)
		end
	end
end

-- Your body standing still, wearing items = { [slot] = item }.
local function newFigure(character, items)
	local model = Actor.copy(character)
	local wornNow = model:FindFirstChild("Gear")
	if wornNow then
		wornNow:Destroy()
	end
	local places = R6Animator.placedOn(model, R6Poses.shown, CFrame.identity) -- needs all the joints
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		root:Destroy()
	end
	local offsets = {} -- [part] = { limb, where it is on that limb }
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not places[part.Name] then
			for _, joint in part:GetDescendants() do
				local limb = joint:IsA("JointInstance") and (if joint.Part0 == part then joint.Part1 else joint.Part0)
				if limb and places[limb.Name] then
					offsets[part] = { limb.Name, limb.CFrame:ToObjectSpace(part.CFrame) }
				end
			end
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("JointInstance") or item:IsA("WeldConstraint") then
			item:Destroy()
		end
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local offset = offsets[part]
			local at = if offset then places[offset[1]] * offset[2] else places[part.Name]
			part.Anchored = true
			if at then
				part.CFrame = at
			else
				part.Transparency = 1
			end
		end
	end
	GearModel.hideCovered(model, function(slot)
		return items[slot] ~= nil
	end)
	for _, item in items do
		for _, piece in GearModel.list(item) do
			local part = piece.limb and GearModel.make(piece, item)
			if part then
				part.Anchored = true
				local limb, onLimb = Limbs.fit(part, model, piece, item.slot)
				part.CFrame = places[limb.Name] * onLimb
				part.Parent = model
			end
		end
	end
	return model
end

--[[
	Your own body, turned by dragging it. It rests while page is not shown.
	Returns show(items, key), which only builds it again when key changes, and
	clear().
]]
function Showcase.figure(properties, aspect, parent, page)
	properties.Active = true -- a drag that starts here belongs to it
	local view, camera = newView(properties, parent)
	local world = create("WorldModel", {}, view)
	local model, shown, spinning
	local turn, touched = -0.5, 0
	local drag -- the finger or button that turns it

	view.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			drag = { input = input, x = input.Position.X }
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if drag and (input == drag.input or (input.UserInputType == Enum.UserInputType.MouseMovement and drag.input.UserInputType == Enum.UserInputType.MouseButton1)) then
			turn -= (input.Position.X - drag.x) * DRAG
			drag.x, touched = input.Position.X, os.clock()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if drag and input == drag.input then
			drag, touched = nil, os.clock()
		end
	end)

	local function clear()
		shown, drag = nil, nil
		if model then
			model:Destroy()
			model = nil
		end
		if spinning then
			spinning:Disconnect()
			spinning = nil
		end
	end

	local distance = math.max(TALL, WIDE / aspect) / math.tan(math.rad(FOV / 2))
	local function spin(dt)
		if not page.Visible then
			return
		end
		if not drag and os.clock() - touched > REST then
			turn += dt * IDLE_TURN
		end
		look(view, camera, CFrame.new(0, 0.45, 0) * CFrame.Angles(0, math.pi + turn, 0) * CFrame.Angles(-0.12, 0, 0) * CFrame.new(0, 0, distance))
	end

	return {
		show = function(items, key)
			local character = Players.LocalPlayer.Character
			if not character or not Limbs.mount(character, "Torso") then
				clear()
				return
			end
			key ..= " " .. bodyNumber(character)
			if key == shown then
				return
			end
			shown = key
			task.spawn(function()
				local made = newFigure(character, items)
				if shown ~= key then
					made:Destroy()
					return
				end
				if model then
					model:Destroy()
				end
				model = made
				made.Parent = world
				spinning = spinning or RunService.PreRender:Connect(spin)
				spin(0)
			end)
		end,
		clear = clear,
	}
end

return Showcase
