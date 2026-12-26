--[[
	Everything on a floor that does something: pads and lifts, drums that blow up, presses,
	the crane, the test engine. A device is an unseen part with the tag Gadgets.TAG that says
	what it is and where; client/GadgetFx draws it. This decides who gets hurt.

	The numbers are in shared/Gadgets.
]]

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Gadgets = require(ReplicatedStorage.Shared.Gadgets)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Broadcast = require(script.Parent.Broadcast)
local Characters = require(script.Parent.Characters)
local Fixtures = require(script.Parent.Fixtures)
local Guard = require(script.Parent.Guard)
local Hits = require(script.Parent.Hits)
local Mobs = require(script.Parent.Mobs)
local Safe = require(script.Parent.Safe)
local Structure = require(script.Parent.Structure)

local at, vec, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local METAL, NEON = Enum.Material.Metal, Enum.Material.Neon
local FLAT, UP = vec(1, 0, 1), Vector3.yAxis
local FEET = 3 -- from the middle of a body down to its soles
local SPARED = 0.9 -- seconds after the floor hurt a player before it does so again

local Devices = {}

local spared = setmetatable({}, { __mode = "k" }) -- [player] = until when

local function clock()
	return Workspace:GetServerTimeNow()
end

-- Hurting ------------------------------------------------------------------------------

-- Whoever hit an enemy last, or else whoever it was after: they lured it there.
local function rivalOf(mob)
	local best, latest
	for player, work in mob.attackers do
		if player.Parent and (not latest or work.at > latest) then
			best, latest = player, work.at
		end
	end
	return best or (if mob.target and mob.target.Parent then mob.target else nil)
end

local function hit(floor, mob, power, knock, by, how)
	how = how or { heavy = true }
	how.isPlain = true
	local damage = Levels.power(floor.info.level) * power * (if mob.boss then Gadgets.BOSS_SHARE else 1)
	Mobs.hurt(mob, damage, knock, if by and by.Parent then by else rivalOf(mob), how)
end

-- share is how much of their health it takes. Returns false if they were spared.
local function hurtPlayer(target, share, knock)
	if os.clock() < (spared[target.player] or 0) then
		return false
	end
	spared[target.player] = os.clock() + SPARED
	local _, humanoid = Characters.rootOf(target.player)
	return humanoid ~= nil and Characters.hurt(target.player, humanoid.MaxHealth * share, knock)
end

local function playersOn(floor)
	return Hits.playersIn(floor.number, Characters.rootOf)
end

-- Enemies of a floor that are inside(offset, mob), measured from the device.
local function eachMob(device, isInside, act)
	for _, mob in table.clone(Mobs.all) do
		if mob.area == device.floor.number and not mob.gone and isInside(device.frame:PointToObjectSpace(mob.root.Position), mob) then
			act(mob)
		end
	end
end

local function eachPlayer(device, isInside, act)
	for _, target in playersOn(device.floor) do
		if isInside(device.frame:PointToObjectSpace(target.root.Position)) then
			act(target)
		end
	end
end

local function awayFrom(position, from)
	local offset = (position - from) * FLAT
	return if offset.Magnitude > 0.5 then offset.Unit else Vector3.xAxis
end

-- What each kind does ------------------------------------------------------------------

local kinds = {}

-- How long ago a device was switched on, or nil if it is resting.
local function since(device)
	local from = device.part:GetAttribute("At")
	return from and clock() - from
end

-- Runs act() every so often while a device that was switched on is at work.
local function pulseWhileOn(device, info, act)
	local time = since(device)
	if not time then
		return
	elseif time > info.starts + info.lasts then
		device.part:SetAttribute("At", nil)
	elseif time > info.starts and os.clock() >= (device.nextAt or 0) then
		device.nextAt = os.clock() + (info.every or 0)
		act(time - info.starts)
	end
end

