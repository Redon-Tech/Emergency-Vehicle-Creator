--#selene: allow(shadowing)
-- Redon Tech Emergency Vehicle Creator, MIT License

local Fusion = require("../../../../../Packages/fusion")
local RedonUI = require("../../../../../Packages/redon-ui")
local SaveLibrary = require("../../../../lib/SaveLibrary")
local savePopup = require("../../savePopup")
local types = require("../../../../types")
local ConfigurationEditor = require("../../../../lib/ConfigurationEditor")
local FunctionsEditor = require("../../../../lib/ConfigurationEditor/FunctionsEditor")
local popup = require("../../../popup")
local createChildren = require("../createChildren")
local controls = require("../controls")
local ChassisHandler = require("../../../../lib/ChassisHandler")
local addLightsPopup = require("../../els/flashers/addLightsPopup")
local VehicleHandler = require("../../../../lib/VehicleHandler")
local conditionalRow = require("./conditionalRow")

type ActivationType = "Standard" | "Default" | "Override" | "Conditional" | "AG-Event"

local function addButton(
	scope: types.Scope,
	currentTheme: typeof(RedonUI.theme.mocha),
	buttonText: Fusion.UsedAs<string>,
	onPress: () -> (),
	layoutOrder: number
): Instance
	return scope:textButton {
		LayoutOrder = layoutOrder,
		Size = UDim2.fromScale(0.0961538462, 0.6666666667),
		MaxSize = Vector2.new(175, 50),
		BackgroundColor3 = currentTheme.colors.crust,
		CornerRadius = UDim.new(0, 5),
		Border = 1,
		Text = buttonText,
		TextScaled = true,
		MaxTextSize = 30,
		FontWeight = Enum.FontWeight.Medium,
		TextXAlignment = Enum.TextXAlignment.Center,
		Reactive = true,

		[Fusion.OnEvent "Activated"] = function()
			onPress()
		end,
	}
end

type props = {
	CurrentPanel: Fusion.Value<types.mainPanels>,
	CurrentPage: Fusion.Value<types.pages?>,
	CurrentVehicle: Fusion.Value<Model | string?>,
	CurrentPattern: Fusion.Value<types.selectedPattern?>,
	ReturnTo: Fusion.Value<types.returnTo>,
	firstScope: types.Scope,
	currentContent: Fusion.Value<"functions" | "activation" | "patterns">,
	selectedFunction: Fusion.Value<number?>,
}

