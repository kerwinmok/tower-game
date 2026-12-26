--[[
	Everything that is no longer attached to the ground.

	A body is one moving object: a building top, or a single loose chunk after a
	crash. A top starts as many chunks linked together, and every crash breaks
	some of the links near the point of impact.
]]

local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config).Collapse
local CutPlane = require(ReplicatedStorage.Shared.CutPlane)
local Broadcast = require(script.Parent.Broadcast)
local Safe = require(script.Parent.Safe)

local SEAM_SURFACE = PhysicalProperties.new(2.4, Config.SeamFriction, 0.05, 100, 1)
local GRAVITY = Vector3.new(0, -Workspace.Gravity, 0)

--[[
	A top sliding off its stump touches only an invisible ramp along the cut, not
	the stump itself. Blocks that were neighbours before the cut still share an
	edge, and the physics engine treats those edges as steps and jams on them.
]]
local RAMP_GROUP, TOP_GROUP, STUMP_GROUP = "SeamRamp", "BuildingTop", "Stump"
for _, group in { RAMP_GROUP, TOP_GROUP, STUMP_GROUP } do
	PhysicsService:RegisterCollisionGroup(group)
end
PhysicsService:CollisionGroupSetCollidable(TOP_GROUP, STUMP_GROUP, false)
for _, group in PhysicsService:GetRegisteredCollisionGroups() do
	PhysicsService:CollisionGroupSetCollidable(RAMP_GROUP, group.name, group.name == TOP_GROUP)
end

local Collapse = {}

local bodies = {} -- oldest first
local bodyOfModel = {}
local random = Random.new()

local debrisFolder = Instance.new("Folder")
debrisFolder.Name = "Debris"
debrisFolder.Parent = Workspace

local function newBody(building, cuttable)
	local model = Instance.new("Model")
	model.Name = if cuttable then "Falling" else "Rubble"
	model:SetAttribute("Cuttable", cuttable)
	model:SetAttribute("Toughness", building.scale)
	local body = {
		model = model,
		building = building,
		cuttable = cuttable,
		chunks = {},
		born = os.clock(),
		busy = false,
	}
	table.insert(bodies, body)
	bodyOfModel[model] = body
	return body
end

-- The top is clear of its stump, so it goes back to hitting everything.
local function removeRamp(body)
	if body.ramp then
		body.ramp:Destroy()
		body.ramp = nil
		for _, part in Collapse.partsOf(body) do
			part.CollisionGroup = "Default"
		end
	end
end

local function forget(body)
	removeRamp(body)
	bodyOfModel[body.model] = nil
	local index = table.find(bodies, body)
	if index then
		table.remove(bodies, index)
	end
end

local function weld(partA, partB)
	local constraint = Instance.new("WeldConstraint")
	constraint.Part0 = partA
	constraint.Part1 = partB
	constraint.Parent = partB
	return constraint
end

-- Joins a body's chunks into a star around the heaviest one.
local function link(body)
	local heaviest
	for _, chunk in body.chunks do
		if chunk.link then
			chunk.link:Destroy()
			chunk.link = nil
		end
		if not heaviest or chunk.mass > heaviest.mass then
			heaviest = chunk
		end
	end
	body.root = heaviest.root
	for _, chunk in body.chunks do
		if chunk ~= heaviest then
			chunk.link = weld(heaviest.root, chunk.root)
		end
	end
end

local function chunksFrom(parts)
	local byId, chunks = {}, {}
	for _, part in parts do
		for _, child in part:GetChildren() do
			if child:IsA("WeldConstraint") then
				child:Destroy()
			end
		end
		local id = part:GetAttribute("Chunk") or 0
		local chunk = byId[id]
		if not chunk then
			chunk = { parts = {}, mass = 0 }
			byId[id] = chunk
			table.insert(chunks, chunk)
		end
		table.insert(chunk.parts, part)
		chunk.mass += part.Mass
		if not chunk.root or part.Mass > chunk.root.Mass then
			chunk.root = part
		end
	end
	for _, chunk in chunks do
		for _, part in chunk.parts do
			if part ~= chunk.root then
				weld(chunk.root, part)
			end
		end
	end
	return chunks
end

