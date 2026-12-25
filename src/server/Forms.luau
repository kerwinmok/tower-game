-- Lets a weapon change between its usual form and the other one it may have: the rings
-- into a longsword, and the katana to cutting through everything. The forms are in Loadout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Abilities = require(script.Parent.Abilities)
local Loadouts = require(script.Parent.Loadouts)

for _, weapon in Loadout.weapons do
	for name, form in weapon.forms or {} do
		-- The argument is whether they want it on. Asking for what already is does no harm.
		Abilities.define(form.skill, {
			run = function(use)
				Loadouts.setForm(use.player, if use.args[1] == true then name else nil)
			end,
		})
	end
end

return nil
