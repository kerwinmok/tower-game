--[[
	Moves one body. Runs on each player's machine, for every body it can see. Everything is
	worked out for six limbs. Enemies have just those; players also have elbows and knees,
	and there Bend turns the six into fifteen.

	Nothing here plays back fixed motion. Running, standing and actions only set
	targets, and every limb chases its target on a spring. That is what makes the
	moves flow into each other and gives the limbs their follow-through.

	Nor are the limbs pinned to the body. They hang on a second, softer spring: when the
	body jerks they are left behind and catch up, and a fast swing throws them outwards.
	That stands in for the elbows, knees and shoulders that R6 does not have.
]]

local Bend = require(script.Parent.Bend)
local R6Poses = require(script.Parent.R6Poses)

local LIMBS = {
	torso = { parent = "HumanoidRootPart", joint = "RootJoint", speed = 24, damping = 0.68 },
	head = { parent = "Torso", joint = "Neck", speed = 17, damping = 0.58 },
	rightArm = { parent = "Torso", joint = "Right Shoulder", speed = 24, damping = 0.52 },
	leftArm = { parent = "Torso", joint = "Left Shoulder", speed = 24, damping = 0.52 },
	rightLeg = { parent = "Torso", joint = "Right Hip", speed = 30, damping = 0.74 },
	leftLeg = { parent = "Torso", joint = "Left Hip", speed = 30, damping = 0.74 },
}
-- How loosely each limb hangs on the body: at is its joint on the torso, drag how much of a
-- jerk leaves it behind, far the most studs that can be, and fling how far a swing throws it.
local LOOSE = {
	head = { at = Vector3.new(0, 1, 0), drag = 0.5, far = 0.55, fling = 0 },
	rightArm = { at = Vector3.new(1, 0.5, 0), drag = 0.85, far = 1.15, fling = 0.95 },
	leftArm = { at = Vector3.new(-1, 0.5, 0), drag = 0.85, far = 1.15, fling = 0.95 },
	rightLeg = { at = Vector3.new(1, -1, 0), drag = 0.55, far = 0.8, fling = 0.6 },
	leftLeg = { at = Vector3.new(-1, -1, 0), drag = 0.55, far = 0.8, fling = 0.6 },
}
local HANG_SPEED, HANG_DAMPING = 19, 0.42 -- the spring they hang on
local FLING_FROM, FLING_FULL = 420, 2300 -- degrees a second at which a swing starts to throw a limb, and does so fully
local JUMP = 170 -- studs a second; a bigger change than this is a teleport
local STEADY = 0.22 -- how much of all this is left in first person, where the arms have to stay in view
-- Actions push the hands and head this much further from the body than their poses say.
local REACH = { rightArm = 1.45, leftArm = 1.45, head = 1.25 }
-- Where each limb is joined to its parent, and where that joint is on the limb.
local JOINTS = {
	{ "head", "Head", CFrame.new(0, 1, 0), CFrame.new(0, 0.5, 0) },
	{ "rightArm", "Right Arm", CFrame.new(1, 0.5, 0), CFrame.new(0.5, -0.5, 0) },
	{ "leftArm", "Left Arm", CFrame.new(-1, 0.5, 0), CFrame.new(-0.5, -0.5, 0) },
	{ "rightLeg", "Right Leg", CFrame.new(1, -1, 0), CFrame.new(-0.5, -1, 0) },
	{ "leftLeg", "Left Leg", CFrame.new(-1, -1, 0), CFrame.new(0.5, -1, 0) },
}
local ACTION_SPEED = 2.4 -- limbs react this much faster during an action
local STEP = 1 / 120
local BLEND_OUT = 0.16
local RUN_SPEED = 22 -- the speed the run is drawn for
-- How far elbows fold by themselves, as a share of the arm's length: at rest, in a fighting
-- stance, at a full run, in the air, and during an action.
local FOLDS = { rest = 0.035, guard = 0.15, run = 0.24, air = 0.09, action = 0.05 }

