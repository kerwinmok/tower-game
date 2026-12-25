-- The main menu: a panel with a tab for each page.

local ActionState = require(script.Parent.ActionState)
local Keybinds = require(script.Parent.Keybinds)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local SIZE = Vector2.new(940, 600)

local Menu = {}

local panel, tabs, body
local pages = {} -- in the order they were added
local showing

local function show(page)
	showing = page
	for _, other in pages do
		other.frame.Visible = other == page
		other.tab.BackgroundColor3 = if other == page then Ui.RAISED else Ui.DARK
		other.tab.TextColor3 = if other == page then Ui.WHITE else Ui.SOFT
		other.mark.Visible = other == page
	end
	if page.refresh then
		page.refresh()
	end
end

local function close()
	if panel.Visible then
		panel.Visible = false
		if showing and showing.hidden then
			showing.hidden()
		end
		Ui.closed("menu")
	end
end

function Menu.open(name)
	if ActionState.isHeld() then
		return
	end
	local page = pages[1]
	for _, other in pages do
		if other.name == name then
			page = other
		end
	end
	if not name and showing then
		page = showing
	end
	Ui.closeAll()
	Sfx.play("button", 1, 0.85)
	panel.Visible = true
	show(page)
	Ui.opened("menu", close, page.tab)
end

function Menu.toggle()
	if Keybinds.isListening() then
		return
	elseif panel.Visible then
		close()
	else
		Menu.open()
	end
end

--[[
	build(frame) fills the page and returns functions: refresh, called when it is
	shown, and hidden, called when the menu closes. Both are optional.
]]
function Menu.addPage(name, title, build)
	local frame = Ui.frame({ Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)
	local tab = Ui.button({
		Name = name, LayoutOrder = #pages + 1, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Ui.DARK, Text = title, TextSize = 16,
	}, tabs)
	local mark = Ui.frame({ Size = UDim2.new(0, 4, 0.6, 0), Position = UDim2.fromScale(0, 0.2), BackgroundColor3 = Ui.BLUE, Visible = false }, tab)
	local actions = build(frame) or {}
	local page = { name = name, frame = frame, tab = tab, mark = mark, refresh = actions.refresh, hidden = actions.hidden }
	table.insert(pages, page)
	tab.Activated:Connect(function()
		Sfx.play("button")
		show(page)
	end)
end

function Menu.refresh()
	if panel.Visible and showing and showing.refresh then
		showing.refresh()
	end
end

function Menu.start()
	local gui = Ui.screen("Menu", 20)
	panel = Ui.rounded(Ui.frame({
		Name = "Panel", AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(SIZE.X, SIZE.Y),
		BackgroundColor3 = Ui.DARK, BackgroundTransparency = 0.04, Visible = false, Active = true,
	}, gui), 16)
	Ui.stroke(panel, Ui.GREY)
	local side = Ui.frame({ Position = UDim2.fromOffset(16, 16), Size = UDim2.new(0, 170, 1, -32), BackgroundTransparency = 1 }, panel)
	Ui.label({ Size = UDim2.new(1, 0, 0, 40), Font = Enum.Font.GothamBlack, TextSize = 24, Text = "THE SPIRE", TextXAlignment = Enum.TextXAlignment.Left }, side)
	tabs = Ui.frame({ Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -110), BackgroundTransparency = 1 }, side)
	Ui.list(tabs, 6)
	local closeButton = Ui.button({ Name = "Close", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 42), Text = "Close" }, side)
	closeButton.Activated:Connect(close)
	body = Ui.rounded(Ui.frame({ Position = UDim2.fromOffset(202, 16), Size = UDim2.new(1, -218, 1, -32), BackgroundColor3 = Ui.PANEL }, panel), 12)

	Keybinds.actions.Menu.Pressed:Connect(Menu.toggle)
	ActionState.onReset(close)
end

return Menu
