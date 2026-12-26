--[[
	Everything about worn gear that moves: cloth, spinning and pumping parts,
	pulsing light, and the effect of a full set.

	The server puts gear in a folder tagged WornGear. Copies of a body, such as an
	ultimate's stunt double, carry the tag along and so move in the same way.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ArmorStyles = require(game:GetService("ReplicatedStorage").Shared.ArmorStyles)
local Limbs = require(game:GetService("ReplicatedStorage").Shared.Limbs)
local Bodies = require(script.Parent.Bodies)
local Cinema = require(script.Parent.Cinema)
local Glow = require(script.Parent.Glow)
local Quality = require(script.Parent.Quality)
local View = require(script.Parent.View)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local WHITE = rgb(255, 255, 255)

local FAR = 90 -- studs at which nothing moves any more
local NEAR = 40 -- further than this, bodies take turns
local FASTEST = 90 -- studs a second; anything above is a teleport or a cut
local EPIC, RARE = 4, 3
local FIRE_SPEED = 42 -- how fast you go before the boosters light up
local ALLEY, LANTERN, RAILBREAKER = 1, 2, 3

-- Cloth: how much the wind lifts it, the most it may swing (degrees), how fast it
-- follows, and how much it ripples.
local CLOTH = {
	Cape = { drag = 0.05, most = 105, speed = 9, damping = 0.55, ripple = 3 },
	Scarf = { drag = 0.075, most = 125, speed = 8, damping = 0.42, ripple = 6 },
}

-- Legs push away any cloth that hangs behind them, or a stride would go right through it.
local HIP = vec(0, -1, 0) -- where legs turn, from the middle of the torso
local BEHIND = 0.9 -- how far a leg in armor reaches back from its middle
local BELOW = -0.6 -- cloth is only pushed from its first bone below this height
local FALL = 240 -- degrees a second at which it drops back

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/SquareParticle.png"

local GearFx = {}

local worn = {} -- [folder] = what moves on it
local frame = 0

-- Building ------------------------------------------------------------------------

local function emitter(limb, position, properties)
	local spot = create("Attachment", { Name = "GearSpot", Position = position }, limb)
	properties.Enabled = false
	return { spot = spot, emitter = create("ParticleEmitter", properties, spot), rate = properties.Rate }
end

local function motes(limb, position, color)
	return emitter(limb, position, {
		Texture = SPARK, Color = ColorSequence.new(color), LightEmission = 1, LightInfluence = 0, Brightness = 3,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.09), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.7, 1.4), Rate = 5, Speed = NumberRange.new(0.6, 1.8), SpreadAngle = Vector2.new(180, 180),
		Acceleration = vec(0, 2.2, 0), Rotation = NumberRange.new(0, 360), Shape = Enum.ParticleEmitterShape.Box,
	})
end

-- What wearing all four pieces of a set looks like.
local FULL_SET = {
	[ALLEY] = function(torso, color)
		return emitter(torso, vec(0, -1.6, 0.4), {
			Texture = SMOKE, Color = ColorSequence.new(rgb(34, 36, 42), color:Lerp(rgb(18, 19, 23), 0.85)), LightInfluence = 0.3,
			Size = NumberSequence.new(1.1, 3.2), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.72), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.8, 1.5), Rate = 14, Speed = NumberRange.new(0.5, 1.6), SpreadAngle = Vector2.new(180, 30),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-50, 50),
		})
	end,
	[LANTERN] = function(torso, color)
		return emitter(torso, vec(0, -0.6, 0.5), {
			Texture = SPARK, Color = ColorSequence.new(color:Lerp(WHITE, 0.5), color), LightEmission = 1, LightInfluence = 0, Brightness = 4,
			Size = NumberSequence.new(0.13, 0), Lifetime = NumberRange.new(0.9, 1.8), Rate = 16, Speed = NumberRange.new(1, 3.5),
			SpreadAngle = Vector2.new(70, 70), Acceleration = vec(0, 4, 0), Drag = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200),
		})
	end,
}