local vec = Vector3.new

local R6Animator = {}
R6Animator.__index = R6Animator

function R6Animator.new(model)
	local limbs = {}
	local bend = Bend.new(model)
	for name, info in LIMBS do
		local parent = model:FindFirstChild(info.parent)
		local joint = parent and parent:FindFirstChild(info.joint)
		if not bend and not joint then
			return nil
		end
		local axes = if bend then CFrame.identity else joint.C0.Rotation
		limbs[name] = {
			joint = joint,
			axes = axes,
			inverse = axes:Inverse(),
			angles = Vector3.zero, offset = Vector3.zero,
			angleVelocity = Vector3.zero, offsetVelocity = Vector3.zero,
			speed = info.speed, damping = info.damping,
			loose = LOOSE[name],
			hang = Vector3.zero, hangVelocity = Vector3.zero, -- how far it is from its joint, in the world
			fling = 0,
		}
	end
	return setmetatable({
		model = model,
		root = model.HumanoidRootPart,
		limbs = limbs,
		bend = bend, -- for a body with elbows and knees
		bends = { rightArm = 0, leftArm = 0 },
		scale = model:GetScale(),
		phase = math.random() * 6,
		clock = math.random() * 10,
		heading = 0, -- degrees the body moves away from where it faces, left is positive
		isBackward = false,
		blitz = 0, -- 1 at full Blitz Run
		push = Vector3.zero, -- how hard it is speeding up or braking
		lastFlat = Vector3.zero,
		lastLook = nil,
		turning = 0,
		air = 0,
		guard = 0, -- 1 while in a fighting stance
		isArmed = false, -- always in it, as enemies with a shield or rifle are
		guardUntil = 0,
		frozenUntil = 0,
		stance = "Fists",
		loose = 0, -- 1 when an action has the legs follow the body instead of the ground
		moving = 0, -- 1 while walking, running or in the air
		firstPerson = false, -- keeps the arms up where their owner can see them
		frames = {}, -- where each limb is, for drawing the first-person arms
	}, R6Animator)
end

-- isSudden jumps straight into the first pose instead of moving there.
function R6Animator:play(name, speed, isSudden)
	local action = R6Poses.actions[name]
	self.action = if action and action.arms and self.firstPerson then R6Poses.actions[action.arms] else action
	self.isSudden = isSudden
	self.actionName = name
	self.actionTime = 0
	self.isWrapped = false
	self.actionRate = speed or 1
	self.guardUntil = os.clock() + 4
end

function R6Animator:stop(name)
	if not name or self.actionName == name then
		self.action = nil
		self.actionName = nil
	end
end

-- Moves to a time in the action, for bodies that have to keep up with a camera.
function R6Animator:seek(time)
	self.actionTime = time
end

-- Takes over the pose of another body.
function R6Animator:copy(other)
	for name, limb in self.limbs do
		local from = other.limbs[name]
		limb.angles, limb.offset, limb.hang, limb.fling = from.angles, from.offset, from.hang, from.fling
		limb.angleVelocity, limb.offsetVelocity, limb.hangVelocity = from.angleVelocity, from.offsetVelocity, from.hangVelocity
	end
end

-- Back to standing still, for a body that has just got up.
function R6Animator:reset()
	self:stop()
	for _, limb in self.limbs do
		limb.angles, limb.offset, limb.hang, limb.fling = Vector3.zero, Vector3.zero, Vector3.zero, 0
		limb.angleVelocity, limb.offsetVelocity, limb.hangVelocity = Vector3.zero, Vector3.zero, Vector3.zero
	end
	self.air, self.blitz, self.guard, self.guardUntil, self.frozenUntil = 0, 0, 0, 0, 0
end

-- A few still frames, so hits feel solid.
function R6Animator:freeze(duration)
	self.frozenUntil = os.clock() + duration
end

-- Knocks a limb off its path; the spring brings it back.
function R6Animator:jolt(limb, angles, offset)
	local state = self.limbs[limb]
	state.angleVelocity += angles
	state.offsetVelocity += offset or Vector3.zero
