-- Effects out in the world: slash arcs, glowing seams, dust, shockwaves.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local CutPlane = require(ReplicatedStorage.Shared.CutPlane)
local CameraFx = require(script.Parent.CameraFx)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local Pool = require(script.Parent.Pool)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local create = require(script.Parent.Create)

local rgb, vec = Color3.fromRGB, Vector3.new
local WHITE = rgb(255, 255, 255)
local dust = Glow.dust

local WorldFx = {}

-- The flying blade of light. It lies in the plane of the cut, and the heavier
-- the element, the thicker and slower it is.
function WorldFx.arc(origin, direction, side, distance, element, isSpin)
	local normal = CutPlane.normalFromAim(direction, side)
	local frame = CFrame.lookAlong(origin - Vector3.yAxis * 0.9, direction, normal)
	local duration = (0.1 + distance / 900) / element.pace
	local thickness = 3.4 * element.weight
	local far = math.max(distance, 12)
	Glow.arc(frame, math.rad(48), 5, far, thickness, duration, element.neon)
	Glow.arc(frame, math.rad(44), 4, far * 0.97, thickness * 0.38, duration, element.pale)
	-- The path of the sword itself, close by.
	local near = CFrame.lookAlong(origin - Vector3.yAxis * 1.1, direction, normal)
	Glow.arc(near, if isSpin then math.pi else math.rad(82), 4.4, 6.4, 1.5 * element.weight, 0.17 / element.pace, element.neon)
	Glow.arc(near, if isSpin then math.pi else math.rad(76), 4.6, 6.2, 0.45, 0.14 / element.pace, element.pale)
end

