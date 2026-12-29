-- Redon Tech Emergency Vehicle Creator, MIT License
local Fusion = require("../../../../../Packages/fusion")
local RedonUI = require("../../../../../Packages/redon-ui")
local types = require("../../../../types")
local popup = require("../../../popup")
local lightSelector = require("../../lightSelector")

type Props = {
	Names: { string },
	OnConfirm: ({ string }) -> (),
}

return function(scope: types.Scope, props: Props): Instance
	local theme = RedonUI.theme.theme:now()
	local selected = scope:Value({}) :: Fusion.Value<{ string }>
	local size = scope:Value(Vector2.one)
	local selectionPopup: Instance

	selectionPopup = scope:base {
		Size = UDim2.fromScale(0.38, 0.4),
		BackgroundColor3 = theme.colors.base,
		Border = 1,
		CornerRadius = UDim.new(0, 15),
		ZIndex = 5001,

		[Fusion.Children] = {
			scope:textLabel {
				Size = UDim2.new(1, -24, 0, 36),
				Position = UDim2.fromOffset(12, 8),
				Text = "Which flashers would you like to add?",
				TextScaled = true,
				MaxTextSize = 26,
				FontWeight = Enum.FontWeight.Bold,
				ZIndex = 5002,
			},
			scope:base {
				ClassName = "ScrollingFrame",
				Size = UDim2.new(1, -24, 1, -106),
				Position = UDim2.fromOffset(12, 50),
				BackgroundTransparency = 1,
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = theme.colors.text,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				ZIndex = 5002,
				[Fusion.Out "AbsoluteSize"] = size :: unknown,
				[Fusion.Children] = lightSelector(scope, {
					Names = props.Names,
					Selected = selected,
					Size = size,
					ZIndex = 5003,
					OnChange = function(names)
						selected:set(names)
					end,
				}),
			},
			scope:textLabel {
				Size = UDim2.new(1, -24, 0, 28),
				Position = UDim2.fromOffset(12, 50),
				Text = "No vehicle lights available",
				Visible = #props.Names == 0,
				TextScaled = true,
				MaxTextSize = 20,
				ZIndex = 5002,
			},
			scope:textButton {
				Size = UDim2.fromOffset(120, 34),
				Position = UDim2.new(0.5, -128, 1, -44),
				Text = "Cancel",
				TextScaled = true,
				MaxTextSize = 22,
				Reactive = true,
				BackgroundColor3 = theme.colors.crust,
				Border = 1,
				CornerRadius = UDim.new(0, 5),
				ZIndex = 5002,
				[Fusion.OnEvent "Activated"] = function()
					props.OnConfirm({ "Light 1" })
					popup:removePopup(selectionPopup)
				end,
			},
			scope:textButton {
				Size = UDim2.fromOffset(120, 34),
				Position = UDim2.new(0.5, 8, 1, -44),
				Text = "Add",
				TextScaled = true,
				MaxTextSize = 22,
				Reactive = true,
				BackgroundColor3 = theme.colors.crust,
				Border = 1,
				CornerRadius = UDim.new(0, 5),
				ZIndex = 5002,
				[Fusion.OnEvent "Activated"] = function()
					local currentSelection = scope.peek(selected)
					if #currentSelection > 0 then
						props.OnConfirm(currentSelection)
					else
						props.OnConfirm({ "Light 1" })
					end
					popup:removePopup(selectionPopup)
				end,
			},
		},
	}

	return selectionPopup
end