end

-- Throws every limb off the body at once. They fly back together by themselves.
function R6Animator:scatter(distance)
	for _, limb in self.limbs do
		if limb.loose then
			local way = vec(math.random() - 0.5, math.random() - 0.35, math.random() - 0.5).Unit
			limb.hang = way * distance * (0.6 + math.random() * 0.6)
			limb.hangVelocity, limb.farthest = -way * distance * 5, distance * 1.3
			limb.angleVelocity += vec(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2600
		end
	end
end

function R6Animator:flinch(direction)
	local push = self.root.CFrame:VectorToObjectSpace(direction)
	self:jolt("torso", vec(push.Z * 420, 0, -push.X * 420), vec(push.X, 0, push.Z) * 4)
	self:jolt("head", vec(push.Z * 700, 0, -push.X * 700))
	self:jolt("rightArm", vec(-push.Z * 700, 0, 420), vec(push.X, 0.4, push.Z) * 9)
	self:jolt("leftArm", vec(-push.Z * 700, 0, -420), vec(push.X, 0.4, push.Z) * 9)
	self.guardUntil = os.clock() + 4
end

local function pose(pitch, yaw, roll, x, y, z)
	return { angles = vec(pitch, yaw, roll), offset = vec(x or 0, y or 0, z or 0) }
end

local function blend(from, to, weight)
	return { angles = from.angles:Lerp(to.angles, weight), offset = from.offset:Lerp(to.offset, weight) }
end

-- Shortest way round from one angle to another, in degrees.
local function turnBetween(from, to)
	return (to - from + 180) % 360 - 180
end

--[[
	R6 legs are joined at their outer edge. Turning one there would swing it out
	of place, so this moves it back to turn around its own middle.
]]
local function leg(sign, pitch, yaw, raise)
	local turn = CFrame.Angles(0, math.rad(yaw), 0)
	local middle = vec(-0.5 * sign, 0, 0)
	local fix = middle - turn * middle
	return pose(pitch, yaw, 0, fix.X, raise, fix.Z)
end

-- Where every limb is in a pose, by part name, without needing a body.
function R6Animator.placed(pose, rootFrame)
	local function frameOf(limb)
		local state = pose[limb]
		return if state
			then CFrame.new(state.offset) * CFrame.fromEulerAnglesYXZ(math.rad(state.angles.X), math.rad(state.angles.Y), math.rad(state.angles.Z))
			else CFrame.identity
	end
	local torso = rootFrame * frameOf("torso")
	local placed = { Torso = torso }
	for _, joint in JOINTS do
		placed[joint[2]] = torso * joint[3] * frameOf(joint[1]) * joint[4]
	end
	return placed
end

-- The same for a body with elbows and knees, in a pose from R6Poses. Also has its mounts.
function R6Animator.placedOn(model, pose, rootFrame)
	local bend = Bend.new(model)
	if not bend then
		return R6Animator.placed(pose, rootFrame)
	end
	local limbs = {}
	for name in LIMBS do
		local state = pose[name]
		limbs[name] = if state
			then CFrame.new(state.offset) * CFrame.fromEulerAnglesYXZ(math.rad(state.angles.X), math.rad(state.angles.Y), math.rad(state.angles.Z))
			else CFrame.identity
	end
	local placed = {}
	for name, frame in bend:solve(limbs.torso, limbs, { rightArm = FOLDS.guard, leftArm = FOLDS.guard }) do
		placed[name] = rootFrame * frame
	end
	for _, item in model:GetChildren() do
		local weld = string.sub(item.Name, -6) == " Mount" and item:FindFirstChildOfClass("Weld")
		if weld and placed[weld.Part0.Name] then
			placed[item.Name] = placed[weld.Part0.Name] * weld.C0
		end
	end
	return placed
end

-- Works out which way the body is moving, turning and speeding up.
function R6Animator:readMotion(dt, flat, speed)
	if speed > 1.5 then
		local way = self.root.CFrame:VectorToObjectSpace(flat / speed)
		local wanted = math.deg(math.atan2(-way.X, -way.Z))
		self.heading += turnBetween(self.heading, wanted) * math.min(dt * 16, 1)
		self.heading = turnBetween(0, self.heading)
		-- Past sideways, running backwards looks better than twisting further round.
		local size = math.abs(self.heading)
		self.isBackward = if self.isBackward then size > 96 else size > 116
	end
	local change = (flat - self.lastFlat) / math.max(dt, 1 / 240)
	self.lastFlat = flat
	if change.Magnitude < 500 then -- a teleport is not a push
		self.push = self.push:Lerp(self.root.CFrame:VectorToObjectSpace(change), math.min(dt * 9, 1))
	end
	local look = self.root.CFrame.LookVector
	local rate = if self.lastLook then math.deg(math.asin(math.clamp(self.lastLook:Cross(look).Y, -1, 1))) / math.max(dt, 1 / 240) else 0
	self.lastLook = look
	self.turning += (math.clamp(rate, -400, 400) - self.turning) * math.min(dt * 7, 1)
end

-- Standing, running, Blitz Run and jumping, all worked out from how it moves.
function R6Animator:movement(dt)
	local velocity = self.root.AssemblyLinearVelocity / self.scale
	local flat = vec(velocity.X, 0, velocity.Z)
	local speed = flat.Magnitude
	self:readMotion(dt, flat, speed)

	-- Several frames of vertical speed means airborne, not just a kerb.
	local rising = math.abs(velocity.Y) > 7
	local wasAir = self.air
	self.air = math.clamp(self.air + (if rising then dt * 9 else -dt * 12), 0, 1)
	if wasAir > 0.5 and self.air <= 0.5 then
		-- The body lands first, and the arms and head after it.
		self:jolt("torso", vec(-190, 0, 0), vec(0, -15, 0))
		self:jolt("head", vec(-260, 0, 0), vec(0, -5, 0))
		self:jolt("rightArm", vec(60, 0, 520), vec(2, 9, 0))
		self:jolt("leftArm", vec(60, 0, -520), vec(-2, 9, 0))
		if speed < 6 then
			self:jolt("rightLeg", vec(-260, 0, 160))
			self:jolt("leftLeg", vec(260, 0, -160))
		end
	end

	local wantsBlitz = if self.isRunning and speed > RUN_SPEED * 0.8 then 1 else 0
	self.blitz += (wantsBlitz - self.blitz) * math.min(dt * 6, 1)
	local blitz = self.blitz
	local pace = math.clamp(speed / RUN_SPEED, 0, 1.1) -- 1 at a normal run
	local walk = math.clamp(speed / 6, 0, 1)

	self.clock += dt
	self.phase += speed * dt * (0.44 - 0.13 * blitz)
	local swing, lift = math.sin(self.phase), math.cos(self.phase)
	local breath = math.sin(self.clock * 2.1)
	local still = 1 - walk
	self.moving = math.max(walk, self.air) -- the legs have somewhere to be

	-- The legs point where the body is going. The hips follow half way, and the
	-- head turns back to keep looking ahead.
	local facing = if self.isBackward then self.heading - math.sign(self.heading) * 180 else self.heading
	facing = math.clamp(facing, -90, 90) * walk
	local stride = if self.isBackward then -1 else 1
	local hips = if self.firstPerson then 0 else facing * 0.52
	local along = math.rad(self.heading - hips) -- the way it moves, seen from the hips

	local reach = (14 + 38 * pace + 14 * blitz) * walk
	local toWay = CFrame.Angles(0, math.rad(facing), 0)
	local function legPose(sign)
		local raised = math.max(lift * sign, 0)
		local pitch = (swing * sign * reach + raised * 22 * pace + 5 * pace) * stride
		local target = leg(sign, pitch, facing, raised * (0.16 + 0.62 * pace + 0.2 * blitz) * walk)
		-- The whole leg goes with the step, as if it bent at the knee.
		target.offset += toWay * vec(0, 0, -swing * sign * (0.34 * pace + 0.2 * blitz) * walk * stride)
		return target
	end

	local lean = (3 * walk + 12 * pace + 20 * blitz) * (if self.isBackward then 0.45 else 1)
	local bank = math.clamp(self.turning * 0.05, -16, 16) * pace
	local pitch = -lean * math.cos(along) + math.clamp(self.push.Z * 0.11, -15, 15)
	local roll = lean * math.sin(along) + bank - math.clamp(self.push.X * 0.08, -11, 11) + swing * 3.5 * pace * walk
	local twist = swing * (5 + 11 * pace) * walk * stride
	local bounce = math.abs(lift) * walk * (0.05 + 0.3 * pace + 0.08 * blitz)

	-- Arms swing against the legs: high and across in front, straight behind.
	local function armPose(sign)
		local forward = -swing * sign * stride
		local front = math.max(forward, 0)
		return pose(
			(forward * (26 + 38 * pace) + 14 * pace + front * 24 * pace) * walk + breath * 2.5 * still * sign,
			front * 32 * pace * walk * sign,
			sign * (4 + breath * 2.5 * still + 9 * pace * walk),
			sign * 0.1 * pace * walk, (front * 0.26 + 0.06) * pace * walk + math.sin(self.clock * 2.1 - 0.9) * 0.05 * still, -forward * 0.42 * pace * walk
		)
	end

	local targets = {
		torso = pose(pitch, hips + twist, roll, 0, bounce - 0.08 * pace - 0.22 * blitz + breath * 0.025 * still, 0),
		head = pose(-pitch * 0.72 + breath * 1.2 * still, -hips * 0.9 - twist * 0.8, -roll * 0.55),
		rightArm = armPose(1),
		leftArm = armPose(-1),
		rightLeg = legPose(1),
		leftLeg = legPose(-1),
	}

	-- At Blitz Run speed the arms stream out behind, opposite to the movement.
	if self.firstPerson then
		local pump = math.clamp(pace * 0.6 + blitz * 0.4, 0, 1) * walk
		local swayX = -math.sin(along) * 0.3 * pace
		targets.rightArm = blend(targets.rightArm, pose(58 - swing * (24 + 12 * blitz), 14, 0, swayX, 0, -0.2), pump)
		targets.leftArm = blend(targets.leftArm, pose(58 + swing * (24 + 12 * blitz), -14, 0, swayX, 0, -0.2), pump)
	else
		local swept = blitz * math.clamp(math.cos(along), 0, 1)
		local trail = math.sin(along) * 34
		targets.rightArm = blend(targets.rightArm, pose(-72 + swing * 13, 0, 20 - trail + lift * 6, 0.12, 0.05 + swing * 0.1, 0.5), swept)
		targets.leftArm = blend(targets.leftArm, pose(-72 - swing * 13, 0, -20 - trail + lift * 6, -0.12, 0.05 - swing * 0.1, 0.5), swept)
	end

	local wantsGuard = if self.firstPerson or self.isArmed or os.clock() < self.guardUntil then 1 else 0
	self.guard += (wantsGuard - self.guard) * math.min(dt * 8, 1)
	local held = self.guard * (1 - blitz) * (if self.isArmed then 1 else 1 - 0.4 * math.min(pace, 1))
	self.fold = math.max(FOLDS.rest + breath * 0.008 * still, FOLDS.guard * held, FOLDS.run * pace * walk * (1 - blitz), FOLDS.air * self.air)
	for limb, stance in R6Poses.stances[self.stance] or {} do
		local target = targets[limb]
		if limb == "torso" or limb == "head" then
			targets[limb] = { angles = target.angles + stance.angles * held, offset = target.offset + stance.offset * held }
		else
			targets[limb] = blend(target, stance, held * 0.9)
		end
	end

	if self.air > 0 then
		local fall = math.clamp(-velocity.Y / 60, -1, 1) -- -1 going up, 1 coming down
		local inAir = {
			torso = pose(-12 + fall * 20, 0, 0),
			head = pose(8 - fall * 20, 0, 0, 0, 0.08 + fall * 0.12, 0),
			rightArm = pose(26 - fall * 16, 0, 52 + fall * 56, 0.16, 0.12 + fall * 0.42, 0.1),
			leftArm = pose(8 + fall * 14, 0, -46 - fall * 62, -0.16, 0.12 + fall * 0.42, 0.1),
			rightLeg = pose(54 - fall * 34, 0, 4, 0, 0.55, -0.25),
			leftLeg = pose(-34 + fall * 16, 0, -5, 0, 0.05 + fall * 0.2, 0.2),
		}
		for limb, target in inAir do
			-- Arms flung out wide would cover the view in first person.
			local isArm = limb == "rightArm" or limb == "leftArm"
			targets[limb] = blend(targets[limb], target, self.air * (if isArm and self.firstPerson then 0.2 else 0.9))
		end
	end
	return targets
end

function R6Animator:applyAction(targets, dt)
	local action = self.action
	self.loose = 0
	if not action then
		return false
	end
	self.actionTime += dt * self.actionRate
	local time, last = self.actionTime, action[#action]
	-- A full spin ends where it began, so forget the extra turn instead of
	-- unwinding it.
	if action.spin and not self.isWrapped and time >= action.spinEnds then
		self.isWrapped = true
		for _, limb in action.spinLimbs do
			self.limbs[limb].angles -= action.spin
		end
	end
	local weight = 1
	local from, to, progress = action[1], action[1], 1
	if time >= last[1] then
		weight = 1 - (time - last[1]) / BLEND_OUT
		from, to = last, last
		if weight <= 0 then
			self:stop()
			return false
		end
	else
		for index, frame in action do
			if time < frame[1] then
				local previous = action[index - 1]
				from, to = previous or frame, frame
				local start = if previous then previous[1] else 0
				progress = (time - start) / (frame[1] - start)
				if frame.ease then
					progress = R6Poses.eases[frame.ease](progress)
				end
				break
			end
		end
	end
	for limb, target in to[2] do
		local start = from[2][limb] or target
		local wanted, share = blend(start, target, progress), weight
		if REACH[limb] and not action.exact and not self.firstPerson then
			wanted.offset *= REACH[limb]
		end
		if action.upper then
			-- Something held while walking: the legs keep their own stride, and the chest
			-- turns with the aim but does not sink into a stance.
			if limb == "rightLeg" or limb == "leftLeg" then
				share *= 1 - self.moving
			elseif limb == "torso" then
				wanted.offset = wanted.offset:Lerp(targets.torso.offset, self.moving)
			end
		end
		targets[limb] = blend(targets[limb], wanted, share)
	end
	self.fold += ((if action.exact then 0 else FOLDS.action) - self.fold) * weight
	local before = from.loose or 0
	self.loose = (before + ((to.loose or 0) - before) * progress) * weight
	return true
end

--[[
	How far a limb is off its joint right now, seen from the torso. frame is where it
	would be without that.
]]
function R6Animator:hanging(name, frame, torsoWorld, dt, isActing)
	local limb = self.limbs[name]
	local loose, scale = limb.loose, self.scale
	local freely = if self.firstPerson then STEADY elseif isActing or self.air > 0.5 then 1 else 0.6
	local at = torsoWorld * (loose.at * scale + frame.Position)
	local velocity = if limb.lastAt then (at - limb.lastAt) / dt / scale else Vector3.zero
	limb.lastAt = at
	local jerk = velocity - (limb.lastVelocity or velocity)
	limb.lastVelocity = velocity
	if jerk.Magnitude < JUMP then
		limb.hangVelocity -= jerk * loose.drag * freely
	else
		limb.lastVelocity = nil
	end
	limb.hangVelocity -= (limb.hang * HANG_SPEED * HANG_SPEED + limb.hangVelocity * 2 * HANG_DAMPING * HANG_SPEED) * dt
	limb.hang += limb.hangVelocity * dt
	local most = math.max(loose.far * freely, limb.farthest or 0)
	if limb.hang.Magnitude > most then
		limb.hang = limb.hang.Unit * most
	end
	limb.farthest = math.max((limb.farthest or 0) - dt * 6, 0) -- after being scattered it may be further off for a moment

	local spin = (limb.angleVelocity + self.limbs.torso.angleVelocity * 0.5).Magnitude
	local thrown = math.clamp((spin - FLING_FROM) / (FLING_FULL - FLING_FROM), 0, 1) * loose.fling * freely
	limb.fling += (thrown - limb.fling) * math.min(dt * (if thrown > limb.fling then 40 else 11), 1)
	return (torsoWorld:VectorToObjectSpace(limb.hang) - frame.UpVector * limb.fling) * scale
end

function R6Animator:step(dt)
	dt = math.min(dt, 1 / 20)
	if os.clock() < self.frozenUntil then
		return
	end
	local targets = self:movement(dt)
	local acting = self:applyAction(targets, dt)

	if self.isSudden then
		self.isSudden = false
		for name, limb in self.limbs do
			limb.angles, limb.offset, limb.hang, limb.fling = targets[name].angles, targets[name].offset, Vector3.zero, 0
			limb.angleVelocity, limb.offsetVelocity, limb.hangVelocity = Vector3.zero, Vector3.zero, Vector3.zero
		end
	end

	local steps = math.ceil(dt / STEP)
	local slice = dt / steps
	for name, limb in self.limbs do
		local target = targets[name]
		local speed = limb.speed * (if acting then ACTION_SPEED else 1)
		local pull, drag = speed * speed, 2 * (if self.firstPerson then math.max(limb.damping, 0.66) else limb.damping) * speed
		for _ = 1, steps do
			limb.angleVelocity += ((target.angles - limb.angles) * pull - limb.angleVelocity * drag) * slice
			limb.angles += limb.angleVelocity * slice
			limb.offsetVelocity += ((target.offset - limb.offset) * pull - limb.offsetVelocity * drag) * slice
			limb.offset += limb.offsetVelocity * slice
		end
	end

	local scale = self.scale
	local function frameOf(limb)
		return CFrame.new(limb.offset * scale)
			* CFrame.fromEulerAnglesYXZ(math.rad(limb.angles.X), math.rad(limb.angles.Y), math.rad(limb.angles.Z))
	end
	local bend, bent = self.bend, {}
	local function set(limb, frame)
		if not bend then
			limb.joint.Transform = limb.inverse * frame * limb.axes
		end
	end

	local limbs, frames = self.limbs, self.frames
	local torso = frameOf(limbs.torso)
	frames.torso = torso
	set(limbs.torso, torso)
	bent.torso = torso
	local torsoWorld = self.root.CFrame * torso
	for _, name in { "head", "rightArm", "leftArm" } do
		local frame = frameOf(limbs[name])
		frames[name] = frame + self:hanging(name, frame, torsoWorld, dt, acting)
		set(limbs[name], frames[name])
		bent[name] = frames[name]
	end
	-- Legs ignore most of the torso's twist and dip, so the feet stay planted.
	local undo = torso.Rotation:Inverse()
	local planted = (1 - self.air) * (1 - self.loose)
	for _, name in { "rightLeg", "leftLeg" } do
		local wanted = frameOf(limbs[name])
		local free = undo * (CFrame.new(-torso.Position) * wanted)
		local frame = wanted:Lerp(free, planted)
		bent[name] = frame + self:hanging(name, frame, torsoWorld, dt, acting) * (1 - 0.75 * planted)
		set(limbs[name], bent[name])
	end
	if bend then
		for name, fold in self.bends do
			self.bends[name] = fold + (self.fold - fold) * math.min(dt * 16, 1)
		end
		bend:apply(torso, bent, self.bends)
	end
end

return R6Animator