function Collapse.bodyOf(part)
	return bodyOfModel[part:FindFirstAncestorOfClass("Model")]
end

function Collapse.chunkOf(body, part)
	for _, chunk in body.chunks do
		if table.find(chunk.parts, part) then
			return chunk
		end
	end
	return nil
end

function Collapse.partsOf(body)
	local parts = {}
	for _, chunk in body.chunks do
		for _, part in chunk.parts do
			if part.Parent then
				table.insert(parts, part)
			end
		end
	end
	return parts
end

local function fade(body)
	forget(body)
	Broadcast.at(body.building.cframe.Position, "fade", body.model)
	task.delay(Config.FadeTime, function()
		body.model:Destroy()
	end)
end

local function trim()
	local total = 0
	for _, body in bodies do
		total += #body.chunks
	end
	while total > Config.MaxLoosePieces and #bodies > 1 do
		total -= #bodies[1].chunks
		fade(bodies[1])
	end
end

-- Stops a body in mid-air so it can be cut again.
function Collapse.freeze(body)
	body.busy = true
	body.velocity = body.root.AssemblyLinearVelocity
	body.spin = body.root.AssemblyAngularVelocity
	for _, part in Collapse.partsOf(body) do
		part.Anchored = true
	end
end

function Collapse.discard(body)
	forget(body)
	body.model:Destroy()
end

-- Collects anchored parts into a body that will fall once it is released.
function Collapse.prepare(building, parts)
	local body = newBody(building, true)
	body.busy = true
	-- The model goes in first. Parts that leave the world, even for a moment, vanish from
	-- the players' screens until they are sent again.
	body.model.Parent = debrisFolder
	for _, part in parts do
		part.Parent = body.model
	end
	body.chunks = chunksFrom(parts)
	link(body)
	return body
end

local function buildRamp(building, seam)
	local middle = building.cframe * CFrame.new(0, building.size.Y / 2, 0)
	local outline = CutPlane.outline(middle, building.size, seam.point, seam.normal)
	if #outline == 0 then
		return nil
	end
	local downhill = CutPlane.downhill(seam.normal)
	local across = seam.normal:Cross(downhill).Unit
	local frame = CFrame.fromMatrix(seam.point, across, seam.normal)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, corner in outline do
		local offset = frame:PointToObjectSpace(corner)
		low, high = low:Min(offset), high:Max(offset)
	end

	local ramp = Instance.new("Part")
	ramp.Name = "SeamRamp"
	ramp.Size = Vector3.new(high.X - low.X, 1, high.Z - low.Z)
	ramp.CFrame = frame * CFrame.new((low.X + high.X) / 2, -0.52, (low.Z + high.Z) / 2)
	ramp.Anchored = true
	ramp.Transparency = 1
	ramp.CanQuery = false
	ramp.CanTouch = false
	ramp.CollisionGroup = RAMP_GROUP
	ramp.CustomPhysicalProperties = SEAM_SURFACE
	ramp.Parent = debrisFolder
	return ramp
end

-- seam (point and normal) is set for a top resting on its stump, and nil for
-- anything cut in mid-air, which just keeps the speed it had.
function Collapse.release(body, seam, velocity, spin)
	local size, cframe = body.building.size, body.building.cframe
	local downhill = seam and CutPlane.downhill(seam.normal)
	if not body.model.Parent then
		return
	end
	local parts = Collapse.partsOf(body)
	for _, part in parts do
		if part:GetAttribute("Seam") then
			part.CustomPhysicalProperties = SEAM_SURFACE
		end
	end
	if seam then
		body.ramp = buildRamp(body.building, seam)
	end
	if body.ramp then
		for _, part in parts do
			part.CollisionGroup = TOP_GROUP
		end
		for _, part in body.building.parts do
			part.CollisionGroup = STUMP_GROUP
		end
	end
	for _, part in parts do
		part.Anchored = false
	end
	body.root:SetNetworkOwner(nil)
	body.root.AssemblyLinearVelocity = velocity or downhill * Config.NudgeSpeed
	body.root.AssemblyAngularVelocity = spin or Vector3.zero

	body.busy = false
	body.falling = true
	body.born = os.clock()
	body.downhill = downhill
	body.start = body.root.AssemblyCenterOfMass
	body.quietSince = nil
	-- Until its middle passes the stump's edge, a top slides but cannot break.
	body.onStump = downhill ~= nil
	body.seam = seam
	body.clearance = if downhill
		then 0.55 * (math.abs(cframe.RightVector:Dot(downhill)) * size.X + math.abs(cframe.LookVector:Dot(downhill)) * size.Z)
		else 0
	body.lastVelocity = body.root.AssemblyLinearVelocity
	body.lastImpact = 0
	body.nextNudge = os.clock() + 0.9
	trim()