-- The load falls where the trolley was, lies there, and is pulled up again.
function kinds.Crane(device)
	local info, time = Gadgets.Crane, since(device)
	if not time then
		device.hasLanded = false
		return
	end
	if time >= info.falls and not device.hasLanded then
		device.hasLanded = true
		local ground = Gadgets.trolley(device.part, clock()) - UP * info.high
		for _, near in Mobs.near(ground + UP * FEET, info.radius) do
			hit(device.floor, near.mob, info.power * (1 - 0.4 * math.max(near.distance, 0) / info.radius), (awayFrom(near.mob.root.Position, ground) + UP * 0.5) * info.knock, device.by)
		end
		for _, target in playersOn(device.floor) do
			if (target.root.Position - ground).Magnitude < info.radius * 0.7 then
				hurtPlayer(target, 0.2, (awayFrom(target.root.Position, ground) + UP * 0.6) * info.knock)
			end
		end
		Structure.strike(device.part, ground + UP * 4, -UP, Levels.power(device.floor.info.level) * 12, info.radius, if device.by and device.by.Parent then device.by else nil)
		Broadcast.area(device.floor.number, "gadget", "load", ground, info.radius)
	end
	local total = info.falls + info.stays + info.rises
	if time >= total then
		device.part:SetAttribute("Shift", device.part:GetAttribute("Shift") + total)
		device.part:SetAttribute("At", nil)
	end
end

-- A lane of fire in front of the engine.
function kinds.Jet(device)
	local info = Gadgets.Jet
	pulseWhileOn(device, info, function()
		local function isInside(offset)
			return offset.Z < 4 and offset.Z > -info.long and math.abs(offset.X) < info.wide / 2 + 1 and math.abs(offset.Y) < info.wide / 2 + 3
		end
		local look = device.frame.LookVector
		eachMob(device, isInside, function(mob)
			hit(device.floor, mob, info.power, (look + UP * 0.2) * info.knock, device.by, { heavy = true, piercing = true })
		end)
		eachPlayer(device, isInside, function(target)
			hurtPlayer(target, info.hurts * 3, (look + UP * 0.4) * info.knock)
		end)
	end)
end

-- Metal that is poured out over a round patch of ground.
function kinds.Pour(device)
	local info, radius = Gadgets.Pour, device.part:GetAttribute("Radius")
	pulseWhileOn(device, info, function()
		local function isInside(offset)
			return (offset * FLAT).Magnitude < radius + 1.5 and offset.Y > -4 and offset.Y < 12
		end
		eachMob(device, isInside, function(mob)
			hit(device.floor, mob, info.power, nil, device.by, { heavy = true, piercing = true })
		end)
		eachPlayer(device, isInside, function(target)
			hurtPlayer(target, info.hurts * 2, (awayFrom(target.root.Position, device.frame.Position) + UP * 0.7) * 34)
		end)
	end)
end

-- Drags an enemy along for a while. They walk off a single shove right away.
local function drag(mob, velocity, seconds)
	if mob.root:FindFirstChild("Wind") then
		return
	end
	local force = Instance.new("LinearVelocity")
	force.Name = "Wind"
	force.Attachment0 = mob.root:FindFirstChildWhichIsA("Attachment") or Instance.new("Attachment", mob.root)
	force.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	force.PrimaryTangentAxis, force.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
	force.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	force.ForceLimitsEnabled = false
	force.Parent = mob.root
	Debris:AddItem(force, seconds)
end

-- The bay is opened to the wind, which drags everything light with it.
function kinds.Vent(device)
	local info, half = Gadgets.Vent, device.part:GetAttribute("Size") / 2
	pulseWhileOn(device, info, function(time)
		eachMob(device, function(offset)
			return math.abs(offset.X) < half.X and math.abs(offset.Y) < half.Y and math.abs(offset.Z) < half.Z
		end, function(mob)
			if not mob.boss and not mob.kind.steady then
				mob.blownBy = device.by
				mob.options.stays = nil
				Mobs.stagger(mob, 0.5)
				drag(mob, device.frame.LookVector * info.speed, info.lasts - time)
			end
		end)
	end)
