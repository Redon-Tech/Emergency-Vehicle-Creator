-- Redon Tech Emergency Vehicle Creator, MIT License

local Fusion = require("../../../../../Packages/fusion")
local RedonUI = require("../../../../../Packages/redon-ui")
local ChassisHandler = require("../../../../lib/ChassisHandler")
local ConfigurationEditor = require("../../../../lib/ConfigurationEditor")
local FunctionsEditor = require("../../../../lib/ConfigurationEditor/FunctionsEditor")
local controls = require("../../setup/controls")
local types = require("../../../../types")
local popup = require("../../../popup")

local flashSettingsPopup = require("../flashSettingsPopup")
local components = {
	flashSettingsPopup = flashSettingsPopup,
}

type props = {
	CurrentPattern: Fusion.Value<types.selectedPattern?>,
	CurrentVehicle: Fusion.Value<Model | string?>,
	EditorMetadata: Fusion.Value<ChassisHandler.EditorMetadata?>,
	Pattern: Fusion.UsedAs<FunctionsEditor.PatternState?>,
}

return function(baseScope: types.Scope, props: props): Instance
	local scope = baseScope:innerScope(components)
	local theme = RedonUI.theme.theme:now()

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
			},

			scope:New("UIListLayout") {
				Padding = UDim.new(0, 15),
				SortOrder = Enum.SortOrder.LayoutOrder,
			},

			scope:textLabel {
				Size = UDim2.new(1, 0, 0, 35),
				Text = "Pattern Settings",
				FontWeight = Enum.FontWeight.Bold,
				TextScaled = true,
				MaxTextSize = 26,
				BackgroundTransparency = 1,
				LayoutOrder = 1,
			},

			scope:base {
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				LayoutOrder = 2,
				[Fusion.Children] = {
					scope:New("UIListLayout") {
						SortOrder = Enum.SortOrder.LayoutOrder,
					},

					scope:base {
						Size = UDim2.new(1, 0, 0, 50),
						BackgroundColor3 = theme.colors.base,
						LayoutOrder = 0,
						[Fusion.Children] = {
							scope:New "UIPadding" {
								PaddingLeft = UDim.new(0, 10),
								PaddingRight = UDim.new(0, 10),
							},

							scope:textLabel {
								Size = UDim2.fromScale(0.5, 1),
								TextXAlignment = Enum.TextXAlignment.Left,
								FontWeight = Enum.FontWeight.Regular,
								Text = "Flasher Settings",
								TextColor3 = theme.colors.text,
								TextScaled = true,
								MaxTextSize = 20,
								BackgroundTransparency = 1,
							},

							scope:base {
								Size = UDim2.new(0.5, -20, 0, 33),
								AnchorPoint = Vector2.new(1, 0.5),
								Position = UDim2.fromScale(1, 0.5),
								BackgroundTransparency = 1,

								[Fusion.Children] = controls.button(scope, {
									Height = 33,
									Value = "Edit",
									OnChange = function()
										popup:customPopup(scope, scope:flashSettingsPopup(props))
									end,
								}),
							},
						},
					},

					scope:base {
						Size = UDim2.new(1, 0, 0, 50),
						BackgroundColor3 = theme.colors.mantle,
						LayoutOrder = 1,
						[Fusion.Children] = {
							scope:New "UIPadding" {
								PaddingLeft = UDim.new(0, 10),
								PaddingRight = UDim.new(0, 10),
							},

							scope:textLabel {
								Size = UDim2.fromScale(0.5, 1),
								TextXAlignment = Enum.TextXAlignment.Left,
								FontWeight = Enum.FontWeight.Regular,
								Text = "Loop Pattern",
								TextColor3 = theme.colors.text,
								TextScaled = true,
								MaxTextSize = 20,
								BackgroundTransparency = 1,
							},

							scope:base {
								Size = UDim2.fromOffset(33, 33),
								AnchorPoint = Vector2.new(1, 0.5),
								Position = UDim2.fromScale(1, 0.5),
								BackgroundTransparency = 1,

								[Fusion.Children] = controls.booleanInput(scope, {
									Height = 33,
									Value = scope:Computed(function(use)
										local pattern: FunctionsEditor.PatternState = use(props.Pattern)
										if pattern == nil then
											return false
										end
										local patternSettings = use(pattern.patternSettings)
										return not patternSettings.flashersStop
									end),
									OnChange = function(enabled)
										local currentPattern: types.selectedPattern? = scope.peek(props.CurrentPattern)
										if currentPattern == nil then
											return false
										end
										ConfigurationEditor.setPatternSettings(
											currentPattern.functionId,
											currentPattern.patternId,
											{
												flashersStop = not enabled,
											}
										)
									end,
								}),
							},
						},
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
						Text = "Done",
						TextScaled = true,
						MaxTextSize = 25,
						Shadow = true,
						BackgroundColor3 = theme.colors.crust,
						Border = 2,
						CornerRadius = UDim.new(0, 10),
						Reactive = true,
						LayoutOrder = 1,
						ZIndex = 5002,

						[Fusion.OnEvent "Activated"] = function()
							popup:removePopup()
						end,
					},
				},
			},
		},
	}
end
