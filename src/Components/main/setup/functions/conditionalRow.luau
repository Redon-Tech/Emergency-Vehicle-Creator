--#selene: allow(shadowing)
-- Redon Tech Emergency Vehicle Creator, MIT License

local UIState = require("../../../../lib/UIState")
local Fusion = require("../../../../../Packages/fusion")
local RedonUI = require("../../../../../Packages/redon-ui")
local types = require("../../../../types")
local ConfigurationEditor = require("../../../../lib/ConfigurationEditor")
local FunctionsEditor = require("../../../../lib/ConfigurationEditor/FunctionsEditor")
local ConditionalActivationEditor =
	require("../../../../lib/ConfigurationEditor/FunctionsEditor/ConditionalActivationEditor")
local VehicleHandler = require("../../../../lib/VehicleHandler")
local popup = require("../../../popup")
local createChildren = require("../createChildren")
local controls = require("../controls")

local function conditionTable(
	scope: types.Scope,
	use: Fusion.Use,
	props: {
		scale: Fusion.UsedAs<number>,
		condition: ConditionalActivationEditor.ConditionState,
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		dependentFunctions: Fusion.UsedAs<{ string }>,
		sirenNames: Fusion.UsedAs<{ string }>,
	}
)
	local currentTheme = RedonUI.theme.theme:now()
	local settings: { [string]: Fusion.Child? } = {}
	local columns: { createChildren.Column } = {}
	local function field(name: string, content: Fusion.Child, width: number, index: number?)
		local fieldKey = tostring(#columns + 1)
		local data = {
			key = fieldKey,
			width = UDim.new(0, width),
		}
		if index ~= nil then
			table.insert(columns, index, data)
		else
			table.insert(columns, data)
		end
		settings[fieldKey] = createChildren.Field(scope, {
			Scale = props.scale,
			Label = name,
			Content = content,
		})
	end

	local currentExpression = use(props.condition.booleanExpression)

	field(
		"Type",
		createChildren.Dropdown<<types.BooleanExpressionType>>(scope, {
			Scale = props.scale,
			Selected = currentExpression.type,
			Options = scope:Computed(function(use)
				local options: { types.BooleanExpressionType } =
					{ "Keybind", "Override", "Function", "Siren", "Clock Time" }
				local vehicle = use(UIState.currentVehicle)
				if typeof(vehicle) == "Instance" then
					local vehicleType = VehicleHandler:isValidVehicle(vehicle)
					if vehicleType == "ag" or vehicleType == "mg" then
						table.insert(options, "AG-Event")
					end
				end
				return options
			end),
			Height = 50,
			OnSelect = function(newType)
				ConfigurationEditor.updateConditionalActivation.updateConditionBooleanExpressionType(
					props.functionIndex,
					props.activationIndex,
					props.conditionalExpressionIndex,
					props.conditionIndex,
					newType
				)
			end,
		}),
		250
	)
	field(
		"Operator",
		createChildren.Dropdown<<types.ComparisonOperator>>(scope, {
			Scale = props.scale,
			Selected = props.condition.comparisonOperator,
			Options = { "Is", "Is Not", "Greater Than", "Less Than" } :: { types.ComparisonOperator },
			Height = 50,
			OnSelect = function(newComparisonOperator)
				ConfigurationEditor.updateConditionalActivation.updateConditionComparisonOperator(
					props.functionIndex,
					props.activationIndex,
					props.conditionalExpressionIndex,
					props.conditionIndex,
					newComparisonOperator
				)
			end,
		}),
		200
	)

	local currentType = use(currentExpression.type)
	if currentType == "Keybind" then
		local expression = currentExpression :: ConditionalActivationEditor.KeybindBooleanExpressionState
		for keybindIndex, keybind in use(expression.keybinds) do
			field(
				if keybindIndex == 2 then "Gamepad" else "Keyboard",
				controls.keybindInput(scope, {
					Scale = props.scale,
					Value = keybind,
					Gamepad = keybindIndex == 2,
					OnChange = function(keycode: Enum.KeyCode)
						ConfigurationEditor.updateConditionalActivation.updateKeybindBooleanExpressionKeybind(
							props.functionIndex,
							props.activationIndex,
							props.conditionalExpressionIndex,
							props.conditionIndex,
							keybindIndex,
							keycode
						)
					end,
				}),
				250
			)
		end
	elseif currentType == "Override" then
		local expression = currentExpression :: ConditionalActivationEditor.OverrideBooleanExpressionState
		field(
			"Mode",
			createChildren.Dropdown<<types.BaseOverrideActivationModes>>(scope, {
				Scale = props.scale,
				Selected = expression.mode,
				Options = { "Park", "Brake", "Reverse", "Left Signal", "Right Signal", "Headlights" } :: { types.BaseOverrideActivationModes },
				Height = 50,
				OnSelect = function(mode: types.BaseOverrideActivationModes)
					ConfigurationEditor.updateConditionalActivation.updateOverrideBooleanExpressionMode(
						props.functionIndex,
						props.activationIndex,
						props.conditionalExpressionIndex,
						props.conditionIndex,
						mode
					)
				end,
			}),
			250
		)
	elseif currentType == "Function" then
		local expression = currentExpression :: ConditionalActivationEditor.FunctionBooleanExpressionState

		local functionError = scope:Value(false)
		local patternWarning = scope:Value(false)

		local dependentFunctions = scope:Computed(function(use)
			local functions = use(props.dependentFunctions)
			local noDependentFunction = table.find(functions, "No Dependent Function")
			if noDependentFunction then
				table.remove(functions, noDependentFunction)
			end
			return functions
		end)
		field(
			"Function",
			createChildren.Dropdown(scope, {
				Scale = props.scale,
				Selected = expression.dependentFunction,
				Options = dependentFunctions,
				Height = 50,
				OnSelect = function(name)
					ConfigurationEditor.updateConditionalActivation.updateFunctionBooleanExpressionDependentFunction(
						props.functionIndex,
						props.activationIndex,
						props.conditionalExpressionIndex,
						props.conditionIndex,
						name
					)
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
			250,
			2
		)
		field(
			"Pattern",
			controls.numberInput(scope, {
				Scale = props.scale,
				Value = expression.dependentPattern,
				OnChange = function(pattern)
					ConfigurationEditor.updateConditionalActivation.updateFunctionBooleanExpressionDependentPattern(
						props.functionIndex,
						props.activationIndex,
						props.conditionalExpressionIndex,
						props.conditionIndex,
						pattern
					)
				end,
				TextColor3 = scope:Computed(function(use)
					return if use(patternWarning) then currentTheme.colors.yellow else currentTheme.colors.text
				end),
			}),
			100
		)
	elseif currentType == "Siren" then
		local expression = currentExpression :: ConditionalActivationEditor.SirenBooleanExpressionState
		local sirenWarning = scope:Value(0)
		field(
			"Siren",
			createChildren.Dropdown(scope, {
				Scale = props.scale,
				Selected = expression.siren,
				Options = props.sirenNames,
				Height = 50,
				OnSelect = function(name)
					ConfigurationEditor.updateConditionalActivation.updateSirenBooleanExpressionSiren(
						props.functionIndex,
						props.activationIndex,
						props.conditionalExpressionIndex,
						props.conditionIndex,
						name
					)
				end,
				TextColor3 = scope:Computed(function(use)
					local currentSirenWarning = use(sirenWarning)
					return if currentSirenWarning == 1
						then currentTheme.colors.yellow
						else if currentSirenWarning == 2 then currentTheme.colors.red else currentTheme.colors.text
				end),
				OptionOverrides = scope:Computed(function(use)
					local currentSirenNames = use(props.sirenNames)
					local overrides = {}
					for index, _ in ipairs(currentSirenNames) do
						overrides[index] = { TextColor3 = currentTheme.colors.text }
					end
					return overrides
				end),
			}),
			250
		)
	elseif currentType == "Clock Time" then
		local expression = currentExpression :: ConditionalActivationEditor.ClockTimeBooleanExpressionState
		field(
			"Time",
			controls.numberInput(scope, {
				Scale = props.scale,
				Value = expression.time,
				OnChange = function(time)
					ConfigurationEditor.updateConditionalActivation.updateClockTimeBooleanExpressionTime(
						props.functionIndex,
						props.activationIndex,
						props.conditionalExpressionIndex,
						props.conditionIndex,
						time
					)
				end,
			}),
			250
		)
	elseif currentType == "AG-Event" then
		local expression = currentExpression :: ConditionalActivationEditor.AGEventBooleanExpressionState
		field(
			"Mode",
			createChildren.Dropdown<<types.AGEventActivationModes>>(scope, {
				Scale = props.scale,
				Selected = expression.mode,
				Options = { "Stages", "Traffic Advisor", "Scene", "Ally Left", "Ally Right", "Rear Scene" } :: { types.AGEventActivationModes },
				Height = 50,
				OnSelect = function(mode: types.AGEventActivationModes)
					ConfigurationEditor.updateConditionalActivation.updateAGEventBooleanExpressionMode(
						props.functionIndex,
						props.activationIndex,
						props.conditionalExpressionIndex,
						props.conditionIndex,
						mode
					)
				end,
			}),
			250,
			2
		)
		field(
			"State",
			controls.numberInput(scope, {
				Scale = props.scale,
				Value = expression.state,
				OnChange = function(state)
					ConfigurationEditor.updateConditionalActivation.updateAGEventBooleanExpressionState(
						props.functionIndex,
						props.activationIndex,
						props.conditionalExpressionIndex,
						props.conditionIndex,
						state
					)
				end,
			}),
			100
		)
	end

	return createChildren.Table(scope, {
		AutoWidth = true,
		Scale = props.scale,
		Columns = columns,
		Padding = 0,
		RowPadding = 0,
		Rows = { { Cells = settings } },
	})
end

local function actionTable(
	scope: types.Scope,
	props: {
		scale: Fusion.UsedAs<number>,
		conditionAction: Fusion.UsedAs<ConditionalActivationEditor.ConditionActionState>,
		onTypeChange: (newType: types.StandardActivationModes) -> (),
		onPatternChange: (newPattern: number) -> (),
	}
)
	return createChildren.Table(scope, {
		AutoWidth = true,
		Scale = props.scale,
		Columns = {
			{ key = "type", width = UDim.new(0, 250) },
			{ key = "pattern", width = UDim.new(0, 75) },
		},
		Padding = 0,
		RowPadding = 0,
		Rows = {
			{
				Cells = {
					type = createChildren.Dropdown<<types.StandardActivationModes>>(scope, {
						Scale = props.scale,
						Selected = scope:Computed(function(use)
							local conditionAction = use(props.conditionAction)
							return use(conditionAction.type)
						end),
						Options = { "Set Pattern", "Cycle" } :: { types.StandardActivationModes },
						Height = 50,
						OnSelect = function(mode)
							props.onTypeChange(mode)
						end,
					}),
					pattern = controls.numberInput(scope, {
						Scale = props.scale,
						Value = scope:Computed(function(use)
							local conditionAction = use(props.conditionAction)
							return use(conditionAction.pattern)
						end),
						Disabled = scope:Computed(function(use)
							return use(props.conditionAction.type) == "Cycle"
						end),
						OnChange = function(pattern)
							props.onPatternChange(pattern)
						end,
					}),
				},
			},
		},
	})
end

return function(
	scope: types.Scope,
	props: {
		selectedFunction: number,
		key: number,
		activation: FunctionsEditor.ConditionalActivationState,
		scale: Fusion.UsedAs<number>,
		dependentFunctions: Fusion.UsedAs<{ string }>,
		sirenNames: Fusion.UsedAs<{ string }>,
	}
): Fusion.Child
	local conditionalExpressionRows = scope:ForPairs(
		props.activation.conditionalExpressions,
		function(
			_,
			scope: types.Scope,
			index: number,
			conditionalExpression: ConditionalActivationEditor.ConditionalExpressionState
		): (number, createChildren.Row)
			return index,
				{
					Cells = {
						type = createChildren.Field(scope, {
							Scale = props.scale,
							Label = "",
							Content = scope:textLabel {
								Size = scope:Computed(function(use)
									return UDim2.new(1, 0, 0, 50 * (use(props.scale) or 1))
								end),
								Text = if index == 1 then "if" else "else if",
								BackgroundTransparency = 1,
								TextXAlignment = Enum.TextXAlignment.Left,
								FontWeight = Enum.FontWeight.Regular,
								TextScaled = true,
								MaxTextSize = 25,
							},
						}),
						settings = scope:Computed(function(use)
							local conditions = use(conditionalExpression.conditions)
							local firstCondition = conditions[1]
							return if firstCondition
								then conditionTable(scope, use, {
									scale = props.scale,
									condition = firstCondition,
									functionIndex = props.selectedFunction,
									activationIndex = props.key,
									conditionalExpressionIndex = index,
									conditionIndex = 1,
									dependentFunctions = props.dependentFunctions,
									sirenNames = props.sirenNames,
								})
								else nil
						end),
						button = createChildren.Field(scope, {
							Scale = props.scale,
							Label = "",
							Content = controls.button(scope, {
								Scale = props.scale,
								Value = "Add Condition",
								OnChange = function()
									ConfigurationEditor.updateConditionalActivation.addCondition(
										props.selectedFunction,
										props.key,
										index
									)
								end,
							}),
						}),
						actions = if index == 1
							then nil
							else controls.actions(scope, {
								Scale = props.scale,
								OnDelete = function()
									popup:addPopup(scope, {
										title = "Delete Conditional Expression",
										description = "Are you sure you want to delete this conditional expression?\n<b>All data will be lost.</b>",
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
													ConfigurationEditor.updateConditionalActivation.removeConditionalExpression(
														props.selectedFunction,
														props.key,
														index
													)
												end,
												keybind = Enum.KeyCode.Return,
											},
										},
									})
								end,
							}),
					},
					Children = Fusion.Child {
						scope:New("UIListLayout") {},

						createChildren.Table(scope, {
							Scale = props.scale,
							Columns = {
								{ key = "margin", width = UDim.new(0, 150) },
								{ key = "logicalOperator", width = UDim.new(0, 150) },
								{ key = "settings" },
								{ key = "actions", rightAligned = true },
							},
							RowSpacing = 0,
							Padding = 0,
							Rows = scope:ForPairs(
								conditionalExpression.conditions,
								function(
									use,
									scope: types.Scope,
									conditionIndex: number,
									condition: ConditionalActivationEditor.ConditionState
								): (number, createChildren.Row?)
									if conditionIndex == 1 then
										return conditionIndex, nil
									end
									return conditionIndex,
										{
											Cells = {
												logicalOperator = createChildren.Field(scope, {
													Scale = props.scale,
													Label = "",
													Content = createChildren.Dropdown<<"And" | "Or">>(scope, {
														Scale = props.scale,
														Selected = condition.logicalOperator,
														Options = {
															"And",
															"Or",
														} :: { "And" | "Or" },
														Height = 50,
														OnSelect = function(newType)
															ConfigurationEditor.updateConditionalActivation.updateConditionLogicalOperator(
																props.selectedFunction,
																props.key,
																index,
																conditionIndex,
																newType
															)
														end,
													}),
												}),
												settings = conditionTable(scope, use, {
													scale = props.scale,
													condition = condition,
													functionIndex = props.selectedFunction,
													activationIndex = props.key,
													conditionalExpressionIndex = index,
													conditionIndex = conditionIndex,
													dependentFunctions = props.dependentFunctions,
													sirenNames = props.sirenNames,
												}),
												actions = createChildren.Field(scope, {
													Scale = props.scale,
													Label = "",
													Content = controls.actions(scope, {
														Scale = props.scale,
														OnDelete = function()
															popup:addPopup(scope, {
																title = "Delete Condition",
																description = "Are you sure you want to delete this condition?\n<b>All data will be lost.</b>",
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
																			ConfigurationEditor.updateConditionalActivation.removeCondition(
																				props.selectedFunction,
																				props.key,
																				index,
																				conditionIndex
																			)
																		end,
																		keybind = Enum.KeyCode.Return,
																	},
																},
															})
														end,
													}),
												}),
											},
										}
								end
							),
						}),

						createChildren.Table(scope, {
							Scale = props.scale,
							Columns = {
								{ key = "type", width = UDim.new(0, 150) },
								{ key = "settings" },
							},
							RowSpacing = 0,
							Padding = 60,
							Rows = {
								{
									Cells = {
										type = scope:textLabel {
											Size = scope:Computed(function(use)
												return UDim2.new(1, 0, 0, 50 * (use(props.scale) or 1))
											end),
											Text = "then",
											BackgroundTransparency = 1,
											TextXAlignment = Enum.TextXAlignment.Left,
											TextScaled = true,
											MaxTextSize = 25,
										},
										settings = actionTable(scope, {
											scale = props.scale,
											conditionAction = conditionalExpression.action,
											onTypeChange = function(newType)
												ConfigurationEditor.updateConditionalActivation.updateConditionalExpressionActionType(
													props.selectedFunction,
													props.key,
													index,
													newType
												)
											end,
											onPatternChange = function(newPattern)
												ConfigurationEditor.updateConditionalActivation.updateConditionalExpressionActionPattern(
													props.selectedFunction,
													props.key,
													index,
													newPattern
												)
											end,
										}),
									},
								},
							},
						}),
					},
				}
		end
	)

	return Fusion.Child {
		scope:New("UIPadding") {
			PaddingLeft = scope:UDim(0, 15),
		},

		-- The conditional expressions and falsy action container
		createChildren.Table(scope, {
			Scale = props.scale,
			Columns = {
				{ key = "type", width = UDim.new(0, 150) },
				{ key = "settings" },
				{ key = "button", width = UDim.new(0, 200) },
				{ key = "actions", rightAligned = true },
			},
			RowSpacing = 0,
			Rows = scope:Computed(function(use, scope: types.Scope)
				local rows = use(conditionalExpressionRows)
				table.insert(rows, {
					Cells = {
						type = scope:textLabel {
							Size = scope:Computed(function(use)
								return UDim2.new(1, 0, 0, 50 * (use(props.scale) or 1))
							end),
							Text = "else",
							BackgroundTransparency = 1,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextScaled = true,
							MaxTextSize = 25,
						},
						settings = actionTable(scope, {
							scale = props.scale,
							conditionAction = props.activation.falsyAction,
							onTypeChange = function(newType)
								ConfigurationEditor.updateConditionalActivation.updateFalsyActionType(
									props.selectedFunction,
									props.key,
									newType
								)
							end,
							onPatternChange = function(newPattern)
								ConfigurationEditor.updateConditionalActivation.updateFalsyActionPattern(
									props.selectedFunction,
									props.key,
									newPattern
								)
							end,
						}),
					},
				})
				return rows
			end),
		}),
	}
end