end

-- The open side of a hangar: enemies that go over it are gone, unless they are bosses.
function kinds.Edge(device)
	eachMob(device, function(offset)
		return offset.Z < 0
	end, function(mob)
		if mob.boss then
			Mobs.bringHome(mob)
			return
		end
		local by = mob.blownBy or rivalOf(mob)
		Mobs.hurt(mob, mob.humanoid.MaxHealth * 3, device.frame.LookVector * 60 + UP * 8, if by and by.Parent then by else nil, { isBurn = true })
	end)
end

function kinds.Press(device)
	local info = Gadgets.Press
	local _, left = Gadgets.press(clock(), device.part:GetAttribute("Offset"))
	local hasLanded = left <= 0 and (device.left or 0) > 0
	device.left = left
	if not hasLanded then
		return
	end
	local half = device.part:GetAttribute("Size") / 2
	local function under(margin)
		return function(offset)
			return math.abs(offset.X) < half.X + margin and math.abs(offset.Z) < half.Z + margin and offset.Y > -2 and offset.Y < info.high
		end
	end
	eachMob(device, under(1), function(mob)
		hit(device.floor, mob, info.power, (awayFrom(mob.root.Position, device.frame.Position) + UP * 0.3) * 30)
	end)
	eachPlayer(device, under(-0.8), function(target)
		hurtPlayer(target, info.hurts, (awayFrom(target.root.Position, device.frame.Position) + UP * 0.5) * 56)
	end)
end

-- A wave along the ground that can be jumped over. It hurts whoever it passes.
function kinds.Pulse(device)
	local info, inner, outer = Gadgets.Pulse, device.part:GetAttribute("Inner"), device.part:GetAttribute("Outer")
	local radius = Gadgets.pulse(clock(), inner, outer)
	local last = device.radius
	device.radius = radius
	if not radius or not last or last > radius then
		return
	end
	local function isPassed(offset, mob)
		local away = (offset * FLAT).Magnitude
		local feet = offset.Y - FEET * (if mob then mob.scale else 1)
		return away > last - 0.6 and away <= radius and feet < info.low and feet > -5
	end
	eachMob(device, isPassed, function(mob)
		hit(device.floor, mob, info.power, nil, nil, { stun = info.stun })
	end)
	eachPlayer(device, isPassed, function(target)
		hurtPlayer(target, info.hurts, (awayFrom(target.root.Position, device.frame.Position) + UP * 0.6) * info.knock)
	end)
end

-- Molten metal: players are thrown back to solid ground, enemies do not last long.
function kinds.Lava(device)
	local info, floor = Gadgets.Lava, device.floor
	for _, target in playersOn(floor) do
		if target.root.Position.Y - FEET < device.frame.Y + 1.2 then
			if hurtPlayer(target, info.hurts, Vector3.zero) then
				local spot = floor.landing(target.root.Position)
				Guard.expect(target.player, info.high + (spot - target.root.Position).Magnitude)
				Broadcast.to(target.player, "thrown", target.root.Position, spot, info.high)
			end
			Broadcast.area(floor.number, "gadget", "splash", target.root.Position - UP * FEET)
		end
	end
	eachMob(device, function(offset, mob)
		return offset.Y - FEET * mob.scale < 1.2 and os.clock() >= (mob.sinksAt or 0)
	end, function(mob)
		mob.sinksAt = os.clock() + 0.4
		Broadcast.area(floor.number, "gadget", "splash", mob.root.Position - UP * FEET * mob.scale)
		if mob.boss then
			Mobs.bringHome(mob)
			return
		end
		Mobs.hurt(mob, mob.humanoid.MaxHealth * 0.4, nil, rivalOf(mob), { isBurn = true })
		if not mob.gone then
			Mobs.stagger(mob, 0.5)
		end
	end)
end

-- Setting them up -----------------------------------------------------------------------

