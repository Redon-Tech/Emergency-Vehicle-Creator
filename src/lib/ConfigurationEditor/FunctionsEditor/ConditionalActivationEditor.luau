-- Redon Tech Emergency Vehicle Creator, MIT License
local log = require("../../../log")
local types = require("../../../types")
local Fusion = require("../../../../Packages/fusion")
local UIState = require("../../UIState")

export type KeybindBooleanExpressionState = {
	type: Fusion.Value<"Keybind">,
	keybinds: Fusion.Value<{ Fusion.Value<Enum.KeyCode> }>,
}
export type OverrideBooleanExpressionState = {
	type: Fusion.Value<"Override">,
	mode: Fusion.Value<types.BaseOverrideActivationModes>,
}
export type FunctionBooleanExpressionState = {
	type: Fusion.Value<"Function">,
	dependentFunction: Fusion.Value<string>,
	dependentPattern: Fusion.Value<number>,
}
export type SirenBooleanExpressionState = {
	type: Fusion.Value<"Siren">,
	siren: Fusion.Value<string>,
}
export type ClockTimeBooleanExpressionState = {
	type: Fusion.Value<"Clock Time">,
	time: Fusion.Value<number>,
}
export type AGEventBooleanExpressionState = {
	type: Fusion.Value<"AG-Event">,
	mode: Fusion.Value<types.AGEventActivationModes>,
	state: Fusion.Value<number>,
}

export type BooleanExpressionState =
	KeybindBooleanExpressionState
	| OverrideBooleanExpressionState
	| FunctionBooleanExpressionState
	| SirenBooleanExpressionState
	| ClockTimeBooleanExpressionState
	| AGEventBooleanExpressionState
export type ConditionState = {
	logicalOperator: Fusion.Value<"And" | "Or">,
	comparisonOperator: Fusion.Value<types.ComparisonOperator>,
	booleanExpression: Fusion.Value<BooleanExpressionState>,
}
export type ConditionActionState = {
	type: Fusion.Value<types.ConditionActionType>,
	functionName: Fusion.Value<string?>,
	pattern: Fusion.Value<number>,
}

export type ConditionalExpressionState = {
	conditions: Fusion.Value<{ ConditionState }>,
	action: Fusion.Value<ConditionActionState>,
}

export type ConditionalActivationState = {
	type: Fusion.Value<"Conditional">,
	mode: Fusion.Value<never>,
	conditionalExpressions: Fusion.Value<{ ConditionalExpressionState }>,
	falsyAction: Fusion.Value<ConditionActionState>,
}

local ConditionalActivationEditor = {}

local function booleanExpressionToState(
	scope: types.Scope,
	booleanExpression: types.BooleanExpression
): BooleanExpressionState
	if booleanExpression.type == "Keybind" then
		local keybinds = {}
		for _, keybind in booleanExpression.keybinds do
			table.insert(keybinds, scope:Value(keybind))
		end
		return {
			type = scope:Value<<"Keybind">>("Keybind"),
			keybinds = scope:Value(keybinds),
		}
	elseif booleanExpression.type == "Override" then
		return {
			type = scope:Value<<"Override">>("Override"),
			mode = scope:Value(booleanExpression.mode),
		}
	elseif booleanExpression.type == "Function" then
		return {
			type = scope:Value<<"Function">>("Function"),
			dependentFunction = scope:Value(booleanExpression.dependentFunction),
			dependentPattern = scope:Value(booleanExpression.dependentPattern),
		}
	elseif booleanExpression.type == "Siren" then
		return {
			type = scope:Value<<"Siren">>("Siren"),
			siren = scope:Value(booleanExpression.siren),
		}
	elseif booleanExpression.type == "Clock Time" then
		return {
			type = scope:Value<<"Clock Time">>("Clock Time"),
			time = scope:Value(booleanExpression.time),
		}
	elseif booleanExpression.type == "AG-Event" then
		return {
			type = scope:Value<<"AG-Event">>("AG-Event"),
			mode = scope:Value(booleanExpression.mode),
			state = scope:Value(booleanExpression.state),
		}
	end

	error("Unknown Boolean Expression type")
end

