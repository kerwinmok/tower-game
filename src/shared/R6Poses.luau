--[[
	Every body animation, as plain numbers.

	A pose gives a limb's angles in degrees and its offset in studs:

		limb = a(pitch, yaw, roll, x, y, z)

	Arms and legs hang straight down at zero. pitch swings them forward, yaw turns
	a raised arm to the left, and roll swings them to the right. For the torso,
	yaw turns the right shoulder forward and a negative pitch leans forward.

	An action is a list of { time, pose }. Limbs a pose leaves out keep doing
	whatever running or standing needs. A pose can also have:

		ease = "snap"  how it is reached; see R6Poses.eases
		loose = 1      the legs follow the body, for poses in the air

	exact keeps the hands exactly where the poses put them, for a bow and its string. In other
	actions they are thrown further out than that; see REACH in R6Animator.

	arms names another action to use in first person, where only the arms show and
	turning the body round would take them out of sight.

	travel moves the whole body, and is only used by stunt doubles (Actor):
	{ time, position, turn }. Positions are right, up and back, with up counted
	in leaps, and turns are pitch, yaw and roll in degrees.
]]

local Config = require(script.Parent.Config)
local Elements = require(script.Parent.Elements)

local function a(pitch, yaw, roll, x, y, z)
	return { angles = Vector3.new(pitch, yaw, roll), offset = Vector3.new(x or 0, y or 0, z or 0) }
end

-- A leg standing on the ground: a tilted leg reaches less far down, so it is lowered.
local function s(pitch, x, y, z)
	return a(pitch, 0, 0, x, (y or 0) - 2 * (1 - math.cos(math.rad(pitch))), z)
end

local R6Poses = {}

-- How a pose is reached. Without one of these the movement is even.
R6Poses.eases = {
	snap = function(progress) -- there almost at once
		return 1 - (1 - progress) ^ 5
	end,
	settle = function(progress) -- slows down into place
		return 1 - (1 - progress) ^ 2
	end,
	hold = function() -- stays in the last pose, then jumps
		return 0
	end,
	rush = function(progress) -- faster and faster
		return progress ^ 2
	end,
}

-- How the arms and chest are held while fighting.
R6Poses.stances = {
	Fists = {
		torso = a(-6, -14, 0, 0, -0.12, 0),
		head = a(2, 12, 0),
		rightArm = a(62, 22, 0, -0.1, 0.05, -0.15),
		leftArm = a(78, -14, 0, 0.1, 0.05, -0.3),
	},
	Katana = {
		torso = a(-4, 10, 0, 0, -0.08, 0),
		head = a(2, -8, 0),
		rightArm = a(52, 20, 0, -0.15, 0, -0.2),
		leftArm = a(58, -42, 0, 0.25, 0, -0.3),
	},
	Rings = { -- side on, the front palm open and the other hand low
		torso = a(-4, -30, 0, 0, -0.24, 0),
		head = a(2, 26, 0),
		rightArm = a(54, 14, 6, -0.05, 0, -0.05),
		leftArm = a(82, 2, 0, 0.1, 0.05, -0.35),
	},
	RingBlade = { -- the longsword in both hands, low and to the right
		torso = a(-7, -20, 0, 0, -0.26, 0),
		head = a(3, 18, 0),
		rightArm = a(56, 26, 0, -0.2, 0, -0.25),
		leftArm = a(64, -48, 0, 0.32, 0, -0.2),
	},
	KatanaWorld = { -- the blade drawn back over the shoulder, ready for the one cut
		torso = a(-8, -26, 0, 0, -0.26, 0),
		head = a(3, 24, 0),
		rightArm = a(76, 8, 6, 0, 0.05, -0.05),
		leftArm = a(84, -26, 0, 0.2, 0.05, -0.35),
	},
	Shield = { -- an enemy behind the shield on its left arm
		torso = a(-6, 12, 0, 0, -0.14, 0),
		head = a(2, -10, 0),
		rightArm = a(34, 10, 6, 0, 0, 0.1),
		leftArm = a(84, -26, 0, 0.2, -0.05, -0.1),
	},
	Rifle = { -- an enemy with its rifle ready, pointed at the ground ahead
		torso = a(-4, -22, 0, 0, -0.08, 0),
		head = a(2, 20, 0),
		rightArm = a(50, 26, 0, -0.05, 0, -0.1),
		leftArm = a(62, -20, 0, 0.3, 0, -0.35),
	},
	Folded = { -- the people of the Bastion: arms folded
		torso = a(2, 0, 0),
		head = a(-2, 0, 0),
		rightArm = a(72, 58, 0, -0.3, -0.12, -0.05),
		leftArm = a(62, -62, 0, 0.3, -0.3, 0.1),
	},
	Smith = { -- a hammer in the right hand, the left holding the work still
		torso = a(-12, -8, 0, 0, -0.06, 0),
		head = a(-10, 6, 0),
		rightArm = a(64, 6, 4, -0.05, 0, -0.1),
		leftArm = a(46, -20, 0, 0.15, 0, -0.15),
	},
	Channel = { -- both palms held out
		torso = a(4, 0, 0),
		head = a(6, 0, 0),
		rightArm = a(98, -6, 0, 0, 0, -0.1),
		leftArm = a(84, 8, 0, 0, 0, -0.1),
	},
	Dummy = {
		rightArm = a(0, 0, 84),
		leftArm = a(0, 0, -84),
	},
	Bow = { -- the bow low in the left hand, the other ready at the string
		torso = a(-4, -26, 0, 0, -0.1, 0),
		head = a(2, 22, 0),
		rightArm = a(44, 34, 0, -0.1, 0, -0.2),
		leftArm = a(58, 14, 0, 0.05, 0, -0.3),
	},
}

-- The giants at the gate, with both hands on a sword that stands on its point.
R6Poses.statue = {
	torso = a(0, 0, 0),
	head = a(-10, 0, 0),
	rightArm = a(74, 34, 0, -0.1, 0, -0.1),
	leftArm = a(68, -34, 0, 0.1, 0, -0.1),
	rightLeg = a(0, 0, 5),
	leftLeg = a(0, 0, -5),
}

-- How you stand in the menu.
R6Poses.shown = {
	torso = a(0, 0, 0),
	head = a(0, 0, 0),
	rightArm = a(6, 0, 9),
	leftArm = a(6, 0, -9),
	rightLeg = a(0, 0, 3),
	leftLeg = a(0, 0, -3),
}

local GUARD_LEFT = a(82, -18, 0, 0.1, 0.05, 0.1)
local GUARD_RIGHT = a(72, 22, 0, -0.1, 0.05, 0.1)