local SPRING_SPEED = 20
local SPRING_DAMPING = 0.75
--[[
	Activations Page
	Creates the activations page for the functions page
]]
return function(baseScope: types.Scope, props: props)
	local scope = baseScope:innerScope { addLightsPopup = addLightsPopup, conditionalRow = conditionalRow }
	local currentTheme = RedonUI.theme.theme:now()
	local activationsLoadMenu: Instance? = nil
	local patternsLoadMenu: Instance? = nil
	local viewportSize = scope:Value(Vector2.new(1820, 895))
	local scale = scope:Computed(function(use)
		return use(viewportSize).X / 1820
	end)

	local currentFunction = scope:Computed(function(use): FunctionsEditor.FunctionState?
		local currentConfiguration = use(ConfigurationEditor.current)
		if currentConfiguration == nil then
			return nil
		end
		local currentFunctions = use(currentConfiguration.functions)
		local selectedFunction = use(props.selectedFunction)
		if selectedFunction == nil then
			return nil
		end
		local currentFunction = use(currentFunctions)[selectedFunction]
		if currentFunction == nil then
			return nil
		end
		return currentFunction
	end)

	local patterns = scope:Computed(function(use)
		local currentFunction = use(currentFunction)
		if currentFunction == nil then
			return {}
		end

		local currentPatterns = use(currentFunction.patterns)
		if currentPatterns == nil then
			return {}
		end
		return currentPatterns
	end)

	local currentActivations = scope:Computed(function(use)
		local currentFunction = use(currentFunction)
		if currentFunction == nil then
			return {}
		end

		local currentActivations = use(currentFunction.activations)
		if currentActivations == nil then
			return {}
		end
		return currentActivations
	end)

	local activationTypes = scope:Computed(function(use): { ActivationType }
		local options: { ActivationType } = { "Standard", "Default", "Override", "Conditional" }
		local vehicle = use(props.CurrentVehicle)
		if typeof(vehicle) == "Instance" then
			local vehicleType = VehicleHandler:isValidVehicle(vehicle)
			if vehicleType == "ag" or vehicleType == "mg" then
				table.insert(options, "AG-Event")
			end
		end
		return options
	end)

	local sirenNames = scope:Computed(function(use): { string }
		local configuration = use(ConfigurationEditor.current)
		local names = {}
		if configuration ~= nil then
			for _, siren in use(configuration.sirens) do
				table.insert(names, use(siren.name))
			end
		end
		return names
	end)

	local dependentFunctions = scope:Computed(function(use): { string }
		local names = { "No Dependent Function" }
		local configuration = use(ConfigurationEditor.current)
		local selected = use(props.selectedFunction)
		if configuration ~= nil then
			for index, func in use(configuration.functions) do
				if index ~= selected then
					table.insert(names, use(func.name))
				end
			end
		end
		return names
	end)

	local patternRows = scope:ForPairs(
		patterns,
		function(_, scope: typeof(scope), key: number): (number, createChildren.Row)
			local patternsSaveMenu: Instance? = nil
			local index = scope:Value(key)
			return key,
				{
					BackgroundColor3 = if key % 2 == 0 then currentTheme.colors.mantle else currentTheme.colors.crust,
					Cells = {
						index = controls.numberInput(scope, {
							Scale = scale,
							Value = index,
							OnChange = function(newIndex)
								local selectedFunction = scope.peek(props.selectedFunction)
								if selectedFunction == nil or newIndex < 1 or newIndex % 1 ~= 0 then
									index:set(key, true)
									return
								end
								newIndex = math.min(newIndex, #scope.peek(patterns))
								ConfigurationEditor.updatePatternPosition(selectedFunction, key, newIndex)
								local selected = scope.peek(props.CurrentPattern)
								if selected ~= nil and selected.functionId == selectedFunction then
									local patternId = selected.patternId
									if patternId == key then
										patternId = newIndex
									elseif key < patternId and patternId <= newIndex then
										patternId -= 1
									elseif newIndex <= patternId and patternId < key then
										patternId += 1
									end
									props.CurrentPattern:set({
										functionId = selectedFunction,
										patternId = patternId,
									})
								end
							end,
							TextXAlignment = Enum.TextXAlignment.Center,
						}),
						actions = controls.actions(scope, {
							Save = scope:textButton {
								Text = "Save",
								Size = scope:Computed(function(use)
									return UDim2.fromOffset(90 * use(scale), 50 * use(scale))
								end),
								LayoutOrder = 2,
								BackgroundColor3 = currentTheme.colors.crust,
								CornerRadius = UDim.new(0, 5),
								Border = 1,
								TextScaled = true,
								MaxTextSize = 30,
								FontWeight = Enum.FontWeight.Medium,
								TextXAlignment = Enum.TextXAlignment.Center,
								Reactive = true,
								Shadow = true,
								ShadowColor3 = currentTheme.colors.mantle,
								ButtonGlow = true,
								ButtonGlowColor3 = currentTheme.colors.mantle,
								[Fusion.OnEvent "Activated"] = function()
									local menu: Instance = patternsSaveMenu
										or savePopup(scope, {
											Title = "Pattern",
											Collection = SaveLibrary.patterns,
											LoadAdds = true,
											GetValue = function(): types.pattern?
												local configuration = ConfigurationEditor.toConfiguration()
												local selected = scope.peek(props.selectedFunction)
												local func = if configuration and selected
													then configuration.functions[selected]
													else nil
												return if func then func.patterns[key] else nil
											end,
											OnLoad = function(value: types.pattern)
												local selected = scope.peek(props.selectedFunction)
												assert(selected ~= nil, "No selected function")
												ConfigurationEditor.addPattern(selected, value)
											end,
										})
									patternsSaveMenu = menu
									popup:customPopup(scope, menu)
								end,
							},
							Scale = scale,
							OnEdit = function()
								local selectedFunction = scope.peek(props.selectedFunction)
								if selectedFunction == nil then
									return
								end
								props.CurrentPattern:set({ functionId = selectedFunction, patternId = key })
								props.CurrentPage:set("Flashers")
								props.CurrentPanel:set("ELS Setup")
								props.ReturnTo:set("vehicleSetup")

								local pattern = scope.peek(patterns)[key]
								if pattern == nil or #scope.peek(pattern.flashers) > 0 then
									return
								end

								local vehicle = scope.peek(props.CurrentVehicle)
								local configuration = ConfigurationEditor.toConfiguration()
								local names = {}
								if typeof(vehicle) == "Instance" and configuration then
									local metadata = ChassisHandler:getEditorMetadata(vehicle)
									names = ChassisHandler.getLights(configuration, vehicle, metadata)
								end

								if #names == 0 then
									ConfigurationEditor.addFlasherSection(selectedFunction, key, {
										waitTime = 0.05,
										rowCount = 10,
										columns = { { lightName = "Light 1", rows = table.create(10, 0) } },
									})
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
												ConfigurationEditor.addFlasherSection(selectedFunction, key, {
													waitTime = 0.05,
													rowCount = 10,
													columns = columns,
												})
											end
										end,
									}
								)
							end,
							OnDelete = function()
								popup:addPopup(scope, {
									title = "Delete Pattern",
									description = "Are you sure you want to delete this pattern?\n<b>All data will be lost.</b>",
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
												local selectedFunction = scope.peek(props.selectedFunction)
												if selectedFunction == nil then
													return
												end
												ConfigurationEditor.removePattern(selectedFunction, key)
												local selected = scope.peek(props.CurrentPattern)
												if selected ~= nil and selected.functionId == selectedFunction then
													if selected.patternId == key then
														props.CurrentPattern:set(nil)
													elseif selected.patternId > key then
														props.CurrentPattern:set({
															functionId = selectedFunction,
															patternId = selected.patternId - 1,
														})
													end
												end
											end,
										},
									},
								})
							end,
						}),
					},
				}
		end
	)

	local activationRows = scope:ForPairs(
		currentActivations,
		function(use, scope: typeof(scope), key, value): (number, createChildren.Row)
			local activationsSaveMenu: Instance? = nil
			local selectedFunction = use(props.selectedFunction)
			if selectedFunction == nil then
				return key, { Cells = {} }
			end

			local settings: { [string]: Fusion.Child? } = {}
			local columns: { createChildren.Column } = {}
			local function field(name: string, content: Fusion.Child, width: number, visible: Fusion.UsedAs<boolean>?)
				local fieldKey = tostring(#columns + 1)
				table.insert(columns, {
					key = fieldKey,
					width = scope:Computed(function(use)
						return if use(visible) == false then UDim.new(0, 0) else UDim.new(0, width)
					end),
				})
				settings[fieldKey] = createChildren.Field(scope, {
					Scale = scale,
					Label = name,
					Content = content,
					Visible = visible,
				})
			end

			local warningMessage = scope:Value(nil)
			local warningSeverity = scope:Value(currentTheme.colors.yellow)

			local activationType = use(value.type)
			if activationType == "Standard" then
				local activation = value :: FunctionsEditor.StandardActivationState
				field(
					"Mode",
					createChildren.Dropdown<<types.StandardActivationModes>>(scope, {
						Scale = scale,
						Selected = activation.mode,
						Options = { "Cycle", "Set Pattern" } :: { types.StandardActivationModes },
						Height = 50,
						OnSelect = function(mode: types.StandardActivationModes)
							ConfigurationEditor.updateStandardActivationMode(selectedFunction, key, mode)
						end,
					}),
					250
				)
				field(
					"Pattern",
					controls.numberInput(scope, {
						Scale = scale,
						Value = activation.pattern,
						Disabled = scope:Computed(function(use)
							return use(activation.mode) == "Cycle"
						end),
						OnChange = function(pattern)
							ConfigurationEditor.updateStandardActivationPattern(selectedFunction, key, pattern)
						end,
					}),
					75
				)
				for keybindIndex, keybind in use(activation.keybinds) do
					field(
						if keybindIndex == 2 then "Gamepad" else "Keyboard",
						controls.keybindInput(scope, {
							Scale = scale,
							Value = keybind,
							Gamepad = keybindIndex == 2,
							OnChange = function(keycode)
								ConfigurationEditor.updateStandardActivationKeybind(
									selectedFunction,
									key,
									keybindIndex,
									keycode
								)
							end,
						}),
						250
					)
				end
			elseif activationType == "Override" then
				local activation = value :: FunctionsEditor.OverrideActivationState

				local modeWarning = scope:Value(false)
				local sirenWarning = scope:Value(0)
				local functionError = scope:Value(false)
				local patternWarning = scope:Value(false)
				local vehicleSupportsLightOverrides = scope:Computed(function(use)
					local currentVehicle = use(props.CurrentVehicle)
					if currentVehicle == nil or typeof(currentVehicle) ~= "Instance" then
						return false
					end
					return ChassisHandler.supportsVehicleLightsOverrides(currentVehicle)
				end)

				local function checkWarnings()
					local currentMode = scope.peek(activation.mode)
					local currentSiren = scope.peek(activation.siren)

					modeWarning:set(false)
					sirenWarning:set(0)
					functionError:set(false)
					patternWarning:set(false)
					if
						currentMode == "Siren Override"
						and (currentSiren == "None" or currentSiren == nil or currentSiren == "")
					then
						warningMessage:set("⚠ Siren overrides require a siren to be selected.")
						warningSeverity:set(currentTheme.colors.yellow)
						sirenWarning:set(1)
					elseif
						currentMode == "Siren Override"
						and currentSiren ~= nil
						and not table.find(scope.peek(sirenNames), currentSiren)
					then
						warningMessage:set("⚠ Selected siren does not exist.")
						warningSeverity:set(currentTheme.colors.red)
						sirenWarning:set(2)
					elseif
						table.find(scope.peek(dependentFunctions), scope.peek(activation.dependentFunction)) == nil
					then
						warningMessage:set("⚠ Dependent function does not exist.")
						warningSeverity:set(currentTheme.colors.red)
						functionError:set(true)
					elseif
						scope.peek(activation.dependentFunction) ~= "No Dependent Function"
						and scope.peek(activation.dependentPattern) < 1
					then
						warningMessage:set("⚠ No pattern selected for dependent function.")
						warningSeverity:set(currentTheme.colors.yellow)
						patternWarning:set(true)
					elseif
						(currentMode == "Left Signal" or currentMode == "Right Signal" or currentMode == "Headlights")
						and not scope.peek(vehicleSupportsLightOverrides)
					then
						warningMessage:set("⚠ Unable to determine if your vehicle supports this override mode.")
						warningSeverity:set(currentTheme.colors.yellow)
						modeWarning:set(true)
					else
						warningMessage:set(nil)
					end
				end

				scope:Observer(activation.mode):onBind(checkWarnings)
				scope:Observer(activation.siren):onBind(checkWarnings)
				scope:Observer(activation.dependentFunction):onBind(checkWarnings)
				scope:Observer(activation.dependentPattern):onBind(checkWarnings)
				scope:Observer(vehicleSupportsLightOverrides):onBind(checkWarnings)
				scope:Observer(sirenNames):onBind(checkWarnings)
				scope:Observer(dependentFunctions):onBind(checkWarnings)

				field(
					"Mode",
					createChildren.Dropdown<<types.OverrideActivationModes>>(scope, {
						Scale = scale,
						Selected = activation.mode,
						Options = {
							"Siren Override",
							"Park",
							"Brake",
							"Reverse",
							"Left Signal",
							"Right Signal",
							"Headlights",
						} :: { types.OverrideActivationModes },
						Height = 50,
						OnSelect = function(mode: types.OverrideActivationModes)
							ConfigurationEditor.updateOverrideActivationMode(selectedFunction, key, mode)
						end,
						TextColor3 = scope:Computed(function(use)
							return if use(modeWarning) then currentTheme.colors.yellow else currentTheme.colors.text
						end),
						OptionOverrides = scope:Computed(function(use)
							local base = {
								[1] = { TextColor3 = currentTheme.colors.text },
								[2] = { TextColor3 = currentTheme.colors.text },
								[3] = { TextColor3 = currentTheme.colors.text },
								[4] = { TextColor3 = currentTheme.colors.text },
								[5] = { TextColor3 = currentTheme.colors.text },
								[6] = { TextColor3 = currentTheme.colors.text },
								[7] = { TextColor3 = currentTheme.colors.text },
							}
							if not use(vehicleSupportsLightOverrides) then
								base[5].TextColor3 = currentTheme.colors.yellow
								base[6].TextColor3 = currentTheme.colors.yellow
								base[7].TextColor3 = currentTheme.colors.yellow
							end

							return base
						end),
					}),
					250
				)
				field(
					"Siren",
					createChildren.Dropdown(scope, {
						Scale = scale,
						Selected = scope:Computed(function(use)
							return use(activation.siren) or "None"
						end),
						Options = sirenNames,
						Height = 50,
						OnSelect = function(name)
							ConfigurationEditor.updateOverrideActivationSiren(selectedFunction, key, name)
						end,
						TextColor3 = scope:Computed(function(use)
							local currentSirenWarning = use(sirenWarning)
							return if currentSirenWarning == 1
								then currentTheme.colors.yellow
								else if currentSirenWarning == 2
									then currentTheme.colors.red
									else currentTheme.colors.text
						end),
						OptionOverrides = scope:Computed(function(use)
							local currentSirenNames = use(sirenNames)
							local overrides = {}
							for index, _ in ipairs(currentSirenNames) do
								overrides[index] = { TextColor3 = currentTheme.colors.text }
							end
							return overrides
						end),
					}),
					250,
					scope:Computed(function(use)
						return use(activation.mode) == "Siren Override"
					end)
				)
				field(
					"Dependent function",
					createChildren.Dropdown(scope, {
						Scale = scale,
						Selected = activation.dependentFunction,
						Options = dependentFunctions,
						Height = 50,
						OnSelect = function(name)
							ConfigurationEditor.updateOverrideActivationDependentFunction(selectedFunction, key, name)
						end,
						TextColor3 = scope:Computed(function(use)
							return if use(functionError) then currentTheme.colors.red else currentTheme.colors.text
						end),
						OptionOverrides = scope:Computed(function(use)
							local currentDependentFunctions = use(dependentFunctions)
							local overrides = {}
							for index, _ in ipairs(currentDependentFunctions) do
								overrides[index] = { TextColor3 = currentTheme.colors.text }
							end
							return overrides
						end),
					}),
					250
				)
				field(
					"and Pattern",
					controls.numberInput(scope, {
						Scale = scale,
						Value = activation.dependentPattern,
						OnChange = function(pattern)
							ConfigurationEditor.updateOverrideActivationDependentPattern(selectedFunction, key, pattern)
						end,
						Disabled = scope:Computed(function(use)
							return use(activation.dependentFunction) == "No Dependent Function"
						end),
						TextColor3 = scope:Computed(function(use)
							return if use(patternWarning) then currentTheme.colors.yellow else currentTheme.colors.text
						end),
					}),
					100
				)
			elseif activationType == "Default" then
				local activation = value :: FunctionsEditor.DefaultActivationState
				field(
					"Pattern",
					controls.numberInput(scope, {
						Scale = scale,
						Value = activation.pattern,
						OnChange = function(pattern)
							ConfigurationEditor.updateDefaultActivationPattern(selectedFunction, key, pattern)
						end,
					}),
					75
				)
			elseif activationType == "AG-Event" then
				local activation = value :: FunctionsEditor.AGEventActivationState
				field(
					"Mode",
					createChildren.Dropdown<<types.AGEventActivationModes>>(scope, {
						Scale = scale,
						Selected = activation.mode,
						Options = { "Stages", "Traffic Advisor", "Scene", "Ally Left", "Ally Right", "Rear Scene" } :: { types.AGEventActivationModes },
						Height = 50,
						OnSelect = function(mode: types.AGEventActivationModes)
							ConfigurationEditor.updateAGEventActivationMode(selectedFunction, key, mode)
						end,
					}),
					250
				)
			elseif activationType == "Conditional" then
				field(
					"",
					controls.button(scope, {
						Scale = scale,
						Value = "Add Else If",
						OnChange = function()
							ConfigurationEditor.updateConditionalActivation.addConditionalExpression(
								selectedFunction,
								key
							)
						end,
					}),
					250
				)
			end

			return key,
				{
					BackgroundColor3 = if key % 2 == 0 then currentTheme.colors.mantle else currentTheme.colors.crust,
					WarningMessage = warningMessage,
					WarningMessageColor3 = warningSeverity,
					Cells = {
						type = createChildren.Field(scope, {
							Scale = scale,
							Label = "Type",
							Content = createChildren.Dropdown<<ActivationType>>(scope, {
								Scale = scale,
								Selected = value.type :: Fusion.StateObject<ActivationType>,
								Options = activationTypes,
								Height = 50,
								OnSelect = function(newType: ActivationType)
									ConfigurationEditor.updateActivationType(selectedFunction, key, newType)
								end,
							}),
						}),
						settings = createChildren.Table(scope, {
							AutoWidth = true,
							Scale = scale,
							Columns = columns,
							Padding = 0,
							RowPadding = 0,
							Rows = { { Cells = settings } },
						}),
						actions = createChildren.Field(scope, {
							Scale = scale,
							Label = "",
							Content = controls.actions(scope, {
								Save = scope:textButton {
									Text = "Save",
									Size = scope:Computed(function(use)
										return UDim2.fromOffset(90 * use(scale), 50 * use(scale))
									end),
									LayoutOrder = 2,
									BackgroundColor3 = currentTheme.colors.crust,
									CornerRadius = UDim.new(0, 5),
									Border = 1,
									TextScaled = true,
									MaxTextSize = 30,
									FontWeight = Enum.FontWeight.Medium,
									TextXAlignment = Enum.TextXAlignment.Center,
									Reactive = true,
									Shadow = true,
									ShadowColor3 = currentTheme.colors.mantle,
									ButtonGlow = true,
									ButtonGlowColor3 = currentTheme.colors.mantle,
									[Fusion.OnEvent "Activated"] = function()
										local menu: Instance = activationsSaveMenu
											or savePopup(scope, {
												Title = "Activation",
												Collection = SaveLibrary.activations,
												LoadAdds = true,
												GetValue = function(): types.activation?
													local configuration = ConfigurationEditor.toConfiguration()
													local selected = scope.peek(props.selectedFunction)
													local func = if configuration and selected
														then configuration.functions[selected]
														else nil
													return if func then func.activations[key] else nil
												end,
												OnLoad = function(value: types.activation)
													local selected = scope.peek(props.selectedFunction)
													assert(selected ~= nil, "No selected function")
													ConfigurationEditor.addActivation(selected, value)
												end,
											})
										activationsSaveMenu = menu
										popup:customPopup(scope, menu)
									end,
								},
								Scale = scale,
								OnDelete = function()
									popup:addPopup(scope, {
										title = "Delete Activation",
										description = "Are you sure you want to delete this activation?\n<b>All data will be lost.</b>",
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
													ConfigurationEditor.removeActivation(selectedFunction, key)
												end,
												keybind = Enum.KeyCode.Return,
											},
										},
									})
								end,
							}),
						}),
					},
					Children = if activationType == "Conditional"
						then {
							scope:conditionalRow {
								selectedFunction = selectedFunction,
								key = key,
								activation = value :: FunctionsEditor.ConditionalActivationState,
								scale = scale,
								dependentFunctions = dependentFunctions,
								sirenNames = sirenNames,
							},
						}
						else nil,
				}
		end
	)

	local contentChooserXSize = 0.1098901099
	return scope:base {
		Size = UDim2.fromScale(1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = scope:Spring(
			scope:Computed(function(use)
				local activeContent = use(props.currentContent)
				if activeContent ~= "functions" then
					return UDim2.fromScale(0.5, 0.5)
				else
					return UDim2.fromScale(1.5, 0.5)
				end
			end),
			SPRING_SPEED,
			SPRING_DAMPING
		),
		BackgroundTransparency = 1,
		[Fusion.Out "AbsoluteSize"] = viewportSize :: unknown,
		ClipsDescendants = true,

		[Fusion.Children] = {
			scope:base {
				Size = UDim2.fromScale(1, 0.0558659218),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.0145251397),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				ZIndex = 2,

				[Fusion.Children] = {
					scope:textButton {
						TextLabelSize = UDim2.fromScale(1, 1),
						Size = UDim2.fromScale(0.2, 1),
						Position = UDim2.fromScale(0.0054945055, -0.12),
						TextScaled = true,
						Text = "<- Return To Functions",
						BackgroundTransparency = 1,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextColor3 = currentTheme.colors.text,
						FontWeight = Enum.FontWeight.Medium,
						MaxTextSize = 20,
						Reactive = true,
						AnimateSize = false,

						[Fusion.OnEvent "Activated"] = function()
							props.currentContent:set("functions")
							props.selectedFunction:set(nil)
						end :: unknown,
					},

					scope:base {
						CornerRadius = UDim.new(0.5, 0),
						BackgroundColor3 = currentTheme.colors.blue,
						Size = UDim2.fromScale(contentChooserXSize, 0.2),
						AnchorPoint = Vector2.new(0.5, 0),
						Position = scope:Spring(
							scope:Computed(function(use)
								local currentContent = use(props.currentContent)
								if currentContent == "functions" then
									return UDim2.fromScale(1, 0)
								end
								if currentContent == "activation" then
									return UDim2.fromScale(0.5 + (contentChooserXSize / 2 + 0.0082417583), 0.9)
								else
									return UDim2.fromScale(0.5 - (contentChooserXSize / 2 + 0.0082417583), 0.9)
								end
							end),
							SPRING_SPEED,
							SPRING_DAMPING
						),
					},

					scope:base {
						Size = UDim2.fromScale(1, 1),
						Position = UDim2.fromScale(0, -0.12),
						BackgroundTransparency = 1,

						[Fusion.Children] = Fusion.Child {
							scope:New("UIListLayout") {
								Padding = UDim.new(0.0164835165, 0),
								FillDirection = Enum.FillDirection.Horizontal,
								HorizontalAlignment = Enum.HorizontalAlignment.Center,
								VerticalAlignment = Enum.VerticalAlignment.Center,
								SortOrder = Enum.SortOrder.LayoutOrder,
							},

							scope:ForPairs(
								{ "Patterns", "Activation" },
								function(_, scope: typeof(scope), key: number, value: string)
									local loweredValue = value:lower()
									return key,
										scope:textButton {
											Size = UDim2.fromScale(contentChooserXSize, 1),
											BackgroundTransparency = 1,
											TextColor3 = scope:Computed(function(use)
												return use(props.currentContent) == loweredValue
														and currentTheme.colors.blue
													or currentTheme.colors.text
											end),
											Text = value,
											TextScaled = true,
											MaxTextSize = 30,
											FontWeight = scope:Computed(function(use)
												return use(props.currentContent) == loweredValue
														and Enum.FontWeight.Bold
													or Enum.FontWeight.Regular
											end),
											LayoutOrder = key,
											Reactive = true,
											AnimateSize = false,

											[Fusion.OnEvent "Activated"] = function()
												props.currentContent:set(loweredValue :: "activation" | "patterns")
											end,
										}
								end
							),
						},
					},
				},
			},

			--TODO: This can be seperated into its own section
			scope:base {
				ClassName = "ScrollingFrame",
				ZIndex = 1,
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = currentTheme.colors.text,
				TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
				BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				ClipsDescendants = true,

				Size = UDim2.fromScale(1, 0.9162011173), -- 895 -75 total 820
				AnchorPoint = Vector2.new(0.5, 1),
				Position = scope:Spring(
					scope:Computed(function(use)
						local activeContent = use(props.currentContent)
						if activeContent == "patterns" then
							return UDim2.fromScale(0.5, 1)
						elseif activeContent == "activation" then
							return UDim2.fromScale(-1, 1)
						else
							return UDim2.fromScale(1.5, 1)
						end
					end),
					SPRING_SPEED,
					SPRING_DAMPING
				),
				BackgroundColor3 = currentTheme.colors.mantle,
				CornerRadius = UDim.new(0.0182926829, 0),

				[Fusion.Children] = Fusion.Child {
					scope:New("UIListLayout") { SortOrder = Enum.SortOrder.LayoutOrder },
					createChildren.Table(scope, {
						Scale = scale,
						Columns = {
							{ key = "index", width = UDim.new(0, 50) },
							{ key = "actions", rightAligned = true },
						},
						Headers = { index = "#" },
						RowSpacing = 0,
						Rows = patternRows,
					}),
					scope:base {
						Size = UDim2.fromScale(1, 0.0914634146),
						BackgroundTransparency = 1,
						LayoutOrder = 1000,
						[Fusion.Children] = {
							scope:New("UIListLayout") {
								FillDirection = Enum.FillDirection.Horizontal,
								HorizontalAlignment = Enum.HorizontalAlignment.Center,
								VerticalAlignment = Enum.VerticalAlignment.Center,
								SortOrder = Enum.SortOrder.LayoutOrder,
								Padding = UDim.new(0.0082417582, 0),
							},
							addButton(scope, currentTheme, "Load", function()
								local menu: Instance = patternsLoadMenu
									or savePopup(scope, {
										Title = "Pattern",
										Collection = SaveLibrary.patterns,
										LoadAdds = true,
										OnLoad = function(value: types.pattern)
											local selected = scope.peek(props.selectedFunction)
											assert(selected ~= nil, "No selected function")
											ConfigurationEditor.addPattern(selected, value)
										end,
									})
								patternsLoadMenu = menu
								popup:customPopup(scope, menu)
							end, 2),
							addButton(scope, currentTheme, "Add Pattern", function()
								local selectedFunction = scope.peek(props.selectedFunction)
								if selectedFunction == nil then
									return
								end
								ConfigurationEditor.addPattern(selectedFunction, {
									flashers = {},
									faders = {},
									rotators = {},
									patternSettings = { flashersStop = false },
								})
							end, 1),
						},
					},
				},
			},

			--TODO: This can be seperated into its own section
			scope:base {
				ClassName = "ScrollingFrame",
				ZIndex = 1,
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = currentTheme.colors.text,
				TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
				BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				ClipsDescendants = true,

				Size = UDim2.fromScale(1, 0.9162011173), -- 895 -75 total 820
				AnchorPoint = Vector2.new(0.5, 1),
				Position = scope:Spring(
					scope:Computed(function(use)
						local activeContent = use(props.currentContent)
						if activeContent == "activation" then
							return UDim2.fromScale(0.5, 1)
						else
							return UDim2.fromScale(1.5, 1)
						end
					end),
					SPRING_SPEED,
					SPRING_DAMPING
				),
				BackgroundColor3 = currentTheme.colors.mantle,
				CornerRadius = UDim.new(0.0182926829, 0),

				[Fusion.Children] = Fusion.Child {
					scope:New("UIListLayout") { SortOrder = Enum.SortOrder.LayoutOrder },
					createChildren.Table(scope, {
						Scale = scale,
						Columns = {
							{ key = "type", width = UDim.new(0, 250) },
							{ key = "settings" },
							{ key = "actions", rightAligned = true },
						},
						RowSpacing = 0,
						Rows = activationRows,
					}),
					scope:base {
						Size = UDim2.fromScale(1, 0.0914634146),
						BackgroundTransparency = 1,
						LayoutOrder = 1000,
						[Fusion.Children] = {
							scope:New("UIListLayout") {
								FillDirection = Enum.FillDirection.Horizontal,
								HorizontalAlignment = Enum.HorizontalAlignment.Center,
								VerticalAlignment = Enum.VerticalAlignment.Center,
								SortOrder = Enum.SortOrder.LayoutOrder,
								Padding = UDim.new(0.0082417582, 0),
							},
							addButton(scope, currentTheme, "Load", function()
								local menu: Instance = activationsLoadMenu
									or savePopup(scope, {
										Title = "Activation",
										Collection = SaveLibrary.activations,
										LoadAdds = true,
										OnLoad = function(value: types.activation)
											local selected = scope.peek(props.selectedFunction)
											assert(selected ~= nil, "No selected function")
											ConfigurationEditor.addActivation(selected, value)
										end,
									})
								activationsLoadMenu = menu
								popup:customPopup(scope, menu)
							end, 2),
							addButton(scope, currentTheme, "Add Activation", function()
								local selectedFunction = scope.peek(props.selectedFunction)
								if selectedFunction == nil then
									return
								end
								ConfigurationEditor.addActivation(selectedFunction, {
									type = "Standard",
									mode = "Cycle",
									pattern = 0,
									keybinds = { Enum.KeyCode.J, Enum.KeyCode.DPadLeft },
								})
							end, 1),
						},
					},
				},
			},
		},
	}
end