local function fromBooleanExpressionState(scope: types.Scope, state: BooleanExpressionState): types.BooleanExpression
	local typeValue = scope.peek(state.type)
	if typeValue == "Keybind" then
		local expression = state :: KeybindBooleanExpressionState
		local keybinds = {}
		for _, keybind in scope.peek(expression.keybinds) do
			table.insert(keybinds, scope.peek(keybind))
		end
		return {
			type = "Keybind",
			keybinds = keybinds,
		}
	elseif typeValue == "Override" then
		local expression = state :: OverrideBooleanExpressionState
		return {
			type = "Override",
			mode = scope.peek<<types.BaseOverrideActivationModes>>(expression.mode),
		}
	elseif typeValue == "Function" then
		local expression = state :: FunctionBooleanExpressionState
		return {
			type = "Function",
			dependentFunction = scope.peek(expression.dependentFunction),
			dependentPattern = scope.peek(expression.dependentPattern),
		}
	elseif typeValue == "Siren" then
		local expression = state :: SirenBooleanExpressionState
		return {
			type = "Siren",
			siren = scope.peek(expression.siren),
		}
	elseif typeValue == "Clock Time" then
		local expression = state :: ClockTimeBooleanExpressionState
		return {
			type = "Clock Time",
			time = scope.peek(expression.time),
		}
	elseif typeValue == "AG-Event" then
		local expression = state :: AGEventBooleanExpressionState
		return {
			type = "AG-Event",
			mode = scope.peek<<types.AGEventActivationModes>>(expression.mode),
			state = scope.peek(expression.state),
		}
	end

	error("Unknown Boolean Expression State type")
end

function ConditionalActivationEditor.toState(
	scope: types.Scope,
	activation: types.ConditionalActivation
): ConditionalActivationState
	local conditionalExpressionsState = {}
	for _, conditionalExpression in activation.conditionalExpressions do
		local conditionsState = {}
		for _, condition in conditionalExpression.conditions do
			table.insert(conditionsState, {
				logicalOperator = scope:Value(condition.logicalOperator),
				comparisonOperator = scope:Value(condition.comparisonOperator),
				booleanExpression = scope:Value(booleanExpressionToState(scope, condition.booleanExpression)),
			})
		end

		table.insert(conditionalExpressionsState, {
			conditions = scope:Value(conditionsState),
			action = scope:Value({
				type = scope:Value(conditionalExpression.action.type),
				pattern = scope:Value(conditionalExpression.action.pattern),
				functionName = scope:Value(conditionalExpression.action.functionName),
			}),
		})
	end

	return {
		type = scope:Value<<"Conditional">>("Conditional"),
		mode = scope:Value(nil),
		conditionalExpressions = scope:Value(conditionalExpressionsState),
		falsyAction = scope:Value({
			type = scope:Value(activation.falsyAction.type),
			pattern = scope:Value(activation.falsyAction.pattern),
			functionName = scope:Value(activation.falsyAction.functionName),
		}),
	}
end

function ConditionalActivationEditor.fromState(
	scope: types.Scope,
	state: ConditionalActivationState
): types.ConditionalActivation
	local conditionalExpressions = {}
	for _, conditionalExpressionState in scope.peek(state.conditionalExpressions) do
		local conditions = {}
		for _, conditionState in scope.peek(conditionalExpressionState.conditions) do
			table.insert(conditions, {
				logicalOperator = scope.peek<<"And" | "Or">>(conditionState.logicalOperator),
				comparisonOperator = scope.peek<<types.ComparisonOperator>>(conditionState.comparisonOperator),
				booleanExpression = fromBooleanExpressionState(scope, scope.peek(conditionState.booleanExpression)),
			})
		end

		local action = scope.peek(conditionalExpressionState.action)
		table.insert(conditionalExpressions, {
			conditions = conditions,
			action = {
				type = scope.peek<<types.StandardActivationModes | "Copy Function">>(action.type),
				pattern = scope.peek(action.pattern),
				functionName = scope.peek(action.functionName),
			},
		})
	end

	local action: ConditionActionState = scope.peek(state.falsyAction)
	return {
		type = "Conditional",
		mode = scope.peek(state.mode),
		conditionalExpressions = conditionalExpressions,
		falsyAction = {
			type = scope.peek<<types.StandardActivationModes | "Copy Function">>(action.type),
			pattern = scope.peek(action.pattern),
			functionName = scope.peek(action.functionName),
		},
	}