R6Poses.actions = {
	-- Fists. Each one winds up, snaps out, pushes through and comes back to guard,
	-- so the next can start from there.
	Jab = {
		{ 0.035, { torso = a(-4, 16, 0, 0, -0.12, 0.14), head = a(2, -12, 0), leftArm = a(50, 26, 0, 0, 0, 0.35), rightArm = GUARD_RIGHT, leftLeg = s(8), rightLeg = s(-10) }, ease = "settle" },
		{ 0.09, { torso = a(-11, -40, 0, 0, -0.2, -0.45), head = a(4, 33, 0), leftArm = a(92, 37, 0, 0, 0.05, -0.8), rightArm = GUARD_RIGHT, leftLeg = s(24), rightLeg = s(-26) }, ease = "snap" },
		{ 0.15, { torso = a(-10, -36, 0, 0, -0.18, -0.38), head = a(3, 30, 0), leftArm = a(91, 33, 0, 0, 0.05, -0.66), rightArm = GUARD_RIGHT, leftLeg = s(24), rightLeg = s(-26) } },
		{ 0.25, { torso = a(-6, -14, 0, 0, -0.14, -0.1), head = a(2, 12, 0), leftArm = a(76, -8, 0, 0.1, 0.05, -0.1), rightArm = GUARD_RIGHT, leftLeg = s(14), rightLeg = s(-14) }, ease = "settle" },
	},
	Cross = {
		{ 0.04, { torso = a(-4, -34, 0, 0, -0.2, 0.16), head = a(2, 28, 0), rightArm = a(54, -24, 0, 0, 0, 0.45), leftArm = GUARD_LEFT, leftLeg = s(14), rightLeg = s(-18) }, ease = "settle" },
		{ 0.09, { torso = a(-14, 52, 0, 0, -0.3, -0.6), head = a(4, -43, 0), rightArm = a(92, -48, 0, 0, 0.05, -0.92), leftArm = GUARD_LEFT, leftLeg = s(30), rightLeg = s(-34) }, ease = "snap" },
		{ 0.16, { torso = a(-13, 46, 0, 0, -0.28, -0.5), head = a(4, -38, 0), rightArm = a(90, -43, 0, 0, 0.05, -0.75), leftArm = GUARD_LEFT, leftLeg = s(30), rightLeg = s(-34) } },
		{ 0.27, { torso = a(-7, 16, 0, 0, -0.18, -0.12), head = a(2, -13, 0), rightArm = a(74, 10, 0, -0.1, 0.05, -0.1), leftArm = GUARD_LEFT, leftLeg = s(18), rightLeg = s(-18) }, ease = "settle" },
	},
	Hook = {
		{ 0.05, { torso = a(-6, 40, 8, 0, -0.35, 0.05), head = a(2, -32, 0), leftArm = a(78, 78, 0, 0, 0, 0.2), rightArm = GUARD_RIGHT, leftLeg = s(16), rightLeg = s(-14) }, ease = "settle" },
		{ 0.115, { torso = a(-9, -58, -10, 0, -0.25, -0.4), head = a(3, 46, 4), leftArm = a(92, -4, 0, 0.1, 0.12, -0.75), rightArm = GUARD_RIGHT, leftLeg = s(16), rightLeg = s(-24) }, ease = "snap" },
		{ 0.18, { torso = a(-8, -76, -10, 0, -0.24, -0.32), head = a(3, 60, 4), leftArm = a(88, -36, 0, 0.1, 0.08, -0.5), rightArm = GUARD_RIGHT, leftLeg = s(16), rightLeg = s(-24) } },
		{ 0.31, { torso = a(-6, -26, -2, 0, -0.2, -0.1), head = a(2, 22, 0), leftArm = a(80, -22, 0, 0.1, 0.05, -0.1), rightArm = GUARD_RIGHT, leftLeg = s(12), rightLeg = s(-14) }, ease = "settle" },
	},
	Uppercut = {
		{ 0.07, { torso = a(-24, -36, 0, 0, -0.85, 0), head = a(12, 28, 0), rightArm = a(-20, -8, 0, 0, -0.1, 0.25), leftArm = GUARD_LEFT, leftLeg = s(34), rightLeg = s(-30) }, ease = "settle" },
		-- Off the ground, and down again.
		{ 0.13, { torso = a(12, 44, 0, 0, 0.9, -0.4), head = a(14, -34, 0), rightArm = a(142, -24, 0, 0, 0.3, -0.6), leftArm = a(40, -10, 0, 0, 0, 0.2), leftLeg = a(46, 0, 0, 0, 0.5, 0), rightLeg = a(-28, 0, 0) }, ease = "snap", loose = 1 },
		{ 0.25, { torso = a(18, 58, 0, 0, 1.25, -0.3), head = a(18, -44, 0), rightArm = a(172, -14, 0, 0, 0.38, -0.3), leftArm = a(14, -10, -16, 0, 0, 0.25), leftLeg = a(56, 0, 0, 0, 0.55, 0), rightLeg = a(-38, 0, 0) }, ease = "settle", loose = 1 },
		{ 0.35, { torso = a(-12, 28, 0, 0, -0.6, -0.1), head = a(8, -20, 0), rightArm = a(88, 0, 0, 0, 0.1, -0.2), leftArm = a(56, -10, 0), leftLeg = s(28), rightLeg = s(-28) }, ease = "rush" },
		{ 0.46, { torso = a(-6, 8, 0, 0, -0.25, 0), head = a(3, -6, 0), rightArm = GUARD_RIGHT, leftArm = GUARD_LEFT, leftLeg = s(14), rightLeg = s(-14) }, ease = "settle" },
	},
	-- The last punch with Light: a spinning kick, which the leg sweeps round for.
	FlashKick = {
		arms = "TwinPalm",
		spin = Vector3.new(0, 360, 0), spinEnds = 0.3, spinLimbs = { "torso" },
		{ 0.05, { torso = a(-14, -52, 0, 0, -0.6, 0), head = a(8, 42, 0), rightArm = a(40, -40, 0), leftArm = a(84, 20, 0), leftLeg = s(26), rightLeg = s(-28) }, ease = "settle" },
		{ 0.13, { torso = a(-6, 86, -20, 0, 0.75, -0.3), head = a(0, -64, 10), rightArm = a(24, 0, 52), leftArm = a(70, -50, 0), rightLeg = a(0, 0, 94, 0.2, 0.75, 0), leftLeg = a(-14, 0, -8) }, ease = "snap", loose = 1 },
		{ 0.19, { torso = a(-6, 150, -18, 0, 0.85, -0.2), head = a(0, -50, 8), rightArm = a(10, 0, 60), leftArm = a(60, -40, 0), rightLeg = a(-6, 0, 88, 0.2, 0.7, 0), leftLeg = a(-20, 0, -8) }, loose = 1 },
		{ 0.299, { torso = a(-10, 360, 0, 0, -0.2, 0), head = a(4, 0, 0), rightArm = a(50, 0, 24), leftArm = a(60, -20, 0), rightLeg = a(-20, 0, 12), leftLeg = a(20, 0, 0) }, loose = 1 },
		{ 0.3, { torso = a(-10, 0, 0, 0, -0.45, 0), head = a(4, 0, 0), rightArm = a(50, 0, 24), leftArm = a(60, -20, 0), rightLeg = s(-24), leftLeg = s(24) } },
		{ 0.44, { torso = a(-6, 0, 0, 0, -0.2, 0), head = a(2, 0, 0), rightArm = GUARD_RIGHT, leftArm = GUARD_LEFT, rightLeg = s(-14), leftLeg = s(14) }, ease = "settle" },
	},
	TwinPalm = { -- the same moment in first person
		{ 0.06, { torso = a(8, 0, 0, 0, 0, 0.3), rightArm = a(66, 16, 0, 0, 0, 0.4), leftArm = a(66, -16, 0, 0, 0, 0.4) }, ease = "settle" },
		{ 0.125, { torso = a(-14, 0, 0, 0, 0, -0.5), rightArm = a(94, 14, 0, 0, 0.05, -0.75), leftArm = a(94, -14, 0, 0, 0.05, -0.75) }, ease = "snap" },
		{ 0.22, { torso = a(-12, 0, 0, 0, 0, -0.4), rightArm = a(92, 12, 0, 0, 0.05, -0.6), leftArm = a(92, -12, 0, 0, 0.05, -0.6) } },
		{ 0.42, { torso = a(-6, 0, 0), rightArm = GUARD_RIGHT, leftArm = GUARD_LEFT }, ease = "settle" },
	},
	-- The last punch with Rock: both fists, straight down.
	HammerFist = {
		{ 0.075, { torso = a(20, 0, 0, 0, 0.5, 0.3), head = a(-6, 0, 0), rightArm = a(186, 0, -10, 0, 0.3, 0), leftArm = a(186, 0, 10, 0, 0.3, 0), rightLeg = a(-34, 0, 0), leftLeg = a(30, 0, 0, 0, 0.35, 0) }, ease = "settle", loose = 1 },
		{ 0.13, { torso = a(-46, 0, 0, 0, -0.95, -0.7), head = a(24, 0, 0), rightArm = a(56, 10, 0, 0, -0.1, -0.7), leftArm = a(56, -10, 0, 0, -0.1, -0.7), rightLeg = s(-42), leftLeg = s(42) }, ease = "snap" },
		{ 0.24, { torso = a(-50, 0, 0, 0, -1.1, -0.75), head = a(28, 0, 0), rightArm = a(48, 10, 0, 0, -0.15, -0.65), leftArm = a(48, -10, 0, 0, -0.15, -0.65), rightLeg = s(-44), leftLeg = s(44) } },
		{ 0.46, { torso = a(-8, 0, 0, 0, -0.3, 0), head = a(4, 0, 0), rightArm = GUARD_RIGHT, leftArm = GUARD_LEFT, rightLeg = s(-16), leftLeg = s(16) }, ease = "settle" },
	},
	Charge = {
		upper = true, -- only holds the upper body: walking goes on underneath
		{ 0.16, { torso = a(-12, -62, 0, 0, -0.5, 0.28), head = a(4, 52, 0), rightArm = a(66, -66, 0, 0.1, 0.05, 0.45), leftArm = a(86, 42, 0, 0, 0, -0.4), leftLeg = s(30), rightLeg = s(-28) }, ease = "snap" },
		{ 6, { torso = a(-14, -68, 0, 0, -0.56, 0.34), head = a(4, 58, 0), rightArm = a(70, -74, 0, 0.1, 0.05, 0.52), leftArm = a(86, 44, 0, 0, 0, -0.4), leftLeg = s(30), rightLeg = s(-28) } },
	},
	Haymaker = {
		{ 0.085, { torso = a(-20, 72, 0, 0, -0.45, -1.05), head = a(8, -58, 0), rightArm = a(94, -64, 0, 0, 0.12, -1.2), leftArm = a(14, 30, -26, 0, 0, 0.45), leftLeg = s(46), rightLeg = s(-46) }, ease = "snap" },
		{ 0.17, { torso = a(-22, 84, 0, 0, -0.5, -1.05), head = a(8, -66, 0), rightArm = a(88, -56, 0, 0, 0.08, -0.95), leftArm = a(-4, 30, -32, 0, 0, 0.5), leftLeg = s(46), rightLeg = s(-46) }, ease = "settle" },
		{ 0.3, { torso = a(-24, 92, 4, 0, -0.55, -0.95), head = a(8, -72, 0), rightArm = a(66, -20, 0, 0, 0, -0.6), leftArm = a(-14, 30, -34, 0, 0, 0.45), leftLeg = s(44), rightLeg = s(-44) } },
		{ 0.5, { torso = a(-8, 18, 0, 0, -0.25, -0.1), head = a(3, -14, 0), rightArm = GUARD_RIGHT, leftArm = GUARD_LEFT, leftLeg = s(18), rightLeg = s(-18) }, ease = "settle" },
	},

	-- The rings. Open hands and long, low stances: the rings do the hitting, and the
	-- body steers them. Each shot is loaded, let go, and then felt: it throws the arm up
	-- and the shoulders back.
	RingPalm = {
		upper = true,
		{ 0.035, { torso = a(2, 40, 0, 0, -0.5, 0.45), head = a(0, -32, 0), leftArm = a(72, 64, 0, 0, 0, 0.6), rightArm = a(50, 10, 14, 0, 0, -0.1), leftLeg = s(20), rightLeg = s(-34) }, ease = "settle" },
		{ 0.085, { torso = a(-18, -64, 0, 0, -0.7, -0.95), head = a(7, 54, 0), leftArm = a(94, 58, 0, 0, 0.08, -1.15), rightArm = a(24, -30, 38, 0, 0, 0.35), leftLeg = s(52), rightLeg = s(-50) }, ease = "snap" },
		{ 0.155, { torso = a(8, -34, -5, 0, -0.5, 0.25), head = a(-4, 28, 0), leftArm = a(130, 34, 0, 0, 0.18, -0.2), rightArm = a(20, -30, 46, 0, 0, 0.3), leftLeg = s(40), rightLeg = s(-54) }, ease = "snap" },
		{ 0.29, { torso = a(3, -36, -3, 0, -0.5, 0.1), head = a(-1, 30, 0), leftArm = a(112, 30, 0, 0, 0.12, -0.25), rightArm = a(30, -14, 34, 0, 0, 0.2), leftLeg = s(38), rightLeg = s(-46) }, ease = "settle" },
		{ 0.47, { torso = a(-5, -28, 0, 0, -0.26, 0), head = a(2, 24, 0), rightArm = a(54, 14, 6), leftArm = a(80, 2, 0), leftLeg = s(20), rightLeg = s(-20) }, ease = "settle" },
	},
	RingCross = {
		upper = true,
		{ 0.035, { torso = a(0, -66, 0, 0, -0.55, 0.45), head = a(0, 56, 0), rightArm = a(66, -56, 0, 0, 0, 0.65), leftArm = a(84, 30, 0, 0, 0, -0.35), leftLeg = s(34), rightLeg = s(-36) }, ease = "settle" },
		{ 0.085, { torso = a(-20, 64, 0, 0, -0.75, -1.05), head = a(7, -54, 0), rightArm = a(95, -58, 0, 0, 0.08, -1.2), leftArm = a(16, 20, -46, 0, 0, 0.4), leftLeg = s(56), rightLeg = s(-54) }, ease = "snap" },
		{ 0.16, { torso = a(8, 34, 5, 0, -0.5, 0.25), head = a(-4, -28, 0), rightArm = a(134, -32, 0, 0, 0.18, -0.2), leftArm = a(10, 20, -54, 0, 0, 0.35), leftLeg = s(42), rightLeg = s(-58) }, ease = "snap" },
		{ 0.3, { torso = a(3, 34, 3, 0, -0.5, 0.1), head = a(-1, -28, 0), rightArm = a(114, -30, 0, 0, 0.12, -0.25), leftArm = a(30, 14, -38, 0, 0, 0.2), leftLeg = s(40), rightLeg = s(-50) }, ease = "settle" },
		{ 0.5, { torso = a(-5, -28, 0, 0, -0.26, 0), head = a(2, 24, 0), rightArm = a(54, 14, 6), leftArm = a(80, 2, 0), leftLeg = s(20), rightLeg = s(-20) }, ease = "settle" },
	},
	-- The longsword, in both hands. The body goes with every swing of it, and the legs keep
	-- walking under the lighter ones.
	BladeForm = { -- the fists meet, and pull apart along the blade that grows between them
		upper = true,
		{ 0.08, { torso = a(-14, 8, 0, 0, -0.5, 0), head = a(4, -6, 0), rightArm = a(76, 52, 0, -0.25, 0, -0.2), leftArm = a(76, -52, 0, 0.25, 0, -0.2), leftLeg = s(28), rightLeg = s(-26) }, ease = "snap" },
		{ 0.2, { torso = a(6, -34, 0, 0, -0.2, 0.1), head = a(-2, 30, 0), rightArm = a(128, 14, 0, 0, 0.2, -0.2), leftArm = a(120, -30, 0, 0.3, 0.1, -0.1), leftLeg = s(22), rightLeg = s(-26) }, ease = "snap" },
		{ 0.42, { torso = a(-7, -20, 0, 0, -0.26, 0), head = a(3, 18, 0), rightArm = a(56, 26, 0, -0.2, 0, -0.25), leftArm = a(64, -48, 0, 0.32, 0, -0.2), leftLeg = s(20), rightLeg = s(-20) }, ease = "settle" },
	},
	BladePart = { -- thrown apart, and back onto the arms
		upper = true,
		{ 0.07, { torso = a(-16, 0, 0, 0, -0.5, 0), head = a(6, 0, 0), rightArm = a(84, 48, 0, -0.2, 0, -0.2), leftArm = a(84, -48, 0, 0.2, 0, -0.2), leftLeg = s(26), rightLeg = s(-26) }, ease = "snap" },
		{ 0.17, { torso = a(10, -6, 0, 0, 0, 0.1), head = a(-2, 4, 0), rightArm = a(58, -44, 20, 0.1, 0, 0), leftArm = a(58, 44, -20, -0.1, 0, 0), leftLeg = s(16), rightLeg = s(-18) }, ease = "snap" },
		{ 0.38, { torso = a(-4, -30, 0, 0, -0.24, 0), head = a(2, 26, 0), rightArm = a(54, 14, 6, -0.05, 0, -0.05), leftArm = a(82, 2, 0, 0.1, 0.05, -0.35), leftLeg = s(18), rightLeg = s(-18) }, ease = "settle" },
	},
	BladeCleave = { -- "/": from over the right shoulder to the left hip
		upper = true,
		{ 0.05, { torso = a(6, -50, 0, 0, -0.1, 0.2), head = a(-2, 44, 0), rightArm = a(150, -24, 0, 0, 0.25, 0.1), leftArm = a(140, -58, 0, 0.35, 0.15, -0.1), leftLeg = s(22), rightLeg = s(-26) }, ease = "settle" },
		{ 0.105, { torso = a(-28, 48, 0, 0, -0.65, -0.6), head = a(12, -40, 0), rightArm = a(58, 40, 0, -0.1, 0, -0.75), leftArm = a(56, -8, 0, 0.1, 0, -0.4), leftLeg = s(46), rightLeg = s(-42) }, ease = "snap" },
		{ 0.2, { torso = a(-30, 64, 0, 0, -0.7, -0.5), head = a(12, -52, 0), rightArm = a(24, 58, 0, -0.15, 0, -0.5), leftArm = a(24, 14, -10, 0, 0, -0.2), leftLeg = s(46), rightLeg = s(-42) } },
		{ 0.42, { torso = a(-14, 40, 0, 0, -0.4, -0.1), head = a(5, -32, 0), rightArm = a(34, 48, 0, -0.15, 0, -0.3), leftArm = a(40, -14, 0, 0.1, 0, -0.2), leftLeg = s(26), rightLeg = s(-26) }, ease = "settle" },
	},
	BladeReturn = { -- back again, flat across the chest
		upper = true,
		{ 0.05, { torso = a(-16, 66, 0, 0, -0.6, 0.05), head = a(6, -54, 0), rightArm = a(62, 74, 0, -0.25, 0, -0.2), leftArm = a(60, 26, 0, 0, 0, -0.1), leftLeg = s(40), rightLeg = s(-34) }, ease = "settle" },
		{ 0.105, { torso = a(-16, -50, 0, 0, -0.65, -0.6), head = a(8, 42, 0), rightArm = a(84, -34, 0, 0, 0.05, -0.8), leftArm = a(80, -56, 0, 0.3, 0, -0.5), leftLeg = s(44), rightLeg = s(-46) }, ease = "snap" },
		{ 0.2, { torso = a(-14, -68, 0, 0, -0.6, -0.4), head = a(6, 56, 0), rightArm = a(80, -58, 0, 0.05, 0.05, -0.45), leftArm = a(76, -66, 0, 0.35, 0, -0.35), leftLeg = s(42), rightLeg = s(-46) } },
		{ 0.42, { torso = a(-10, -36, 0, 0, -0.35, 0), head = a(4, 30, 0), rightArm = a(56, -18, 0, 0, 0, -0.2), leftArm = a(62, -52, 0, 0.3, 0, -0.3), leftLeg = s(24), rightLeg = s(-26) }, ease = "settle" },
	},
	BladeRise = { -- from the ground straight up
		upper = true,
		{ 0.055, { torso = a(-38, -34, 0, 0, -1.05, 0.1), head = a(20, 28, 0), rightArm = a(10, 8, 0, 0, 0, 0.1), leftArm = a(24, -40, 0, 0.3, 0, -0.1), leftLeg = s(54), rightLeg = s(-48) }, ease = "settle" },
		{ 0.115, { torso = a(14, 14, 0, 0, 0.1, -0.5), head = a(-8, -10, 0), rightArm = a(136, 6, 0, 0, 0.25, -0.6), leftArm = a(130, -34, 0, 0.3, 0.15, -0.4), leftLeg = s(26), rightLeg = s(-32) }, ease = "snap" },
		{ 0.22, { torso = a(18, 22, 0, 0, 0.15, -0.3), head = a(-10, -16, 0), rightArm = a(172, 4, 0, 0, 0.35, -0.1), leftArm = a(164, -30, 0, 0.3, 0.2, 0), leftLeg = s(22), rightLeg = s(-28) } },
		{ 0.48, { torso = a(8, 4, 0, 0, 0, 0), head = a(-4, -2, 0), rightArm = a(150, 6, 0, 0, 0.25, 0), leftArm = a(142, -34, 0, 0.3, 0.15, 0), leftLeg = s(18), rightLeg = s(-20) }, ease = "settle" },
	},
	BladeFall = { -- and all the way down, off the ground and into it
		{ 0.1, { torso = a(24, -8, 0, 0, 0.7, 0.2), head = a(-10, 6, 0), rightArm = a(196, 4, 0, 0, 0.35, 0.15), leftArm = a(188, -26, 0, 0.3, 0.25, 0.15), leftLeg = a(40, 0, 0, 0, 0.5, 0), rightLeg = a(-36, 0, 0) }, ease = "settle", loose = 1 },
		{ 0.165, { torso = a(-46, 4, 0, 0, -1.2, -0.9), head = a(24, -2, 0), rightArm = a(52, 12, 0, 0, 0, -0.9), leftArm = a(52, -34, 0, 0.25, 0, -0.8), leftLeg = s(62), rightLeg = s(-58) }, ease = "snap" },
		{ 0.4, { torso = a(-50, 6, 0, 0, -1.3, -0.9), head = a(26, -4, 0), rightArm = a(44, 12, 0, 0, 0, -0.85), leftArm = a(46, -34, 0, 0.25, 0, -0.75), leftLeg = s(64), rightLeg = s(-60) }, ease = "settle" },
		{ 0.8, { torso = a(-7, -20, 0, 0, -0.26, 0), head = a(3, 18, 0), rightArm = a(56, 26, 0, -0.2, 0, -0.25), leftArm = a(64, -48, 0, 0.32, 0, -0.2), leftLeg = s(20), rightLeg = s(-20) }, ease = "settle" },
	},
	BladeCharge = { -- held back at the hip, point behind
		arms = "BladeChargeArms", upper = true,
		{ 0.16, { torso = a(-14, -64, 0, 0, -0.75, 0.3), head = a(4, 56, 0), rightArm = a(30, -30, 0, 0, 0, 0.5), leftArm = a(54, -56, 0, 0.35, 0, 0.1), leftLeg = s(46), rightLeg = s(-42) }, ease = "snap" },
		{ 0.5, { torso = a(-18, -76, 0, 0, -1, 0.4), head = a(4, 66, 0), rightArm = a(26, -36, 0, 0, 0, 0.65), leftArm = a(54, -60, 0, 0.35, 0, 0.15), leftLeg = s(54), rightLeg = s(-50) }, ease = "settle" },
		{ 6, { torso = a(-19, -78, 0, 0, -1.04, 0.42), head = a(4, 68, 0), rightArm = a(26, -37, 0, 0, 0, 0.68), leftArm = a(54, -60, 0, 0.35, 0, 0.15), leftLeg = s(55), rightLeg = s(-51) } },
	},
	BladeChargeArms = {
		upper = true,
		{ 0.16, { torso = a(-6, -22, 0, 0, 0, 0.1), rightArm = a(60, -26, 0, 0.1, 0, 0.25), leftArm = a(66, -50, 0, 0.3, 0, 0) }, ease = "snap" },
		{ 0.5, { torso = a(-6, -30, 0, 0, 0, 0.16), rightArm = a(56, -34, 0, 0.1, 0, 0.4), leftArm = a(64, -54, 0, 0.3, 0, 0.05) }, ease = "settle" },
		{ 6, { torso = a(-6, -30, 0, 0, 0, 0.18), rightArm = a(56, -35, 0, 0.1, 0, 0.44), leftArm = a(64, -54, 0, 0.3, 0, 0.05) } },
	},
	BladeLunge = { -- one long step, and the edge through everything in front of it
		{ 0.05, { torso = a(-26, -60, 0, 0, -1, -0.3), head = a(12, 52, 0), rightArm = a(46, -44, 0, 0, 0, 0.3), leftArm = a(58, -58, 0, 0.3, 0, -0.1), leftLeg = s(60), rightLeg = s(-56) }, ease = "settle" },
		{ 0.145, { torso = a(-32, 58, 0, 0, -1.2, -1.5), head = a(14, -50, 0), rightArm = a(90, 20, 0, 0, 0.1, -1.2), leftArm = a(80, -22, 0, 0.15, 0, -0.7), leftLeg = s(-60), rightLeg = s(68) }, ease = "snap" },
		{ 0.34, { torso = a(-30, 84, 0, 0, -1.2, -1.1), head = a(12, -70, 0), rightArm = a(80, 52, 0, -0.1, 0.05, -0.8), leftArm = a(60, 10, 0, 0, 0, -0.4), leftLeg = s(-58), rightLeg = s(66) }, ease = "settle" },
		{ 0.92, { torso = a(-7, -20, 0, 0, -0.26, 0), head = a(3, 18, 0), rightArm = a(56, 26, 0, -0.2, 0, -0.25), leftArm = a(64, -48, 0, 0.32, 0, -0.2), leftLeg = s(-18), rightLeg = s(20) }, ease = "settle" },
	},

	-- Holding all six on one arm: a horse stance, the fist at the hip, the other hand on it.
	RingGather = {
		arms = "RingGatherArms", upper = true,
		{ 0.16, { torso = a(-10, -74, 0, 0, -0.85, 0.3), head = a(2, 64, 0), rightArm = a(48, -34, 0, 0.05, 0, 0.5), leftArm = a(58, -42, 0, 0.35, 0, -0.1), leftLeg = s(48), rightLeg = s(-44) }, ease = "snap" },
		{ 0.42, { torso = a(-14, -86, 0, 0, -1.1, 0.36), head = a(2, 74, 0), rightArm = a(52, -40, 0, 0.05, 0, 0.62), leftArm = a(62, -46, 0, 0.35, 0, -0.05), leftLeg = s(54), rightLeg = s(-50) }, ease = "settle" },
		{ 6, { torso = a(-15, -88, 0, 0, -1.14, 0.38), head = a(2, 76, 0), rightArm = a(54, -42, 0, 0.05, 0, 0.66), leftArm = a(62, -46, 0, 0.35, 0, -0.05), leftLeg = s(55), rightLeg = s(-51) } },
	},
	RingGatherArms = {
		upper = true,
		{ 0.16, { torso = a(-6, -20, 0, 0, 0, 0.2), rightArm = a(62, 0, 0, 0.1, 0.05, 0.3), leftArm = a(80, -44, 0, 0.3, 0, -0.1) }, ease = "snap" },
		{ 0.5, { torso = a(-6, -26, 0, 0, 0, 0.26), rightArm = a(66, 0, 0, 0.1, 0.05, 0.42), leftArm = a(82, -48, 0, 0.3, 0, -0.05) }, ease = "settle" },
		{ 6, { torso = a(-6, -26, 0, 0, 0, 0.28), rightArm = a(67, 0, 0, 0.1, 0.05, 0.46), leftArm = a(82, -48, 0, 0.3, 0, -0.05) } },
	},
	RingSixfold = {
		{ 0.115, { torso = a(-28, 84, 0, 0, -1.05, -1.55), head = a(12, -70, 0), rightArm = a(98, -76, 0, 0, 0.14, -1.4), leftArm = a(-6, 20, -46, 0, 0, 0.45), leftLeg = s(68), rightLeg = s(-64) }, ease = "snap" },
		{ 0.22, { torso = a(24, 40, 10, 0, -0.6, 0.85), head = a(-14, -30, 0), rightArm = a(168, -30, 0, 0, 0.34, 0), leftArm = a(-30, 20, -76, 0, 0, 0.4), leftLeg = s(30), rightLeg = s(-74) }, ease = "snap" }, -- it throws the arm over their head
		{ 0.52, { torso = a(14, 44, 7, 0, -0.8, 0.65), head = a(-8, -34, 0), rightArm = a(146, -34, 0, 0, 0.24, -0.1), leftArm = a(-20, 20, -66, 0, 0, 0.4), leftLeg = s(38), rightLeg = s(-68) }, ease = "settle" },
		{ 0.8, { torso = a(-2, 26, 2, 0, -0.7, 0.25), head = a(0, -20, 0), rightArm = a(104, -18, 0, 0, 0.1, -0.2), leftArm = a(24, 14, -40, 0, 0, 0.2), leftLeg = s(40), rightLeg = s(-52) } },
		{ 1.1, { torso = a(-5, -28, 0, 0, -0.26, 0), head = a(2, 24, 0), rightArm = a(54, 14, 6), leftArm = a(80, 2, 0), leftLeg = s(22), rightLeg = s(-22) }, ease = "settle" },
	},
	-- Both arms crossed over the chest, then flung wide as the rings break loose.
	RingOrbit = {
		arms = "RingOrbitArms",
		{ 0.13, { torso = a(-26, 0, 0, 0, -0.8, 0), head = a(-14, 0, 0), rightArm = a(98, 70, 0, -0.2, 0.05, -0.2), leftArm = a(90, -70, 0, 0.2, -0.05, -0.1), leftLeg = s(34), rightLeg = s(-34) }, ease = "snap" },
		{ 0.23, { torso = a(18, 0, 0, 0, 0.35, 0.1), head = a(16, 0, 0), rightArm = a(-14, 0, 78, 0, 0.1, 0), leftArm = a(-14, 0, -78, 0, 0.1, 0), leftLeg = a(10, 0, -6), rightLeg = a(-14, 0, 6) }, ease = "snap", loose = 1 },
		{ 0.36, { torso = a(14, 0, 0, 0, 0.1, 0.05), head = a(12, 0, 0), rightArm = a(-10, 0, 66, 0, 0.1, 0), leftArm = a(-10, 0, -66, 0, 0.1, 0), leftLeg = s(12), rightLeg = s(-14) }, ease = "settle" },
		{ 0.5, { torso = a(-4, -28, 0, 0, -0.24, 0), head = a(2, 24, 0), rightArm = a(54, 14, 6), leftArm = a(80, 2, 0), leftLeg = s(18), rightLeg = s(-18) }, ease = "settle" },
	},
	RingOrbitArms = {
		{ 0.13, { torso = a(-6, 0, 0), rightArm = a(92, 58, 0, -0.1, 0, -0.2), leftArm = a(86, -58, 0, 0.1, 0, -0.1) }, ease = "snap" },
		{ 0.23, { torso = a(6, 0, 0), rightArm = a(66, -46, 0, 0.1, 0, 0), leftArm = a(66, 46, 0, -0.1, 0, 0) }, ease = "snap" },
		{ 0.5, { torso = a(-4, 0, 0), rightArm = a(58, 14, 0), leftArm = a(78, -8, 0) }, ease = "settle" },
	},
	-- Feet together on the rings, then away.
	RingStep = {
		{ 0.07, { torso = a(-26, 0, 0, 0, -0.5, 0), head = a(18, 0, 0), rightArm = a(20, 0, 50), leftArm = a(20, 0, -50), rightLeg = a(70, 0, 0, 0, 0.9, -0.2), leftLeg = a(62, 0, 0, 0, 0.8, -0.2) }, ease = "snap", loose = 1 },
		{ 0.16, { torso = a(8, 30, 0, 0, 0.3, 0), head = a(4, -20, 0), rightArm = a(-30, 0, 30), leftArm = a(150, -10, 0, 0, 0.2, -0.1), rightLeg = a(-30, 0, 0), leftLeg = a(46, 0, 0, 0, 0.5, 0) }, ease = "snap", loose = 1 },
		{ 0.36, { torso = a(-6, 10, 0, 0, 0.1, 0), head = a(4, -8, 0), rightArm = a(16, 0, 56), leftArm = a(40, 0, -50), rightLeg = a(20, 0, 0, 0, 0.3, 0), leftLeg = a(-16, 0, 0) }, loose = 1 },
	},

	-- The bow. Side on, the left arm out and the right hand pulled back to the cheek. The
	-- second frame of BowDraw is a full draw, and comes at Weapons.Bow.drawTime.
	BowDraw = {
		upper = true, exact = true,
		{ 0.1, { torso = a(-3, -48, 0, 0, -0.12, -0.05), head = a(1, 43, 0), leftArm = a(90, 48, 0, 0, 0.05, -0.5), rightArm = a(88, 60, 0, 0, 0.06, -0.75), leftLeg = s(24), rightLeg = s(-22) }, ease = "settle" },
		{ 0.72, { torso = a(-1, -70, 0, 0, -0.2, 0.08), head = a(1, 63, 0), leftArm = a(92, 70, 0, 0, 0.08, -0.62), rightArm = a(91, 88, 0, 0.1, 0.16, 0.3), leftLeg = s(32), rightLeg = s(-30) } },
		{ 30, { torso = a(-1, -71, 0, 0, -0.21, 0.09), head = a(1, 64, 0), leftArm = a(92, 71, 0, 0, 0.08, -0.62), rightArm = a(91, 88, 0, 0.1, 0.16, 0.32), leftLeg = s(32), rightLeg = s(-30) } },
	},
	BowRelease = {
		upper = true, exact = true,
		{ 0.05, { torso = a(6, -82, 0, 0, -0.16, 0.2), head = a(-3, 74, 0), leftArm = a(98, 84, 0, 0, 0.1, -0.7), rightArm = a(84, 6, 14, 0.15, 0.1, 0.7), leftLeg = s(30), rightLeg = s(-34) }, ease = "snap" },
		{ 0.16, { torso = a(3, -76, 0, 0, -0.16, 0.12), head = a(-1, 69, 0), leftArm = a(90, 76, 0, 0, 0.06, -0.6), rightArm = a(66, -10, 18, 0.1, 0.05, 0.55), leftLeg = s(28), rightLeg = s(-30) } },
		{ 0.34, { torso = a(-4, -30, 0, 0, -0.1, 0), head = a(2, 26, 0), leftArm = a(62, 18, 0, 0.05, 0, -0.3), rightArm = a(48, 34, 0, -0.1, 0, -0.2), leftLeg = s(16), rightLeg = s(-14) }, ease = "settle" },
	},
	BowVolley = { -- low, with the bow turned flat
		upper = true, exact = true,
		{ 0.1, { torso = a(-10, -62, 0, 0, -0.5, 0.1), head = a(4, 56, 0), leftArm = a(84, 62, 0, 0, 0, -0.55), rightArm = a(84, 84, 0, 0.1, 0.05, -0.2), leftLeg = s(40), rightLeg = s(-38) }, ease = "snap" },
		{ 0.195, { torso = a(-8, -78, 0, 0, -0.6, 0.16), head = a(3, 70, 0), leftArm = a(88, 78, 0, 0, 0.02, -0.62), rightArm = a(86, 92, 0, 0.1, 0.08, 0.34), leftLeg = s(44), rightLeg = s(-42) }, ease = "settle" },
		{ 0.25, { torso = a(8, -92, 0, 0, -0.5, 0.35), head = a(-4, 82, 0), leftArm = a(98, 92, 0, 0, 0.1, -0.75), rightArm = a(70, -14, 26, 0.15, 0.1, 0.8), leftLeg = s(38), rightLeg = s(-48) }, ease = "snap" },
		{ 0.42, { torso = a(4, -80, 0, 0, -0.45, 0.2), head = a(-2, 72, 0), leftArm = a(92, 80, 0, 0, 0.06, -0.62), rightArm = a(58, -10, 24, 0.1, 0.05, 0.6), leftLeg = s(36), rightLeg = s(-42) } },
		{ 0.62, { torso = a(-4, -28, 0, 0, -0.1, 0), head = a(2, 24, 0), leftArm = a(60, 16, 0, 0.05, 0, -0.3), rightArm = a(46, 34, 0, -0.1, 0, -0.2), leftLeg = s(14), rightLeg = s(-14) }, ease = "settle" },
	},
	BowRain = { -- straight up into the sky
		upper = true, exact = true,
		{ 0.13, { torso = a(14, -56, 0, 0, -0.4, 0.1), head = a(24, 48, 0), leftArm = a(136, 56, 0, 0, 0.2, -0.4), rightArm = a(128, 70, 0, 0.05, 0.2, -0.4), leftLeg = s(34), rightLeg = s(-32) }, ease = "snap" },
		{ 0.255, { torso = a(20, -66, 0, 0, -0.55, 0.2), head = a(30, 56, 0), leftArm = a(150, 64, 0, 0, 0.28, -0.4), rightArm = a(136, 82, 0, 0.1, 0.24, 0.2), leftLeg = s(38), rightLeg = s(-38) }, ease = "settle" },
		{ 0.31, { torso = a(8, -76, 0, 0, -0.75, 0.1), head = a(28, 66, 0), leftArm = a(158, 70, 0, 0, 0.36, -0.3), rightArm = a(60, -10, 30, 0.1, 0.05, 0.6), leftLeg = s(42), rightLeg = s(-42) }, ease = "snap" },
		{ 0.48, { torso = a(8, -66, 0, 0, -0.55, 0.05), head = a(24, 58, 0), leftArm = a(140, 60, 0, 0, 0.24, -0.3), rightArm = a(50, 0, 24, 0.05, 0, 0.4), leftLeg = s(36), rightLeg = s(-36) } },
		{ 0.7, { torso = a(-4, -28, 0, 0, -0.1, 0), head = a(2, 24, 0), leftArm = a(60, 16, 0, 0.05, 0, -0.3), rightArm = a(46, 34, 0, -0.1, 0, -0.2), leftLeg = s(14), rightLeg = s(-14) }, ease = "settle" },
	},
	BowHorizon = { -- down on one knee, everything drawn back, and thrown over backwards
		exact = true,
		{ 0.3, { torso = a(-14, -40, 0, 0, -0.9, 0.1), head = a(10, 36, 0), leftArm = a(70, 40, 0, 0, 0, -0.4), rightArm = a(66, 54, 0, 0, 0, -0.5), leftLeg = s(56), rightLeg = s(-52) }, ease = "settle" },
		{ 1.1, { torso = a(-2, -80, 0, 0, -1.15, 0.3), head = a(2, 72, 0), leftArm = a(92, 80, 0, 0, 0.1, -0.75), rightArm = a(92, 98, 0, 0.15, 0.2, 0.6), leftLeg = s(66), rightLeg = s(-60) }, ease = "settle" },
		{ 1.25, { torso = a(-2, -82, 0, 0, -1.2, 0.34), head = a(2, 74, 0), leftArm = a(92, 82, 0, 0, 0.1, -0.78), rightArm = a(92, 99, 0, 0.15, 0.2, 0.66), leftLeg = s(66), rightLeg = s(-60) } },
		{ 1.31, { torso = a(26, -100, 0, 0, -0.7, 1.3), head = a(-16, 88, 0), leftArm = a(116, 96, 0, 0, 0.24, -0.8), rightArm = a(56, -30, 48, 0.2, 0.1, 0.9), leftLeg = s(30), rightLeg = s(-74) }, ease = "snap" },
		{ 1.7, { torso = a(16, -88, 0, 0, -0.75, 1), head = a(-8, 78, 0), leftArm = a(104, 86, 0, 0, 0.16, -0.6), rightArm = a(44, -20, 40, 0.1, 0.05, 0.6), leftLeg = s(36), rightLeg = s(-66) }, ease = "settle" },
		{ 2.1, { torso = a(-4, -28, 0, 0, -0.14, 0), head = a(2, 24, 0), leftArm = a(60, 16, 0, 0.05, 0, -0.3), rightArm = a(46, 34, 0, -0.1, 0, -0.2), leftLeg = s(16), rightLeg = s(-16) }, ease = "settle" },
	},

	-- The quick blast of each element. They leave the right arm alone, since it may be
	-- holding the sword, and start fast enough to come straight out of a punch.
	LightPalm = {
		{ 0.03, { torso = a(-2, 34, 0, 0, -0.2, 0.2), head = a(2, -28, 0), leftArm = a(72, 52, 0, 0, 0.05, 0.5), leftLeg = s(10), rightLeg = s(-16) }, ease = "snap" },
		{ 0.075, { torso = a(-16, -54, 0, 0, -0.34, -0.8), head = a(6, 45, 0), leftArm = a(94, 48, 0, 0, 0.08, -1.1), leftLeg = s(38), rightLeg = s(-38) }, ease = "snap" },
		{ 0.17, { torso = a(-9, -46, 0, 0, -0.3, -0.45), head = a(3, 39, 0), leftArm = a(104, 40, 0, 0, 0.1, -0.7), leftLeg = s(36), rightLeg = s(-36) }, ease = "settle" }, -- it kicks back
		{ 0.32, { torso = a(-6, -14, 0, 0, -0.16, -0.05), head = a(2, 12, 0), leftArm = GUARD_LEFT, leftLeg = s(14), rightLeg = s(-14) }, ease = "settle" },
	},
	FlareSweep = { -- the back of the hand, from the right hip out to the left
		{ 0.04, { torso = a(-12, -58, 0, 0, -0.45, 0.1), head = a(6, 48, 0), leftArm = a(48, -72, 0, 0.2, 0, -0.1), leftLeg = s(20), rightLeg = s(-24) }, ease = "snap" },
		{ 0.085, { torso = a(-14, 42, 6, 0, -0.35, -0.6), head = a(6, -34, 0), leftArm = a(92, 18, 0, 0, 0.1, -0.85), leftLeg = s(30), rightLeg = s(-34) }, ease = "snap" },
		{ 0.18, { torso = a(-10, 66, 8, 0, -0.32, -0.45), head = a(4, -54, 0), leftArm = a(96, 74, 0, -0.1, 0.12, -0.45), leftLeg = s(30), rightLeg = s(-34) }, ease = "settle" },
		{ 0.36, { torso = a(-6, 0, 0, 0, -0.18, -0.05), head = a(2, 0, 0), leftArm = GUARD_LEFT, leftLeg = s(14), rightLeg = s(-14) }, ease = "settle" },
	},
	RockStomp = { -- a foot comes down, and the fist drags the ground up
		{ 0.055, { torso = a(6, 18, 0, 0, 0.25, 0), head = a(-2, -14, 0), leftArm = a(6, 0, -16, 0, -0.15, 0.1), rightLeg = a(74, 0, 0, 0, 0.75, -0.2), leftLeg = a(-6, 0, 0) }, ease = "snap", loose = 1 },
		{ 0.1, { torso = a(-30, -16, 0, 0, -0.75, -0.4), head = a(16, 12, 0), leftArm = a(38, 8, 0, 0, -0.2, -0.4), rightLeg = s(42), leftLeg = s(-36) }, ease = "snap" },
		{ 0.17, { torso = a(-6, -30, 0, 0, -0.45, -0.35), head = a(12, 24, 0), leftArm = a(138, 16, 0, 0, 0.25, -0.65), rightLeg = s(40), leftLeg = s(-34) }, ease = "snap" },
		{ 0.27, { torso = a(-2, -34, 0, 0, -0.4, -0.3), head = a(12, 27, 0), leftArm = a(148, 12, 0, 0, 0.25, -0.5), rightLeg = s(40), leftLeg = s(-34) } },
		{ 0.44, { torso = a(-6, -8, 0, 0, -0.2, 0), head = a(2, 8, 0), leftArm = GUARD_LEFT, rightLeg = s(16), leftLeg = s(-16) }, ease = "settle" },
	},

	-- An enemy that has been stunned: thrown back, then swaying on its feet. It is
	-- played so that the whole of it lasts as long as the stun.
	Stunned = {
		{ 0.07, { torso = a(22, 16, -8, 0, -0.15, 0.35), head = a(34, -26, 12), rightArm = a(-34, 0, 38), leftArm = a(-26, 0, -44), rightLeg = s(20), leftLeg = s(-26) }, ease = "snap" },
		{ 0.3, { torso = a(-24, -10, 7, 0.1, -0.6, 0), head = a(-34, 10, -10), rightArm = a(30, 0, 10), leftArm = a(22, 0, -4), rightLeg = s(16), leftLeg = s(-22) }, ease = "settle" },
		{ 0.6, { torso = a(-27, 10, -6, -0.12, -0.7, 0), head = a(-38, -8, 8), rightArm = a(24, 0, 2), leftArm = a(32, 0, -12), rightLeg = s(18), leftLeg = s(-22) }, ease = "settle" },
		{ 0.9, { torso = a(-22, -6, 5, 0.08, -0.55, 0), head = a(-28, 6, -6), rightArm = a(30, 0, 10), leftArm = a(24, 0, -4), rightLeg = s(16), leftLeg = s(-20) }, ease = "settle" },
		{ 1, { torso = a(-8, 0, 0, 0, -0.25, 0), head = a(4, 0, 0), rightArm = a(40, 0, 6), leftArm = a(40, 0, -6), rightLeg = s(12), leftLeg = s(-14) }, ease = "settle" },
	},

	-- The move of each element.
	LightBarrage = {}, -- filled in below, like the one with a sword
	LightFlurry = {},
	FireThrow = {
		{ 0.1, { torso = a(-6, -64, 0, 0, -0.4, 0.3), head = a(2, 54, 0), rightArm = a(84, -92, 0, 0.1, 0.1, 0.55), leftArm = a(92, 52, 0, 0, 0.05, -0.5), leftLeg = s(28), rightLeg = s(-26) }, ease = "snap" },
		{ 0.16, { torso = a(-22, 60, 0, 0, -0.4, -0.85), head = a(8, -50, 0), rightArm = a(96, -52, 0, 0, 0.1, -1.05), leftArm = a(6, 10, -30, 0, 0, 0.4), leftLeg = s(42), rightLeg = s(-40) }, ease = "snap" },
		{ 0.27, { torso = a(-24, 68, 0, 0, -0.44, -0.85), head = a(8, -56, 0), rightArm = a(88, -46, 0, 0, 0.05, -0.85), leftArm = a(-10, 10, -34, 0, 0, 0.4), leftLeg = s(42), rightLeg = s(-40) } },
		{ 0.44, { torso = a(-6, 8, 0, 0, -0.2, 0), head = a(2, -6, 0), rightArm = GUARD_RIGHT, leftArm = GUARD_LEFT, leftLeg = s(16), rightLeg = s(-16) }, ease = "settle" },
	},
	RockBrace = { -- a leap in the air, down on one knee, and up again coated in stone
		{ 0.13, { torso = a(16, 0, 0, 0, 0.7, 0.2), head = a(-4, 0, 0), rightArm = a(184, 0, -8, 0, 0.3, 0), leftArm = a(150, 0, -30, 0, 0.1, 0), rightLeg = a(-40, 0, 0), leftLeg = a(44, 0, 0, 0, 0.45, 0) }, ease = "settle", loose = 1 },
		{ 0.21, { torso = a(-44, 16, 0, 0, -1.6, -0.3), head = a(14, -12, 0), rightArm = a(46, 10, 0, 0, -0.5, -0.6), leftArm = a(-40, 0, -34), rightLeg = a(-86, 0, 0, 0, -1.5, 0.2), leftLeg = a(58, 0, 0, 0, -0.95, -0.3) }, ease = "snap" },
		{ 0.36, { torso = a(-40, 14, 0, 0, -1.55, -0.3), head = a(20, -12, 0), rightArm = a(46, 10, 0, 0, -0.5, -0.6), leftArm = a(-34, 0, -30), rightLeg = a(-86, 0, 0, 0, -1.5, 0.2), leftLeg = a(58, 0, 0, 0, -0.95, -0.3) } },
		{ 0.6, { torso = a(4, -8, 0, 0, -0.1, 0), head = a(-4, 6, 0), rightArm = a(74, 40, 0, -0.1, 0, -0.1), leftArm = a(20, 0, -14), rightLeg = s(-12), leftLeg = s(12) }, ease = "settle" },
	},

	-- Dashes. Times fit a 0.2 second dash; longer ones play slower.
	DashForward = {
		{ 0.05, { torso = a(-46, 0, 0, 0, -0.85, -0.3), head = a(34, 0, 0), rightArm = a(-52, 0, 16), leftArm = a(-52, 0, -16), rightLeg = a(66, 0, 0, 0, 0.45, -0.2), leftLeg = a(-52, 0, 0, 0, 0.1, 0) } },
		{ 0.17, { torso = a(-50, 0, 0, 0, -0.95, -0.35), head = a(38, 0, 0), rightArm = a(-70, 0, 20), leftArm = a(-70, 0, -20), rightLeg = a(58, 0, 0, 0, 0.4, -0.2), leftLeg = a(-62, 0, 0, 0, 0.15, 0) } },
		{ 0.27, { torso = a(-16, 0, 0, 0, -0.55, 0), head = a(10, 0, 0), rightArm = a(24, 0, 18), leftArm = a(-20, 0, -18), rightLeg = a(34, 0, 0), leftLeg = a(-28, 0, 0) } },
	},
	DashBack = {
		{ 0.05, { torso = a(20, 0, 0, 0, -0.5, 0.25), head = a(-14, 0, 0), rightArm = a(76, 16, 0, 0, 0, -0.25), leftArm = a(76, -16, 0, 0, 0, -0.25), rightLeg = a(52, 0, 0, 0, 0.35, 0), leftLeg = a(24, 0, 0, 0, 0.1, 0) } },
		{ 0.17, { torso = a(26, 0, 0, 0, -0.65, 0.35), head = a(-18, 0, 0), rightArm = a(88, 10, 0, 0, 0, -0.35), leftArm = a(88, -10, 0, 0, 0, -0.35), rightLeg = a(62, 0, 0, 0, 0.3, 0), leftLeg = a(36, 0, 0, 0, 0.1, 0) } },
		{ 0.27, { torso = a(-14, 0, 0, 0, -0.7, 0), head = a(8, 0, 0), rightArm = a(40, 8, 10), leftArm = a(40, -8, -10), rightLeg = a(36, 0, 0), leftLeg = a(-32, 0, 0) } },
	},
	DashRight = {
		{ 0.05, { torso = a(-14, -34, -26, 0.25, -0.6, 0), head = a(8, 30, 14), rightArm = a(24, -40, 40), leftArm = a(64, 44, 0, 0, 0, -0.2), rightLeg = a(48, -72, 0, 0, 0.35, 0), leftLeg = a(-50, -72, 0, 0, 0.05, 0) } },
		{ 0.17, { torso = a(-16, -42, -32, 0.35, -0.75, 0), head = a(10, 36, 18), rightArm = a(-30, 0, 34), leftArm = a(76, 58, 0, 0, 0, -0.25), rightLeg = a(42, -76, 0, 0, 0.3, 0), leftLeg = a(-60, -76, 0, 0, 0.1, 0) } },
		{ 0.27, { torso = a(-10, -14, 10, 0, -0.6, 0), head = a(6, 12, -4), rightArm = a(46, 6, 16), leftArm = a(40, -10, -10), rightLeg = a(24, -40, 0), leftLeg = a(-22, -30, 0) } },
	},
	DashLeft = {
		{ 0.05, { torso = a(-14, 34, 26, -0.25, -0.6, 0), head = a(8, -30, -14), leftArm = a(24, 40, -40), rightArm = a(64, -44, 0, 0, 0, -0.2), leftLeg = a(48, 72, 0, 0, 0.35, 0), rightLeg = a(-50, 72, 0, 0, 0.05, 0) } },
		{ 0.17, { torso = a(-16, 42, 32, -0.35, -0.75, 0), head = a(10, -36, -18), leftArm = a(-30, 0, -34), rightArm = a(76, -58, 0, 0, 0, -0.25), leftLeg = a(42, 76, 0, 0, 0.3, 0), rightLeg = a(-60, 76, 0, 0, 0.1, 0) } },
		{ 0.27, { torso = a(-10, 14, -10, 0, -0.6, 0), head = a(6, -12, 4), leftArm = a(46, -6, -16), rightArm = a(40, 10, 10), leftLeg = a(24, 40, 0), rightLeg = a(-22, 30, 0) } },
	},
	Ram = { -- shoulder first
		{ 0.05, { torso = a(-34, 62, 0, 0, -0.8, -0.4), head = a(20, -52, 0), rightArm = a(58, 66, 0, -0.2, 0, -0.1), leftArm = a(-36, 0, -22), rightLeg = s(52), leftLeg = s(-50) }, ease = "snap" },
		{ 0.17, { torso = a(-40, 66, 0, 0, -0.9, -0.5), head = a(24, -56, 0), rightArm = a(58, 70, 0, -0.2, 0, -0.1), leftArm = a(-50, 0, -26), rightLeg = s(-48), leftLeg = s(50) } },
		{ 0.24, { torso = a(-24, 30, 0, 0, -0.7, -0.2), head = a(14, -24, 0), rightArm = a(60, 30, 0, -0.1, 0, -0.2), leftArm = a(10, 0, -18), rightLeg = s(-34), leftLeg = s(36) }, ease = "settle" },
	},
	-- Evade Step spins the whole body once, towards the side it goes.
	EvadeRight = {
		spin = Vector3.new(0, -360, 0), spinEnds = 0.24, spinLimbs = { "torso", "rightLeg", "leftLeg" },
		{ 0.07, { torso = a(-18, -120, -14, 0, -0.7, 0), head = a(10, 40, 0), rightArm = a(50, 60, 0), leftArm = a(50, -60, 0), rightLeg = a(30, -120, 0), leftLeg = a(-30, -120, 0) } },
		{ 0.15, { torso = a(-14, -250, -10, 0, -0.75, 0), head = a(8, -40, 0), rightArm = a(60, 70, 0), leftArm = a(60, -70, 0), rightLeg = a(-26, -250, 0), leftLeg = a(26, -250, 0) } },
		{ 0.239, { torso = a(-12, -360, 0, 0, -0.6, 0), head = a(6, 0, 0), rightArm = a(56, 30, 0), leftArm = a(56, -30, 0), rightLeg = a(26, -360, 0), leftLeg = a(-26, -360, 0) } },
		{ 0.24, { torso = a(-12, 0, 0, 0, -0.6, 0), head = a(6, 0, 0), rightArm = a(56, 30, 0), leftArm = a(56, -30, 0), rightLeg = a(26, 0, 0), leftLeg = a(-26, 0, 0) } },
		{ 0.3, { torso = a(-8, 0, 0, 0, -0.4, 0), head = a(4, 0, 0), rightArm = a(56, 24, 0), leftArm = a(60, -24, 0), rightLeg = a(18, 0, 0), leftLeg = a(-18, 0, 0) } },
	},
	EvadeLeft = {
		spin = Vector3.new(0, 360, 0), spinEnds = 0.24, spinLimbs = { "torso", "rightLeg", "leftLeg" },
		{ 0.07, { torso = a(-18, 120, 14, 0, -0.7, 0), head = a(10, -40, 0), rightArm = a(50, 60, 0), leftArm = a(50, -60, 0), rightLeg = a(-30, 120, 0), leftLeg = a(30, 120, 0) } },
		{ 0.15, { torso = a(-14, 250, 10, 0, -0.75, 0), head = a(8, 40, 0), rightArm = a(60, 70, 0), leftArm = a(60, -70, 0), rightLeg = a(26, 250, 0), leftLeg = a(-26, 250, 0) } },
		{ 0.239, { torso = a(-12, 360, 0, 0, -0.6, 0), head = a(6, 0, 0), rightArm = a(56, 30, 0), leftArm = a(56, -30, 0), rightLeg = a(-26, 360, 0), leftLeg = a(26, 360, 0) } },
		{ 0.24, { torso = a(-12, 0, 0, 0, -0.6, 0), head = a(6, 0, 0), rightArm = a(56, 30, 0), leftArm = a(56, -30, 0), rightLeg = a(-26, 0, 0), leftLeg = a(26, 0, 0) } },
		{ 0.3, { torso = a(-8, 0, 0, 0, -0.4, 0), head = a(4, 0, 0), rightArm = a(56, 24, 0), leftArm = a(60, -24, 0), rightLeg = a(-18, 0, 0), leftLeg = a(18, 0, 0) } },
	},
	-- Instant Transmission: two fingers to the forehead, then a crouched arrival.
	Blink = {
		{ 0.06, { torso = a(-6, 10, 0, 0, -0.2, 0), head = a(-8, -6, 0), rightArm = a(142, 42, 0, -0.25, 0.1, -0.2), leftArm = a(-14, 0, -10), rightLeg = a(10, 0, 0), leftLeg = a(-10, 0, 0) } },
		{ 0.12, { torso = a(-6, 10, 0, 0, -0.2, 0), head = a(-8, -6, 0), rightArm = a(148, 44, 0, -0.25, 0.1, -0.2), leftArm = a(-14, 0, -10), rightLeg = a(10, 0, 0), leftLeg = a(-10, 0, 0) } },
		{ 0.17, { torso = a(-30, 0, 0, 0, -1, 0), head = a(16, 0, 0), rightArm = a(-30, 0, 26), leftArm = a(40, -10, 0), rightLeg = a(44, 0, 0), leftLeg = a(-38, 0, 0) } },
		{ 0.34, { torso = a(-22, 0, 0, 0, -0.75, 0), head = a(12, 0, 0), rightArm = a(-10, 0, 20), leftArm = a(36, -10, 0), rightLeg = a(36, 0, 0), leftLeg = a(-30, 0, 0) } },
	},
	Leap = {
		{ 0.12, { torso = a(-16, 0, 0, 0, 0.15, 0), head = a(16, 0, 0), rightArm = a(174, 0, -12), leftArm = a(174, 0, 12), rightLeg = a(44, 0, 0, 0, 0.4, 0), leftLeg = a(-24, 0, 0) }, ease = "snap", loose = 1 },
		{ 4, { torso = a(12, 0, 0), head = a(-12, 0, 0), rightArm = a(186, 0, -8), leftArm = a(186, 0, 8), rightLeg = a(-34, 0, 0), leftLeg = a(-46, 0, 0) }, loose = 1 },
	},
	Plunge = {
		{ 0.07, { torso = a(-46, 0, 0), head = a(28, 0, 0), rightArm = a(80, 10, 0, 0, 0, -0.55), leftArm = a(-40, 0, -26), rightLeg = a(-36, 0, 0), leftLeg = a(46, 0, 0, 0, 0.4, 0) }, ease = "snap", loose = 1 },
		{ 4, { torso = a(-50, 0, 0), head = a(30, 0, 0), rightArm = a(78, 10, 0, 0, 0, -0.6), leftArm = a(-52, 0, -30), rightLeg = a(-38, 0, 0), leftLeg = a(50, 0, 0, 0, 0.4, 0) }, loose = 1 },
	},
	Land = {
		{ 0.04, { torso = a(-46, 14, 0, 0, -1.6, -0.3), head = a(14, -12, 0), rightArm = a(46, 10, 0, 0, -0.5, -0.6), leftArm = a(-44, 0, -36), rightLeg = a(-86, 0, 0, 0, -1.5, 0.2), leftLeg = a(58, 0, 0, 0, -0.95, -0.3) }, ease = "snap" },
		{ 0.24, { torso = a(-42, 12, 0, 0, -1.5, -0.3), head = a(18, -10, 0), rightArm = a(44, 10, 0, 0, -0.4, -0.5), leftArm = a(-36, 0, -32), rightLeg = a(-86, 0, 0, 0, -1.5, 0.2), leftLeg = a(58, 0, 0, 0, -0.95, -0.3) } },
		{ 0.46, { torso = a(-6, 0, 0, 0, -0.2, 0), head = a(3, 0, 0), rightArm = a(50, 8, 0), leftArm = a(40, -8, 0), rightLeg = s(-16), leftLeg = s(16) }, ease = "settle" },
	},
	-- Katana. The four swings follow on from each other: where one ends, the next
	-- winds up.
	SlashDown = { -- "/": from high right to low left
		{ 0.095, { torso = a(8, -56, 0, 0, 0.05, 0.15), head = a(-2, 46, 0), rightArm = a(172, -32, 0, 0, 0.25, 0), leftArm = a(148, -52, 0, 0.3, 0.1, -0.1), leftLeg = s(16), rightLeg = s(-20) }, ease = "settle" },
		{ 0.165, { torso = a(-28, 60, 0, 0, -0.5, -0.55), head = a(12, -48, 0), rightArm = a(50, 40, 0, -0.1, 0, -0.6), leftArm = a(40, 24, 0, 0, 0, -0.2), leftLeg = s(40), rightLeg = s(-36) }, ease = "snap" },
		{ 0.25, { torso = a(-30, 74, 0, 0, -0.55, -0.5), head = a(12, -58, 0), rightArm = a(18, 60, 0, -0.15, 0, -0.4), leftArm = a(8, 20, -18), leftLeg = s(40), rightLeg = s(-36) } },
		{ 0.46, { torso = a(-12, 38, 0, 0, -0.25, -0.1), head = a(5, -30, 0), rightArm = a(34, 46, 0, -0.15, 0, -0.3), leftArm = a(40, -20, 0, 0.1, 0, -0.1), leftLeg = s(20), rightLeg = s(-20) }, ease = "settle" },
	},
	SlashAcross = { -- "\": from high left to low right
		{ 0.095, { torso = a(6, 58, 0, 0, 0.05, 0.1), head = a(-2, -46, 0), rightArm = a(156, 62, 0, -0.25, 0.2, -0.1), leftArm = a(150, 24, 0), rightLeg = s(16), leftLeg = s(-20) }, ease = "settle" },
		{ 0.165, { torso = a(-26, -54, 0, 0, -0.5, -0.55), head = a(10, 45, 0), rightArm = a(54, -38, 0, 0, 0, -0.6), leftArm = a(44, -40, 0, 0.2, 0, -0.2), rightLeg = s(40), leftLeg = s(-36) }, ease = "snap" },
		{ 0.25, { torso = a(-28, -70, 0, 0, -0.55, -0.5), head = a(10, 56, 0), rightArm = a(16, -50, 16, 0, 0, -0.35), leftArm = a(30, -30, 0, 0.2, 0, -0.1), rightLeg = s(40), leftLeg = s(-36) } },
		{ 0.46, { torso = a(-12, -30, 0, 0, -0.25, -0.1), head = a(5, 24, 0), rightArm = a(30, -30, 10, 0, 0, -0.2), leftArm = a(50, -36, 0, 0.2, 0, -0.2), rightLeg = s(20), leftLeg = s(-20) }, ease = "settle" },
	},
	SlashRise = { -- "/" again, but from low left up to high right
		{ 0.095, { torso = a(-30, 70, 0, 0, -0.85, 0), head = a(16, -56, 0), rightArm = a(16, 74, 0, -0.2, 0, -0.3), leftArm = a(-10, 0, -26), leftLeg = s(42), rightLeg = s(-40) }, ease = "settle" },
		{ 0.165, { torso = a(8, -46, 0, 0, 0.25, -0.3), head = a(4, 38, 0), rightArm = a(134, -40, 0, 0, 0.2, -0.5), leftArm = a(-36, 0, -36), leftLeg = s(22), rightLeg = s(-30) }, ease = "snap" },
		{ 0.25, { torso = a(14, -66, 0, 0, 0.3, -0.2), head = a(2, 54, 0), rightArm = a(170, -54, 0, 0, 0.25, -0.2), leftArm = a(-44, 0, -40), leftLeg = s(20), rightLeg = s(-28) } },
		{ 0.46, { torso = a(-4, -30, 0, 0, -0.1, 0), head = a(2, 24, 0), rightArm = a(110, -20, 0, 0, 0.1, -0.1), leftArm = a(40, -40, 0, 0.2, 0, -0.2), leftLeg = s(14), rightLeg = s(-16) }, ease = "settle" },
	},
	SlashSpin = { -- "\" with the whole body behind it, once round
		arms = "SlashAcross",
		spin = Vector3.new(0, -360, 0), spinEnds = 0.23, spinLimbs = { "torso" },
		{ 0.07, { torso = a(-8, 64, 0, 0, -0.55, 0), head = a(4, -50, 0), rightArm = a(130, 70, 0, -0.3, 0.1, -0.2), leftArm = a(70, 40, 0), leftLeg = s(-26), rightLeg = s(28) }, ease = "settle" },
		{ 0.229, { torso = a(-24, -416, 8, 0, 0.45, -0.5), head = a(10, 46, 0), rightArm = a(58, -40, 0, 0, 0, -0.55), leftArm = a(20, 0, -64), leftLeg = a(-40, 0, -6), rightLeg = a(44, 0, 6, 0, 0.35, 0) }, ease = "settle", loose = 1 },
		{ 0.23, { torso = a(-24, -56, 8, 0, 0.4, -0.5), head = a(10, 46, 0), rightArm = a(56, -40, 0, 0, 0, -0.55), leftArm = a(20, 0, -64), leftLeg = a(-40, 0, -6), rightLeg = a(44, 0, 6, 0, 0.35, 0) }, loose = 1 },
		{ 0.32, { torso = a(-34, -74, 0, 0, -0.85, -0.5), head = a(14, 60, 0), rightArm = a(20, -52, 14, 0, 0, -0.4), leftArm = a(-20, 0, -50), leftLeg = s(-42), rightLeg = s(44) }, ease = "rush" },
		{ 0.54, { torso = a(-8, -20, 0, 0, -0.2, 0), head = a(4, 16, 0), rightArm = a(44, 0, 0, 0, 0, -0.2), leftArm = a(54, -40, 0, 0.2, 0, -0.3), leftLeg = s(-16), rightLeg = s(16) }, ease = "settle" },
	},

	-- The one cut through everything: wound up behind the back, and let go with the whole body.
	WorldCut = {
		arms = "WorldCutArms",
		{ 0.13, { torso = a(4, -78, 0, 0, -0.7, 0.4), head = a(0, 66, 0), rightArm = a(112, -48, 0, 0, 0.15, 0.6), leftArm = a(96, -66, 0, 0.35, 0.1, 0), leftLeg = s(42), rightLeg = s(-46) }, ease = "settle" },
		{ 0.205, { torso = a(-26, 74, 0, 0, -1.05, -1.1), head = a(12, -62, 0), rightArm = a(78, 30, 0, 0, 0.05, -1.1), leftArm = a(20, 30, -50, 0, 0, 0.2), leftLeg = s(62), rightLeg = s(-58) }, ease = "snap" },
		{ 0.5, { torso = a(-24, 92, 0, 0, -1.05, -0.9), head = a(10, -76, 0), rightArm = a(60, 62, 0, -0.1, 0, -0.7), leftArm = a(4, 24, -66, 0, 0, 0.2), leftLeg = s(60), rightLeg = s(-56) }, ease = "settle" },
		{ 0.86, { torso = a(-8, -26, 0, 0, -0.26, 0), head = a(3, 24, 0), rightArm = a(76, 8, 6, 0, 0.05, -0.05), leftArm = a(84, -26, 0, 0.2, 0.05, -0.35), leftLeg = s(20), rightLeg = s(-20) }, ease = "settle" },
	},
	WorldCutArms = {
		{ 0.13, { torso = a(2, -40, 0, 0, 0, 0.1), rightArm = a(126, -30, 0, 0, 0.1, 0.2), leftArm = a(70, -40, 0, 0.2, 0, 0) }, ease = "settle" },
		{ 0.205, { torso = a(-14, 44, 0, 0, -0.1, -0.3), rightArm = a(66, 34, 0, 0, 0, -0.9), leftArm = a(30, 0, -30) }, ease = "snap" },
		{ 0.5, { torso = a(-14, 58, 0, 0, -0.1, -0.3), rightArm = a(34, 56, 0, -0.1, 0, -0.5), leftArm = a(20, 0, -36) }, ease = "settle" },
		{ 0.86, { torso = a(-6, -10, 0), rightArm = a(66, 8, 4), leftArm = a(70, -26, 0, 0.2, 0, -0.2) }, ease = "settle" },
	},
	WorldReady = { -- the blade turned over once, and up
		upper = true,
		{ 0.07, { torso = a(-10, 24, 0, 0, -0.3, 0), head = a(4, -20, 0), rightArm = a(30, 50, 0, -0.1, 0, -0.2), leftArm = a(56, -30, 0, 0.2, 0, -0.2) }, ease = "snap" },
		{ 0.18, { torso = a(2, -34, 0, 0, -0.2, 0), head = a(-1, 30, 0), rightArm = a(134, -10, 0, 0, 0.2, 0), leftArm = a(94, -34, 0, 0.2, 0.1, -0.2) }, ease = "snap" },
		{ 0.38, { torso = a(-8, -26, 0, 0, -0.26, 0), head = a(3, 24, 0), rightArm = a(76, 8, 6, 0, 0.05, -0.05), leftArm = a(84, -26, 0, 0.2, 0.05, -0.35) }, ease = "settle" },
	},
	WorldRest = { -- and lowered again
		upper = true,
		{ 0.1, { torso = a(-4, 14, 0, 0, -0.2, 0), head = a(2, -10, 0), rightArm = a(24, 34, 0, -0.1, 0, -0.1), leftArm = a(40, -36, 0, 0.2, 0, -0.1) }, ease = "snap" },
		{ 0.3, { torso = a(-4, 10, 0, 0, -0.08, 0), head = a(2, -8, 0), rightArm = a(52, 20, 0, -0.15, 0, -0.2), leftArm = a(58, -42, 0, 0.25, 0, -0.3) }, ease = "settle" },
	},

	-- Ultimates, as acted by a stunt double. Times match Config.ThousandCuts and
	-- Config.WorldEnder.
	CutsReady = { -- a hand up for the falling sword, then down as low as they can get
		{ 0.05, { torso = a(10, -16, 0, 0, -0.05, 0), head = a(30, 12, 0), rightArm = a(16, 0, 16), leftArm = a(4, 0, -14), rightLeg = s(-12), leftLeg = s(12) } },
		{ 0.4, { torso = a(16, -26, 0, 0, 0.05, 0), head = a(34, 20, 0), rightArm = a(172, -10, 8, 0.05, 0.75, 0), leftArm = a(-14, 0, -34, -0.15, 0, 0.15), rightLeg = s(-14), leftLeg = s(14) }, ease = "settle" },
		{ 0.52, { torso = a(-14, 10, 0, 0, -0.5, 0), head = a(26, -6, 0), rightArm = a(150, 4, 0, 0, 0.15, -0.1), leftArm = a(20, 0, -58, -0.4, 0.2, 0), rightLeg = s(-26), leftLeg = s(26) }, ease = "snap" }, -- the weight of it
		{ 0.78, { torso = a(4, -10, 0, 0, -0.2, 0), head = a(14, 8, 0), rightArm = a(138, 0, 10, 0, 0.25, 0), leftArm = a(-6, 0, -30, -0.2, 0, 0.1), rightLeg = s(-20), leftLeg = s(20) }, ease = "settle" },
		-- Far forward over a leg that is kicked right out, both arms swept back.
		{ 0.88, { torso = a(-58, 40, -8, 0, -1.55, -0.5), head = a(44, -34, 6, 0, 0.35, -0.3), rightArm = a(-52, 0, 66, 0.55, 0.2, 0.5), leftArm = a(60, -40, -62, -0.65, 0.1, -0.5), leftLeg = s(72, -0.15, 0, -1), rightLeg = s(-60, 0.25, 0, 0.5) }, ease = "snap" },
		{ 1.4, { torso = a(-52, 28, -6, 0, -1.5, -0.4), head = a(42, -24, 4, 0, 0.3, -0.25), rightArm = a(-66, 0, 84, 0.7, 0.35, 0.4), leftArm = a(44, -20, -84, -0.8, 0.2, -0.3), leftLeg = s(72, -0.15, 0, -1), rightLeg = s(-62, 0.25, 0, 0.55) }, ease = "settle" },
		{ 1.5, { torso = a(-34, 24, 0, 0, -1.35, -0.3), head = a(28, -20, 0, 0, 0.15, -0.1), rightArm = a(118, 4, 16, 0.4, 0.1, -0.35), leftArm = a(20, 0, -70, -0.6, 0.1, 0.2), leftLeg = s(66, -0.1, 0, -0.8), rightLeg = s(-60, 0.2, 0, 0.5) }, ease = "snap" }, -- the blade, across the eyes
		{ 2, { torso = a(-36, 28, 0, 0, -1.4, -0.35), head = a(30, -24, 0, 0, 0.15, -0.1), rightArm = a(118, 2, 20, 0.45, 0.1, -0.35), leftArm = a(16, 0, -74, -0.6, 0.1, 0.2), leftLeg = s(66, -0.1, 0, -0.8), rightLeg = s(-60, 0.2, 0, 0.5) } },
	},
	CutHigh = {
		{ 0.01, { torso = a(16, -34, 0), head = a(8, 24, 0), rightArm = a(178, -20, 0, 0, 0.3, 0), leftArm = a(150, -34, 0), rightLeg = a(-44, 0, 0), leftLeg = a(56, 0, 0, 0, 0.3, 0) }, loose = 1 },
		{ 0.06, { torso = a(-46, 40, 0, 0, 0, -0.3), head = a(24, -28, 0), rightArm = a(44, 32, 0, 0, 0, -0.6), leftArm = a(-34, 0, -26), rightLeg = a(50, 0, 0, 0, 0.3, 0), leftLeg = a(-56, 0, 0) }, ease = "snap", loose = 1 },
		{ 0.3, { torso = a(-50, 46, 0, 0, 0, -0.3), head = a(26, -32, 0), rightArm = a(34, 40, 0, 0, 0, -0.5), leftArm = a(-40, 0, -30), rightLeg = a(54, 0, 0, 0, 0.3, 0), leftLeg = a(-60, 0, 0) }, loose = 1 },
	},
	CutRise = {
		{ 0.01, { torso = a(-44, 52, 0), head = a(26, -40, 0), rightArm = a(4, 56, 0, -0.2, 0, -0.3), leftArm = a(-20, 0, -30), rightLeg = a(64, 0, 0, 0, 0.5, 0), leftLeg = a(-30, 0, 0) }, loose = 1 },
		{ 0.06, { torso = a(20, -62, 0, 0, 0.2, 0), head = a(4, 46, 0), rightArm = a(158, -52, 0, 0, 0.25, -0.3), leftArm = a(-44, 0, -34), rightLeg = a(-48, 0, 0), leftLeg = a(40, 0, 0, 0, 0.3, 0) }, ease = "snap", loose = 1 },
		{ 0.3, { torso = a(24, -72, 0, 0, 0.2, 0), head = a(4, 52, 0), rightArm = a(172, -58, 0, 0, 0.25, -0.2), leftArm = a(-48, 0, -38), rightLeg = a(-52, 0, 0), leftLeg = a(44, 0, 0, 0, 0.3, 0) }, loose = 1 },
	},
	CutAcross = {
		{ 0.01, { torso = a(-14, 84, 0), head = a(6, -62, 0), rightArm = a(88, 84, 0, -0.3, 0, -0.3), leftArm = a(60, -30, 0), rightLeg = a(30, 0, 0), leftLeg = a(-40, 0, 0) }, loose = 1 },
		{ 0.06, { torso = a(-18, -88, 0), head = a(8, 66, 0), rightArm = a(94, -76, 0, 0, 0, -0.4), leftArm = a(20, 0, -70), rightLeg = a(-58, 0, 0), leftLeg = a(62, 0, 0, 0, 0.4, 0) }, ease = "snap", loose = 1 },
		{ 0.3, { torso = a(-18, -104, 0), head = a(8, 74, 0), rightArm = a(92, -88, 0, 0, 0, -0.3), leftArm = a(10, 0, -80), rightLeg = a(-62, 0, 0), leftLeg = a(66, 0, 0, 0, 0.4, 0) }, loose = 1 },
	},
	CutBack = {
		{ 0.01, { torso = a(-10, -96, 0), head = a(4, 70, 0), rightArm = a(98, -84, 0, 0, 0, 0.2), leftArm = a(50, 20, 0), rightLeg = a(-34, 0, 0), leftLeg = a(44, 0, 0, 0, 0.3, 0) }, loose = 1 },
		{ 0.06, { torso = a(-30, 92, 10), head = a(14, -68, 0), rightArm = a(76, 60, 0, -0.2, 0, -0.6), leftArm = a(-50, 0, -40), rightLeg = a(70, 0, 0, 0, 0.5, 0), leftLeg = a(-64, 0, 0) }, ease = "snap", loose = 1 },
		{ 0.3, { torso = a(-32, 108, 12), head = a(14, -74, 0), rightArm = a(66, 72, 0, -0.2, 0, -0.5), leftArm = a(-56, 0, -46), rightLeg = a(74, 0, 0, 0, 0.5, 0), leftLeg = a(-68, 0, 0) }, loose = 1 },
	},
	CutThrust = {
		{ 0.01, { torso = a(-12, -78, 0, 0, 0, 0.3), head = a(6, 60, 0), rightArm = a(84, -84, 0, 0, 0, 0.7), leftArm = a(92, 60, 0, 0, 0, -0.4), rightLeg = a(-30, 0, 0), leftLeg = a(60, 0, 0, 0, 0.5, 0) }, loose = 1 },
		{ 0.06, { torso = a(-62, 70, 0, 0, 0, -0.6), head = a(50, -50, 0), rightArm = a(120, -30, 0, 0, 0.1, -0.9), leftArm = a(-70, 0, -20), rightLeg = a(-20, 0, 0), leftLeg = a(-34, 0, 0) }, ease = "snap", loose = 1 },
		{ 0.3, { torso = a(-66, 76, 0, 0, 0, -0.7), head = a(54, -54, 0), rightArm = a(124, -30, 0, 0, 0.1, -1), leftArm = a(-78, 0, -22), rightLeg = a(-24, 0, 0), leftLeg = a(-40, 0, 0) }, loose = 1 },
	},
	CutsReturn = { -- all in pieces, then low, and up with the blade on the shoulder
		{ 0.01, { torso = a(-70, 120, 30, 0, -0.9, -0.3), head = a(50, -60, 20, 0.4, 0.6, -0.4), rightArm = a(150, -70, 50, 0.9, 0.5, -0.4), leftArm = a(-80, 30, -70, -0.9, 0.3, 0.5), leftLeg = a(84, 0, -20, -0.5, 0.3, -0.8), rightLeg = a(-70, 0, 26, 0.6, 0.2, 0.7) }, loose = 1 },
		{ 0.13, { torso = a(-62, 58, -10, 0, -1.6, -0.6), head = a(40, -48, 6, 0, 0.3, -0.2), rightArm = a(20, 60, 20, 0.2, -0.1, -0.7), leftArm = a(-60, 0, -70, -0.7, 0.3, 0.4), leftLeg = s(-64, -0.3, 0, 0.6), rightLeg = s(70, 0.2, 0, -0.8) }, ease = "snap" },
		{ 0.3, { torso = a(-54, 66, -8, 0, -1.5, -0.5), head = a(34, -54, 4, 0, 0.25, -0.2), rightArm = a(10, 66, 30, 0.25, -0.1, -0.6), leftArm = a(-70, 0, -86, -0.75, 0.35, 0.35), leftLeg = s(-64, -0.3, 0, 0.6), rightLeg = s(70, 0.2, 0, -0.8) }, ease = "settle" },
		{ 0.44, { torso = a(6, -14, 3, 0, 0.1, 0.1), head = a(-2, 12, -3, 0, 0.12, 0), rightArm = a(150, 6, 14, 0.15, 0.35, 0), leftArm = a(30, 0, -44, -0.45, 0.15, -0.2), leftLeg = s(-16, -0.15, 0, 0), rightLeg = s(14, 0.15, 0, 0) }, ease = "snap" },
		{ 0.72, { torso = a(3, -10, 2, 0, -0.05, 0.05), head = a(-6, 14, -5), rightArm = a(116, 12, 6, 0.05, -0.12, 0.2), leftArm = a(-8, 0, -14, -0.12, 0, 0.1), leftLeg = s(-13, -0.12, 0, 0), rightLeg = s(11, 0.12, 0, 0) }, ease = "settle" },
		{ 1.8, { torso = a(4, -13, 2, 0, 0, 0.05), head = a(-8, 22, -7), rightArm = a(118, 12, 6, 0.05, -0.1, 0.2), leftArm = a(-4, 0, -12, -0.12, 0, 0.1), leftLeg = s(-13, -0.12, 0, 0), rightLeg = s(11, 0.12, 0, 0) } },
	},
	WorldEnder = {
		travel = {
			{ 0.8, Vector3.zero, Vector3.zero },
			{ 1.3, Vector3.new(0, 1, 3), Vector3.zero, ease = "settle" },
			{ 2.2, Vector3.new(0, 1.05, 4), Vector3.new(6, 0, 0), ease = "settle" },
			{ 2.6, Vector3.new(0, 1.05, 4), Vector3.new(6, 0, 0) },
			{ 2.75, Vector3.zero, Vector3.new(0, 360, 0), ease = "rush" },
		},
		{ 0.05, { torso = a(-8, 0, 0, 0, -0.6, 0), head = a(-6, 0, 0), rightArm = a(80, 24, 0), leftArm = a(80, -24, 0), rightLeg = s(-30), leftLeg = s(30) } },
		-- One knee down, both hands on the planted sword.
		{ 0.25, { torso = a(-18, 0, 0, 0, -1.55, 0.1), head = a(-20, 0, 0), rightArm = a(80, 36, 0, 0, -0.1, -0.35), leftArm = a(80, -36, 0, 0, -0.1, -0.35), rightLeg = a(-86, 0, 0, 0, -1.5, 0.2), leftLeg = a(58, 0, 0, 0, -0.95, -0.3) }, ease = "snap" },
		{ 0.68, { torso = a(-10, 0, 0, 0, -1.5, 0.1), head = a(14, 0, 0), rightArm = a(80, 36, 0, 0, -0.1, -0.35), leftArm = a(80, -36, 0, 0, -0.1, -0.35), rightLeg = a(-86, 0, 0, 0, -1.5, 0.2), leftLeg = a(58, 0, 0, 0, -0.95, -0.3) }, ease = "settle" },
		{ 0.8, { torso = a(-56, 0, 0, 0, -1.8, -0.3), head = a(50, 0, 0, 0, 0.3, -0.2), rightArm = a(-60, 0, 40, 0.4, 0.1, 0.3), leftArm = a(-60, 0, -40, -0.4, 0.1, 0.3), rightLeg = s(-62, 0.2, 0, 0.4), leftLeg = s(64, -0.2, 0, -0.6) }, ease = "snap" },
		{ 0.95, { torso = a(-4, 0, 0, 0, 0.4, 0), head = a(24, 0, 0, 0, -0.1, 0), rightArm = a(176, 0, -8, 0, 0.6, 0), leftArm = a(-40, 0, -30, -0.2, -0.3, 0.3), rightLeg = a(-34, 0, 0, 0, -0.4, 0.2), leftLeg = a(-12, 0, 0, 0, -0.3, 0) }, ease = "snap", loose = 1 },
		{ 1.35, { torso = a(16, -26, 6), head = a(4, 18, 0), rightArm = a(186, -12, 0, 0, 0.6, 0.1), leftArm = a(40, 0, -96, -0.5, 0.25, 0), rightLeg = a(-52, 0, 8, 0.1, 0, 0.3), leftLeg = a(68, 0, 0, 0, 0.55, -0.3) }, ease = "settle", loose = 1 },
		-- Bent back like a bow, the free arm flung out against the weight.
		{ 2.2, { torso = a(38, -44, 8), head = a(-14, 36, 0, 0, 0.1, 0), rightArm = a(204, -18, 14, 0.25, 0.55, 0.3), leftArm = a(20, 0, -104, -0.7, 0.1, 0.25), rightLeg = a(-74, 0, 8, 0.1, 0, 0.45), leftLeg = a(78, 0, 0, 0, 0.7, -0.35) }, loose = 1 },
		{ 2.6, { torso = a(42, -50, 8), head = a(-20, 40, 0, 0, 0.1, 0), rightArm = a(208, -18, 14, 0.25, 0.6, 0.35), leftArm = a(10, 0, -112, -0.8, 0.15, 0.3), rightLeg = a(-80, 0, 8, 0.1, 0, 0.5), leftLeg = a(82, 0, 0, 0, 0.72, -0.4) }, loose = 1 },
		{ 2.72, { torso = a(-52, 60, -10), head = a(34, -44, 0, 0, 0.25, -0.2), rightArm = a(92, 20, 0, 0, 0.1, -0.95), leftArm = a(80, -10, -20, -0.2, 0, -0.6), rightLeg = a(78, 0, 0, 0, 0.7, -0.4), leftLeg = a(-60, 0, -10, -0.2, 0.3, 0.5) }, ease = "snap", loose = 1 },
		{ 2.78, { torso = a(-54, 78, -6, 0, -1.6, -0.8), head = a(38, -62, 0, 0, 0.3, -0.2), rightArm = a(50, 48, 0, -0.1, 0, -0.9), leftArm = a(-40, 0, -80, -0.7, 0.3, 0.3), leftLeg = s(-66, -0.3, 0, 0.7), rightLeg = s(70, 0.2, 0, -0.9) }, ease = "snap" },
		{ 3.4, { torso = a(-50, 88, -6, 0, -1.6, -0.75), head = a(34, -72, 0, 0, 0.25, -0.2), rightArm = a(36, 58, 0, -0.1, 0, -0.75), leftArm = a(-54, 0, -92, -0.75, 0.35, 0.3), leftLeg = s(-67, -0.3, 0, 0.7), rightLeg = s(70, 0.2, 0, -0.9) }, ease = "settle" },
		{ 3.62, { torso = a(7, -16, 3, 0, 0.1, 0.1), head = a(-2, 14, -3, 0, 0.1, 0), rightArm = a(150, 6, 14, 0.15, 0.35, 0), leftArm = a(30, 0, -46, -0.45, 0.15, -0.2), leftLeg = s(-16, -0.15, 0, 0), rightLeg = s(14, 0.15, 0, 0) }, ease = "snap" }, -- up, and the blade onto the shoulder
		{ 3.95, { torso = a(3, -10, 2, 0, -0.05, 0.05), head = a(-6, 14, -5), rightArm = a(116, 12, 6, 0.05, -0.12, 0.2), leftArm = a(-8, 0, -14, -0.12, 0, 0.1), leftLeg = s(-13, -0.12, 0, 0), rightLeg = s(11, 0.12, 0, 0) }, ease = "settle" },
		{ 4.8, { torso = a(4, -13, 2, 0, 0, 0.05), head = a(-8, 20, -7), rightArm = a(118, 12, 6, 0.05, -0.1, 0.2), leftArm = a(-4, 0, -12, -0.12, 0, 0.1), leftLeg = s(-13, -0.12, 0, 0), rightLeg = s(11, 0.12, 0, 0) } },
	},

	RingFall = {
		travel = {
			{ 0.85, Vector3.zero, Vector3.zero },
			{ 1.4, Vector3.new(0, 1, 1.5), Vector3.new(0, 180, 0), ease = "settle" }, -- half a turn on the way up, and the other half at the top
			{ 1.85, Vector3.new(0, 1.06, 2), Vector3.new(0, 360, 0), ease = "settle" },
			{ 2.45, Vector3.new(0, 1.06, 2), Vector3.new(0, 360, 0) },
			{ 2.62, Vector3.zero, Vector3.new(0, 360, 0), ease = "rush" },
		},
		-- Head down, then the arms rise and the rings with them.
		{ 0.12, { torso = a(-10, 0, 0, 0, -0.3, 0), head = a(-24, 0, 0), rightArm = a(6, 0, 16), leftArm = a(6, 0, -16), rightLeg = a(0, 0, 10, 0.1, -0.03, 0), leftLeg = a(0, 0, -10, -0.1, -0.03, 0) }, ease = "settle" },
		{ 0.6, { torso = a(6, 0, 0, 0, -0.12, 0), head = a(10, 0, 0), rightArm = a(20, 0, 98, 0, 0.1, 0), leftArm = a(20, 0, -98, 0, 0.1, 0), rightLeg = a(0, 0, 10, 0.1, -0.03, 0), leftLeg = a(0, 0, -10, -0.1, -0.03, 0) }, ease = "settle" },
		{ 0.72, { torso = a(8, 0, 0, 0, -0.1, 0), head = a(14, 0, 0), rightArm = a(30, 0, 118, 0, 0.15, 0), leftArm = a(30, 0, -118, 0, 0.15, 0), rightLeg = a(0, 0, 10, 0.1, -0.03, 0), leftLeg = a(0, 0, -10, -0.1, -0.03, 0) } },
		{ 0.84, { torso = a(-56, 0, 0, 0, -1.8, -0.3), head = a(50, 0, 0, 0, 0.3, -0.2), rightArm = a(-70, 0, 44, 0.5, 0.1, 0.4), leftArm = a(-70, 0, -44, -0.5, 0.1, 0.4), rightLeg = s(-62, 0.2, 0, 0.4), leftLeg = s(64, -0.2, 0, -0.6) }, ease = "snap" },
		{ 0.98, { torso = a(4, 0, 0, 0, 0.4, 0), head = a(16, 0, 0), rightArm = a(-18, 0, 24, 0.2, -0.4, 0.2), leftArm = a(-18, 0, -24, -0.2, -0.4, 0.2), rightLeg = a(-20, 0, 4, 0.1, -0.5, 0.2), leftLeg = a(-6, 0, -4, -0.1, -0.35, 0) }, ease = "snap", loose = 1 },
		-- Hanging in the air, open wide.
		{ 1.4, { torso = a(24, 0, 0), head = a(12, 0, 0, 0, 0.15, 0), rightArm = a(10, 0, 112, 0.6, 0.25, 0), leftArm = a(10, 0, -112, -0.6, 0.25, 0), rightLeg = a(-38, 0, 8, 0.2, -0.1, 0.3), leftLeg = a(56, 0, -6, -0.1, 0.55, -0.3) }, ease = "settle", loose = 1 },
		{ 1.85, { torso = a(-18, -30, 0), head = a(-10, 24, 0), rightArm = a(80, -70, 0, 0, 0.1, 0.4), leftArm = a(62, 14, 0, 0, 0, -0.5), rightLeg = a(-34, 0, 0), leftLeg = a(58, 0, 0, 0, 0.5, 0) }, ease = "settle", loose = 1 },
		{ 2.45, { torso = a(-24, -52, 0), head = a(-12, 44, 0), rightArm = a(92, -88, 0, 0, 0.1, 0.6), leftArm = a(60, 34, 0, 0, 0, -0.6), rightLeg = a(-40, 0, 0), leftLeg = a(66, 0, 0, 0, 0.55, 0) }, loose = 1 },
		{ 2.54, { torso = a(-104, 20, 0), head = a(58, -10, 0, 0, 0.2, -0.2), rightArm = a(174, -14, 0, 0, 0.8, -0.2), leftArm = a(-20, 0, -30, -0.4, 0.2, 0.3), rightLeg = a(-24, 0, 8, 0.2, -0.3, 0.3), leftLeg = a(26, 0, -6, -0.2, 0.2, 0) }, ease = "snap", loose = 1 },
		-- One knee down, the fist in the ground, and nothing moves for a while.
		{ 2.64, { torso = a(-46, 58, 0, 0, -1.6, -0.5), head = a(6, -44, 0), rightArm = a(50, -14, 0, 0, -0.4, -0.8), leftArm = a(-52, 0, -46, 0, 0.1, 0.1), rightLeg = a(-86, 0, 0, 0, -1.5, 0.2), leftLeg = a(58, 0, 0, 0, -0.95, -0.3) }, ease = "snap" },
		{ 3.25, { torso = a(-42, 54, 0, 0, -1.55, -0.45), head = a(22, -44, 0), rightArm = a(48, -14, 0, 0, -0.4, -0.75), leftArm = a(-46, 0, -44, 0, 0.1, 0.1), rightLeg = a(-86, 0, 0, 0, -1.5, 0.2), leftLeg = a(58, 0, 0, 0, -0.95, -0.3) }, ease = "settle" },
		-- Up again, arms held out for the rings to come back to.
		{ 3.7, { torso = a(4, 0, 0, 0, -0.1, 0), head = a(-10, 0, 0), rightArm = a(24, 0, 42), leftArm = a(24, 0, -42), rightLeg = a(0, 0, 9, 0.1, -0.03, 0), leftLeg = a(0, 0, -9, -0.1, -0.03, 0) }, ease = "settle" },
		{ 4.1, { torso = a(6, 0, 0, 0, -0.08, 0), head = a(2, 0, 0), rightArm = a(20, 0, 34), leftArm = a(20, 0, -34), rightLeg = a(0, 0, 9, 0.1, -0.03, 0), leftLeg = a(0, 0, -9, -0.1, -0.03, 0) } },
		{ 4.6, { torso = a(-3, -20, 0, 0, -0.2, 0), head = a(2, 18, 0), rightArm = a(46, 10, 8), leftArm = a(66, 2, -4), rightLeg = s(-16), leftLeg = s(16) }, ease = "settle" },
	},

	-- The same ones as seen in first person, where only the arms show.
	ThousandCutsArms = {}, -- filled in below
	RingFallArms = {
		{ 0.6, { torso = a(4, 0, 0), rightArm = a(72, -30, 0), leftArm = a(72, 30, 0) }, ease = "settle" },
		{ 0.84, { torso = a(-10, 0, 0), rightArm = a(30, 0, 16), leftArm = a(30, 0, -16) }, ease = "snap" },
		{ 1.4, { torso = a(8, 0, 0), rightArm = a(80, -36, 0), leftArm = a(80, 36, 0) }, ease = "settle" },
		{ 2.45, { torso = a(-6, -34, 0, 0, 0, 0.2), rightArm = a(80, -10, 0, 0.1, 0.05, 0.5), leftArm = a(74, 6, 0, 0, 0, -0.5) }, ease = "settle" },
		{ 2.62, { torso = a(-26, 40, 0, 0, -0.3, -0.5), rightArm = a(66, -26, 0, 0, 0, -1), leftArm = a(30, 0, -16) }, ease = "snap" },
		{ 3.3, { torso = a(-24, 38, 0, 0, -0.3, -0.5), rightArm = a(62, -24, 0, 0, 0, -0.9), leftArm = a(30, 0, -16) } },
		{ 4.4, { torso = a(-4, 0, 0), rightArm = a(60, 12, 0), leftArm = a(76, -8, 0) }, ease = "settle" },
	},
	WorldEnderArms = {
		{ 0.4, { torso = a(-10, -30, 0, 0, -0.5, 0), head = a(4, 24, 0), rightArm = a(70, 30, 0, -0.1, 0, -0.3), leftArm = a(70, -30, 0, 0.1, 0, -0.3), leftLeg = s(28), rightLeg = s(-28) } },
		{ 1.2, { torso = a(12, -34, 0, 0, 0.1, 0.1), head = a(10, 28, 0), rightArm = a(172, -20, 0, 0, 0.3, 0), leftArm = a(160, -30, 0, 0.2, 0.2, 0), leftLeg = s(24), rightLeg = s(-30) } },
		{ 2.6, { torso = a(18, -46, 0, 0, 0.05, 0.25), head = a(12, 40, 0), rightArm = a(186, -26, 0, 0, 0.35, 0.1), leftArm = a(172, -36, 0, 0.2, 0.25, 0.1), leftLeg = s(26), rightLeg = s(-34) } },
		{ 2.73, { torso = a(-36, 66, 0, 0, -0.9, -0.8), head = a(18, -50, 0), rightArm = a(58, 40, 0, -0.1, 0, -0.8), leftArm = a(44, 10, 0, 0, 0, -0.4), leftLeg = s(50), rightLeg = s(-50) }, ease = "snap" },
		{ 3.9, { torso = a(-38, 80, 0, 0, -1, -0.75), head = a(18, -62, 0), rightArm = a(34, 58, 0, -0.1, 0, -0.6), leftArm = a(10, 20, -20), leftLeg = s(50), rightLeg = s(-50) }, ease = "settle" },
	},

	-- Enemies. Wind-ups hold until the strike replaces them.
	MobWindup = {
		{ 0.18, { torso = a(-2, -40, 0, 0, -0.2, 0.2), head = a(2, 32, 0), rightArm = a(96, -70, 0, 0.1, 0.1, 0.35), leftArm = a(80, 10, 0) } },
		{ 3, { torso = a(-4, -48, 0, 0, -0.25, 0.25), head = a(2, 40, 0), rightArm = a(100, -78, 0, 0.1, 0.1, 0.4), leftArm = a(80, 14, 0) } },
	},
	MobStrike = {
		{ 0.08, { torso = a(-18, 56, 0, 0, -0.35, -0.7), head = a(6, -46, 0), rightArm = a(92, -48, 0, 0, 0.05, -0.95), leftArm = a(30, 0, 0), leftLeg = s(34), rightLeg = s(-34) }, ease = "snap" },
		{ 0.3, { torso = a(-14, 54, 0, 0, -0.25, -0.5), head = a(4, -44, 0), rightArm = a(78, -30, 0, 0, 0, -0.5), leftArm = a(30, 0, 0), leftLeg = a(26, 0, 0), rightLeg = a(-26, 0, 0) } },
	},
	MobAim = { -- a rifle, or the open hand of the Regent
		{ 0.2, { torso = a(-2, -62, 0, 0, -0.2, 0.1), head = a(0, 60, 0), rightArm = a(88, 60, 0, 0, 0.05, -0.1), leftArm = a(92, 12, 0, 0.2, 0, -0.5), leftLeg = s(18), rightLeg = s(-20) } },
		{ 4, { torso = a(-2, -62, 0, 0, -0.22, 0.1), head = a(0, 60, 0), rightArm = a(88, 60, 0, 0, 0.05, -0.1), leftArm = a(92, 12, 0, 0.2, 0, -0.5), leftLeg = s(18), rightLeg = s(-20) } },
	},
	MobShoot = {
		{ 0.05, { torso = a(8, -70, 0, 0, -0.15, 0.35), head = a(-4, 64, 0), rightArm = a(104, 64, 0, 0, 0.1, 0.35), leftArm = a(104, 12, 0, 0.2, 0, -0.2), leftLeg = s(22), rightLeg = s(-24) }, ease = "snap" },
		{ 0.35, { torso = a(-2, -60, 0, 0, -0.2, 0.1), head = a(0, 58, 0), rightArm = a(86, 60, 0), leftArm = a(90, 12, 0, 0.2, 0, -0.5), leftLeg = s(16), rightLeg = s(-18) }, ease = "settle" },
	},
	SmashWindup = {
		{ 0.3, { torso = a(16, 0, 0, 0, 0.05, 0.2), head = a(-10, 0, 0), rightArm = a(176, 0, -10, 0, 0.2, 0), leftArm = a(176, 0, 10, 0, 0.2, 0) } },
		{ 3, { torso = a(20, 0, 0, 0, 0.05, 0.3), head = a(-14, 0, 0), rightArm = a(192, 0, -10, 0, 0.2, 0), leftArm = a(192, 0, 10, 0, 0.2, 0) } },
	},
	Smash = {
		{ 0.09, { torso = a(-50, 0, 0, 0, -0.95, -0.6), head = a(24, 0, 0), rightArm = a(56, 6, 0, 0, -0.1, -0.7), leftArm = a(56, -6, 0, 0, -0.1, -0.7), leftLeg = s(38), rightLeg = s(-38) }, ease = "snap" },
		{ 0.5, { torso = a(-42, 0, 0, 0, -0.7, -0.4), head = a(18, 0, 0), rightArm = a(50, 6, 0, 0, -0.1, -0.5), leftArm = a(50, -6, 0, 0, -0.1, -0.5), leftLeg = a(26, 0, 0), rightLeg = a(-26, 0, 0) } },
	},
	Rush = {
		{ 0.15, { torso = a(-34, 24, 0, 0, -0.3, -0.2), head = a(20, -20, 0), rightArm = a(50, 40, 0, -0.1, 0, -0.5), leftArm = a(-40, 0, -14) } },
		{ 4, { torso = a(-36, 24, 0, 0, -0.3, -0.2), head = a(20, -20, 0), rightArm = a(50, 40, 0, -0.1, 0, -0.5), leftArm = a(-40, 0, -14) } },
	},
	Hammer = { -- the Smith at the anvil
		{ 0.42, { torso = a(6, -26, 0), head = a(-14, 18, 0), rightArm = a(152, 8, 10, 0, 0.1, 0), leftArm = a(46, -20, 0, 0.15, 0, -0.15) }, ease = "settle" },
		{ 0.56, { torso = a(-22, 12, 0, 0, -0.1, 0), head = a(-6, -8, 0), rightArm = a(58, 12, 0, 0, 0, -0.2), leftArm = a(46, -20, 0, 0.15, 0, -0.15) }, ease = "rush" },
		{ 0.8, { torso = a(-19, 8, 0, 0, -0.08, 0), head = a(-8, -4, 0), rightArm = a(66, 10, 0, 0, 0, -0.15), leftArm = a(46, -20, 0, 0.15, 0, -0.15) }, ease = "settle" },
	},
	Taunt = {
		{ 0.3, { torso = a(10, 0, 0), head = a(-8, 0, 0), rightArm = a(120, -60, 0), leftArm = a(120, 60, 0) } },
		{ 0.9, { torso = a(14, 0, 0), head = a(-14, 0, 0), rightArm = a(150, -70, 0), leftArm = a(150, 70, 0) } },
	},
}