-- The glowing line around a building along the cut.
function WorldFx.seam(cut)
	local points = CutPlane.outline(cut.cframe, cut.size + Vector3.one * 0.3, cut.point, cut.normal)
	local hot, cool = WHITE, rgb(255, 120, 40)
	for index, from in points do
		local to = points[index % #points + 1]
		local length = (to - from).Magnitude
		local line = length > 0.1 and Glow.part(hot)
		if not line then
			continue
		end
		line.CFrame = CFrame.lookAt((from + to) / 2, to)
		Frames.run(0.5, function(progress)
			local fade = math.clamp((progress - 0.3) / 0.7, 0, 1) ^ 2
			line.Size = vec(0.24, 0.24, length * math.min(progress / 0.18, 1))
			line.Color = hot:Lerp(cool, fade)
			line.Transparency = fade
		end, function()
			Glow.give(line)
		end)
	end
	Glow.flash(cut.point, rgb(255, 190, 120), 40, 4, 0.4)
end

function WorldFx.seamDust(cut)
	local points = CutPlane.outline(cut.cframe, cut.size, cut.point, cut.normal)
	for index, from in points do
		local to = points[index % #points + 1]
		for _, along in { 0.25, 0.75 } do
			dust(from:Lerp(to, along), 5, 5, 12)
		end
	end
	Sfx.playAt("rubble", cut.point, 1)
	CameraFx.shakeFrom(cut.point, 0.35, 160)
end

local lastCrash = 0

function WorldFx.crash(position, change, mass)
	local strength = math.clamp(change / 45, 0.25, 1) * math.clamp(mass / 5000, 0.35, 1)
	dust(position + Vector3.yAxis, math.floor(8 + 26 * strength), 6 + 8 * strength, 20 + 30 * strength, Vector2.new(85, 85))
	CameraFx.shakeFrom(position, 0.25 + 0.6 * strength, 170)
	if strength > 0.45 then
		Glow.ring(position + Vector3.yAxis * 0.4, 16 + 20 * strength, 1.2, 0.4, rgb(235, 225, 205))
	end
	-- Several crashes in one frame would only stack up into noise.
	if os.clock() - lastCrash > 0.08 then
		lastCrash = os.clock()
		Sfx.playAt("crash", position, 0.5 + strength)
		if strength > 0.6 then
			Sfx.playAt("boom", position, strength)
		end
	end
end

local lastGlass = 0

function WorldFx.glass(cframe, size)
	for _ = 1, 3 do
		Glow.shards(cframe * (vec(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * size), 7)
	end
	if os.clock() - lastGlass > 0.15 then
		lastGlass = os.clock()
		Sfx.playAt("glass", cframe.Position, 1)
	end
end

function WorldFx.fade(model)
	if not model then
		return -- already gone on this player's machine
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			TweenService:Create(part, TweenInfo.new(Config.Collapse.FadeTime * 0.9), { Transparency = 1 }):Play()
		end
	end
end

function WorldFx.leap(position, color)
	Glow.ring(position - Vector3.yAxis * 2.6, 12, 0.9, 0.3, color)
	dust(position - Vector3.yAxis * 2.5, 14, 5, 18, Vector2.new(80, 80))
	Sfx.playAt("leap", position, 1)
end

-- Jagged glowing lines running out from a point on the ground.
function WorldFx.groundCracks(position, radius, color)
	local cold = rgb(60, 30, 20)
	for index = 1, math.round(9 * Quality.now.particles) do
		local heading = index / 9 * math.pi * 2 + math.random() * 0.4
		local from = position + Vector3.yAxis * 0.05
		for _ = 1, 3 do
			heading += (math.random() - 0.5) * 0.9
			local to = from + vec(math.cos(heading), 0, math.sin(heading)) * (3 + math.random() * 4) * radius / 40
			local crack = Glow.part(color)
			if not crack then
				return
			end
			crack.Size = vec(0.35, 0.08, (to - from).Magnitude)
			crack.CFrame = CFrame.lookAt((from + to) / 2, to)
			Frames.run(1.4, function(progress)
				crack.Color = color:Lerp(cold, progress ^ 2)
				crack.Transparency = progress ^ 2
			end, function()
				Glow.give(crack)
			end)
			from = to
		end
	end
end

function WorldFx.slam(position, radius, color)
	color = color or rgb(255, 170, 70)
	Glow.ring(position + Vector3.yAxis * 0.5, radius, 2.6, 0.5, color)
	Glow.ring(position + Vector3.yAxis * 0.8, radius * 0.6, 1.4, 0.35, WHITE)
	Glow.flash(position + Vector3.yAxis * 4, color, radius * 2, 6, 0.45)
	for index = 1, 8 do -- a ring of dust, leaving the middle clear
		local angle = index / 8 * math.pi * 2
		dust(position + vec(math.cos(angle), 0.06, math.sin(angle)) * radius * 0.45, 7, 9, 24, Vector2.new(70, 70))
	end
	WorldFx.groundCracks(position, radius, color)
	Sfx.playAt("boom", position, 1.2)
	Sfx.playAt("crash", position, 1)
	CameraFx.shakeFrom(position, 0.9, 150)
end

-- Broken blocks ---------------------------------------------------------------

-- Small loose bits, which only exist on this screen.
local chips = Pool.new(90, function()
	return create("Part", {
		Name = "Chip", Anchored = true, CFrame = CFrame.new(0, -200, 0),
		CustomPhysicalProperties = PhysicalProperties.new(0.15, 0.6, 0.2),
		CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
	}, Glow.folder)
end)
local flying = 0

function WorldFx.chips(cframe, size, color, material, direction, count)
	for _ = 1, math.min(count or 5, math.floor((Quality.now.chips - flying) / 3)) do
		local chip = chips:take()
		if not chip then
			return
		end
		flying += 1
		local inside = vec(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * size
		local full = (size * 0.16 + Vector3.one * 0.35) * (0.6 + math.random() * 0.7)
		chip.Size, chip.Color, chip.Material = full, color, material
		chip.CFrame = cframe * CFrame.new(inside) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		chip.CanCollide, chip.Anchored = true, false
		chip.AssemblyLinearVelocity = direction * (14 + math.random() * 22)
			+ vec(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 34
		chip.AssemblyAngularVelocity = vec(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 40
		Frames.run(1.9, function(progress)
			if progress > 0.74 then
				chip.Size = full * math.max(1 - (progress - 0.74) / 0.26, 0.05)
			end
		end, function()
			flying -= 1
			chip.Anchored, chip.CanCollide = true, false
			chip.CFrame = CFrame.new(0, -200, 0)
			chips:give(chip)
		end)
	end
end

local lastBreak = 0

function WorldFx.breakBlocks(cells, direction)
	for _, cell in cells do
		local cframe, size, color, material = table.unpack(cell)
		if material == Enum.Material.Glass then
			WorldFx.glass(cframe, size)
		else
			WorldFx.chips(cframe, size, color, material, direction)
			dust(cframe.Position, 4, 4.5, 11)
		end
	end
	local position = cells[1][1].Position
	if os.clock() - lastBreak > 0.05 and cells[1][4] ~= Enum.Material.Glass then
		lastBreak = os.clock()
		Sfx.playAt("rubble", position, 0.8)
		Sfx.playAt("crack", position, 0.7)
	end
	CameraFx.shakeFrom(position, 0.2 + math.min(#cells, 8) * 0.04, 45)
end

local cracks = 0

-- Dark jagged lines around where a wall was hit. They belong to the block, so
-- they vanish with it.
function WorldFx.crack(part, position, wear)
	if not part or not part.Parent then
		return
	end
	local cframe, half = part.ExtentsCFrame, part.ExtentsSize / 2
	local offset = cframe:PointToObjectSpace(position)
	local depth = (offset / half):Abs()
	local face = if depth.X >= depth.Y and depth.X >= depth.Z then vec(math.sign(offset.X), 0, 0)
		elseif depth.Z >= depth.Y then vec(0, 0, math.sign(offset.Z))
		else vec(0, math.sign(offset.Y), 0)
	local normal = cframe:VectorToWorldSpace(face)
	local across = normal:Cross(Vector3.yAxis)
	across = if across.Magnitude > 0.1 then across.Unit else Vector3.xAxis
	local up = across:Cross(normal)

	for index = 1, if cracks > 60 then 0 else 2 + math.floor(wear * 3) do
		local heading = math.random() * math.pi * 2
		local from = position + normal * 0.02
		for _ = 1, 2 do
			heading += (math.random() - 0.5) * 1.1
			local to = from + (across * math.cos(heading) + up * math.sin(heading)) * (0.5 + math.random() * 0.9 + wear)
			local inside = cframe:PointToObjectSpace(to):Abs()
			if inside.X > half.X + 0.1 or inside.Y > half.Y + 0.1 or inside.Z > half.Z + 0.1 then
				break
			end
			local line = create("Part", {
				Name = "Crack",
				Anchored = part.Anchored,
				CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Massless = true,
				Color = rgb(24, 22, 24),
				Material = Enum.Material.SmoothPlastic,
				Size = vec(0.05, 0.13 - index * 0.008, (to - from).Magnitude + 0.05),
				CFrame = CFrame.lookAt((from + to) / 2, to, across),
			}, part)
			if not part.Anchored then
				create("WeldConstraint", { Part0 = part, Part1 = line }, line)
			end
			cracks += 1
			line.Destroying:Once(function()
				cracks -= 1
			end)
			Debris:AddItem(line, 14)
			from = to
		end
	end
	dust(position + normal * 0.3, 3, 2, 7)
end

function WorldFx.bounce(position)
	Glow.sparks(position, rgb(255, 210, 120), 16)
	Sfx.playAt("thump", position, 0.5)
end

function WorldFx.buckle(cframe, size)
	for index = 1, 8 do
		local angle = index / 8 * math.pi * 2
		dust((cframe * CFrame.new(math.cos(angle) * size.X / 2, 0, math.sin(angle) * size.Z / 2)).Position, 5, 8, 16)
	end
	Sfx.playAt("boom", cframe.Position, 0.9)
	CameraFx.shakeFrom(cframe.Position, 0.45, 140)
end

-- Fighting -------------------------------------------------------------------

local flashedAt = 0

function WorldFx.hitSpark(position, isHeavy, color)
	Glow.sparks(position, color or rgb(255, 244, 214), if isHeavy then 26 else 12)
	-- Five arrows that land together would add up to a white screen.
	if os.clock() - flashedAt < 0.06 then
		return
	end
	flashedAt = os.clock()
	Glow.halo(position, if isHeavy then 3.8 else 2.4, if isHeavy then 0.2 else 0.14, 0.14, WHITE)
	if isHeavy then
		Glow.flash(position, rgb(255, 230, 180), 18, 4, 0.18)
	end
end

local highlights = Pool.new(10, function()
	return create("Highlight", {
		FillColor = rgb(255, 60, 40), OutlineColor = rgb(255, 90, 60), OutlineTransparency = 0.3,
		DepthMode = Enum.HighlightDepthMode.Occluded, Enabled = false,
	}, Glow.folder)
end)

local warnings = {} -- [model] = the warning that is showing

--[[
	Shows exactly where an enemy is about to hit, filling up until it does. The
	shape comes from AttackShape, which the server also uses for the hit itself.
]]
function WorldFx.warn(model, shape, duration)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local red = rgb(255, 60, 40)
	local glow = highlights:take()
	if glow then
		glow.Adornee, glow.FillTransparency, glow.Enabled = model, 1, true
	end

	local height = 3 * model:GetScale() - 0.12
	local pieces = {}
	local function add(transparency, place)
		local part = Glow.part(red)
		if part then
			part.Transparency = transparency
			if shape.kind == "circle" then
				part.Shape = Enum.PartType.Cylinder
			end
			table.insert(pieces, { part = part, place = place })
		end
	end
	local reach = shape.reach
	if shape.kind == "circle" then
		local function disc(part, frame, size, thickness)
			part.Size, part.CFrame = vec(thickness, size * 2, size * 2), CFrame.new(frame.Position) * CFrame.Angles(0, 0, math.pi / 2)
		end
		add(0.8, function(part, frame)
			disc(part, frame, reach, 0.1)
		end)
		add(0.55, function(part, frame, progress)
			disc(part, frame, reach * progress, 0.16)
		end)
	else
		-- A box is one strip; a fan is several, each as long as the arc allows.
		local strips = if shape.kind == "fan" then 7 else 1
		for index = 1, strips do
			local angle = if strips == 1 then 0 else math.rad(shape.arc) * ((index - 0.5) / strips - 0.5)
			local width = if strips == 1 then shape.width else 2 * reach * math.tan(math.rad(shape.arc) / strips / 2)
			local function strip(part, frame, length, thickness)
				part.Size = vec(if strips == 1 then width else width * math.max(length / reach, 0.05) * 0.62, thickness, length)
				part.CFrame = frame * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -length / 2)
			end
			add(if strips == 1 then 0.8 else 0.86, function(part, frame)
				strip(part, frame, reach, 0.1)
			end)
			add(0.6, function(part, frame, progress)
				strip(part, frame, math.max(reach * progress, 0.1), 0.16)
			end)
		end
	end

	local warning
	warning = Frames.run(duration, function(progress)
		if glow then
			glow.FillTransparency = 1 - 0.55 * progress ^ 2
		end
		local frame = root.CFrame * CFrame.new(0, -height, 0)
		for _, piece in pieces do
			piece.place(piece.part, frame, progress)
		end
	end, function()
		if glow then
			glow.Enabled, glow.Adornee = false, nil
			highlights:give(glow)
		end
		for _, piece in pieces do
			Glow.give(piece.part)
		end
		if warnings[model] == warning then
			warnings[model] = nil
		end
	end)
	warnings[model] = warning
end

-- An enemy was hit before it could strike.
function WorldFx.unwarn(model)
	if model and warnings[model] then
		Frames.stop(warnings[model])
	end
end

function WorldFx.levelUp(root)
	local gold = rgb(255, 224, 130)
	local position = root.Position - Vector3.yAxis * 2.6
	Glow.ring(position, 12, 1.2, 0.5, gold)
	task.delay(0.12, Glow.ring, position + Vector3.yAxis * 2, 9, 0.8, 0.5, WHITE)
	Glow.flash(root.Position, gold, 30, 4, 0.7)
	local beam = Glow.part(gold)
	if beam then
		beam.Shape = Enum.PartType.Cylinder
		beam.CFrame = CFrame.new(position + Vector3.yAxis * 30) * CFrame.Angles(0, 0, math.pi / 2)
		Frames.run(0.7, function(progress)
			beam.Size = vec(60, 5 * (1 - progress) + 0.1, 5 * (1 - progress) + 0.1)
			beam.Transparency = 0.6 + 0.4 * progress
		end, function()
			Glow.give(beam)
		end)
	end
	Glow.sparks(root.Position, gold, 30)
	Sfx.playAt("burst", root.Position, 1)
end

-- Healing orbs ----------------------------------------------------------------

local GREEN = rgb(110, 255, 150)
local orbs = {} -- [id] = animation

function WorldFx.orb(id, position, lasts)
	local ball, core = Glow.part(GREEN), Glow.part(WHITE)
	if not ball or not core then
		return
	end
	ball.Shape, core.Shape = Enum.PartType.Ball, Enum.PartType.Ball
	ball.Transparency = 0.55
	orbs[id] = Frames.run(lasts, function(progress)
		local time = progress * lasts
		local size = 1.5 + math.sin(time * 5) * 0.15
		-- Blinks when it is about to go.
		local isHidden = progress > 0.8 and time * 6 % 2 > 1
		ball.Size, core.Size = Vector3.one * size, Vector3.one * size * 0.45
		ball.Transparency = if isHidden then 0.9 else 0.55
		local at = CFrame.new(position + Vector3.yAxis * (0.4 + math.sin(time * 2.4) * 0.35))
		ball.CFrame, core.CFrame = at, at
	end, function()
		orbs[id] = nil
		Glow.give(ball)
		Glow.give(core)
	end)
end

function WorldFx.orbTaken(id, who)
	if orbs[id] then
		Frames.stop(orbs[id])
	end
	local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
	if root then
		Glow.ring(root.Position - Vector3.yAxis * 2, 6, 0.7, 0.4, GREEN)
		Glow.sparks(root.Position, GREEN, 18)
		Sfx.playAt("burst", root.Position, 0.5)
	end
end

-- Ultimates -------------------------------------------------------------------

-- spots are where each cut is made from, facing the middle.
function WorldFx.thousandCuts(centre, radius, spots, color)
	local tuning = Config.ThousandCuts
	task.delay(tuning.VanishAt - 0.4, function()
		Glow.ring(centre + Vector3.yAxis * 0.4, radius, 1, tuning.StartAt - tuning.VanishAt + 0.4, color)
	end)
	for index, spot in spots do
		local at = tuning.StartAt + (index - 1) * tuning.Interval
		task.delay(at, function()
			local tilt = (index * 67) % 180
			local swing = spot * CFrame.Angles(0, 0, math.rad(tilt))
			Glow.arc(swing, math.rad(74), 2.5, 13, 2.4, 0.2, color)
			Glow.arc(swing, math.rad(68), 2.5, 12, 0.9, 0.22, WHITE)
			-- One long cut straight through, and two more across the area. Every
			-- line hangs in the air until the blade is sheathed.
			Glow.streak(spot.Position + spot.LookVector * 22, (spot.LookVector + spot.UpVector * (math.random() - 0.5) * 0.7).Unit, 60, 0.24, tuning.BurstAt - at, WHITE)
			for _ = 1, 2 do
				local spread = radius * 0.55
				local position = centre + vec((math.random() - 0.5) * 2 * spread, 6 + math.random() * 26, (math.random() - 0.5) * 2 * spread)
				local along = vec(math.random() - 0.5, (math.random() - 0.5) * 0.9, math.random() - 0.5).Unit
				Glow.streak(position, along, 45 + math.random() * 40, 0.17, tuning.BurstAt - at, color)
			end
			Glow.flash(spot.Position, color, 40, 3, 0.12)
			Sfx.playAt(if index % 3 == 0 then "slice" else "swing", spot.Position, 1.1)
			CameraFx.shakeFrom(centre, 0.12, 130)
		end)
	end
	task.delay(tuning.BurstAt, function()
		Glow.ring(centre + Vector3.yAxis, radius * 1.2, 3.6, 0.5, WHITE)
		Glow.ring(centre + Vector3.yAxis * 12, radius * 0.9, 1.8, 0.4, color)
		Glow.flash(centre + Vector3.yAxis * 10, WHITE, 60, 8, 0.5)
		Sfx.playAt("boom", centre, 1.6)
		Sfx.playAt("slice", centre, 1.4)
		CameraFx.shakeFrom(centre, 0.95, 180)
	end)
end

-- Light that streams into a point while something builds up.
local function gather(origin, count, spacing, color)
	for index = 1, count do
		task.delay(index * spacing, function()
			local from = origin + vec(math.random() - 0.5, math.random() * 0.7, math.random() - 0.5).Unit * (18 + math.random() * 16)
			local goal = origin + Vector3.yAxis * 3
			local mote = Glow.part(if index % 3 == 0 then WHITE else color)
			if mote then
				Frames.run(0.34, function(progress)
					mote.Size = vec(0.18, 0.18, 4 - 3 * progress)
					mote.CFrame = CFrame.lookAt(from:Lerp(goal, progress ^ 2), goal + Vector3.yAxis * 0.01)
				end, function()
					Glow.give(mote)
				end)
			end
		end)
	end
end

--[[
	ground is where they stand, facing the way they cut. wielder tells where the
	hand holding the blade is, and turns the sword in it: { hand, point, isAlive }.
]]
function WorldFx.worldEnder(ground, origin, halfAngle, wielder, color)
	local tuning = Config.WorldEnder
	local feet = ground.Position
	local ahead, across = ground.LookVector, ground.RightVector
	local function at(time, fn)
		task.delay(time, function()
			if wielder.isAlive() then
				fn()
			end
		end)
	end

	-- Kneeling: light streams in and the ground gives way
	Glow.ring(feet + Vector3.yAxis * 0.4, 26, 1.3, 0.7, color)
	Sfx.playAt("burst", feet, 0.8)
	gather(feet, 24, 0.028, color)
	at(0.28, function()
		WorldFx.groundCracks(feet, 26, color)
		dust(feet, 14, 5, 16, Vector2.new(80, 80))
		Sfx.playAt("crack", feet, 1.2)
		CameraFx.shakeFrom(feet, 0.4, 90)
	end)

	at(tuning.LeapAt, function()
		Glow.ring(feet + Vector3.yAxis * 0.4, 20, 2, 0.35, WHITE)
		dust(feet, 24, 8, 26, Vector2.new(80, 80))
		if ((Workspace.CurrentCamera.CFrame.Position - feet) * vec(1, 0, 1)).Magnitude > 5 then -- not from inside it
			Glow.streak(feet + Vector3.yAxis * 14, Vector3.yAxis, 30, 0.5, 0.12, color)
		end
		Sfx.playAt("leap", feet, 1.4)
		CameraFx.shakeFrom(feet, 0.55, 120)
	end)
	at(tuning.RaiseAt, function()
		local hand = wielder.hand()
		gather(hand - Vector3.yAxis * 3, 18, 0.04, color)
		Glow.flash(hand, color, 55, 5, 1)
		Glow.ring(hand, 18, 1.2, 0.4, color)
		Sfx.playAt("burst", hand, 1.1)
		CameraFx.shakeFrom(hand, 0.5, 140)
	end)

	local blade, edge = Glow.part(color), Glow.part(WHITE)
	if blade and edge then
		local lasts = tuning.ImpactAt + 0.5
		local handle
		handle = Frames.run(lasts, function(progress)
			local now = progress * lasts
			if not wielder.isAlive() then
				Frames.stop(handle)
				return
			end
			local growth = math.clamp((now - tuning.RaiseAt) / (tuning.StillAt - tuning.RaiseAt - 0.1), 0, 1) ^ 1.6
			local swing = math.clamp((now - tuning.SwingAt) / (tuning.ImpactAt - tuning.SwingAt), 0, 1) ^ 1.6
			local fade = math.clamp((now - tuning.ImpactAt - 0.2) / 0.3, 0, 1)
			local length = 0.1 + 78 * growth
			-- Starts leaning back over the shoulder, ends level with the ground.
			local angle = math.rad(105 - 110 * swing)
			local along = (ahead * math.cos(angle) + Vector3.yAxis * math.sin(angle) + across * 0.35 * (1 - 2 * swing)).Unit
			if now > tuning.LeapAt + 0.1 and now < tuning.ImpactAt + 0.1 then
				wielder.point(along)
			end
			local width = (1.4 + math.sin(now * 40) * 0.12) * (1 - fade)
			blade.Size, edge.Size = vec(width * 0.4, width * 2.2 * growth, length), vec(width * 0.5, width * 0.9 * growth, length * 1.03)
			blade.CFrame = CFrame.lookAlong(wielder.hand() + along * (length / 2 + 1.2), along)
			edge.CFrame = blade.CFrame
			blade.Transparency = 0.35 + 0.65 * fade
			edge.Transparency = fade
		end, function()
			Glow.give(blade)
			Glow.give(edge)
		end)
	end

	at(tuning.SwingAt, function()
		local normal = CutPlane.normalFromAim(ahead, -1)
		local frame = CFrame.lookAlong(origin, ahead, normal)
		Glow.arc(frame, math.rad(halfAngle), 6, tuning.Range, 14, 0.6, color)
		Glow.arc(frame, math.rad(halfAngle), 2, tuning.Range * 0.97, 5, 0.62, WHITE)
		Sfx.playAt("swing", origin, 1.6)
		Sfx.playAt("boom", origin, 1.8)
	end)
	at(tuning.ImpactAt, function()
		CameraFx.shakeFrom(origin, 1, 400)
		WorldFx.groundCracks(feet, 40, WHITE)
		dust(feet, 24, 8, 30, Vector2.new(80, 80))
		Glow.ring(feet + Vector3.yAxis * 0.4, 34, 2.4, 0.4, WHITE)
		Glow.flash(origin + ahead * 40 + Vector3.yAxis * 10, WHITE, 60, 8, 0.5)
		-- The sky splits open, then closes.
		Glow.streak(origin + ahead * 170 + Vector3.yAxis * 105, (across + Vector3.yAxis * 0.18).Unit, 520, 3.2, 0.9, WHITE)
	end)
end

function WorldFx.rebuilt(cframe, size)
	for _ = 1, 8 do
		local x, z = math.random() - 0.5, math.random() - 0.5
		dust((cframe * CFrame.new(x * size.X, 1, z * size.Z)).Position, 4, 7, 10)
	end
end

return WorldFx
