--[[
	What leaves a bow, as it looks: spears of light, arrows on fire and boulders.
	It follows the same paths as the server's arrows (see server/Arrows), so what is seen is
	what hits. Bow decides when, for us and for everybody else.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Rain = require(ReplicatedStorage.Shared.Rain)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
local CameraFx = require(script.Parent.CameraFx)
local Combo = require(script.Parent.Combo)
local ElementFx = require(script.Parent.ElementFx)
local Frames = require(script.Parent.Frames)
local Glow = require(script.Parent.Glow)
local LightFx = require(script.Parent.LightFx)
local Pool = require(script.Parent.Pool)
local Quality = require(script.Parent.Quality)
local RockFx = require(script.Parent.RockFx)
local Sfx = require(script.Parent.Sfx)
local WorldFx = require(script.Parent.WorldFx)
local create = require(script.Parent.Create)

local vec, rgb = Vector3.new, Color3.fromRGB
local AWAY = CFrame.new(0, -200, 0)
local UP = Vector3.yAxis
local MOST_HITS = 6 -- drawn along one beam
local STUCK = 1.1 -- seconds an arrow stays in what it hit
local SKY = 70 -- studs above the ground that a falling arrow is first seen

local ArrowFx = {}

local arrows = Pool.new(36, function()
	local model = create("Folder", { Name = "Arrow" }, Glow.folder)
	local item = {
		folder = model,
		shaft = Shapes.part("rod", vec(3, 0.1, 0.1), { Name = "Arrow", Material = Enum.Material.Neon, CFrame = AWAY }, nil),
		head = Shapes.part("taper", vec(0.34, 0.9, 0.34), { Name = "Arrow", CFrame = AWAY }, nil),
	}
	item.shaft.Parent, item.head.Parent = model, model
	item.trail = create("Trail", {
		Attachment0 = create("Attachment", { Position = vec(-1.4, 0.13, 0) }, item.shaft), Attachment1 = create("Attachment", { Position = vec(-1.4, -0.13, 0) }, item.shaft),
		Lifetime = 0.2, LightEmission = 1, LightInfluence = 0, FaceCamera = true, Brightness = 2, Transparency = NumberSequence.new(0.2, 1), WidthScale = NumberSequence.new(1, 0), Enabled = false,
	}, item.shaft)
	return item
end)

local ALONG = CFrame.Angles(0, math.pi / 2, 0) -- the shaft lies along X
local HEAD = CFrame.new(0, 0, -1.7) * CFrame.Angles(math.pi / 2, 0, 0)

local function place(item, position, direction)
	if item.boulder then
		item.boulder:move(position, direction.Unit)
		return
	end
	local frame = CFrame.lookAlong(position, direction)
	item.shaft.CFrame = frame * ALONG
	item.head.CFrame = frame * HEAD
end

local function take(element, isHeavy)
	local isRock = element.name == "Rock"
	if isRock then -- a stone instead of an arrow, while there are enough of them
		local boulder = RockFx.boulder(if isHeavy then 2.7 else 1.8)
		if boulder then
			return { boulder = boulder }
		end
	end
	local item = arrows:take()
	if not item then
		return nil
	end
	item.shaft.Color, item.shaft.Transparency, item.head.Transparency = element.neon, 0, 0
	item.shaft.Size = if isRock then vec(2.2, 0.26, 0.26) else vec(3, 0.11, 0.11)
	item.shaft.Material = if isRock then Enum.Material.Slate else Enum.Material.Neon
	item.head.Size = if isRock then vec(0.85, 1.7, 0.85) else vec(0.3, 0.9, 0.3)
	item.head.Material = if isRock then Enum.Material.Slate else Enum.Material.Neon
	item.head.Color = if isRock then element.color else element.pale
	item.trail.Color = ColorSequence.new(element.pale, element.glow)
	item.trail.WidthScale = NumberSequence.new(if isHeavy then 3 else 1.5, 0)
	item.trail:Clear()
	item.trail.Enabled = true
	return item
end

local function giveBack(item)
	if item.boulder then
		item.boulder:stop()
		return
	end
	item.trail.Enabled = false
	item.shaft.CFrame, item.head.CFrame = AWAY, AWAY
	arrows:give(item)
end

local function hoop(position, direction, size, thickness, seconds, color)
	Glow.arc(CFrame.lookAlong(position, direction) * CFrame.Angles(-math.pi / 2, 0, 0), math.pi, size * 0.25, size, thickness, seconds, color)
end

-- An enemy of ours was hit: the sound of it, and the screen jumps a little.
local function felt(position, element, isHeavy)
	Sfx.play("bowHit", if isHeavy then 1 else 0.75, if isHeavy then 0.9 else 1.1)
	Sfx.play("hit" .. element.name, if isHeavy then 0.9 else 0.55)
	CameraFx.shake(if isHeavy then 0.3 else 0.14)
	if isHeavy then
		Glow.halo(position, 6, 0.5, 0.2, element.pale)
	end
end

local function land(shot, position, direction, hit)
	local element, spec = shot.element, shot.spec
	local isMob = hit ~= nil and hit.Instance:IsDescendantOf(Workspace.Mobs)
	if spec.bursts then
		ElementFx.burst(element.name, position, spec.bursts)
	else
		ElementFx.hit(position, element, spec.isHeavy or element.name == "Rock", direction)
		if element.name == "Rock" and not isMob then
			WorldFx.chips(CFrame.new(position), Vector3.one * 2, rgb(146, 122, 94), Enum.Material.Slate, -direction, 8)
			RockFx.dust(position, 7, 4, 16)
		end
		Sfx.playAt("bowHit", position, if isMob then 0.8 else 0.6)
	end
	if isMob and shot.isMine then
		felt(position, element, spec.isHeavy)
		if spec.isBasic then
			Combo.landed()
		end
	end
	return isMob
end

--[[
	One arrow. shot has an element, a spec from Quiver, where it starts (origin), its
	direction, and muzzle, where the bow is on screen: it leaves from there and eases onto
	its real line.
]]
local function fly(shot)
	local spec, element = shot.spec, shot.element
	local item = take(element, spec.isHeavy)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain, Workspace.Debris, Workspace.Mobs }
	local position, velocity, left = shot.origin, shot.direction * spec.speed, spec.reach
	local offset = shot.muzzle - shot.origin
	local gone, last, handle = 0, os.clock(), nil
	if item then
		place(item, shot.muzzle, shot.direction)
	end
	handle = Frames.run(6, function()
		if left <= 0 then
			return
		end
		local now = os.clock()
		local dt = math.min(now - last, 1 / 15)
		last = now
		velocity -= UP * (spec.drop or 0) * dt
		local step = velocity * dt
		if step.Magnitude < 1e-3 then
			return
		end
		local hit = Workspace:Spherecast(position, math.min(spec.width, 2) * 0.5, step, params)
		if hit then
			left = 0
			local at = position + step.Unit * hit.Distance
			local isMob = land(shot, at, velocity.Unit, hit)
			if item and item.boulder then
				item.boulder:smash(if isMob then velocity.Unit else -velocity.Unit)
				item = nil
			elseif item and not isMob and not spec.bursts then -- it stays in the wall for a moment
				local kept = item
				item = nil
				place(kept, at - velocity.Unit * 1.1, velocity.Unit)
				task.delay(STUCK, giveBack, kept)
			end
			Frames.stop(handle)
			return
		end
		position += step
		gone += step.Magnitude
		left -= step.Magnitude
		if item then
			place(item, position + offset * math.max(1 - gone / 34, 0), velocity)
			if element.name == "Fire" and math.random() < 0.45 then
				ElementFx.lick(position, spec.isHeavy, velocity.Unit)
			end
		end
		if left <= 0 then
			Frames.stop(handle)
		end
	end, function()
		if item then
			giveBack(item)
		end
	end)
end

-- Light goes straight through, and is there at once.
local function beam(shot)
	local spec, element = shot.spec, shot.element
	local reach = shot.reachSeen or spec.reach
	local to = shot.origin + shot.direction * reach
	LightFx.spear(shot.muzzle, to, {
		size = if spec.isHeavy then 6 elseif spec.isBasic then 3.4 else 2.6, fly = 0.05, hold = 0.09, lines = if spec.isHeavy then 7 else 3,
		ring = if spec.isHeavy then 4.4 elseif spec.isBasic then 1.8 else nil, apart = if spec.isHeavy then 18 else 30,
	})
	local met = Combo.onLine(shot.origin, shot.direction, reach, spec.width)
	for index, mob in met do
		if index <= math.min(spec.pierces or 1, MOST_HITS) then
			ElementFx.hit(mob.position, element, spec.isHeavy, shot.direction)
			LightFx.halo(mob.position, shot.direction, 3.4, 0.18, 0.24, spec.isHeavy)
			if shot.isMine and index <= 2 then
				felt(mob.position, element, spec.isHeavy)
			end
		end
	end
	if met[1] and shot.isMine and spec.isBasic then
		Combo.landed()
	end
	Glow.motes(to, element.pale, 9, 0.6, 18)
	Glow.flash(to, element.glow, 18, 4, 0.14)
end

local kinds = { beam = beam, arrow = fly, shard = fly }

function ArrowFx.shoot(shot)
	kinds[shot.spec.kind or "arrow"](shot)
end

-- The air bursting open in front of the bow.
function ArrowFx.release(muzzle, direction, element, charge)
	hoop(muzzle + direction * 3.5, direction, 1 + 2.4 * charge, 0.1 + 0.2 * charge, 0.16, element.pale)
	if charge > 0.6 then
		hoop(muzzle + direction * 8, direction, 2.4 * charge, 0.16, 0.22, element.neon)
		Glow.sparks(muzzle + direction * 2, element.pale, 8)
	end
	Glow.flash(muzzle, element.glow, 10 + 14 * charge, 2 + 3 * charge, 0.12)
end

-- One arrow falling to a point.
local function fall(element, at, seconds, onLand)
	local item = take(element, true)
	local from = at + UP * SKY + vec(math.random(-7, 7), 0, math.random(-7, 7))
	local way = (at - from)
	if element.name == "Light" and item then -- a spear out of the sky
		giveBack(item)
		item = nil
		LightFx.spear(from, at, { size = 4.6, fly = seconds, hold = 0.12, ring = 2.6, apart = 24, lines = 3 })
	end
	Frames.run(seconds, function(progress)
		if item then
			place(item, from + way * progress, way)
		end
	end, function()
		if item and item.boulder then
			item.boulder:smash(UP)
		elseif item then
			giveBack(item)
		end
		onLand()
	end)
end

--[[
	Arrows come down all over a circle. change is what the element makes of it, and drops
	come from Rain, just as on the server.
]]
function ArrowFx.rain(element, change, centre, seed, more, isMine)
	local tuning = Weapons.Bow.rain
	local across = tuning.across
	local lasts = tuning.startsAt + change.count * more * change.every
	for beat = 0, math.floor(lasts / 0.42) do -- the circle it falls in, for as long as it does
		task.delay(beat * 0.42, Glow.arc, CFrame.new(centre + UP * 0.4), math.pi, across * 0.93, across + change.radius * 0.4, 0.35, 0.46, if beat % 2 == 0 then element.neon else element.accent)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Map, Workspace.Terrain }
	for _, drop in Rain.drops(seed, change, across, more) do
		local seconds = 0.2
		task.delay(tuning.startsAt + drop.at - seconds, function()
			local above = centre + drop.offset + UP * 34
			local hit = Workspace:Raycast(above, -UP * 54, params)
			local at = if hit then hit.Position else centre + drop.offset
			fall(element, at, seconds, function()
				if element.name == "Fire" then
					ElementFx.burst("Fire", at + UP, change.radius)
				elseif element.name == "Rock" then
					ElementFx.hit(at + UP * 0.5, element, true, -UP)
					Glow.ring(at + UP * 0.4, change.radius, 0.5, 0.22, element.pale)
					RockFx.dust(at, 6, 4.5, 14, Vector2.new(70, 70))
				else
					ElementFx.hit(at + UP * 0.5, element, false, -UP)
					Glow.ring(at + UP * 0.4, change.radius, 0.3, 0.2, element.glow)
				end
				Sfx.playAt("bowRainHit", at, 0.8, 0.9 + math.random() * 0.25)
				CameraFx.shakeFrom(at, if element.name == "Rock" then 0.3 else 0.16, 80)
				if isMine then
					for _, mob in Combo.near(at, change.radius) do
						Sfx.playAt("hit" .. element.name, mob, 0.6)
						break
					end
				end
			end)
		end)
	end
