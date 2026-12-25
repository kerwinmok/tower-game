--[[
	The menu over the game: three sections along the top, the pages of the open one down the
	side, and the page itself. Pages are added with Menu.addPage and know nothing about it.
]]

local TweenService = game:GetService("TweenService")

local ActionState = require(script.Parent.ActionState)
local Keybinds = require(script.Parent.Keybinds)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local create = require(script.Parent.Create)

local SIZE = Vector2.new(1190, 700)
local TOP, SIDE = 68, 212
local LEFT = Enum.TextXAlignment.Left

local Menu = {}

local gui, scrim, panel, scale, rail, body, tabs, balance
local sections = {} -- in the order they were added: { name, tab, mark, pages, last }
local pages = {}
local showing

local function show(page)
	showing = page
	page.section.last = page
	for _, section in sections do
		local isOpen = section == page.section
		section.tab.TextColor3 = if isOpen then Ui.WHITE else Ui.SOFT
		section.mark.Visible = isOpen
		section.rail.Visible = isOpen
	end
	for _, other in pages do
		local isOpen = other == page
		other.frame.Visible = isOpen
		other.tab.BackgroundTransparency = if isOpen then 0 else 1
		other.tab.TextColor3 = if isOpen then Ui.WHITE else Ui.SOFT
		other.mark.Visible = isOpen
	end
	balance()
	if page.refresh then
		page.refresh()
	end
end

local function close()
	if gui.Enabled then
		gui.Enabled = false
		if showing and showing.hidden then
			showing.hidden()
		end
		Ui.closed("menu")
	end
end

-- Opens a page by its name, or whichever was open last. detail is for that page: which of
-- its tabs to start on.
function Menu.open(name, detail)
	if ActionState.isHeld() then
		return
	end
	local page = showing or pages[1]
	for _, other in pages do
		if other.name == name then
			page = other
		end
	end
	if detail and page.focus then
		page.focus(detail)
	end
	Ui.closeAll()
	Sfx.play("button", 1, 0.85)
	gui.Enabled = true
	scale.Scale, scrim.BackgroundTransparency = 0.97, 1
	TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(scrim, TweenInfo.new(0.16), { BackgroundTransparency = 0.4 }):Play()
	show(page)
	Ui.opened("menu", close, page.tab)
end

function Menu.toggle()
	if Keybinds.isListening() then
		return
	elseif gui.Enabled then
		close()
	else
		Menu.open()
	end
end

local function sectionOf(name)
	for _, section in sections do
		if section.name == name then
			return section
		end
	end
	local tab = Ui.button({ Name = name, LayoutOrder = #sections + 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1, Font = Ui.HEAD, TextSize = 15, Text = string.upper(name) }, tabs)
	create("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }, tab)
	local list = Ui.frame({ Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, rail)
	Ui.list(list, 4)
	local section = {
		name = name, tab = tab, rail = list,
		mark = Ui.frame({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 16, 0, 3), BackgroundColor3 = Ui.BLUE, Visible = false }, tab),
	}
	table.insert(sections, section)
	tab.Activated:Connect(function()
		Sfx.play("button")
		show(section.last)
	end)
	return section
end

--[[
	build(frame) fills the page and returns functions: refresh, called when it is
	shown, hidden, called when the menu closes, and focus(detail), called before it is
	opened with one. All are optional.
]]
function Menu.addPage(sectionName, name, title, build)
	local section = sectionOf(sectionName)
	local frame = Ui.frame({ Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)
	local tab = Ui.button({
		Name = name, LayoutOrder = #pages + 1, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Ui.RAISED, Text = title, TextSize = 17, TextXAlignment = LEFT,
	}, section.rail)
	create("UIPadding", { PaddingLeft = UDim.new(0, 18) }, tab)
	local mark = Ui.frame({ Position = UDim2.fromOffset(-18, 0), Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = Ui.BLUE, Visible = false }, tab)
	local actions = build(frame) or {}
	local page = { name = name, section = section, frame = frame, tab = tab, mark = mark, refresh = actions.refresh, hidden = actions.hidden, focus = actions.focus }
	section.last = section.last or page
	table.insert(pages, page)
	tab.Activated:Connect(function()
		Sfx.play("button")
		show(page)
	end)
end

function Menu.refresh()
	if gui.Enabled and showing then
		balance()
		if showing.refresh then
			showing.refresh()
		end
	end
end

function Menu.start()
	gui = Ui.screen("Menu", 20)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	scrim = Ui.frame({ Name = "Scrim", AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(3, 3), BackgroundColor3 = Color3.fromRGB(4, 5, 7), BackgroundTransparency = 0.4, Active = true }, gui)
	local line
	panel, line = Ui.plate({
		Name = "Panel", AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(SIZE.X, SIZE.Y), BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.03, Active = true,
	}, 34, gui)
	line(Ui.GREY)
	scale = create("UIScale", {}, panel)

	local top = Ui.frame({ Name = "Top", Size = UDim2.new(1, 0, 0, TOP), BackgroundTransparency = 1 }, panel)
	Ui.frame({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Ui.GREY }, top)
	Ui.label({ Position = UDim2.fromOffset(28, 0), Size = UDim2.new(0, 180, 1, 0), Font = Ui.HEAD, TextSize = 20, TextXAlignment = LEFT, Text = "THE SPIRE" }, top)
	tabs = Ui.frame({ Name = "Sections", Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE - 300, 1, 0), BackgroundTransparency = 1 }, top)
	Ui.list(tabs, 8, { FillDirection = Enum.FillDirection.Horizontal })
	balance = Ui.balance({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -78, 0.5, 0) }, top)
	local closeButton = Ui.button({ Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.5, 0), Size = UDim2.fromOffset(44, 34), TextSize = 18, Text = "X" }, top)
	closeButton.Activated:Connect(close)

	rail = Ui.frame({ Name = "Pages", Position = UDim2.fromOffset(16, TOP + 18), Size = UDim2.new(0, SIDE - 32, 1, -TOP - 36), BackgroundTransparency = 1 }, panel)
	Ui.frame({ Position = UDim2.fromOffset(SIDE, TOP), Size = UDim2.new(0, 1, 1, -TOP), BackgroundColor3 = Ui.GREY, BackgroundTransparency = 0.4 }, panel)
	body = Ui.frame({ Name = "Body", Position = UDim2.fromOffset(SIDE + 10, TOP + 10), Size = UDim2.new(1, -SIDE - 26, 1, -TOP - 24), BackgroundTransparency = 1 }, panel)

	Keybinds.actions.Menu.Pressed:Connect(Menu.toggle)
	ActionState.onReset(close)
end

return Menu