end

function ConditionalActivationEditor.createDefaultConditionalActivation(scope: types.Scope): ConditionalActivationState
	return {
		type = scope:Value<<"Conditional">>("Conditional"),
		mode = scope:Value(nil),
		conditionalExpressions = scope:Value({
			{
				conditions = scope:Value({
					{
						logicalOperator = scope:Value<<"And">>("And"),
						comparisonOperator = scope:Value<<"Is">>("Is"),
						booleanExpression = scope:Value({
							type = scope:Value<<"Override">>("Override"),
							mode = scope:Value<<"Park">>("Park"),
						}),
					},
				}),
				action = scope:Value({
					type = scope:Value<<"Set Pattern">>("Set Pattern"),
					pattern = scope:Value(1),
					functionName = scope:Value(nil),
				}),
			},
		}),
		falsyAction = scope:Value({
			type = scope:Value<<"Set Pattern">>("Set Pattern"),
			pattern = scope:Value(0),
			functionName = scope:Value(nil),
		}),
	}
end

function ConditionalActivationEditor.createActions(getContext: (
	functionIndex: number,
	activationIndex: number
) -> (types.Scope, ConditionalActivationState))
	local actions = {}

	-- Conditional Activation Actions
	function actions.addConditionalExpression(functionIndex: number, activationIndex: number)
		local scope, state = getContext(functionIndex, activationIndex)
		local conditionalExpressions = scope.peek(state.conditionalExpressions)
		table.insert(conditionalExpressions, {
			conditions = scope:Value({
				{
					logicalOperator = scope:Value<<"And">>("And"),
					comparisonOperator = scope:Value<<"Is">>("Is"),
					booleanExpression = scope:Value({
						type = scope:Value<<"Override">>("Override"),
						mode = scope:Value<<"Park">>("Park"),
					}),
				},
			}),
			action = scope:Value({
				type = scope:Value<<"Set Pattern">>("Set Pattern"),
				pattern = scope:Value(1),
				functionName = scope:Value(nil),
			}),
		})
		state.conditionalExpressions:set(conditionalExpressions)
		UIState.unsavedChanges:set(true)
	end

	function actions.removeConditionalExpression(functionIndex: number, activationIndex: number, index: number)
		local scope, state = getContext(functionIndex, activationIndex)
		local conditionalExpressions = scope.peek(state.conditionalExpressions)
		table.remove(conditionalExpressions, index)
		state.conditionalExpressions:set(conditionalExpressions)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateFalsyActionType(
		functionIndex: number,
		activationIndex: number,
		newType: types.ConditionActionType
	)
		local scope, state = getContext(functionIndex, activationIndex)
		scope.peek(state.falsyAction).type:set(newType)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateFalsyActionFunctionName(
		functionIndex: number,
		activationIndex: number,
		newFunctionName: string?
	)
		local scope, state = getContext(functionIndex, activationIndex)
		scope.peek(state.falsyAction).functionName:set(newFunctionName)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateFalsyActionPattern(functionIndex: number, activationIndex: number, newPattern: number)
		local scope, state = getContext(functionIndex, activationIndex)
		scope.peek(state.falsyAction).pattern:set(newPattern)
		UIState.unsavedChanges:set(true)
	end

	-- Conditional Expression Actions
	local function getConditionalExpressionState(
		functionIndex: number,
		activationIndex: number,
		index: number
	): ConditionalExpressionState
		local scope, state = getContext(functionIndex, activationIndex)
		local conditionalExpressions = scope.peek(state.conditionalExpressions)
		local conditionalExpressionState = conditionalExpressions[index]
		if conditionalExpressionState then
			return conditionalExpressionState
		else
			error("Conditional Expression State not found at index " .. index)
		end
	end

	function actions.addCondition(functionIndex: number, activationIndex: number, conditionalExpressionIndex: number)
		local scope = getContext(functionIndex, activationIndex)
		local conditionalExpression =
			getConditionalExpressionState(functionIndex, activationIndex, conditionalExpressionIndex)
		local conditions = scope.peek(conditionalExpression.conditions)
		table.insert(conditions, {
			logicalOperator = scope:Value<<"And">>("And"),
			comparisonOperator = scope:Value<<"Is">>("Is"),
			booleanExpression = scope:Value({
				type = scope:Value<<"Override">>("Override"),
				mode = scope:Value<<"Park">>("Park"),
			}),
		})
		conditionalExpression.conditions:set(conditions)
		UIState.unsavedChanges:set(true)
	end

	function actions.removeCondition(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionalExpression =
			getConditionalExpressionState(functionIndex, activationIndex, conditionalExpressionIndex)
		local conditions = scope.peek(conditionalExpression.conditions)
		table.remove(conditions, conditionIndex)
		conditionalExpression.conditions:set(conditions)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateConditionalExpressionActionType(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		newType: types.ConditionActionType
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionalExpression =
			getConditionalExpressionState(functionIndex, activationIndex, conditionalExpressionIndex)
		scope.peek(conditionalExpression.action).type:set(newType)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateConditionalExpressionActionFunctionName(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		newFunctionName: string
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionalExpression =
			getConditionalExpressionState(functionIndex, activationIndex, conditionalExpressionIndex)
		scope.peek(conditionalExpression.action).functionName:set(newFunctionName)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateConditionalExpressionActionPattern(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		newPattern: number
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionalExpression =
			getConditionalExpressionState(functionIndex, activationIndex, conditionalExpressionIndex)
		scope.peek(conditionalExpression.action).pattern:set(newPattern)
		UIState.unsavedChanges:set(true)
	end

	-- Condition Actions
	local function getConditionState(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number
	): ConditionState
		local scope = getContext(functionIndex, activationIndex)
		local conditionalExpression =
			getConditionalExpressionState(functionIndex, activationIndex, conditionalExpressionIndex)
		local conditions = scope.peek(conditionalExpression.conditions)
		local conditionState = conditions[conditionIndex]
		if conditionState then
			return conditionState
		else
			error("Condition State not found at index " .. conditionIndex)
		end
	end

	function actions.updateConditionLogicalOperator(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		newLogicalOperator: "And" | "Or"
	)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		conditionState.logicalOperator:set(newLogicalOperator)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateConditionComparisonOperator(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		newComparisonOperator: types.ComparisonOperator
	)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		conditionState.comparisonOperator:set(newComparisonOperator)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateConditionBooleanExpressionType(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		newType: types.BooleanExpressionType
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		local currentBooleanExpressionState = scope.peek(conditionState.booleanExpression)
		if scope.peek(currentBooleanExpressionState.type) == newType then
			log.debug("Boolean Expression type is already " .. newType)
			return
		end

		local newBooleanExpressionState: BooleanExpressionState
		if newType == "Keybind" then
			newBooleanExpressionState = {
				type = scope:Value<<"Keybind">>("Keybind"),
				keybinds = scope:Value({ scope:Value(Enum.KeyCode.None), scope:Value(Enum.KeyCode.None) }),
			}
		elseif newType == "Override" then
			newBooleanExpressionState = {
				type = scope:Value<<"Override">>("Override"),
				mode = scope:Value<<"Park">>("Park"),
			}
		elseif newType == "Function" then
			newBooleanExpressionState = {
				type = scope:Value<<"Function">>("Function"),
				dependentFunction = scope:Value(""),
				dependentPattern = scope:Value(0),
			}
		elseif newType == "Siren" then
			newBooleanExpressionState = {
				type = scope:Value<<"Siren">>("Siren"),
				siren = scope:Value(""),
			}
		elseif newType == "Clock Time" then
			newBooleanExpressionState = {
				type = scope:Value<<"Clock Time">>("Clock Time"),
				time = scope:Value(0),
			}
		elseif newType == "AG-Event" then
			newBooleanExpressionState = {
				type = scope:Value<<"AG-Event">>("AG-Event"),
				mode = scope:Value<<"Stages">>("Stages"),
				state = scope:Value(0),
			}
		else
			error("Unknown Boolean Expression type: " .. newType)
		end

		conditionState.booleanExpression:set(newBooleanExpressionState)
		UIState.unsavedChanges:set(true)
	end

	--[[
		Keybind Boolean Expression Actions
	]]

	function actions.updateKeybindBooleanExpressionKeybind(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		keybindIndex: number,
		newKeybind: Enum.KeyCode
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		local booleanExpressionState = scope.peek(conditionState.booleanExpression)
		if scope.peek(booleanExpressionState.type) ~= "Keybind" then
			error("Boolean Expression State is not of type Keybind")
		end
		local keybinds = scope.peek((booleanExpressionState :: KeybindBooleanExpressionState).keybinds)
		keybinds[keybindIndex]:set(newKeybind)
		UIState.unsavedChanges:set(true)
	end

	--[[
		Override Boolean Expression Actions
	]]

	function actions.updateOverrideBooleanExpressionMode(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		newMode: types.BaseOverrideActivationModes
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		local booleanExpressionState = scope.peek(conditionState.booleanExpression)
		if scope.peek(booleanExpressionState.type) ~= "Override" then
			error("Boolean Expression State is not of type Override")
		end
		(booleanExpressionState :: OverrideBooleanExpressionState).mode:set(newMode)
		UIState.unsavedChanges:set(true)
	end

	--[[
		Function Boolean Expression Actions
	]]

	function actions.updateFunctionBooleanExpressionDependentFunction(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		newDependentFunction: string
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		local booleanExpressionState = scope.peek(conditionState.booleanExpression)
		if scope.peek(booleanExpressionState.type) ~= "Function" then
			error("Boolean Expression State is not of type Function")
		end
		(booleanExpressionState :: FunctionBooleanExpressionState).dependentFunction:set(newDependentFunction)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateFunctionBooleanExpressionDependentPattern(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		newDependentPattern: number
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		local booleanExpressionState = scope.peek(conditionState.booleanExpression)
		if scope.peek(booleanExpressionState.type) ~= "Function" then
			error("Boolean Expression State is not of type Function")
		end
		(booleanExpressionState :: FunctionBooleanExpressionState).dependentPattern:set(newDependentPattern)
		UIState.unsavedChanges:set(true)
	end

	--[[
		Siren Boolean Expression Actions
	]]

	function actions.updateSirenBooleanExpressionSiren(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		newSiren: string
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		local booleanExpressionState = scope.peek(conditionState.booleanExpression)
		if scope.peek(booleanExpressionState.type) ~= "Siren" then
			error("Boolean Expression State is not of type Siren")
		end
		(booleanExpressionState :: SirenBooleanExpressionState).siren:set(newSiren)
		UIState.unsavedChanges:set(true)
	end

	--[[
		Clock Time Boolean Expression Actions
	]]

	function actions.updateClockTimeBooleanExpressionTime(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		newTime: number
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		local booleanExpressionState = scope.peek(conditionState.booleanExpression)
		if scope.peek(booleanExpressionState.type) ~= "Clock Time" then
			error("Boolean Expression State is not of type Clock Time")
		end
		(booleanExpressionState :: ClockTimeBooleanExpressionState).time:set(newTime)
		UIState.unsavedChanges:set(true)
	end

	--[[
		AG-Event Boolean Expression Actions
	]]

	function actions.updateAGEventBooleanExpressionMode(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		newMode: types.AGEventActivationModes
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		local booleanExpressionState = scope.peek(conditionState.booleanExpression)
		if scope.peek(booleanExpressionState.type) ~= "AG-Event" then
			error("Boolean Expression State is not of type AG-Event")
		end
		(booleanExpressionState :: AGEventBooleanExpressionState).mode:set(newMode)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateAGEventBooleanExpressionState(
		functionIndex: number,
		activationIndex: number,
		conditionalExpressionIndex: number,
		conditionIndex: number,
		newState: number
	)
		local scope = getContext(functionIndex, activationIndex)
		local conditionState =
			getConditionState(functionIndex, activationIndex, conditionalExpressionIndex, conditionIndex)
		local booleanExpressionState = scope.peek(conditionState.booleanExpression)
		if scope.peek(booleanExpressionState.type) ~= "AG-Event" then
			error("Boolean Expression State is not of type AG-Event")
		end
		(booleanExpressionState :: AGEventBooleanExpressionState).state:set(newState)
		UIState.unsavedChanges:set(true)
	end

	return actions
end

return ConditionalActivationEditor
