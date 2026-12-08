-- Redon Tech Emergency Vehicle Creator, MIT License

local Fusion = require("../../../../Packages/fusion")
local RedonUI = require("../../../../Packages/redon-ui")
local ChassisHandler = require("../../../lib/ChassisHandler")
local ConfigurationEditor = require("../../../lib/ConfigurationEditor")
local FunctionsEditor = require("../../../lib/ConfigurationEditor/FunctionsEditor")
local types = require("../../../types")
local popup = require("../../popup")

local flashSettingsEditor = require("../setup/lightSettings/flashSettingsEditor")
local components = {
	flashSettingsEditor = flashSettingsEditor,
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

	local settingsPopup = scope:base {
		Size = UDim2.fromScale(0.27, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = theme.colors.base,
		Border = 2,
		CornerRadius = UDim.new(0, 15),
		ZIndex = 5001,
		ClipsDescendants = true,

		[Fusion.Children] = {
			scope:New("UIPadding") {
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 10),
			},
			scope:New("UIListLayout") {
				Padding = UDim.new(0, 10),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			},
			scope:flashSettingsEditor {
				GlobalSettings = scope:Computed(function(use)
					local currentConfiguration = use(ConfigurationEditor.current)
					if currentConfiguration == nil then
						-- HACK: Why the does the type solver hate me. There should be no reason I have to cast the nill to any...
						return nil :: any
					end
					return currentConfiguration.handlerConfiguration.lightFlashSettings
				end),
				PatternSettings = scope:Computed(function(use)
					local currentPattern: FunctionsEditor.PatternState? = use(props.Pattern)
					if currentPattern == nil then
						return nil :: any
					end
					return use(currentPattern.lightFlashSettings)
				end),
				Lights = scope:Computed(function(use)
					local currentVehicle = use(props.CurrentVehicle)
					local configuration = ConfigurationEditor.toConfiguration()
					if configuration == nil then
						return {}
					end
					return ChassisHandler.getLights(
						configuration,
						if typeof(currentVehicle) == "Instance" then currentVehicle else nil,
						use(props.EditorMetadata)
					)
				end),
				Title = "Pattern Light Settings",
				CloseText = "Done",
				OnClose = function()
					popup:removePopup()
				end,
				OnChange = function(lightName, setting)
					local currentPattern = scope.peek(props.CurrentPattern)
					if currentPattern == nil then
						return false
					end
					ConfigurationEditor.setPatternLightFlashSetting(
						currentPattern.functionId,
						currentPattern.patternId,
						lightName,
						setting
					)
					return true
				end,
			},
		},
	}

	return settingsPopup
end
