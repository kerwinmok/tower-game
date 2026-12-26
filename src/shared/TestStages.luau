-- Ready-made players for trying things out in Studio, reached with [ and ].
-- The published game never uses these. element is the rank of everything that
-- belongs to the element they were born with, floor the highest floor that is open.
-- everything also fills every stat, lights every beacon and puts the best of all gear in the bag.

return {
	{ name = "New player", level = 1, mastery = 1, shards = 0, owned = {} },
	{ name = "Ready for Floor 1", level = 5, mastery = 3, shards = 900, owned = { SwiftRun = 1, Evade = 1 } },
	{
		name = "Ready for Floor 2", level = 9, mastery = 5, shards = 2500, floor = 2, set = 1, rarity = 2, element = 2,
		owned = { SwiftRun = 1, Evade = 1, Burst = 1, Run = 2, Slam = 1, Katana = 1, Severing = 1, Fists = 2 },
	},
	{
		name = "Ready for Floor 3", level = 13, mastery = 7, shards = 6000, floor = 3, set = 2, rarity = 3, element = 4,
		owned = { SwiftRun = 1, Evade = 2, Burst = 2, Long = 1, Run = 4, Slam = 3, Katana = 3, Severing = 2, Fists = 3, ThousandCuts = 1 },
	},
	{ name = "Everything", level = 20, mastery = 10, shards = 999999, floor = 4, set = 3, rarity = 5, rolls = 99, everything = true, owned = {} },
}