end

-- Last Horizon: one arrow as long as a truck, straight through everything.
function ArrowFx.horizon(element, muzzle, origin, direction, tuning)
	local reach = tuning.reach
	local seconds = reach / tuning.speed
	local isLight, isRock = element.name == "Light", element.name == "Rock"
	local boulder = isRock and RockFx.boulder(tuning.width * 1.7)
	if isLight then
		LightFx.spear(muzzle, origin + direction * reach, { size = tuning.width * 2.4, fly = seconds, hold = 0.2, ring = tuning.width * 1.9, apart = 34, lines = 8 })
	elseif boulder then
		Frames.run(seconds, function(progress)
			boulder:move(muzzle:Lerp(origin + direction * reach, progress), direction)
		end, function()
			boulder:smash(direction)
		end)
	end
	local spots = math.floor(reach / 30)
	for index = 0, spots do
		task.delay(index * 30 / tuning.speed, function()
			local at = origin + direction * (index * 30 + 8)
			if not isLight then -- which has rings of its own
				hoop(at, direction, tuning.width * 1.5, 0.9, 0.42, if index % 2 == 0 then element.neon else element.accent)
			end
			if isRock then
				RockFx.dust(at, 9, tuning.width * 1.1, 22)
			else
				Glow.streak(at, direction, 44, tuning.width * 0.16, 0.14, element.pale)
				Glow.streak(at, direction, 44, tuning.width * 0.34, 0.06, element.neon)
			end
			CameraFx.shakeFrom(at, 0.5, 160)
			if index % 3 == 0 then
				Glow.flash(at, element.glow, 50, 7, 0.3)
			end
			if element.name == "Fire" then
				ElementFx.burst("Fire", at, 9)
			end
		end)
	end
	if not isRock then
		Glow.streak(muzzle + direction * reach / 2, direction, reach, 0.6, 0.3, rgb(255, 255, 255))
	end
end

return ArrowFx
