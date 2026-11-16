-- Redon Tech Emergency Vehicle Creator, MIT License
local Fusion = require("../../../../../Packages/fusion")
local RedonUI = require("../../../../../Packages/redon-ui")
local types = require("../../../../types")
local ConfigurationEditor = require("../../../../lib/ConfigurationEditor")
local ChassisHandler = require("../../../../lib/ChassisHandler")
local popup = require("../../../popup")
local createChildren = require("../createChildren")
local controls = require("../controls")

type props = {
	CurrentVehicle: Fusion.Value<Model | string?>,
}

return function(scope: types.Scope, props: props): Instance
	local theme = RedonUI.theme.theme:now()
	local beepOptions = scope:Computed(function(use): { string }
		local vehicle = use(props.CurrentVehicle)
		local options: { string } = if typeof(vehicle) == "Instance" then ChassisHandler.getBeepSounds(vehicle) else {}
		table.insert(options, 1, "")
		return options
	end)

	local function settingName(text: string): Instance
		return scope:textLabel {
			Size = UDim2.new(1, 0, 0, 50),
			Text = text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextScaled = true,
			MaxTextSize = 30,
			FontWeight = Enum.FontWeight.Regular,
			BackgroundTransparency = 1,
		}
	end

	return scope:base {
		Size = UDim2.fromScale(0.234375, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = theme.colors.base,
		Border = 2,
		CornerRadius = UDim.new(0, 15),
		ZIndex = 5001,

		[Fusion.Children] = {
			scope:New("UIPadding") {
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 10),
			},
			scope:New("UIListLayout") {
				Padding = UDim.new(0, 15),
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				SortOrder = Enum.SortOrder.LayoutOrder,
			},
			scope:textLabel {
				Size = UDim2.new(1, 0, 0, 50),
				Text = "Siren Settings",
				TextScaled = true,
				MaxTextSize = 30,
				FontWeight = Enum.FontWeight.Bold,
				LayoutOrder = 0,
			},
			createChildren.Table(scope, {
				LayoutOrder = 1,
				Spacing = 10,
				Padding = 10,
				RowPadding = 0,
				Columns = {
					{ key = "name", width = UDim.new(0.5, -5) },
					{ key = "control", rightAligned = true },
				},
				Rows = {
					{
						BackgroundColor3 = theme.colors.mantle,
						Cells = {
							name = settingName("Kill Sirens On Driver Exit"),
							control = scope:New("Frame") {
								Size = UDim2.fromOffset(33, 50),
								BackgroundTransparency = 1,
								[Fusion.Children] = {
									scope:New("UIListLayout") {
										VerticalAlignment = Enum.VerticalAlignment.Center,
										HorizontalAlignment = Enum.HorizontalAlignment.Right,
									},
									controls.booleanInput(scope, {
										Value = scope:Computed(function(use): boolean
											local currentConfiguration = use(ConfigurationEditor.current)
											if currentConfiguration then
												return use(
													currentConfiguration.handlerConfiguration.sirensConfig.killOnExit
												)
											end
											return false
										end),
										Height = 33,
										OnChange = ConfigurationEditor.setSirenKillOnExit,
									}),
								},
							},
						},
					},
					{
						BackgroundColor3 = theme.colors.base,
						Cells = {
							name = settingName("Siren Kill Keybind"),
							control = scope:New("Frame") {
								Size = UDim2.new(1, 0, 0, 50),
								BackgroundTransparency = 1,
								[Fusion.Children] = {
									scope:New("Frame") {
										Size = UDim2.new(1, -65, 0, 33),
										AnchorPoint = Vector2.new(0, 0.5),
										Position = UDim2.fromScale(0, 0.5),
										BackgroundTransparency = 1,
										[Fusion.Children] = controls.keybindInput(scope, {
											Value = scope:Computed(function(use): Enum.KeyCode
												local currentConfiguration = use(ConfigurationEditor.current)
												if currentConfiguration then
													return use(
														currentConfiguration.handlerConfiguration.sirensConfig.killKeybind
													)
												end
												return Enum.KeyCode.None
											end),
											Height = 33,
											OnChange = ConfigurationEditor.setSirenKillKeybind,
										}),
									},
									scope:New("Frame") {
										Size = UDim2.fromOffset(55, 33),
										AnchorPoint = Vector2.new(1, 0.5),
										Position = UDim2.fromScale(1, 0.5),
										BackgroundTransparency = 1,
										[Fusion.Children] = controls.button(scope, {
											Value = "Clear",
											Height = 33,
											OnChange = function()
												ConfigurationEditor.setSirenKillKeybind(Enum.KeyCode.None)
											end,
										}),
									},
								},
							},
						},
					},
					{
						BackgroundColor3 = theme.colors.base,
						Cells = {
							name = settingName("Beep Sound"),
							control = scope:New("Frame") {
								Size = UDim2.fromScale(1, 0),
								AutomaticSize = Enum.AutomaticSize.Y,
								BackgroundTransparency = 1,
								[Fusion.Children] = {
									scope:New("UIPadding") {
										PaddingTop = UDim.new(0, 8.5),
										PaddingBottom = UDim.new(0, 8.5),
									},
									scope:New("UIListLayout") {
										VerticalAlignment = Enum.VerticalAlignment.Top,
										HorizontalAlignment = Enum.HorizontalAlignment.Right,
									},
									createChildren.Dropdown<<string>>(scope, {
										Selected = scope:Computed(function(use): string
											local currentConfiguration = use(ConfigurationEditor.current)
											if currentConfiguration then
												return use(currentConfiguration.handlerConfiguration.beepSound)
											end
											return ""
										end),
										Options = beepOptions,
										Height = 33,
										Spacing = 5,
										DropdownHeight = scope:Computed(function(use): number
											return math.min(#use(beepOptions), 4) * 33 + 10
										end),
										Format = function(name: string): string
											return if name == "" then "None" else name
										end,
										OnSelect = ConfigurationEditor.setBeepSound,
									}),
								},
							},
						},
					},
				},
			}),
			scope:textButton {
				Size = UDim2.fromOffset(175, 35),
				Text = "Done",
				TextScaled = true,
				MaxTextSize = 25,
				BackgroundColor3 = theme.colors.crust,
				Border = 2,
				CornerRadius = UDim.new(0, 10),
				LayoutOrder = 1000,
				Reactive = true,
				[Fusion.OnEvent "Activated"] = function()
					popup:removePopup()
				end,
			},
		},
	}
end
