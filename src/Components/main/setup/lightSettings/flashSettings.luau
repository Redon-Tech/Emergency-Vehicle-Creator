-- Redon Tech Emergency Vehicle Creator, MIT License

local Fusion = require("../../../../../Packages/fusion")
local RedonUI = require("../../../../../Packages/redon-ui")
local ConfigurationEditor = require("../../../../lib/ConfigurationEditor")
local types = require("../../../../types")

local flashSettingsEditor = require("./flashSettingsEditor")
local components = {
	flashSettingsEditor = flashSettingsEditor,
}

type props = {
	currentContent: Fusion.Value<types.lightSettingsPages>,
	lightParts: Fusion.UsedAs<{ string }>,
}

return function(baseScope: types.Scope, props: props): Instance
	local scope = baseScope:innerScope(components)
	local theme = RedonUI.theme.theme:now()
	local viewportSize = scope:Value(Vector2.new(1820, 820))
	local scale = scope:Computed(function(use)
		return math.max(use(viewportSize).X / 1820, 0.85)
	end)
	local viewportHeight = scope:Computed(function(use)
		return use(viewportSize).Y
	end)

	local editor = scope:Computed(function(use, contentScope: typeof(scope)): Instance?
		local configuration = use(ConfigurationEditor.current)
		if not configuration then
			return nil
		end

		return contentScope:flashSettingsEditor {
			GlobalSettings = configuration.handlerConfiguration.lightFlashSettings,
			Lights = props.lightParts,
			Scale = scale,
			ViewportHeight = viewportHeight,
			OnChange = function(lightName, setting)
				if contentScope.peek(ConfigurationEditor.current) ~= configuration then
					return false
				end

				ConfigurationEditor.setGlobalLightFlashSetting(lightName, setting)
				return true
			end,
		}
	end)

	return scope:base {
		ClassName = "ScrollingFrame",
		Size = UDim2.fromScale(1, 0.9162011173),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = scope:Spring(
			scope:Computed(function(use)
				return if use(props.currentContent) == "flash settings"
					then UDim2.fromScale(0.5, 1)
					else UDim2.fromScale(1.5, 1)
			end),
			20,
			0.75
		),
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = theme.colors.text,
		TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		[Fusion.Out "AbsoluteSize"] = viewportSize :: unknown,

		[Fusion.Children] = editor,
	}
end
