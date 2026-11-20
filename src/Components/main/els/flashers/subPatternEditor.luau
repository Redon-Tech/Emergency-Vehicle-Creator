-- Redon Tech Emergency Vehicle Creator, MIT License
local Fusion = require("../../../../../Packages/fusion")
local RedonUI = require("../../../../../Packages/redon-ui")
local types = require("../../../../types")
local popup = require("../../../popup")

return function(
	scope: types.Scope,
	props: {
		playCount: number,
		OnSave: (number) -> (),
		OnRemove: () -> (),
	}
): Instance
	local theme = RedonUI.theme.theme:now()
	local text = scope:Value(tostring(props.playCount))

	return scope:base {
		Size = UDim2.fromOffset(405, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = theme.colors.base,
		CornerRadius = UDim.new(0, 15),
		Border = 2,
		ZIndex = 5001,

		[Fusion.Children] = {
			scope:New("UIPadding") {
				PaddingTop = UDim.new(0, 20),
				PaddingBottom = UDim.new(0, 20),
				PaddingLeft = UDim.new(0, 20),
				PaddingRight = UDim.new(0, 20),
			},

			scope:New("UIListLayout") {
				Padding = UDim.new(0, 15),
				SortOrder = Enum.SortOrder.LayoutOrder,
			},

			scope:textLabel {
				Size = UDim2.new(1, 0, 0, 35),
				Text = "Sub Pattern Settings",
				FontWeight = Enum.FontWeight.Bold,
				TextScaled = true,
				MaxTextSize = 26,
				BackgroundTransparency = 1,
				LayoutOrder = 1,
			},

			scope:base {
				Size = UDim2.new(1, 0, 0, 50),
				BackgroundTransparency = 1,
				LayoutOrder = 2,
				[Fusion.Children] = {
					scope:textLabel {
						Size = UDim2.new(0.5, -5, 1, 0),
						TextXAlignment = Enum.TextXAlignment.Left,
						FontWeight = Enum.FontWeight.Regular,
						Text = "Play Count",
						TextColor3 = theme.colors.text,
						TextScaled = true,
						MaxTextSize = 20,
						BackgroundTransparency = 1,
					},

					scope:textBox {
						Size = UDim2.new(0.5, -5, 0, 33),
						Text = text,
						[Fusion.Out "Text"] = text :: unknown,
						TextScaled = true,
						MaxTextSize = 20,
						FontWeight = Enum.FontWeight.Regular,
						TextXAlignment = Enum.TextXAlignment.Left,
						Border = 1,
						BorderColor3 = theme.colors.white,
						PaddingTop = UDim.new(0.2, 0),
						PaddingBottom = UDim.new(0.2, 0),
						PaddingLeft = UDim.new(0, 10),
						PaddingRight = UDim.new(0, 10),
						BackgroundColor3 = theme.colors.crust,
						TextColor3 = theme.colors.text,
						CornerRadius = UDim.new(0, 5),
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(1, 0.5),
					},
				},
			},

			scope:base {
				Name = "Actions",
				Size = UDim2.new(1, 0, 0, 50),
				BackgroundTransparency = 1,
				LayoutOrder = 4,
				[Fusion.Children] = {
					scope:New("UIListLayout") {
						Padding = UDim.new(0, 15),
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						SortOrder = Enum.SortOrder.LayoutOrder,
					},

					scope:textButton {
						Size = UDim2.fromOffset(175, 35),
						Text = "Delete",
						TextScaled = true,
						MaxTextSize = 25,
						BackgroundColor3 = theme.colors.red,
						TextColor3 = theme.colors.crust,
						ButtonGlowColor3 = theme.colors.red,
						ShadowColor3 = theme.colors.red,
						ButtonGlow = true,
						Shadow = true,
						Border = 2,
						CornerRadius = UDim.new(0, 10),
						Reactive = true,
						LayoutOrder = 1,
						ZIndex = 5002,

						[Fusion.OnEvent "Activated"] = function()
							props.OnRemove()
							popup:removePopup()
						end,
					},

					scope:textButton {
						Size = UDim2.fromOffset(175, 35),
						Text = "Save",
						TextScaled = true,
						MaxTextSize = 25,
						BackgroundColor3 = theme.colors.sky,
						TextColor3 = theme.colors.crust,
						ButtonGlowColor3 = theme.colors.sky,
						ShadowColor3 = theme.colors.sky,
						ButtonGlow = true,
						Shadow = true,
						Border = 2,
						CornerRadius = UDim.new(0, 10),
						Reactive = true,
						LayoutOrder = 2,
						ZIndex = 5002,

						[Fusion.OnEvent "Activated"] = function()
							local value = tonumber(scope.peek(text))
							if value == nil or value < 1 or value >= math.huge or value % 1 ~= 0 then
								text:set(tostring(props.playCount))
								return
							end
							if value ~= props.playCount then
								props.OnSave(value)
							end
							popup:removePopup()
						end,
					},
				},
			},
		},
	}
end
