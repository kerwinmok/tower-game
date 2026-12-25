--[[
	The colours of each armor set: matt titanium and dark ceramic. Only the trim lights up,
	and that takes the colour of whatever element its owner uses (see trim).

		suit    the cloth and rubber underneath
		plate   most of the armor
		light   raised plates and edges
		accent  small details
		bulk    how thick the plates are
]]

local rgb = Color3.fromRGB

local Elements = require(script.Parent.Elements)

local ArmorStyles = {
	none = { suit = rgb(34, 36, 42), plate = rgb(92, 98, 108), light = rgb(134, 140, 150), accent = rgb(58, 62, 70), bulk = 0.94 },
	Alley = { suit = rgb(26, 27, 32), plate = rgb(50, 54, 62), light = rgb(98, 104, 114), accent = rgb(72, 70, 82), bulk = 0.98 },
	Lantern = { suit = rgb(30, 28, 31), plate = rgb(92, 24, 24), light = rgb(58, 58, 65), accent = rgb(172, 138, 78), bulk = 1.02 },
	Railbreaker = { suit = rgb(30, 31, 34), plate = rgb(78, 84, 92), light = rgb(122, 126, 132), accent = rgb(110, 80, 60), bulk = 1.1 },
}

-- The two colours of anything that glows on a player's gear. Neon looks paler than the
-- colour it is given, so both are pushed a little deeper.
function ArmorStyles.trim(elementName)
	local element = Elements.of(elementName)
	if element.trim then
		return element.trim, element.accent:Lerp(rgb(0, 0, 0), 0.28)
	end
	return element.color:Lerp(element.neon, 0.45), element.accent
end

return ArmorStyles
