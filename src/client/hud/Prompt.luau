-- "Hold F: Enter" for doorways. Holding the button works too, for touch screens.

local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local Client = script.Parent.Parent
local Ui = require(Client.Ui)

local Prompt = {}

function Prompt.build(gui)
	local button, line = Ui.plate({
		Name = "Prompt", AnchorPoint = Ui.CENTRE, Position = UDim2.fromScale(0.5, 0.64), Size = UDim2.fromOffset(330, 50), Visible = false, ClipsDescendants = true,
	}, 14, gui, "TextButton")
	line(Ui.GOLD)
	local fill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GOLD, BackgroundTransparency = 0.65 }, button)
	local key = Ui.keyCap({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), BackgroundColor3 = Ui.GOLD, ZIndex = 2 }, button)
	local text = Ui.label({ Position = UDim2.fromOffset(92, 0), Size = UDim2.new(1, -108, 1, 0), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }, button)

	local current, filling
	local function refresh()
		button.Visible = current ~= nil and not Ui.isMenuOpen()
	end
	Ui.onMenus(refresh)
	local function stopFilling()
		if filling then
			filling:Cancel()
		end
		fill.Size = UDim2.fromScale(0, 1)
	end
	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		current = prompt
		key.Text = if inputType == Enum.ProximityPromptInputType.Gamepad then "HOLD X" elseif inputType == Enum.ProximityPromptInputType.Touch then "HOLD" else "HOLD F"
		text.Text = prompt.ActionText
		stopFilling()
		refresh()
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		if prompt == current then
			current = nil
			refresh()
		end
	end)
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
		filling = TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) })
		filling:Play()
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(stopFilling)
	button.InputBegan:Connect(function(input)
		if current and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			current:InputHoldBegin()
		end
	end)
	button.InputEnded:Connect(function()
		if current then
			current:InputHoldEnd()
		end
	end)
end

return Prompt
