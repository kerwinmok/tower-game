--[[
	One ability on the fight screen: a cut plate with its picture, its key and what it costs.
	It fills from the bottom while it recharges, and has a bright base line when it is ready.
]]

local TweenService = game:GetService("TweenService")

local Client = script.Parent.Parent
local Icons = require(Client.Icons)
local Ui = require(Client.Ui)
local create = require(Client.Create)

local NAMED_FOR = 6 -- seconds an ability's name stays up after it is new or changes
local set = Ui.set

local Tile = {}
Tile.__index = Tile

function Tile.new(name, size, order, parent)
	local cut = math.round(size * 0.2)
	local button = Ui.button({ Name = name, LayoutOrder = order, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, AutoButtonColor = false }, parent)
	local art = Ui.frame({ AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, button)
	local plate, line = Ui.plate({ Size = UDim2.fromScale(1, 1) }, cut, art)

	-- Rises as it gets ready: a window onto a second plate of the same shape.
	local window = Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundTransparency = 1, ClipsDescendants = true }, art)
	local filling = Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 0.74 }, window)
	Ui.cut(filling, cut)
	local level = Ui.frame({ Size = UDim2.new(1, 0, 0, 2), BackgroundTransparency = 0.2 }, window)

	local front = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, art)
	return setmetatable({
		name = name, size = size, button = button, plate = plate, line = line, window = window, filling = filling, level = level, front = front,
		base = Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -cut - 1, 0, 3) }, art),
		scale = create("UIScale", {}, art),
		big = Ui.label({ Size = UDim2.fromScale(1, 1), Font = Ui.HEAVY, TextSize = size * 0.4, TextStrokeTransparency = 0.5, ZIndex = 5 }, front),
		corner = Ui.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 3), Size = UDim2.fromOffset(40, 16), TextSize = 13, TextColor3 = Ui.SOFT, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 }, art),
		tag = Ui.label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 7, 1, -6), Size = UDim2.fromOffset(30, 14), Font = Ui.HEAVY, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, art),
		key = Ui.keyCap({ Position = UDim2.fromOffset(-4, -7), ZIndex = 6 }, button),
		title = Ui.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -12), Size = UDim2.fromOffset(size + 8, 30), TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, TextTransparency = 1, TextStrokeTransparency = 1 }, button),
		color = Ui.WHITE, info = {}, looks = "", costOf = 0, isLocked = false,
	}, Tile)
end

function Tile:tint(color)
	if self.color ~= color then
		self.color, self.looks = color, ""
		self.filling.BackgroundColor3, self.level.BackgroundColor3, self.base.BackgroundColor3 = color, color, color
		self.tag.TextColor3 = color
	end
end

-- Shows its name above it for a while.
function Tile:announce()
	self.title.TextTransparency, self.title.TextStrokeTransparency = 0, 0.5
	TweenService:Create(self.title, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, NAMED_FOR), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

function Tile:pop(from)
	self.scale.Scale = from
	TweenService:Create(self.scale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function Tile:setIcon(name)
	if self.iconName ~= name then
		self.iconName, self.looks = name, ""
		if self.icon then
			self.icon.canvas:Destroy()
		end
		self.icon = Icons.draw(name, self.size * (if name == "Lock" then 0.32 else 0.5), self.front)
	end
end

-- progress runs from 0 (just used) to 1 (ready). centre is the text in the middle, isLow
-- that there is not enough energy, and isActive that it is going on right now.
function Tile:show(icon, progress, centre, isLow, isActive)
	local looks = if self.isLocked then "locked" elseif progress < 1 then "waiting" elseif isLow then "short" else "ready"
	local fill = if self.isLocked then 0 elseif looks == "waiting" then math.round(progress * self.size) / self.size elseif isActive then 1 else 0
	set(self.window, "Size", UDim2.fromScale(1, fill))
	set(self.big, "Text", if self.isLocked then "" else centre)
	self:setIcon(if self.isLocked then "Lock" else icon)
	local hasText = centre ~= ""
	local look = looks .. tostring(hasText)
	if self.looks == look then
		return
	end
	local before = self.shown
	self.looks, self.shown = look, looks
	Icons.paint(self.icon, if looks == "ready" then (if self.isColored then self.color else Ui.WHITE) else Ui.SOFT,
		if hasText then 0.8 elseif looks == "ready" then 0 elseif looks == "locked" then 0.55 else 0.45)
	self.line(if looks == "ready" then self.color:Lerp(Ui.GREY, 0.35) elseif looks == "short" then Ui.ORANGE else Ui.GREY, if looks == "locked" then 0.5 else 0)
	self.plate.BackgroundTransparency = if looks == "locked" then 0.45 else 0.12
	self.base.Visible = looks == "ready"
	if before == "ready" and looks == "waiting" then
		self:pop(0.88)
	elseif before == "waiting" and looks == "ready" then
		self:pop(1.14)
	end
end

return Tile