--[[
	Puts a device on a floor. place is measured like everything in the kit, and attributes
	are what its screen side and its step need to know. Returns the device.
]]
function Devices.add(floor, kit, kind, place, attributes)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame, part.Transparency = kind, Vector3.one, at(kit.origin) * place, 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	for name, value in attributes or {} do
		part:SetAttribute(name, value)
	end
	CollectionService:AddTag(part, Gadgets.TAG)
	part.Parent = floor.folder
	local device = { kind = kind, part = part, frame = part.CFrame, floor = floor }
	table.insert(floor.devices, device)
	return device
end

-- What says on screen how long something still needs, and the prompt that starts it.
local function onPrompt(part, action, object, waits, act)
	local prompt
	prompt = Fixtures.prompt(part, action, object, function(player)
		if not prompt.Enabled or not Characters.rootOf(player) then
			return
		end
		prompt.Enabled = false
		part:SetAttribute("ReadyAt", clock() + waits)
		task.delay(waits, function()
			prompt.Enabled = true
		end)
		act(player)
	end)
	return prompt
end

--[[
	A desk with a lever that switches devices on. They all have to be of the same kind.
]]
function Devices.console(floor, kit, devices, place, action, object)
	kit.solid(vec(4.4, 1, 3.2), place * at(0, 0.5, 0), kit.darker)
	kit.solid(vec(2.8, 2.6, 1.8), place * at(0, 2.2, -0.2), kit.dark, METAL)
	kit.trim("block", vec(4, 0.4, 2.6), place * at(0, 3.8, 0.1) * CFrame.Angles(math.rad(26), 0, 0), kit.darker, METAL)
	local screen = kit.trim("block", vec(3.4, 0.16, 1.9), place * at(0, 4.06, 0.2) * CFrame.Angles(math.rad(26), 0, 0), rgb(134, 214, 150), NEON)
	screen.Name = "Console" -- client/GadgetFx turns it red while it rests
	CollectionService:AddTag(screen, Gadgets.TAG)
	for side = -1, 1, 2 do
		kit.trim("block", vec(0.4, 4.6, 0.4), place * at(side * 2.1, 3, -0.9), kit.darker, METAL)
	end
	local info = Gadgets[devices[1].kind]
	onPrompt(screen, action, object, info.waits, function(player)
		for _, device in devices do
			device.by, device.nextAt = player, 0
			device.part:SetAttribute("At", clock())
		end
	end)
end

-- A drum of fuel. Any hit sets it off, and so does another drum going up next to it.
function Devices.drum(floor, kit, x, z)
	local info = Gadgets.Drum
	local drum = kit.drum(x, 2.6, z, 4, 5.2, rgb(150, 62, 44), METAL, true)
	drum.Name = "FuelDrum"
	drum:SetAttribute("HitPoints", 1)
	drum:SetAttribute("Armor", 0)
	for _, y in { 0.5, 2.6, 4.7 } do
		kit.drum(x, y, z, 4.3, 0.4, kit.darker, METAL).Parent = drum
	end
	kit.drum(x, 3.7, z, 4.12, 0.9, rgb(226, 178, 74), METAL).Parent = drum
	local position, folder = drum.Position, drum.Parent

	local function blowUp(player)
		drum.Parent = nil
		Broadcast.area(floor.number, "gadget", "blast", position, info.radius)
		for _, near in Mobs.near(position, info.radius) do
			hit(floor, near.mob, info.power * (1 - 0.5 * math.max(near.distance, 0) / info.radius), (awayFrom(near.mob.root.Position, position) + UP * 0.5) * info.knock, player)
		end
		task.delay(0.14, function() -- then what stands around it, with the next drum
			if folder:IsDescendantOf(Workspace) then
				Structure.strike(folder, position, UP, Levels.power(floor.info.level) * 7, info.radius * 0.75, if player and player.Parent then player else nil)
			end
		end)
	end
	local function arm()
		Structure.onBreak(drum, function(player)
			blowUp(player)
			task.delay(info.again, function()
				if folder:IsDescendantOf(Workspace) then
					drum.Parent = folder
					arm()
				end
			end)
		end)
	end
	arm()
