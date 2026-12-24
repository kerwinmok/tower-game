-- Every number worth tuning. Distances are studs, times are seconds.

return {
	Slash = {
		Range = 120,
		Roll = 25, -- degrees the blade leans left or right
		MinTilt = 15, -- the cut is never flatter than this, or the top would balance
		MaxTilt = 42,
		StumpHeight = 3, -- the cut never goes lower than this above the ground
		MinTopHeight = 6, -- or leaves less building than this above it
		MaxCuts = 3, -- per building, until it is rebuilt
		Damage = 5,
		WallDamage = 9, -- to walls, once Severing Slash is owned
		WallSplash = 4.5,
		WallRange = 40,
		MobRange = 16,
		SwingAt = 0.12,
		ImpactAt = 0.18,
		SeamAt = 0.4,
		ReleaseAt = 0.6,
		RubblePush = 55, -- speed given to loose rubble hit by a slash
	},

	Collapse = {
		SeamFriction = 0.12,
		NudgeSpeed = 9, -- gentle shove along the slope as the top is released
		ImpactThreshold = 14, -- sudden speed change that counts as a crash
		BreakPerSpeed = 0.35, -- studs of building broken per unit of crash speed
		MaxLoosePieces = 120,
		PieceLifetime = 25,
		FadeTime = 1,
		RebuildAfter = 40,
	},

	Run = {
		RampUp = 0.9, -- seconds to reach full Blitz Run
		RampDown = 0.3,
	},

	Slam = {
		LeapHeight = 35,
		HangTime = 0.25,
		DiveSpeed = 190,
		PushSpeed = 105,
		SecondAfter = 0.45, -- the evolved slam strikes twice
		Damage = 3, -- multiplies the player's power, like the numbers in Weapons
	},

	-- Times count from the moment the key is pressed.
	ThousandCuts = {
		Reach = 75, -- how far away the area can be
		Radius = 42,
		StartAt = 0.45,
		Cuts = 12,
		Interval = 0.13,
		SheatheAt = 2.05,
		BurstAt = 2.6, -- everything falls apart at once
		Duration = 2.9,
		Damage = 14,
		MaxBuildings = 4,
		Planes = 3, -- real cuts through each building
		Evolved = { Radius = 58, MaxBuildings = 6 },
	},

	WorldEnder = {
		Range = 280,
		HalfAngle = 42,
		SwingAt = 1.5,
		ImpactAt = 1.62,
		ReleaseAt = 2.3,
		Duration = 2.7,
		Damage = 26,
		MaxBuildings = 8,
		Evolved = { HalfAngle = 65, MaxBuildings = 12 },
	},

	View = {
		FieldOfView = 75,
		RunFieldOfView = 100,
	},
}
