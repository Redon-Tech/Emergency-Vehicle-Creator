--#selene: allow(shadowing)
-- Redon Tech Emergency Vehicle Creator, MIT License

local Fusion = require("../../../../Packages/fusion")
local RedonUI = require("../../../../Packages/redon-ui")
local types = require("../../../types")
local ChassisHandler = require("../../../lib/ChassisHandler")
local popup = require("../../popup")
local Editor = require("../../../lib/ConfigurationEditor/FunctionsEditor/FlashersEditor")
local FunctionsEditor = require("../../../lib/ConfigurationEditor/FunctionsEditor")
local ConfigurationEditor = require("../../../lib/ConfigurationEditor")
local assets = require("../../../assets")
local log = require("../../../log")
local SettingsHandler = require("../../../lib/SettingsHandler")

local sectionsComponent = require("@self/sections")
local patternSettingsPopup = require("@self/patternSettingsPopup")
local addLightsPopup = require("@self/addLightsPopup")
local components = {
	patternSettingsPopup = patternSettingsPopup,
	sectionsComponent = sectionsComponent,
	addLightsPopup = addLightsPopup,
}

type props = {
	EditorMetadata: Fusion.Value<ChassisHandler.EditorMetadata?>,
	Enabled: Fusion.UsedAs<boolean>,
	Mode: Fusion.Value<types.mode>,
	CurrentPanel: Fusion.Value<types.mainPanels>,
	CurrentPage: Fusion.Value<types.pages?>,
	CurrentVehicle: Fusion.Value<Model | string?>,
	CurrentPattern: Fusion.Value<types.selectedPattern?>,
}

type FlasherSection = Editor.FlasherSectionState & { currentRow: Fusion.Value<number>, currentPlay: number }