end

local function shatterGlass(chunk, area)
	local kept = {}
	for _, part in chunk.parts do
		if part.Name == "Glass" and part ~= chunk.root then
			Broadcast.at(part.Position, "glass", part.ExtentsCFrame, part.ExtentsSize)
			part:Destroy()
		else
			table.insert(kept, part)
		end
	end
	chunk.parts = kept
end

local function restoreGrip(chunk)
	for _, part in chunk.parts do
		if part:GetAttribute("Seam") then
			part:SetAttribute("Seam", nil)
			part.CustomPhysicalProperties = nil
		end
	end
end

-- Turns the chosen chunks into loose bodies of their own.
local function breakOff(body, isBroken, scatter)
	local kept, broken = {}, {}
	for _, chunk in body.chunks do
		table.insert(if isBroken(chunk) then broken else kept, chunk)
	end
	if #broken == 0 then
		return
	end
	if #kept <= 2 then -- a couple of leftovers look better loose
		table.move(kept, 1, #kept, #broken + 1, broken)
		kept = {}
	end

	for _, chunk in broken do
		if chunk.link then
			chunk.link:Destroy()
			chunk.link = nil
		end
	end
	body.chunks = kept
	if #kept > 0 then
		link(body)
		body.root:SetNetworkOwner(nil)
	else
		forget(body)
	end

	for _, chunk in broken do
		shatterGlass(chunk, body.building.area)
		local loose = newBody(body.building, false)
		loose.chunks = { chunk }
		loose.root = chunk.root
		loose.model.Parent = debrisFolder
		for _, part in chunk.parts do
			part.Parent = loose.model
		end
		chunk.root:SetNetworkOwner(nil)
		chunk.root.AssemblyLinearVelocity += Vector3.new(
			random:NextNumber(-1, 1), random:NextNumber(0, 0.8), random:NextNumber(-1, 1)
		) * scatter
		chunk.root.AssemblyAngularVelocity += random:NextUnitVector() * scatter * 0.12
	end
	if #kept == 0 then
		body.model:Destroy()
	end
	trim()
end

local function bottomOf(part)
	local cframe, half = part.ExtentsCFrame, part.ExtentsSize / 2
	return cframe.Y
		- math.abs(cframe.RightVector.Y) * half.X
		- math.abs(cframe.UpVector.Y) * half.Y
		- math.abs(cframe.LookVector.Y) * half.Z
end

-- Breaks one chunk to dust, leaving the rest of the body as it is.
function Collapse.shatter(body, chunk)
	if #body.chunks > 1 then
		breakOff(body, function(other)
			return other == chunk
		end, 3)
		body = bodyOfModel[chunk.root.Parent]
	end
	if body then
		Collapse.discard(body)
	end
end

-- Set by the enemy code: called with the place, speed and size of each crash.
Collapse.onCrash = nil

local function crash(body, change)
	body.lastImpact = os.clock()
	if Collapse.onCrash then
		task.spawn(Collapse.onCrash, body, change)
	end
	removeRamp(body)

	local lowest, contact = math.huge, body.root.Position
	for _, chunk in body.chunks do
		chunk.bottom = math.huge
		for _, part in chunk.parts do
			local bottom = bottomOf(part)
			chunk.bottom = math.min(chunk.bottom, bottom)
			if bottom < lowest then
				lowest = bottom
				contact = Vector3.new(part.ExtentsCFrame.X, bottom, part.ExtentsCFrame.Z)
			end
		end
		restoreGrip(chunk)
	end

	Broadcast.at(body.building.cframe.Position, "crash", contact, change, body.root.AssemblyMass)

	local limit = lowest + 3 + change * Config.BreakPerSpeed
	breakOff(body, function(chunk)
		return chunk.bottom < limit
	end, change * 0.35)
end

local function stepFalling(body, now, dt)
	local velocity = body.root.AssemblyLinearVelocity
	local change = (velocity - body.lastVelocity - GRAVITY * dt).Magnitude
	body.lastVelocity = velocity

	if body.onStump then
		local travelled = (body.root.AssemblyCenterOfMass - body.start):Dot(body.downhill)
		if travelled > body.clearance or now - body.born > 6 then
			body.onStump = false
			task.delay(2, removeRamp, body)
		elseif now > body.nextNudge then
			-- Snagged tops get a shove, so nothing is left balancing.
			body.nextNudge = now + 0.35
			local missing = 12 - velocity:Dot(body.downhill)
			if missing > 0 then
				body.root.AssemblyLinearVelocity += body.downhill * missing + Vector3.yAxis * 4
				body.lastVelocity = body.root.AssemblyLinearVelocity
			end
		end
		return
	end

	if change > Config.ImpactThreshold and now - body.lastImpact > 0.12 and now - body.born > 0.1 then
		crash(body, change)
		return
	end

	if velocity.Magnitude > 1.5 then
		body.quietSince = nil
	elseif not body.quietSince then
		body.quietSince = now
	elseif now - body.quietSince > 2 then
		body.falling = false
		body.born = now -- its time on the ground starts now
	end
end

-- Meteor Slam: breaks up settled wreckage nearby and throws it outward.
function Collapse.shockwave(position, radius, speed)
	local function reach(chunk)
		return (chunk.root.ExtentsCFrame.Position - position).Magnitude
	end
	for _, body in table.clone(bodies) do
		if #body.chunks > 1 and not body.busy and bodyOfModel[body.model] then
			breakOff(body, function(chunk)
				return reach(chunk) < radius
			end, 6)
		end
	end
	local thrown = 0
	for _, body in bodies do
		local distance = reach(body.chunks[1])
		if #body.chunks == 1 and not body.busy and distance < radius then
			local away = (body.root.ExtentsCFrame.Position - position) * Vector3.new(1, 0, 1)
			away = if away.Magnitude > 0.5 then away.Unit else random:NextUnitVector() * Vector3.new(1, 0, 1)
			local strength = speed * (1 - 0.65 * distance / radius)
			body.root.AssemblyLinearVelocity += (away + Vector3.yAxis * 0.9).Unit * strength
			body.root.AssemblyAngularVelocity += random:NextUnitVector() * 5
			thrown += 1
		end
	end
	return thrown
end

function Collapse.push(body, velocity)
	body.root.AssemblyLinearVelocity += velocity
	body.root.AssemblyAngularVelocity += random:NextUnitVector() * 4
end

-- Removes everything that came from one building at once.
function Collapse.discardAll(building)
	for _, body in table.clone(bodies) do
		if body.building == building then
			Collapse.discard(body)
		end
	end
end

-- Clears a plot before its building comes back.
function Collapse.clear(building, volumeCFrame, volumeSize)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { debrisFolder }
	local blocking = {}
	for _, part in Workspace:GetPartBoundsInBox(volumeCFrame, volumeSize, params) do
		local body = Collapse.bodyOf(part)
		if body then
			blocking[body] = true
		end
	end
	for _, body in table.clone(bodies) do
		if body.building == building or blocking[body] then
			fade(body)
		end
	end
end

function Collapse.looseCount()
	local total = 0
	for _, body in bodies do
		total += #body.chunks
	end
	return total
end

function Collapse.start()
	local function step(body, now, dt)
		if not body.root.Parent then -- fell out of the world
			Collapse.discard(body)
		elseif body.falling then
			stepFalling(body, now, dt)
		elseif now - body.born > Config.PieceLifetime then
			fade(body)
		end
	end
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for _, body in table.clone(bodies) do
			if not body.busy and bodyOfModel[body.model] and not Safe.call("Falling piece", step, body, now, dt) then
				Safe.call("Falling piece", Collapse.discard, body)
			end
		end
	end)
end

return Collapse
