--[[
	Stunt doubles. An ultimate throws the body through walls and high into the
	air, which would fight the physics and the server's movement check. So a copy
	of the body acts it out, while the real one stands still and out of sight.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Limbs = require(ReplicatedStorage.Shared.Limbs)
local R6Animator = require(ReplicatedStorage.Shared.R6Animator)
local R6Poses = require(ReplicatedStorage.Shared.R6Poses)
local Cinema = require(script.Parent.Cinema)
local Glow = require(script.Parent.Glow)
local Sword = require(script.Parent.Sword)
local View = require(script.Parent.View)
local create = require(script.Parent.Create)

local vec = Vector3.new

-- Where the sword sits in its sheath, seen from the chest: the hilt in front of
-- the belly, the blade running back past the left hip.
local HIP = CFrame.lookAlong(vec(-0.15, -0.1, -2), vec(-0.42, -0.26, 0.87))
local PLANTED = CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(24), math.pi, 0) -- held point down
local FIST = vec(0, -1, 0) -- on an arm
local LONGEST_SLIDE = 4.2 -- how far the blade comes out of the sheath
local OVER_SHOULDER = vec(0.44, 0.24, 0.86).Unit -- the way the blade points while it rests there, seen from the chest
local TOO_CLOSE = 2.4 -- studs from the face at which its owner looks through it
local FADES = NumberRange.new(5, 10) -- the same, on the way back into first person

local UNWANTED = { "BaseScript", "Sound", "BallSocketConstraint", "BillboardGui", "ParticleEmitter", "Trail", "ProximityPrompt" }

local Actor = {}
Actor.__index = Actor

local active = {}

-- A copy of a body without anything that runs, makes a sound or gets in the way.
function Actor.copy(character)
	local wasArchivable = character.Archivable
	character.Archivable = true
	local model = character:Clone()
	character.Archivable = wasArchivable
	model.Name = "Double"
	for _, tag in model:GetTags() do
		model:RemoveTag(tag)
	end
	for _, item in model:GetDescendants() do
		for _, class in UNWANTED do
			if item:IsA(class) then
				item:Destroy()
				break
			end
		end
		if item:IsA("BasePart") then
			-- The copied katana would have no trail; it gets its own below.
			if item.Parent == model and Sword.isPiece(item.Name) then
				item:Destroy()
				continue
			end
			item.CanCollide, item.CanQuery, item.CanTouch, item.Massless = false, false, false, true
			item.LocalTransparencyModifier = 0
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid") -- kept, because it wears the clothes
	if humanoid then
		humanoid.EvaluateStateMachine = false
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	return model
end

--[[
	frame is where its HumanoidRootPart starts. It goes away by itself after
	lasts seconds, or as soon as the real body is knocked out or gone. isUnarmed
	leaves out the sword. Returns nil if the body cannot be copied.
]]
function Actor.new(character, frame, lasts, isUnarmed)
	local model = Actor.copy(character)
	local root = model:FindFirstChild("HumanoidRootPart")
	local animator = root and R6Animator.new(model)
	if not animator then
		model:Destroy()
		return nil
	end
	root.Anchored = true
	root.CFrame = frame
	animator.stance = nil
	local self = setmetatable({
		alive = true,
		shown = true,
		model = model,
		character = character,
		isMine = character == Players.LocalPlayer.Character,
		root = root,
		torso = Limbs.mount(model, "Torso"),
		head = model.Head,
		arm = Limbs.mount(model, "Right Arm"),
		animator = animator,
		base = frame,
		lift = 0, room = 1,
		began = os.clock(), -- the action it is acting out
		ends = os.clock() + lasts,
		frozenUntil = 0,
		sword = if isUnarmed then nil else Sword.new(model, false, 1, character),
		hidden = {}, -- parts of the real body
		silenced = {}, -- its trails and particles
		parts = {},
	}, Actor)

	if self.sword then
		Sword.sheath(model, self.torso, HIP)
		self:hold("hand")
	end
	-- Ultimates darken the world; this keeps dark clothes from going black.
	create("PointLight", { Brightness = 1.6, Range = 13, Color = Color3.fromRGB(215, 235, 255), Shadows = false },
		create("Attachment", { Position = vec(-2.5, 2.5, -4.5) }, root))

	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			table.insert(self.hidden, item)
		elseif (item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Light")) and item.Enabled then
			item.Enabled = false
			table.insert(self.silenced, item)
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			table.insert(self.parts, item)
		end
	end
	model.Parent = Glow.folder
	active[self] = true
	return self
end

-- The double that is acting for this body right now, if there is one.
function Actor.of(character)
	for actor in active do
		if actor.character == character then
			return actor
		end
	end
	return nil
end

--[[
	Acts out one of the actions in R6Poses, wherever it is standing. isSudden
	starts right in the first pose. For actions that travel, lift is the height
	of a leap, and room (0 to 1) how much of the way back is free of walls.
]]
function Actor:play(name, isSudden, lift, room)
	self.animator:play(name, 1, isSudden)
	self.travel = R6Poses.actions[name].travel
	self.lift, self.room = lift or 0, room or 1
	self.began = os.clock()
end

function Actor:moveTo(frame)
	self.base = frame
	self.root.CFrame = frame
end

function Actor:show(isShown)
	self.shown = isShown
end

-- A few still frames, so a hit feels solid.
function Actor:freeze(duration)
	self.frozenUntil = os.clock() + duration
end

-- How the sword is held: "hand", "hip" (sheathed), "sliding" (into the sheath,
-- as far as the hand has come), "planted" (point down) or "shoulder" (swung up to
-- rest there).
function Actor:hold(way)
	self.way, self.along, self.flight = way, nil, nil
	if way == "shoulder" then
		self.restedAt, self.restFrom = os.clock(), self.arm.CFrame:VectorToWorldSpace(self.sword.grip.LookVector)
	elseif way == "hip" then
		self.sword:weldTo(self.torso, HIP)
	else
		self.sword:weldTo(self.arm, if way == "planted" then PLANTED else nil)
	end
end

-- Turns the sword in the hand to point one way, whatever the arm does.
function Actor:point(along)
	self.along = along
end

-- Lets go of the sword. where(seconds since then) says where its handle is in the world.
-- Holding it again catches it.
function Actor:throw(where)
	self.way, self.along, self.flight, self.thrownAt = "thrown", nil, where, os.clock()
	self.sword:weldTo(self.root, self.root.CFrame:ToObjectSpace(where(0)))
end

-- Throws its limbs off the body; they come back by themselves.
function Actor:scatter(distance)
	self.animator:scatter(distance)
end

function Actor:handPosition()
	return self.arm.CFrame * FIST
end

-- Where the handle of the sword is, in the hand or not.
function Actor:swordPosition()
	return if self.flight then self.flight(os.clock() - self.thrownAt).Position else self:handPosition()
end

function Actor:hiltPosition()
	return self.torso.CFrame * HIP.Position
end

function Actor:swish(duration)
	self.sword:swish(duration)
end

-- What an action's travel adds to where the body stands.
local function travelled(travel, time, lift, room)
	local from, to, progress = travel[1], travel[1], 1
	for index, stop in travel do
		if time < stop[1] then
			from, to = travel[index - 1] or stop, stop
			local start = if from == stop then 0 else from[1]
			progress = (time - start) / (stop[1] - start)
			break
		end
		from, to, progress = stop, stop, 1
	end
	if to.ease then
		progress = R6Poses.eases[to.ease](progress)
	end
	local at, turn = from[2]:Lerp(to[2], progress), from[3]:Lerp(to[3], progress)
	return CFrame.new(at.X, at.Y * lift, if at.Z > 0 then at.Z * room else at.Z) * CFrame.fromEulerAnglesYXZ(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z))
end

function Actor:step(dt)
	local now = os.clock()
	local character = self.character
	if now > self.ends or not character.Parent or character:GetAttribute("Down") then
		self:destroy()
		return
	elseif now < self.frozenUntil then
		return
	end
	-- Follows the clock, not the frames, to stay in time with the camera and
	-- the server's cuts.
	local time = now - self.began
	self.animator:seek(time - math.min(dt, 1 / 20))
	self.animator:step(dt)
	if self.travel then
		self.root.CFrame = self.base * travelled(self.travel, time, self.lift, self.room)
	end
	if self.flight then
		self.sword:weldTo(self.root, self.root.CFrame:ToObjectSpace(self.flight(now - self.thrownAt)))
	elseif self.way == "shoulder" then
		local progress = R6Poses.eases.snap(math.clamp((now - self.restedAt) / 0.3, 0, 1))
		local rest = self.torso.CFrame:VectorToWorldSpace(OVER_SHOULDER)
		local along = self.restFrom:Lerp(rest, progress) + self.torso.CFrame.UpVector * math.sin(progress * math.pi) -- over the top, not through the body
		self.sword:weldTo(self.arm, self.arm.CFrame:ToObjectSpace(CFrame.lookAlong(self:handPosition(), along, self.torso.CFrame.LookVector)))
	elseif self.along then
		self.sword:weldTo(self.arm, self.arm.CFrame:ToObjectSpace(CFrame.lookAlong(self:handPosition(), self.along)))
	elseif self.way == "sliding" then
		local hand = self.torso.CFrame:PointToObjectSpace(self:handPosition())
		local out = math.clamp((HIP.Position - hand):Dot(HIP.LookVector), 0, LONGEST_SLIDE)
		self.sword:weldTo(self.torso, HIP * CFrame.new(0, 0, out))
	end
end

--[[
	Ends the act. The real body picks up the double's last pose, so nothing
	jumps when it comes back.
]]
function Actor:destroy(realAnimator)
	if not self.alive then
		return
	end
	self.alive = false
	active[self] = nil
	if realAnimator then
		realAnimator:copy(self.animator)
	end
	-- Roblox only hides your own body when you go into first person, not again
	-- every frame, so it has to be left hidden there.
	local rest = if self.isMine and View.firstPerson then 1 else 0
	for _, item in self.hidden do
		item.LocalTransparencyModifier = rest
	end
	for _, item in self.silenced do
		item.Enabled = true
	end
	self.model:Destroy()
end

local function step(dt)
	for actor in active do
		actor:step(dt)
	end
end

-- After Roblox's camera, which shows and hides the player's own body.
local function hide()
	local camera = Workspace.CurrentCamera.CFrame.Position
	for actor in active do
		for _, item in actor.hidden do
			item.LocalTransparencyModifier = 1
		end
		local distance = (actor.head.Position - camera).Magnitude
		local fade = 0
		if not actor.shown or (actor.isMine and distance < TOO_CLOSE) then
			fade = 1
		elseif actor.isMine and View.firstPerson and not Cinema.isPlaying() then
			fade = math.clamp((FADES.Max - distance) / (FADES.Max - FADES.Min), 0, 1)
		end
		if actor.fade ~= fade then
			actor.fade = fade
			for _, item in actor.parts do
				item.LocalTransparencyModifier = fade
			end
		end
	end
end

function Actor.start()
	RunService.PreSimulation:Connect(step)
	RunService:BindToRenderStep("ActorHide", Enum.RenderPriority.Camera.Value + 4, hide)
end

return Actor