-- One fist after the other, or one thrust after the other, as fast as they land.
do
	local actions, move = R6Poses.actions, Elements.list.Light.move.evolved
	local spread = { 0, 14, -12, 8, -18, 18 } -- where each one is aimed, up or down
	for index = 1, move.strikes do
		local side = if index % 2 == 0 then -1 else 1
		local height = spread[(index - 1) % #spread + 1]
		local out, back = a(92 + height, -34 * side, 0, 0, 0.05, -0.85), a(60, 20 * side, 0, 0, 0, 0.35)
		local body = { torso = a(-14, 34 * side, 0, 0, -0.4, -0.4), head = a(6, -28 * side, 0), leftLeg = s(34), rightLeg = s(-32) }
		local punch, thrust = table.clone(body), table.clone(body)
		punch.rightArm, punch.leftArm = if side > 0 then out else back, if side > 0 then back else out
		thrust.rightArm = a(66 + height * 1.6, -12 * side, 0, 0.05 * side, 0, if side > 0 then -0.85 else -0.1)
		thrust.leftArm = a(-20, 0, -28)
		table.insert(actions.LightBarrage, { index * move.every, punch, ease = "snap" })
		table.insert(actions.LightFlurry, { index * move.every, thrust, ease = "snap" })
	end
end

-- With a sword in the right hand, fire is thrown with the left.
do
	local function mirror(limb)
		return { angles = limb.angles * Vector3.new(1, -1, -1), offset = limb.offset * Vector3.new(-1, 1, 1) }
	end
	local other = { torso = "torso", head = "head", rightArm = "leftArm", leftArm = "rightArm", rightLeg = "leftLeg", leftLeg = "rightLeg" }
	local thrown = {}
	for _, frame in R6Poses.actions.FireThrow do
		local pose = {}
		for limb, target in frame[2] do
			pose[other[limb]] = mirror(target)
		end
		table.insert(thrown, { frame[1], pose, ease = frame.ease })
	end
	R6Poses.actions.FireThrowLeft = thrown
end

-- One cut after another, from alternating sides and changing heights.
do
	local arms = R6Poses.actions.ThousandCutsArms
	local ready = { torso = a(-24, -52, 0, 0, -0.9, 0), head = a(14, 44, 0), rightArm = a(48, 74, 0, -0.2, -0.1, -0.3), leftArm = a(20, -20, 0), leftLeg = s(44), rightLeg = s(-46) }
	table.insert(arms, { 0.4, ready })
	table.insert(arms, { Config.ThousandCuts.StartAt - 0.01, ready })
	local heights = { 60, 130, 95, 45, 140, 80, 110, 50 }
	for index = 1, Config.ThousandCuts.Cuts do
		local side = if index % 2 == 0 then -1 else 1
		table.insert(arms, { Config.ThousandCuts.StartAt + (index - 1) * Config.ThousandCuts.Interval + 0.06, {
			torso = a(-12, 45 * side, 0, 0, -0.45, -0.3), head = a(4, -36 * side, 0),
			rightArm = a(heights[(index - 1) % #heights + 1], 43 * side, 0, 0, 0, -0.5), leftArm = a(-20, 0, -20),
			leftLeg = s(32), rightLeg = s(-30),
		} })
	end
	local sheathed = { torso = a(-8, -30, 0, 0, -0.3, 0), head = a(-16, 20, 0), rightArm = a(44, 62, 0, -0.2, 0, -0.2), leftArm = a(34, -34, 0) }
	table.insert(arms, { Config.ThousandCuts.RestAt, { torso = a(4, -20, 0, 0, -0.1, 0), head = a(-10, 14, 0), rightArm = a(96, -30, 0, 0, 0, -0.2), leftArm = a(40, -30, 0) } })
	table.insert(arms, { Config.ThousandCuts.BurstAt, sheathed })
	table.insert(arms, { Config.ThousandCuts.Duration - 0.1, sheathed })
end

return R6Poses
