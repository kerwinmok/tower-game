--[[
	What every ability needs before it can be used. The server enforces this and
	the client reads the same numbers to know what to show.

	unlock is the shop item it comes with, and ranked the one whose rank shortens
	its cooldown. energy is spent on use. charge is how much of the Ultimate meter
	it takes. perSecond and burst limit how often the server even listens.
]]

return {
	Punch = { energy = 0, cooldown = 0, perSecond = 9, burst = 6, weapon = "Fists" },
	Slash = { energy = 0, cooldown = 1.5, perSecond = 3, burst = 3, weapon = "Katana", unlock = "Katana" },
	Dash = { energy = 0, cooldown = 0, perSecond = 4, burst = 4 }, -- each dash has its own cost and cooldown
	Element = { energy = 30, cooldown = 6, perSecond = 3, burst = 3 }, -- so does the move of each element
	Slam = { energy = 35, cooldown = 6, perSecond = 2, burst = 3, unlock = "Slam", ranked = "Slam" },
	SlamLand = { energy = 0, cooldown = 0, perSecond = 2, burst = 3 },
	ThousandCuts = { energy = 0, charge = 100, cooldown = 60, perSecond = 1, burst = 2, unlock = "ThousandCuts", ranked = "ThousandCuts" },
	WorldEnder = { energy = 0, charge = 100, cooldown = 90, perSecond = 1, burst = 2, unlock = "WorldEnder", ranked = "WorldEnder" },
}
