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
		WallDamage = 9, -- to walls
		WallSplash = 4.5,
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
		CatchAt = 0.5, -- the sword falls out of the sky, into the hand
		CrouchAt = 0.86,
		StareAt = 1.42,
		VanishAt = 1.75,
		StartAt = 1.85,
		Cuts = 16,
		Interval = 0.1,
		ReturnAt = 3.6, -- back where they started, after a moment of nothing
		RestAt = 3.98, -- the blade comes to rest on the shoulder
		BurstAt = 4.35, -- everything falls apart at once
		Duration = 5.3,
		Damage = 14,
		MaxBuildings = 4,
		Planes = 3, -- real cuts through each building
		Evolved = { Radius = 58, MaxBuildings = 6 },
	},

	WorldEnder = {
		Range = 280,
		HalfAngle = 42,
		LeapAt = 0.8,
		Lift = 22, -- how high they leap, less under a low ceiling
		RaiseAt = 1.3, -- the blade starts to grow
		StillAt = 2.2, -- a held breath at the top
		SwingAt = 2.6,
		ImpactAt = 2.75,
		ReleaseAt = 3.4, -- the tops stay up this long before they slide
		Duration = 4.6,
		Damage = 26,
		MaxBuildings = 8,
		Evolved = { HalfAngle = 65, MaxBuildings = 12 },
	},

	RingFall = {
		LeapAt = 0.85, -- the rings have left the arms and are circling
		Lift = 28,
		StillAt = 1.85, -- the rings hang below in a column, and everything holds its breath
		DiveAt = 2.45,
		ImpactAt = 2.62,
		ReturnAt = 3.3, -- the rings come back, one by one
		ReturnEvery = 0.09,
		Duration = 4.6,
		Radius = 46,
		Damage = 30,
		BuildingDamage = 50,
		Topples = 4, -- floors: buildings no taller than this are thrown over whole
		Splash = 12, -- studs of wall that go with each building's nearest side
		MaxBuildings = 5,
		PushSpeed = 170,
		Evolved = { Radius = 62, MaxBuildings = 8, Topples = 6 },
	},

	View = {
		FieldOfView = 75,
		RunFieldOfView = 100,
	},
}
