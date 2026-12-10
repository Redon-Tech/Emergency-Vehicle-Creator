--#selene: allow(shadowing)
-- Redon Tech Emergency Vehicle Creator, MIT License

local Fusion = require("../../../../../Packages/fusion")
local RedonUI = require("../../../../../Packages/redon-ui")
local SaveLibrary = require("../../../../lib/SaveLibrary")
local savePopup = require("../../savePopup")
local types = require("../../../../types")
local assets = require("../../../../assets")
local ConfigurationEditor = require("../../../../lib/ConfigurationEditor")
local HandlerConfigurationEditor = require("../../../../lib/ConfigurationEditor/HandlerConfigurationEditor")
local popup = require("../../../popup")
local lightSelector = require("../../lightSelector")

type LightGroup = { name: Fusion.Value<string>, lights: Fusion.Value<{ string }> }

type props = {
	firstScope: types.Scope,
	actualTableSize: Fusion.Value<Vector2>,
	currentContent: Fusion.Value<types.lightSettingsPages>,
	lightParts: Fusion.Value<{ string }>,
}

local SPRING_SPEED = 20
local SPRING_DAMPING = 0.75
--[[
	Main Settings
	Creates the main settings panel for the light settings page
]]
return function(scope: types.Scope, props: props)
	local currentTheme = RedonUI.theme.theme:now()
	local lightGroupsLoadMenu: Instance? = nil

	local lightGroups = scope:Computed(function(use): { HandlerConfigurationEditor.LightGroupState }
		local currentConfiguration = use(ConfigurationEditor.current)
		if not currentConfiguration then
			return {}
		end
		local lightGroups = use(currentConfiguration.handlerConfiguration.lightGroups)
		if lightGroups == nil then
			return {}
		end
		return lightGroups
	end)

	return scope:base {
		ClassName = "ScrollingFrame",
		Size = UDim2.fromScale(1, 0.9162011173), -- 1820, 820
		AnchorPoint = Vector2.new(0.5, 1),
		Position = scope:Spring(
			scope:Computed(function(use)
				local activeContent = use(props.currentContent)
				if activeContent == "light groups" then
					return UDim2.fromScale(0.5, 1)
				elseif activeContent == "flash settings" then
					return UDim2.fromScale(-1, 1)
				else
					return UDim2.fromScale(1.5, 1)
				end
			end),
			SPRING_SPEED,
			SPRING_DAMPING
		),
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = currentTheme.colors.text,
		TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),

		[Fusion.Children] = Fusion.Child {
			scope:New("UIListLayout") {
				SortOrder = Enum.SortOrder.LayoutOrder,
			},

			scope:ForPairs(lightGroups, function(_, scope: typeof(scope), key: number, value: LightGroup)
				local lightGroupsSaveMenu: Instance? = nil
				local isOpen = scope:Value(false)
				local draftName: Fusion.Value<string> = scope:Value(scope.peek(value.name))
				local size = scope:Value(Vector2.one)
				local isTrashHovered = scope:Value(false)
				local badName = scope:Computed(function(use)
					local currentName = use(draftName)
					if currentName == "" then
						return true
					end
					local currentLightGroups = use(lightGroups)
					for i, otherGroup in currentLightGroups do
						if i ~= key and use(otherGroup.name) == currentName then
							return true
						end
					end
					return false
				end)
				return key,
					scope:base {
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						BackgroundColor3 = currentTheme.colors.crust,
						BackgroundTransparency = if key % 2 == 0 then 1 else 0,
						LayoutOrder = key,

						[Fusion.Children] = {
							scope:New("UIListLayout") {
								HorizontalAlignment = Enum.HorizontalAlignment.Center,
							},

							scope:baseButton {
								Size = scope:Computed(function(use)
									return UDim2.new(1, 0, 0, 0.0914634146 * use(props.actualTableSize).Y)
								end),
								BackgroundTransparency = 1,
								LayoutOrder = 0,

								[Fusion.OnEvent "Activated"] = function()
									isOpen:set(not scope.peek(isOpen))
								end :: unknown,

								[Fusion.Children] = {
									scope:textBox {
										Size = UDim2.fromScale(0.1373626374, 0.6666666667),
										Position = UDim2.fromScale(0.0082417582, 0.5),
										AnchorPoint = Vector2.new(0, 0.5),
										BackgroundColor3 = currentTheme.colors.crust,
										CornerRadius = UDim.new(0, 5),
										Border = 1,
										TextScaled = true,
										MaxTextSize = 20,
										FontWeight = Enum.FontWeight.Regular,
										MaxSize = Vector2.new(300, 50),
										PaddingBottom = UDim.new(0.2, 0),
										PaddingTop = UDim.new(0.2, 0),
										PaddingLeft = UDim.new(0.04, 0),
										PaddingRight = UDim.new(0.04, 0),
										TextColor3 = scope:Computed(function(use)
											return if use(badName)
												then currentTheme.colors.red
												else currentTheme.colors.text
										end),
										BorderColor3 = scope:Computed(function(use)
											return if use(badName)
												then currentTheme.colors.red
												else currentTheme.colors.white
										end),

										Text = value.name,
										[Fusion.Out "Text"] = draftName :: unknown,
										[Fusion.OnEvent "FocusLost"] = function()
											ConfigurationEditor.updateLightGroupName(key, scope.peek(draftName))
										end,
										TextXAlignment = Enum.TextXAlignment.Left,
									},

									scope:textButton {
										Text = "Save",
										Size = UDim2.fromScale(0.08, 0.6666666667),
										Position = UDim2.fromScale(0.92, 0.5),
										AnchorPoint = Vector2.new(1, 0.5),
										LayoutOrder = 2,
										BackgroundColor3 = currentTheme.colors.crust,
										CornerRadius = UDim.new(0, 5),
										Border = 1,
										TextScaled = true,
										MaxTextSize = 30,
										FontWeight = Enum.FontWeight.Medium,
										TextXAlignment = Enum.TextXAlignment.Center,
										Reactive = true,
										[Fusion.OnEvent "Activated"] = function()
											local menu: Instance = lightGroupsSaveMenu
												or savePopup(scope, {
													Title = "Light Group",
													Collection = SaveLibrary.lightGroups,
													LoadAdds = true,
													GetValue = function(): types.lightGroup?
														local configuration = ConfigurationEditor.toConfiguration()
														return if configuration
															then configuration.handlerConfiguration.lightGroups[key]
															else nil
													end,
													OnLoad = ConfigurationEditor.addLightGroup,
												})
											lightGroupsSaveMenu = menu
											popup:customPopup(scope, menu)
										end,
									},
									scope:New("ImageLabel") {
										Name = "Arrow",
										AnchorPoint = Vector2.new(1, 0.5),
										Position = UDim2.fromScale(0.9615384615, 0.5),
										Size = UDim2.fromScale(0.0219780220, 0.2933333333),
										BackgroundTransparency = 1,
										Image = assets.images.redonUI.arrow,
										ImageColor3 = currentTheme.colors.text,
										Rotation = scope:Spring(
											scope:Computed(function(use)
												return use(isOpen) and 180 or 0
											end),
											SPRING_SPEED,
											SPRING_DAMPING
										),
										ScaleType = Enum.ScaleType.Fit,
									},

									scope:iconButton {
										Size = UDim2.fromScale(0.0219780220, 0.7666666667),
										Position = UDim2.fromScale(0.9917582418, 0.5),
										AnchorPoint = Vector2.new(1, 0.5),
										BackgroundTransparency = 1,
										Image = scope:Computed(function(use)
											return if use(isTrashHovered)
												then assets.images.redonUI.trashFilled
												else assets.images.redonUI.trash
										end),
										Reactive = true,
										ScaleType = Enum.ScaleType.Fit,
										LayoutOrder = 3,

										MouseEnter = function()
											isTrashHovered:set(true)
										end,

										MouseLeave = function()
											isTrashHovered:set(false)
										end,

										[Fusion.OnEvent "Activated"] = function()
											popup:addPopup(scope, {
												title = "Remove Light Group",
												description = `Are you sure you want to delete light group <b>{scope.peek(
													value.name
												)}</b>?\n<b>All data will be lost.</b>`,
												actions = {
													{
														text = "Cancel",
														type = "primary",
														key = 1,
														callback = function(newPopup)
															popup:removePopup(newPopup)
														end,
														keybind = Enum.KeyCode.Escape,
													},
													{
														text = "Delete",
														type = "danger",
														key = 2,
														callback = function(newPopup)
															popup:removePopup(newPopup)
															ConfigurationEditor.removeLightGroup(key)
														end,
														keybind = Enum.KeyCode.Return,
													},
												},
											})
										end,
									},
								},
							},

							scope:base {
								ClassName = "ScrollingFrame",
								Size = scope:Spring(
									scope:Computed(function(use)
										return if use(isOpen)
											then UDim2.new(1, 0, 0, 0.2743902439 * use(props.actualTableSize).Y)
											else UDim2.fromScale(1, 0)
									end),
									20,
									0.75
								),
								Position = scope:Computed(function(use)
									return UDim2.fromOffset(0, 0.0914634146 * use(props.actualTableSize).Y)
								end),
								BackgroundTransparency = 1,
								ScrollBarThickness = 3,
								ScrollBarImageColor3 = currentTheme.colors.text,
								TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
								BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
								AutomaticCanvasSize = scope:Computed(function(use)
									return if use(isOpen) then Enum.AutomaticSize.Y else Enum.AutomaticSize.None
								end),
								CanvasSize = UDim2.new(),
								Visible = scope:Computed(function(use)
									return if use(size).Y < 1 then false else true
								end),
								[Fusion.Out "AbsoluteSize"] = size :: unknown,
								LayoutOrder = 1,

								[Fusion.Children] = lightSelector(scope, {
									Names = props.lightParts,
									Selected = value.lights,
									Size = size,
									OnChange = function(lights)
										ConfigurationEditor.setLightGroupLights(key, lights)
									end,
								}),
							},

							scope:textLabel {
								Name = "WarningMessage",
								Size = scope:UDim2(1, -20, 0, 50),
								BackgroundTransparency = 1,
								Text = "⚠ Light group name cannot be empty or duplicate.",
								TextColor3 = currentTheme.colors.red,
								TextScaled = true,
								MaxTextSize = 16,
								TextXAlignment = Enum.TextXAlignment.Left,
								FontWeight = Enum.FontWeight.Medium,
								LayoutOrder = 2,
								Visible = badName,
								[Fusion.Children] = {
									scope:New("UIPadding") {
										PaddingLeft = scope:UDim(0, 10),
										PaddingTop = scope:UDim(0, 10),
										PaddingBottom = scope:UDim(0, 10),
									},
								},
							},
						},
					}
			end),

			scope:base {
				Size = UDim2.fromScale(1, 0.0914634146),
				BackgroundTransparency = 1,
				LayoutOrder = 4000,

				[Fusion.Children] = {
					scope:New("UIListLayout") {
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0.0082417582, 0),
					},

					scope:textButton {
						MaxSize = Vector2.new(175, 50),
						Size = UDim2.fromScale(0.0961538462, 0.6666666667),
						LayoutOrder = 2,
						Text = "Load",
						BackgroundColor3 = currentTheme.colors.crust,
						CornerRadius = UDim.new(0, 5),
						Border = 1,
						TextScaled = true,
						MaxTextSize = 30,
						FontWeight = Enum.FontWeight.Medium,
						TextXAlignment = Enum.TextXAlignment.Center,
						Reactive = true,
						[Fusion.OnEvent "Activated"] = function()
							local menu: Instance = lightGroupsLoadMenu
								or savePopup(scope, {
									Title = "Light Group",
									Collection = SaveLibrary.lightGroups,
									LoadAdds = true,
									OnLoad = ConfigurationEditor.addLightGroup,
								})
							lightGroupsLoadMenu = menu
							popup:customPopup(scope, menu)
						end,
					},
					scope:textButton {
						LayoutOrder = 1,
						Size = UDim2.fromScale(0.0961538462, 0.6666666667),
						MaxSize = Vector2.new(175, 50),
						BackgroundColor3 = currentTheme.colors.crust,
						CornerRadius = UDim.new(0, 5),
						Border = 1,
						Text = "Add Light Group",
						TextScaled = true,
						MaxTextSize = 30,
						FontWeight = Enum.FontWeight.Medium,
						TextXAlignment = Enum.TextXAlignment.Center,
						Reactive = true,

						[Fusion.OnEvent "Activated"] = function()
							local currentConfiguration = scope.peek(ConfigurationEditor.current)
							if currentConfiguration then
								local usedNames = {}
								for _, group in scope.peek(currentConfiguration.handlerConfiguration.lightGroups) do
									table.insert(usedNames, scope.peek(group.name))
								end
								ConfigurationEditor.addLightGroup({
									name = scope.getUniqueString("Group", usedNames),
									lights = {},
								})
							end
						end,
					},
				},
			},
		},
	}
end