local function booster(leg, color)
	return emitter(leg, vec(0, -0.55, 0.95), {
		Texture = SPARK, Color = ColorSequence.new(WHITE, color), LightEmission = 1, LightInfluence = 0, Brightness = 5,
		Size = NumberSequence.new(0.5, 0), Transparency = NumberSequence.new(0.1, 0.8), Lifetime = NumberRange.new(0.1, 0.2), Rate = 70,
		Speed = NumberRange.new(9, 16), SpreadAngle = Vector2.new(12, 12), EmissionDirection = Enum.NormalId.Back, Rotation = NumberRange.new(0, 360),
	})
end

local function chainsOf(part, chains, torso)
	local style = CLOTH[string.match(part.Name, "_(%a+)$")]
	if not style then
		return
	end
	for _, first in part:GetChildren() do
		local bones, bone = {}, first
		while bone and bone:IsA("Bone") do
			table.insert(bones, bone)
			bone = bone:FindFirstChildOfClass("Bone")
		end
		if #bones > 1 then
			local chain = { bones = bones, style = style, back = 0, side = 0, backSpeed = 0, sideSpeed = 0, phase = #chains * 1.7, push = 0 }
			for index, item in bones do
				local at = torso.CFrame:PointToObjectSpace(item.WorldPosition)
				if at.Y < BELOW and index < #bones then
					chain.hip, chain.x = index, at.X
					chain.length = (bones[#bones].WorldPosition - item.WorldPosition).Magnitude
					break
				end
			end
			table.insert(chains, chain)
		end
	end
end

local function letGo(gear)
	for _, item in gear.emitters do
		item.spot:Destroy()
	end
end

-- Finds everything that moves. Done again if more of the gear arrives later.
local function build(folder, gear)
	letGo(gear)
	local body = folder.Parent
	local torso = body and Limbs.mount(body, "Torso")
	gear.isDirty, gear.torso = false, torso
	gear.chains, gear.turbines, gear.pistons, gear.lights, gear.emitters, gear.boosters = {}, {}, {}, {}, {}, {}
	if not torso then
		return
	end
	gear.body = body
	gear.legs = { { part = Limbs.mount(body, "Left Leg"), x = -0.5 }, { part = Limbs.mount(body, "Right Leg"), x = 0.5 } }
	gear.isMine = body == Players.LocalPlayer.Character
	gear.last = torso.CFrame
	local trim = ArmorStyles.trim(folder:GetAttribute("Element"))
	gear.trim = trim
	for _, part in folder:GetChildren() do
		local _, slot, _, kind = string.match(part.Name, "^(%a+)_(%a+)_(%a+)_(%a+)$")
		local joint = part:FindFirstChild("GearJoint")
		chainsOf(part, gear.chains, torso)
		if kind == "Turbine" then
			table.insert(gear.turbines, joint)
		elseif kind == "Piston" then
			table.insert(gear.pistons, joint)
		elseif part:GetAttribute("Glow") and (folder:GetAttribute(slot .. "Rarity") or 0) >= EPIC then
			table.insert(gear.lights, { part = part, color = part:GetAttribute("Glow") })
		end
	end
	local spots = { Hat = { "Head", vec(0, 0.5, 0.2) }, Body = { "Torso", vec(0, 0, 0.6) }, Gloves = { "Right Arm", vec(0, -0.8, 0) }, Legs = { "Left Leg", vec(0, -0.4, 0) } }
	for slot, spot in spots do
		local limb = Limbs.mount(body, spot[1])
		if limb and (folder:GetAttribute(slot .. "Rarity") or 0) >= EPIC then
			table.insert(gear.emitters, motes(limb, spot[2], trim))
		end
	end
	local full = folder:GetAttribute("FullSet")
	gear.full = full
	if full and FULL_SET[full] then
		table.insert(gear.emitters, FULL_SET[full](torso, trim))
	end
	if folder:GetAttribute("Legs") == RAILBREAKER and folder:GetAttribute("LegsRarity") >= RARE then
		for _, name in { "Left Leg", "Right Leg" } do
			local flame = booster(Limbs.mount(body, name), trim)
			flame.isBooster = true
			table.insert(gear.emitters, flame)
		end
	end
end

-- Moving --------------------------------------------------------------------------

-- How far back cloth has to hang from the hip, in degrees, for its end to stay behind
-- both legs. A leg on the other side of the body counts for less.
local function behindLegs(chain, gear, place)
	local from = place:PointToObjectSpace(chain.bones[chain.hip].TransformedWorldCFrame.Position) - HIP
	local most = 0
	for _, leg in gear.legs do
		if leg.part then
			local turn = place:ToObjectSpace(leg.part.CFrame)
			local down, back = -turn.UpVector, -turn.LookVector
			local missing = BEHIND - (from.Y * back.Y + from.Z * back.Z)
			local angle = math.atan2(down.Z, -down.Y) + math.asin(math.clamp(missing / chain.length, -1, 1))
			most = math.max(most, math.deg(angle) * math.clamp(1.7 - math.abs(chain.x - leg.x), 0, 1))
		end
	end
	return math.min(most, 110)
end

--[[
	Cloth hangs along gravity and is pushed the other way by the wind. Both are
	seen from the chest, so it also hangs right on a body that leans or spins.
]]
local function swing(chain, pull, dt, now, gust, legs)
	local style = chain.style
	local back = math.clamp(math.deg(math.atan2(pull.Z, math.max(-pull.Y, 0.05))), 3, style.most)
	local side = math.clamp(math.deg(math.atan2(pull.X, math.max(-pull.Y, 0.3))), -45, 45)
	local stiff = style.speed * style.speed
	chain.backSpeed += ((back - chain.back) * stiff - chain.backSpeed * 2 * style.damping * style.speed) * dt
	chain.sideSpeed += ((side - chain.side) * stiff - chain.sideSpeed * 2 * style.damping * style.speed) * dt
	chain.back = math.max(chain.back + chain.backSpeed * dt, 0)
	chain.side += chain.sideSpeed * dt

	local count = #chain.bones
	local ripple = style.ripple * (0.45 + gust * 2.2)
	local rest = 0.5 / (count - 1)
	if chain.hip then
		local hangs = chain.back * (0.5 + rest * (chain.hip - 1))
		chain.push = math.max(legs - hangs, chain.push - FALL * dt, 0)
	end
	for index, bone in chain.bones do
		-- Most of the bend is near the top; the end trails behind with a wave.
		local share = if index == 1 then 0.5 else rest
		local wave = math.sin(now * (2.2 + gust * 7) - index * 0.95 + chain.phase) * ripple * index / count
		local push = if index == chain.hip then chain.push else 0
		bone.Transform = CFrame.Angles(-math.rad(chain.back * share + wave + push), 0, -math.rad(chain.side * share + wave * 0.4))
	end
end

-- A small crooked bolt of electricity somewhere on the body.
local function arc(torso, color)
	local random = function(size)
		return (math.random() - 0.5) * size
	end
	local from = torso.CFrame * vec(random(3.4), random(4), random(1.8))
	local hot = color:Lerp(WHITE, 0.7) -- in a plain earthy color it would look like a stick
	for _ = 1, 5 do
		local to = from + vec(random(1), random(1), random(1))
		if (to - from).Magnitude > 0.1 then
			Glow.streak((from + to) / 2, to - from, (to - from).Magnitude, 0.025, 0, hot)
		end
		from = to
	end
end

local function move(gear, dt, now)
	local place = gear.torso.CFrame
	local travelled = (place.Position - gear.last.Position) / dt
	local turned = gear.last:ToObjectSpace(place)
	gear.last = place
	if travelled.Magnitude > FASTEST then
		travelled = if gear.isCut then Vector3.zero else travelled.Unit * FASTEST
		gear.isCut = true
	else
		gear.isCut = false
	end
	local speed = travelled.Magnitude
	local gust = math.min(speed / 60, 1)
	local spin = math.clamp(math.atan2(-turned.LookVector.X, -turned.LookVector.Z) / dt, -12, 12) -- turning left is positive

	for _, chain in gear.chains do
		local wind = place:VectorToObjectSpace(-travelled) * chain.style.drag
		swing(chain, place:VectorToObjectSpace(-Vector3.yAxis) + wind + vec(spin * 0.06, 0, 0), dt, now, gust, if chain.hip then behindLegs(chain, gear, place) else 0)
	end

	local animator = Bodies.of(gear.body)
	local action = animator and animator.actionName
	if action and action ~= gear.action then
		gear.kick, gear.rev = 1, 1
	end
	gear.action = action
	gear.kick = math.max((gear.kick or 0) - dt * 4.5, 0)
	gear.rev = math.max((gear.rev or 0) - dt * 0.9, 0)
	if #gear.turbines > 0 then
		gear.turn = ((gear.turn or 0) + dt * (4 + 26 * math.max(gear.rev, gust))) % (math.pi * 2)
		for _, joint in gear.turbines do
			joint.Transform = CFrame.Angles(0, 0, gear.turn)
		end
	end
	for _, joint in gear.pistons do -- the rods shoot out towards the fist, then slide back
		joint.Transform = CFrame.new(0, 0.12 - 0.34 * math.sin(gear.kick * math.pi / 2) ^ 2, 0)
	end
	return speed
end

local function setEmitters(gear, isShown, speed)
	for _, item in gear.emitters do
		local on = isShown and (not item.isBooster or speed > FIRE_SPEED)
		if item.isOn ~= on then
			item.isOn = on
			item.emitter.Enabled = on
			item.emitter.Rate = item.rate * Quality.now.particles
		end
	end
end

local function step(dt)
	dt = math.clamp(dt, 1 / 240, 1 / 20)
	frame += 1
	local now = os.clock()
	local eye = Workspace.CurrentCamera.CFrame.Position
	local isSimple = not Quality.now.cloth
	local pulse = 0.5 + 0.5 * math.sin(now * 3.2)
	local index = 0
	for folder, gear in worn do
		index += 1
		if gear.isDirty and now > gear.readyAt then
			build(folder, gear)
		end
		local torso = gear.torso
		if not torso or not torso.Parent then
			continue
		end
		local distance = (torso.Position - eye).Magnitude
		-- Your own gear cannot be seen in first person, and its sparks would be in the way.
		local isHidden = gear.isMine and View.firstPerson and not Cinema.isPlaying()
		local isShown = distance < FAR and not isHidden and not isSimple
		gear.waited += dt
		local every = if distance > NEAR then 3 else 1
		if isShown and (frame + index) % every == 0 then
			gear.speed = move(gear, gear.waited, now)
			gear.waited = 0
			if (frame + index) % 3 == 0 or every > 1 then
				for _, light in gear.lights do
					light.part.Color = light.color:Lerp(WHITE, 0.16 * pulse)
				end
			end
			if gear.full == RAILBREAKER and now > (gear.nextArc or 0) then
				gear.nextArc = now + 0.15 + math.random() * 0.7
				arc(torso, gear.trim)
			end
		elseif not isShown then
			gear.waited = 0
			gear.last = torso.CFrame
		end
		setEmitters(gear, isShown, gear.speed or 0)
	end
end

local function add(folder)
	local gear = { isDirty = true, readyAt = os.clock() + 0.05, waited = 0, emitters = {} }
	worn[folder] = gear
	local function changed()
		gear.isDirty, gear.readyAt = true, os.clock() + 0.1
	end
	gear.connections = { folder.ChildAdded:Connect(changed), folder:GetAttributeChangedSignal("Element"):Connect(changed) }
end

local function remove(folder)
	local gear = worn[folder]
	if gear then
		worn[folder] = nil
		for _, connection in gear.connections do
			connection:Disconnect()
		end
		letGo(gear)
	end
end

function GearFx.start()
	CollectionService:GetInstanceAddedSignal("WornGear"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("WornGear"):Connect(remove)
	for _, folder in CollectionService:GetTagged("WornGear") do
		add(folder)
	end
	RunService.PreSimulation:Connect(step)
end

return GearFx