end

-- A coil that can be overloaded, and strikes everything around it.
function Devices.pylon(floor, kit, x, z)
	local info, glow = Gadgets.Pylon, kit.glowColor
	kit.drum(x, 0.6, z, 9, 1.2, kit.darker, METAL, true)
	kit.solid(vec(3, 9, 3), at(x, 5.6, z), kit.dark, METAL)
	for step = 1, 3 do
		kit.drum(x, 2.6 + step * 2.2, z, 6.4 - step, 0.7, glow, NEON)
	end
	local device = Devices.add(floor, kit, "Pylon", at(x, 12.4, z))
	local desk = kit.holder(vec(x, 4, z))
	onPrompt(desk, "Overload the coil", "Coil", info.again, function(player)
		device.part:SetAttribute("ReadyAt", clock() + info.again)
		local from, struck = device.frame.Position, {}
		for _, near in Mobs.near(from - UP * 8, info.reach) do
			if #struck < info.most then
				table.insert(struck, near.mob.root.Position)
				hit(floor, near.mob, info.power, (awayFrom(near.mob.root.Position, from) + UP * 0.2) * 20, player, { heavy = true, stun = info.stun })
			end
		end
		Broadcast.area(floor.number, "gadget", "arc", from, struck)
	end)
end

-- Throws whoever steps on it to another place. Their own screen does the throwing.
function Devices.pad(floor, kit, from, to, high)
	local steel = rgb(92, 99, 109)
	local turn = CFrame.lookAt(Vector3.zero, (to - from) * FLAT).Rotation
	kit.drum(from.X, from.Y + 0.15, from.Z, 10, 0.4, kit.darker, METAL)
	kit.drum(from.X, from.Y + 0.24, from.Z, 8, 0.4, steel, Enum.Material.DiamondPlate)
	for index = 0, 2 do -- arrows that point the way
		for side = -1, 1, 2 do
			kit.trim("block", vec(2.4, 0.1, 0.5), at(from) * turn * at(side * 0.9, 0.48, 1.5 - index * 1.4) * CFrame.Angles(0, side * math.rad(-32), 0), kit.glowColor, NEON)
		end
	end
	Devices.add(floor, kit, "Pad", at(from), { To = kit.origin + to, High = high })
end

--[[
	A shaft of light that carries players up by top studs, and then throws them to a spot.
	Their own screen does that too. Returns what switches it on.
]]
function Devices.lift(floor, kit, from, top, to)
	local radius = Gadgets.Lift.radius
	kit.drum(from.X, from.Y + 0.1, from.Z, radius * 2 + 3, 0.5, kit.darker, METAL)
	kit.drum(from.X, from.Y + 0.2, from.Z, radius * 2, 0.5, rgb(92, 99, 109), Enum.Material.DiamondPlate)
	local device = Devices.add(floor, kit, "Lift", at(from), { Top = top, To = kit.origin + to, High = Gadgets.Lift.high })
	return function()
		device.part:SetAttribute("On", true)
	end
end

-- A player says a pad is throwing them, or a lift that they are at the top of.
function Devices.launched(player, part)
	local root = Characters.rootOf(player)
	if not root or typeof(part) ~= "Instance" or not part:IsA("BasePart") or not CollectionService:HasTag(part, Gadgets.TAG) then
		return
	end
	local to, isLift = part:GetAttribute("To"), part.Name == "Lift"
	if not to or isLift and not part:GetAttribute("On") then
		return
	end
	local from = part.Position + UP * (if isLift then part:GetAttribute("Top") else 0)
	if (root.Position - from).Magnitude < Gadgets.Pad.radius + 14 then
		Guard.expect(player, part:GetAttribute("High") + (to - from).Magnitude)
	end
end

function Devices.step(floor)
	for _, device in floor.devices do
		local step = kinds[device.kind]
		if step then
			Safe.call("Device " .. device.kind, step, device)
		end
	end
end

return Devices
