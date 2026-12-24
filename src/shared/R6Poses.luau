--[[
	Every body animation, as plain numbers.

	A pose gives a limb's angles in degrees and its offset in studs:

		limb = a(pitch, yaw, roll, x, y, z)

	Arms and legs hang straight down at zero. pitch swings them forward, yaw turns
	a raised arm to the left, and roll swings them to the right. For the torso,
	yaw turns the right shoulder forward and a negative pitch leans forward.

	An action is a list of { time, pose }. Limbs a pose leaves out keep doing
	whatever running or standing needs.
]]

local function a(pitch, yaw, roll, x, y, z)
	return { angles = Vector3.new(pitch, yaw, roll), offset = Vector3.new(x or 0, y or 0, z or 0) }
end

local R6Poses = {}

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
}

local GUARD_LEFT = a(82, -18, 0, 0.1, 0.05, 0.1)
local GUARD_RIGHT = a(72, 22, 0, -0.1, 0.05, 0.1)

R6Poses.actions = {
	Jab = {
		{ 0.05, { torso = a(-4, 6, 0, 0, -0.1, 0.1), leftArm = a(60, 10, 0, 0, 0, 0.3), rightArm = GUARD_RIGHT } },
		{ 0.1, { torso = a(-8, -34, 0, 0, -0.15, -0.35), head = a(2, 28, 0), leftArm = a(91, 32, 0, 0, 0.05, -0.65), rightArm = GUARD_RIGHT, leftLeg = a(18, 0, 0), rightLeg = a(-20, 0, 0) } },
		{ 0.17, { torso = a(-8, -30, 0, 0, -0.15, -0.3), head = a(2, 25, 0), leftArm = a(89, 28, 0, 0, 0.05, -0.5), rightArm = GUARD_RIGHT, leftLeg = a(18, 0, 0), rightLeg = a(-20, 0, 0) } },
	},
	Cross = {
		{ 0.05, { torso = a(-4, -24, 0, 0, -0.15, 0.1), rightArm = a(58, -14, 0, 0, 0, 0.35), leftArm = GUARD_LEFT } },
		{ 0.1, { torso = a(-10, 44, 0, 0, -0.2, -0.45), head = a(2, -36, 0), rightArm = a(91, -42, 0, 0, 0.05, -0.75), leftArm = GUARD_LEFT, leftLeg = a(24, 0, 0), rightLeg = a(-26, 0, 0) } },
		{ 0.18, { torso = a(-9, 38, 0, 0, -0.2, -0.4), head = a(2, -32, 0), rightArm = a(88, -36, 0, 0, 0.05, -0.6), leftArm = GUARD_LEFT, leftLeg = a(24, 0, 0), rightLeg = a(-26, 0, 0) } },
	},
	Hook = {
		{ 0.06, { torso = a(-4, 26, 4, 0, -0.2, 0), leftArm = a(84, 62, 0, 0, 0, 0.1), rightArm = GUARD_RIGHT } },
		{ 0.13, { torso = a(-6, -50, -6, 0, -0.2, -0.3), head = a(2, 40, 0), leftArm = a(90, -8, 0, 0.1, 0.1, -0.6), rightArm = GUARD_RIGHT, leftLeg = a(12, 0, 0), rightLeg = a(-16, 0, 0) } },
		{ 0.22, { torso = a(-5, -58, -6, 0, -0.18, -0.25), head = a(2, 46, 0), leftArm = a(84, -34, 0, 0.1, 0.05, -0.4), rightArm = GUARD_RIGHT, leftLeg = a(12, 0, 0), rightLeg = a(-16, 0, 0) } },
	},
	Uppercut = {
		{ 0.07, { torso = a(-20, -30, 0, 0, -0.7, 0), head = a(10, 22, 0), rightArm = a(-14, -8, 0, 0, -0.1, 0.2), leftArm = GUARD_LEFT, leftLeg = a(26, 0, 0), rightLeg = a(-22, 0, 0) } },
		{ 0.14, { torso = a(8, 40, 0, 0, 0.25, -0.35), head = a(14, -30, 0), rightArm = a(138, -22, 0, 0, 0.3, -0.55), leftArm = a(40, -10, 0, 0, 0, 0.2), leftLeg = a(10, 0, 0), rightLeg = a(-28, 0, 0) } },
		{ 0.28, { torso = a(10, 46, 0, 0, 0.2, -0.3), head = a(16, -34, 0), rightArm = a(160, -14, 0, 0, 0.35, -0.3), leftArm = a(30, -10, 0, 0, 0, 0.2), leftLeg = a(8, 0, 0), rightLeg = a(-24, 0, 0) } },
	},
	Charge = {
		{ 0.22, { torso = a(-10, -56, 0, 0, -0.45, 0.25), head = a(4, 48, 0), rightArm = a(66, -62, 0, 0.1, 0.05, 0.4), leftArm = a(84, 40, 0, 0, 0, -0.35), leftLeg = a(26, 0, 0), rightLeg = a(-24, 0, 0) } },
		{ 6, { torso = a(-12, -60, 0, 0, -0.5, 0.3), head = a(4, 52, 0), rightArm = a(70, -68, 0, 0.1, 0.05, 0.45), leftArm = a(84, 42, 0, 0, 0, -0.35), leftLeg = a(26, 0, 0), rightLeg = a(-24, 0, 0) } },
	},
	Haymaker = {
		{ 0.09, { torso = a(-16, 62, 0, 0, -0.35, -0.9), head = a(6, -50, 0), rightArm = a(92, -56, 0, 0, 0.1, -1.05), leftArm = a(20, 30, -20, 0, 0, 0.4), leftLeg = a(38, 0, 0), rightLeg = a(-38, 0, 0) } },
		{ 0.24, { torso = a(-18, 74, 0, 0, -0.4, -0.95), head = a(6, -58, 0), rightArm = a(84, -48, 0, 0, 0.05, -0.8), leftArm = a(4, 30, -26, 0, 0, 0.45), leftLeg = a(38, 0, 0), rightLeg = a(-38, 0, 0) } },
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
		{ 0.12, { torso = a(-14, 0, 0, 0, 0.1, 0), rightArm = a(172, 0, -12), leftArm = a(172, 0, 12), rightLeg = a(34, 0, 0), leftLeg = a(-20, 0, 0) } },
		{ 4, { torso = a(12, 0, 0), head = a(-12, 0, 0), rightArm = a(186, 0, -8), leftArm = a(186, 0, 8), rightLeg = a(-34, 0, 0), leftLeg = a(-46, 0, 0) } },
	},
	Plunge = {
		{ 0.07, { torso = a(-42, 0, 0), head = a(24, 0, 0), rightArm = a(74, 10, 0, 0, 0, -0.4), leftArm = a(74, -10, 0, 0, 0, -0.4), rightLeg = a(-34, 0, 0), leftLeg = a(-12, 0, 0) } },
		{ 4, { torso = a(-46, 0, 0), head = a(26, 0, 0), rightArm = a(70, 10, 0, 0, 0, -0.4), leftArm = a(70, -10, 0, 0, 0, -0.4), rightLeg = a(-34, 0, 0), leftLeg = a(-12, 0, 0) } },
	},
	Land = {
		{ 0.05, { torso = a(-38, 0, 0, 0, -1.25, -0.2), head = a(16, 0, 0), rightArm = a(48, 8, 0, 0, -0.3, -0.4), leftArm = a(48, -8, 0, 0, -0.3, -0.4), rightLeg = a(52, 0, 0), leftLeg = a(-40, 0, 0) } },
		{ 0.3, { torso = a(-30, 0, 0, 0, -1, -0.15), head = a(14, 0, 0), rightArm = a(42, 8, 0, 0, -0.2, -0.3), leftArm = a(42, -8, 0, 0, -0.2, -0.3), rightLeg = a(44, 0, 0), leftLeg = a(-34, 0, 0) } },
	},
	SlashLeft = { -- "/": from high right to low left
		{ 0.11, { torso = a(2, -46, 0), head = a(0, 38, 0), rightArm = a(158, -26, 0, 0, 0.2, 0), leftArm = a(140, -46, 0, 0.3, 0.1, -0.1) } },
		{ 0.18, { torso = a(-18, 50, 0, 0, -0.35, -0.4), head = a(6, -40, 0), rightArm = a(62, 34, 0, -0.1, 0, -0.5), leftArm = a(50, 20, 0, 0, 0, -0.2), leftLeg = a(30, 0, 0), rightLeg = a(-28, 0, 0) } },
		{ 0.42, { torso = a(-20, 62, 0, 0, -0.4, -0.35), head = a(6, -48, 0), rightArm = a(44, 48, 0, -0.1, 0, -0.4), leftArm = a(24, 24, 0), leftLeg = a(30, 0, 0), rightLeg = a(-28, 0, 0) } },
	},
	SlashRight = { -- "\": from high left to low right
		{ 0.11, { torso = a(2, 46, 0), head = a(0, -38, 0), rightArm = a(150, 52, 0, -0.2, 0.2, -0.1), leftArm = a(150, 24, 0) } },
		{ 0.18, { torso = a(-18, -46, 0, 0, -0.35, -0.4), head = a(6, 38, 0), rightArm = a(66, -34, 0, 0, 0, -0.5), leftArm = a(56, -40, 0, 0.2, 0, -0.3), rightLeg = a(30, 0, 0), leftLeg = a(-28, 0, 0) } },
		{ 0.42, { torso = a(-20, -58, 0, 0, -0.4, -0.35), head = a(6, 46, 0), rightArm = a(48, -52, 0, 0, 0, -0.4), leftArm = a(40, -30, 0, 0.2, 0, -0.2), rightLeg = a(30, 0, 0), leftLeg = a(-28, 0, 0) } },
	},

	-- Ultimates. Times match Config.ThousandCuts and Config.WorldEnder.
	ThousandCuts = {
		{ 0.18, { torso = a(-24, -52, 0, 0, -0.9, 0), head = a(14, 44, 0), rightArm = a(48, 74, 0, -0.2, -0.1, -0.3), leftArm = a(20, -20, 0), leftLeg = a(44, 0, 0), rightLeg = a(-46, 0, 0) } },
		{ 0.44, { torso = a(-28, -60, 0, 0, -1.05, 0.1), head = a(16, 50, 0), rightArm = a(46, 82, 0, -0.25, -0.1, -0.3), leftArm = a(22, -24, 0), leftLeg = a(46, 0, 0), rightLeg = a(-48, 0, 0) } },
		{ 0.515, { torso = a(-12, 46, 0, 0, -0.45, -0.3), head = a(4, -36, 0), rightArm = a(60, 40, 0, -0.1, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 0.645, { torso = a(-12, -44, 0, 0, -0.45, -0.3), head = a(4, 36, 0), rightArm = a(130, -46, 0, 0, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 0.775, { torso = a(-12, 46, 0, 0, -0.45, -0.3), head = a(4, -36, 0), rightArm = a(95, 40, 0, -0.1, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 0.905, { torso = a(-12, -44, 0, 0, -0.45, -0.3), head = a(4, 36, 0), rightArm = a(45, -46, 0, 0, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 1.035, { torso = a(-12, 46, 0, 0, -0.45, -0.3), head = a(4, -36, 0), rightArm = a(140, 40, 0, -0.1, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 1.165, { torso = a(-12, -44, 0, 0, -0.45, -0.3), head = a(4, 36, 0), rightArm = a(80, -46, 0, 0, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 1.295, { torso = a(-12, 46, 0, 0, -0.45, -0.3), head = a(4, -36, 0), rightArm = a(110, 40, 0, -0.1, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 1.425, { torso = a(-12, -44, 0, 0, -0.45, -0.3), head = a(4, 36, 0), rightArm = a(50, -46, 0, 0, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 1.555, { torso = a(-12, 46, 0, 0, -0.45, -0.3), head = a(4, -36, 0), rightArm = a(135, 40, 0, -0.1, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 1.685, { torso = a(-12, -44, 0, 0, -0.45, -0.3), head = a(4, 36, 0), rightArm = a(70, -46, 0, 0, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 1.815, { torso = a(-12, 46, 0, 0, -0.45, -0.3), head = a(4, -36, 0), rightArm = a(120, 40, 0, -0.1, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 1.945, { torso = a(-12, -44, 0, 0, -0.45, -0.3), head = a(4, 36, 0), rightArm = a(90, -46, 0, 0, 0, -0.5), leftArm = a(-20, 0, -20), leftLeg = a(32, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 2.2, { torso = a(4, -20, 0, 0, -0.1, 0), head = a(-10, 14, 0), rightArm = a(96, -30, 0, 0, 0, -0.2), leftArm = a(40, -30, 0) } },
		{ 2.5, { torso = a(-8, -30, 0, 0, -0.3, 0), head = a(-16, 20, 0), rightArm = a(44, 62, 0, -0.2, 0, -0.2), leftArm = a(34, -34, 0) } },
		{ 2.85, { torso = a(-6, -26, 0, 0, -0.25, 0), head = a(-18, 18, 0), rightArm = a(40, 66, 0, -0.2, 0, -0.1), leftArm = a(32, -34, 0) } },
	},
	WorldEnder = {
		{ 0.3, { torso = a(-10, -30, 0, 0, -0.5, 0), head = a(4, 24, 0), rightArm = a(70, 30, 0, -0.1, 0, -0.3), leftArm = a(70, -30, 0, 0.1, 0, -0.3), leftLeg = a(28, 0, 0), rightLeg = a(-28, 0, 0) } },
		{ 0.75, { torso = a(12, -34, 0, 0, 0.1, 0.1), head = a(10, 28, 0), rightArm = a(172, -20, 0, 0, 0.3, 0), leftArm = a(160, -30, 0, 0.2, 0.2, 0), leftLeg = a(24, 0, 0), rightLeg = a(-30, 0, 0) } },
		{ 1.45, { torso = a(18, -46, 0, 0, 0.05, 0.25), head = a(12, 40, 0), rightArm = a(186, -26, 0, 0, 0.35, 0.1), leftArm = a(172, -36, 0, 0.2, 0.25, 0.1), leftLeg = a(26, 0, 0), rightLeg = a(-34, 0, 0) } },
		{ 1.6, { torso = a(-36, 66, 0, 0, -0.9, -0.8), head = a(18, -50, 0), rightArm = a(58, 40, 0, -0.1, 0, -0.8), leftArm = a(44, 10, 0, 0, 0, -0.4), leftLeg = a(50, 0, 0), rightLeg = a(-50, 0, 0) } },
		{ 2.6, { torso = a(-38, 80, 0, 0, -1, -0.75), head = a(18, -62, 0), rightArm = a(34, 58, 0, -0.1, 0, -0.6), leftArm = a(10, 20, -20), leftLeg = a(50, 0, 0), rightLeg = a(-50, 0, 0) } },
	},

	-- Enemies. Wind-ups hold until the strike replaces them.
	MobWindup = {
		{ 0.18, { torso = a(-2, -40, 0, 0, -0.2, 0.2), head = a(2, 32, 0), rightArm = a(96, -70, 0, 0.1, 0.1, 0.35), leftArm = a(80, 10, 0) } },
		{ 3, { torso = a(-4, -48, 0, 0, -0.25, 0.25), head = a(2, 40, 0), rightArm = a(100, -78, 0, 0.1, 0.1, 0.4), leftArm = a(80, 14, 0) } },
	},
	MobStrike = {
		{ 0.08, { torso = a(-14, 48, 0, 0, -0.25, -0.6), head = a(4, -40, 0), rightArm = a(90, -40, 0, 0, 0.05, -0.8), leftArm = a(40, 0, 0), leftLeg = a(28, 0, 0), rightLeg = a(-28, 0, 0) } },
		{ 0.3, { torso = a(-14, 54, 0, 0, -0.25, -0.5), head = a(4, -44, 0), rightArm = a(78, -30, 0, 0, 0, -0.5), leftArm = a(30, 0, 0), leftLeg = a(26, 0, 0), rightLeg = a(-26, 0, 0) } },
	},
	SmashWindup = {
		{ 0.3, { torso = a(16, 0, 0, 0, 0.05, 0.2), head = a(-10, 0, 0), rightArm = a(176, 0, -10, 0, 0.2, 0), leftArm = a(176, 0, 10, 0, 0.2, 0) } },
		{ 3, { torso = a(20, 0, 0, 0, 0.05, 0.3), head = a(-14, 0, 0), rightArm = a(192, 0, -10, 0, 0.2, 0), leftArm = a(192, 0, 10, 0, 0.2, 0) } },
	},
	Smash = {
		{ 0.09, { torso = a(-46, 0, 0, 0, -0.75, -0.5), head = a(20, 0, 0), rightArm = a(58, 6, 0, 0, -0.1, -0.6), leftArm = a(58, -6, 0, 0, -0.1, -0.6), leftLeg = a(26, 0, 0), rightLeg = a(-26, 0, 0) } },
		{ 0.5, { torso = a(-42, 0, 0, 0, -0.7, -0.4), head = a(18, 0, 0), rightArm = a(50, 6, 0, 0, -0.1, -0.5), leftArm = a(50, -6, 0, 0, -0.1, -0.5), leftLeg = a(26, 0, 0), rightLeg = a(-26, 0, 0) } },
	},
	Rush = {
		{ 0.15, { torso = a(-34, 24, 0, 0, -0.3, -0.2), head = a(20, -20, 0), rightArm = a(50, 40, 0, -0.1, 0, -0.5), leftArm = a(-40, 0, -14) } },
		{ 4, { torso = a(-36, 24, 0, 0, -0.3, -0.2), head = a(20, -20, 0), rightArm = a(50, 40, 0, -0.1, 0, -0.5), leftArm = a(-40, 0, -14) } },
	},
	Taunt = {
		{ 0.3, { torso = a(10, 0, 0), head = a(-8, 0, 0), rightArm = a(120, -60, 0), leftArm = a(120, 60, 0) } },
		{ 0.9, { torso = a(14, 0, 0), head = a(-14, 0, 0), rightArm = a(150, -70, 0), leftArm = a(150, 70, 0) } },
	},
}

return R6Poses