--[[
	Flashers
	Creates the flashers screen for the main app
]]
return function(baseScope: types.Scope, props: props): Fusion.Child
	local currentTheme = RedonUI.theme.theme:now()
	local scope = baseScope:innerScope(components)

	local colors = scope:Computed(function(use)
		local configuration = use(ConfigurationEditor.current)
		local result: { types.color } = {}
		if configuration == nil then
			return result
		end
		for _, color in use(configuration.handlerConfiguration.colors) do
			table.insert(result, {
				name = use(color.name),
				partColor = use(color.partColor),
				lightColor = use(color.lightColor),
				lightoColor = use(color.lightoColor),
				emissiveColor = use(color.emissiveColor),
			})
		end
		return result
	end)
	local currentColor = scope:Value(1)
	local drawing = scope:Value(0) -- -1 = remove, 0 = none, 1 = add
	local selectingRange = scope:Value(false)
	local rangeEnabled = scope:Computed(function(use): boolean
		return use(props.Enabled) == true
			and use(props.Mode) == "main"
			and use(props.CurrentPanel) == "ELS Setup"
			and use(props.CurrentPage) == "Flashers"
	end)
	local playing = scope:Value(false)
	local function temporarlyPause()
		local wasPlaying = scope.peek(playing)
		playing:set(false)
		return function()
			playing:set(wasPlaying)
		end
	end
	local locked = scope:Value(false)
	local holdingShift = scope:Value(false) -- This is used to skip certain popups

	local pattern = scope:Computed(function(use): FunctionsEditor.PatternState?
		local selected = use(props.CurrentPattern)
		local configuration = use(ConfigurationEditor.current)
		if selected == nil or configuration == nil then
			return nil
		end
		local func = use(configuration.functions)[selected.functionId]
		if func == nil then
			return nil
		end
		return use(func.patterns)[selected.patternId]
	end)
	local source = scope:Computed(function(use)
		local current = use(pattern)
		return if current == nil then {} else use(current.flashers)
	end)
	local patternSettings = scope:Computed(function(use)
		local current = use(pattern)
		return if current then use(current.lightFlashSettings) else nil
	end)
	local sections = scope:ForPairs(source, function(_, previewScope: types.Scope, index: number, section)
		return index,
			{
				waitTime = section.waitTime,
				rowCount = section.rowCount,
				columns = section.columns,
				subPatterns = section.subPatterns,
				currentRow = previewScope:Value(1),
				currentPlay = 1,
			} :: FlasherSection
	end)
	local function onSubPatternsEdited()
		playing:set(false)
		for _, section in scope.peek(sections) do
			section.currentPlay = 1
			section.currentRow:set(1)
		end
	end
	scope:Observer(pattern):onChange(function()
		playing:set(false)
	end)

	local function promptReset()
		popup:addPopup(scope, {
			title = "Reset Flashers",
			description = "Are you sure you want to reset all flashers?\n<b>All data will be lost.</b>",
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
					text = "Reset",
					type = "danger",
					key = 2,
					callback = function(newPopup)
						popup:removePopup(newPopup)
						local currentPattern = scope.peek(props.CurrentPattern)
						if currentPattern == nil then
							log.warn("Current pattern is nil when resetting flashers")
							return
						end
						playing:set(false)
						locked:set(false)
						drawing:set(0)
						for index = #scope.peek(sections), 1, -1 do
							ConfigurationEditor.removeFlasherSection(
								currentPattern.functionId,
								currentPattern.patternId,
								index
							)
						end
					end,
				},
			},
		})
	end

	local function addSection(atPoint: number?)
		local selected = scope.peek(props.CurrentPattern)
		if selected == nil or scope.peek(pattern) == nil then
			return
		end
		local unpause = temporarlyPause()
		local index = atPoint or #scope.peek(sections) + 1

		local vehicle = scope.peek(props.CurrentVehicle)
		local configuration = ConfigurationEditor.toConfiguration()
		local names = {}
		if typeof(vehicle) == "Instance" and configuration then
			local metadata = ChassisHandler:getEditorMetadata(vehicle)
			names = ChassisHandler.getLights(configuration, vehicle, metadata)
		end

		local currentPattern = scope.peek(pattern)
		if currentPattern ~= nil then
			for _, section in scope.peek(currentPattern.flashers) do
				for _, column in scope.peek(section.columns) do
					local nameIndex = table.find(names, scope.peek(column.lightName))
					if nameIndex ~= nil then
						table.remove(names, nameIndex)
					end
				end
			end
		end

		if #names == 0 then
			ConfigurationEditor.addFlasherSection(selected.functionId, selected.patternId, {
				waitTime = 0.05,
				rowCount = 10,
				columns = { { lightName = "Light 1", rows = table.create(10, 0) } },
			}, index)
			unpause()
			return
		end

		popup:customPopup(
			scope,
			scope:addLightsPopup {
				Names = names,
				OnConfirm = function(lights: { string })
					local columns: { types.flasherColumn } = {}
					for _, name in lights do
						table.insert(columns, { lightName = name, rows = table.create(10, 0) })
					end

					if #columns > 0 then
						ConfigurationEditor.addFlasherSection(selected.functionId, selected.patternId, {
							waitTime = 0.05,
							rowCount = 10,
							columns = columns,
						}, index)
					end

					unpause()
				end,
			}
		)
	end

	-- player
	local threads: { [number]: { activeThread: thread, sections: { number } } } = {}
	local function stopPlayback()
		for i, thread in threads do
			task.cancel(thread.activeThread)
			threads[i] = nil
		end
		local currentSections = scope.peek(sections)
		local currentPattern = scope.peek(pattern)
		local patternSettings = if currentPattern then scope.peek(currentPattern.patternSettings) else nil
		local flashersStop = if patternSettings then patternSettings.flashersStop else false
		if flashersStop then
			for _, section in currentSections do
				section.currentRow:set(1)
			end
		end
	end
	table.insert(scope, stopPlayback)

	scope:Observer(source):onChange(function()
		playing:set(false)
	end)

	scope:Observer(playing):onChange(function()
		stopPlayback()
		local isPlaying = scope.peek(playing)
		local currentSections = scope.peek(sections)
		local currentPattern = scope.peek(pattern)
		local patternSettings = if currentPattern then scope.peek(currentPattern.patternSettings) else nil
		local flashersStop = if patternSettings then patternSettings.flashersStop else false
		if isPlaying == true then
			log.debug("Playing")
			for sectionId, section in currentSections do
				local waitTime = scope.peek(section.waitTime)
				if threads[waitTime] == nil then
					threads[waitTime] = {
						activeThread = task.spawn(function()
							while task.wait(waitTime) do
								for _, sectionId in pairs(threads[waitTime].sections) do
									local section = currentSections[sectionId]
									local nextRow = scope.peek(section.currentRow) + 1
									for _, range in scope.peek(section.subPatterns) do
										if nextRow == range.endRow + 1 then
											if section.currentPlay < range.playCount then
												section.currentPlay += 1
												nextRow = range.startRow
											else
												section.currentPlay = 1
											end
											break
										end
									end
									if nextRow > scope.peek(section.rowCount) then
										nextRow = if flashersStop then scope.peek(section.rowCount) else 1
									end
									section.currentRow:set(nextRow)
								end
							end
						end),
						sections = {},
					}
				end

				table.insert(threads[waitTime].sections, sectionId)
			end
		else
			log.debug("Stopping")
			stopPlayback()
		end
	end)

	scope:Observer(props.Enabled):onChange(function()
		local enabled = scope.peek(props.Enabled)
		if enabled == false then
			playing:set(false)
		end
	end)

	scope:Observer(props.CurrentPage):onBind(function()
		local currentPage = scope.peek(props.CurrentPage)
		if currentPage ~= "Flashers" then
			playing:set(false)
		end
	end)

	local colorKeybinds = scope:Computed(function(use)
		local setting = use(SettingsHandler.values.colorKeybinds)
		if setting == "1-6" then
			return {
				Enum.KeyCode.One,
				Enum.KeyCode.Two,
				Enum.KeyCode.Three,
				Enum.KeyCode.Four,
				Enum.KeyCode.Five,
				Enum.KeyCode.Six,
			}
		elseif setting == "NumPad 1-6" then
			return {
				Enum.KeyCode.KeypadOne,
				Enum.KeyCode.KeypadTwo,
				Enum.KeyCode.KeypadThree,
				Enum.KeyCode.KeypadFour,
				Enum.KeyCode.KeypadFive,
				Enum.KeyCode.KeypadSix,
			}
		else
			return {
				Enum.KeyCode.Q,
				Enum.KeyCode.W,
				Enum.KeyCode.E,
				Enum.KeyCode.R,
				Enum.KeyCode.T,
				Enum.KeyCode.Y,
			}
		end
	end)
	local playHovered = scope:Value(false)
	local lockedHovered = scope:Value(false)
	local size = scope:Value(Vector2.one)
	local sectionsTotalSpace = scope:Value(Vector2.one)
	local headerSize = scope:Value(Vector2.one)
	return scope:base {
		Name = "Flashers",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = scope:Spring(
			scope:Computed(function(use)
				local currentPage = use(props.CurrentPage)
				if currentPage == "Flashers" then
					return UDim2.fromScale(0.5, 0.0462962963)
				end
				return UDim2.fromScale(-1, 0.0462962963)
			end),
			20,
			0.75
		),
		Size = UDim2.fromScale(1, 0.9537037037),
		BackgroundTransparency = 1,

		[Fusion.OnEvent "InputBegan"] = function(input: InputObject)
			if scope.peek(selectingRange) then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				drawing:set(1)
			elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
				drawing:set(-1)
			elseif input.UserInputType == Enum.UserInputType.Keyboard then
				if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.P then
					playing:set(not scope.peek(playing))
				elseif input.KeyCode == Enum.KeyCode.LeftShift then
					holdingShift:set(true)
				else
					local color = table.find(scope.peek(colorKeybinds), input.KeyCode)
					if color ~= nil then
						currentColor:set(color)
					end
				end
			end
		end :: unknown,

		[Fusion.OnEvent "InputEnded"] = function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.MouseButton2
			then
				drawing:set(0)
			elseif input.UserInputType == Enum.UserInputType.Keyboard then
				if input.KeyCode == Enum.KeyCode.LeftShift then
					holdingShift:set(false)
				end
			end
		end :: unknown,

		[Fusion.Children] = {
			scope:base {
				Name = "Header",
				AnchorPoint = Vector2.new(0, 0),
				Position = UDim2.fromScale(0, 0),
				Size = UDim2.fromScale(1, 0.0582524272),
				BackgroundColor3 = currentTheme.colors.mantle,

				[Fusion.Children] = {
					scope:base {
						ClassName = "ScrollingFrame",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						CanvasSize = UDim2.new(),
						ScrollBarThickness = 3,
						ScrollBarImageColor3 = currentTheme.colors.text,
						TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
						BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
						AutomaticCanvasSize = Enum.AutomaticSize.X,
						ClipsDescendants = false,

						[Fusion.Children] = Fusion.Child {
							scope:New("UIAspectRatioConstraint") {
								AspectRatio = 32,
							},

							scope:New "UIListLayout" {
								Padding = UDim.new(0.0078125, 0),
								FillDirection = Enum.FillDirection.Horizontal,
								HorizontalAlignment = scope:Computed(function(use)
									return use(headerSize).X > use(size).X and Enum.HorizontalAlignment.Left
										or Enum.HorizontalAlignment.Center
								end),
								VerticalAlignment = Enum.VerticalAlignment.Center,
								SortOrder = Enum.SortOrder.LayoutOrder,
								[Fusion.Out "AbsoluteContentSize"] = headerSize :: unknown,
							},

							scope:ForPairs(colors, function(_, scope: typeof(scope), key: number, value: types.color)
								local color = scope.getColorByName(value.name, value.lightoColor)
								return key,
									scope:textButton {
										Size = UDim2.fromScale(0.078125, 0.8333333333),
										Text = value.name,
										TextScaled = true,
										MaxTextSize = 35,
										CornerRadius = UDim.new(0.2, 0),
										Border = 2,
										Reactive = true,
										BackgroundColor3 = scope:Computed(function(use)
											return if use(currentColor) == key
												then color
												else currentTheme.colors.mantle
										end),
										TextColor3 = scope:Computed(function(use)
											return if use(currentColor) == key
												then currentTheme.colors.mantle
												else color
										end),
										LayoutOrder = key,

										[Fusion.OnEvent "Activated"] = function()
											currentColor:set(key)
										end,
									}
							end),

							scope:iconButton {
								Size = UDim2.fromScale(0.0260416667, 0.8333333333),
								CornerRadius = UDim.new(0.2, 0),
								Border = 2,
								Reactive = true,
								LayoutOrder = 100,
								Image = scope:Computed(function(use)
									local isPlaying = use(playing)
									return if isPlaying
										then assets.images.redonUI.pause
										else if use(playHovered)
											then assets.images.redonUI.playFilled
											else assets.images.redonUI.play
								end),
								BackgroundColor3 = currentTheme.colors.mantle,
								ImageColor3 = currentTheme.colors.text,
								MouseEnter = function()
									playHovered:set(true)
								end,
								MouseLeave = function()
									playHovered:set(false)
								end,
								[Fusion.OnEvent "Activated"] = function()
									playing:set(not scope.peek(playing))
								end,
							},

							scope:iconButton {
								Size = UDim2.fromScale(0.0260416667, 0.8333333333),
								CornerRadius = UDim.new(0.2, 0),
								Border = 2,
								Reactive = true,
								LayoutOrder = 101,
								Image = scope:Computed(function(use)
									local hovering = use(lockedHovered)
									return if use(locked)
										then if hovering
											then assets.images.redonUI.lockClosedFilled
											else assets.images.redonUI.lockClosed
										else if hovering
											then assets.images.redonUI.lockOpenFilled
											else assets.images.redonUI.lockOpen
								end),
								BackgroundColor3 = currentTheme.colors.mantle,
								ImageColor3 = currentTheme.colors.text,
								MouseEnter = function()
									lockedHovered:set(true)
								end,
								MouseLeave = function()
									lockedHovered:set(false)
								end,
								[Fusion.OnEvent "Activated"] = function()
									locked:set(not scope.peek(locked))
								end,
							},

							scope:iconButton {
								Size = UDim2.fromScale(0.0260416667, 0.8333333333),
								CornerRadius = UDim.new(0.2, 0),
								Border = 2,
								Reactive = true,
								LayoutOrder = 102,
								Image = assets.images.redonUI.refresh,
								BackgroundColor3 = currentTheme.colors.mantle,
								ImageColor3 = currentTheme.colors.text,
								[Fusion.OnEvent "Activated"] = function()
									promptReset()
								end,
							},

							scope:iconButton {
								Name = "Pattern Settings",
								Size = UDim2.fromScale(0.0260416667, 0.8333333333),
								CornerRadius = UDim.new(0.2, 0),
								Border = 2,
								Reactive = true,
								LayoutOrder = 103,
								Image = assets.images.home.settings,
								BackgroundColor3 = currentTheme.colors.mantle,
								ImageColor3 = currentTheme.colors.text,
								Visible = scope:Computed(function(use)
									return use(pattern) ~= nil
								end),
								[Fusion.OnEvent "Activated"] = function()
									popup:customPopup(
										scope,
										scope:patternSettingsPopup {
											CurrentPattern = props.CurrentPattern,
											CurrentVehicle = props.CurrentVehicle,
											EditorMetadata = props.EditorMetadata,
											Pattern = pattern,
											StartInPatternMenu = true,
										}
									)
								end,
							},
						},
					},
				},
			},

			scope:base {
				Size = UDim2.fromScale(1, 1),
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				BackgroundTransparency = 1,
				ClipsDescendants = true,

				[Fusion.Children] = {
					scope:New("UIAspectRatioConstraint") {
						AspectRatio = 1.9793814433,
					},

					scope:base {
						ClassName = "ScrollingFrame",
						Name = "Content",
						Size = UDim2.fromScale(0.9739583333, 0.9174757282), -- 1870, 945
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.fromScale(0.5, 1),
						BackgroundTransparency = 1,
						CanvasSize = UDim2.new(),
						AutomaticCanvasSize = Enum.AutomaticSize.X,
						ScrollBarThickness = 3,
						ScrollBarImageColor3 = currentTheme.colors.text,
						TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
						BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
						[Fusion.Out "AbsoluteSize"] = size :: unknown,
						ClipsDescendants = false,

						[Fusion.Children] = Fusion.Child {
							scope:New("UIListLayout") {
								Padding = UDim.new(0.0130208333, 0),
								FillDirection = Enum.FillDirection.Horizontal,
								HorizontalAlignment = scope:Computed(function(use)
									return if use(sectionsTotalSpace).X > use(size).X
										then Enum.HorizontalAlignment.Left
										else Enum.HorizontalAlignment.Center
								end),
								VerticalAlignment = Enum.VerticalAlignment.Top,
								SortOrder = Enum.SortOrder.LayoutOrder,
								[Fusion.Out "AbsoluteContentSize"] = sectionsTotalSpace :: unknown,
							},

							scope:sectionsComponent {
								colors = colors,
								patternSettings = patternSettings,
								currentColor = currentColor,
								playing = playing,
								drawing = drawing,
								selectingRange = selectingRange,
								rangeEnabled = rangeEnabled,
								onSubPatternsEdited = onSubPatternsEdited,
								size = size,
								temporarlyPause = temporarlyPause,
								locked = locked,
								holdingShift = holdingShift,
								sections = sections,
								CurrentPattern = props.CurrentPattern,
								addSection = addSection,
							},
						},
					},

					scope:textButton {
						Size = UDim2.fromScale(0.1822916667, 0.0776699029),
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						BackgroundColor3 = Color3.new(1, 1, 1),
						Gradient = ColorSequence.new(currentTheme.colors.sky, currentTheme.colors.sapphire),
						CornerRadius = UDim.new(0.2, 0),
						Text = "Add Section",
						TextScaled = true,
						MaxTextSize = 40,
						TextColor3 = currentTheme.colors.mantle,
						Border = 2,
						Reactive = true,
						ButtonGlow = true,
						ButtonGlowColor3 = if currentTheme.colors.white == Color3.new(1, 1, 1)
							then currentTheme.colors.text
							else currentTheme.colors.base,
						Shadow = true,
						ShadowColor3 = currentTheme.colors.sky,
						Visible = scope:Computed(function(use)
							return #use(sections) == 0
						end),

						[Fusion.OnEvent "Activated"] = function()
							addSection()
						end,
					},
				},
			},
		},
	}
end
