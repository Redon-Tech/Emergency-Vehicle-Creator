-- Redon Tech Emergency Vehicle Creator, MIT License

local configurationTypes = require("../modules/configurationTypes")

export type ConditionalActivationWithFunctionName = configurationTypes.ConditionalActivation & { functionName: string }
type ExpressionState<T, V> = { [T]: { state: V, conditionals: { number } } }
local ConditionalHandler = {
	car = nil :: Instance?,
	conditionals = {} :: { ConditionalActivationWithFunctionName },
	-- For state watching
	keybindExpressions = {} :: ExpressionState<Enum.KeyCode, boolean>,
	overrideExpressions = {} :: ExpressionState<configurationTypes.BaseOverrideActivationModes, boolean>,
	functionExpressions = {} :: ExpressionState<string, number>,
	sirenExpressions = {} :: ExpressionState<string, boolean>,
	clockTimeExpressions = {} :: ExpressionState<number, boolean>,
	agEventExpressions = {} :: ExpressionState<configurationTypes.AGEventActivationModes, number>,
}

local function getExpressionState<T, V>(
	expressions: ExpressionState<T, V>,
	expression: T,
	defaultState: V
): { state: V, conditionals: { number } }
	if not expressions[expression] then
		expressions[expression] = { state = defaultState, conditionals = {} }
	end

	return expressions[expression]
end

local function registerCondition(activationIndex: number, condition: configurationTypes.Condition)
	if condition.booleanExpression.type == "Keybind" then
		for _, keybind in condition.booleanExpression.keybinds do
			if keybind == Enum.KeyCode.None then
				continue
			end
			local expressionState = getExpressionState(ConditionalHandler.keybindExpressions, keybind, false)
			table.insert(expressionState.conditionals, activationIndex)
		end
	elseif condition.booleanExpression.type == "Override" then
		local expressionState =
			getExpressionState(ConditionalHandler.overrideExpressions, condition.booleanExpression.mode, false)
		table.insert(expressionState.conditionals, activationIndex)
	elseif condition.booleanExpression.type == "Function" then
		local expressionState =
			getExpressionState(ConditionalHandler.functionExpressions, condition.booleanExpression.dependentFunction, 0)
		table.insert(expressionState.conditionals, activationIndex)
	elseif condition.booleanExpression.type == "Siren" then
		local expressionState =
			getExpressionState(ConditionalHandler.sirenExpressions, condition.booleanExpression.siren, false)
		table.insert(expressionState.conditionals, activationIndex)
	elseif condition.booleanExpression.type == "Clock Time" then
		local expressionState =
			getExpressionState(ConditionalHandler.clockTimeExpressions, condition.booleanExpression.time, false)
		table.insert(expressionState.conditionals, activationIndex)
	elseif condition.booleanExpression.type == "AG-Event" then
		local expressionState =
			getExpressionState(ConditionalHandler.agEventExpressions, condition.booleanExpression.mode, 0)
		table.insert(expressionState.conditionals, activationIndex)
	end
end

local function evaluateConditionalsFromIndexs(conditionalIndexes: { number })
	for _, conditionalIndex in conditionalIndexes do
		local conditional = ConditionalHandler.conditionals[conditionalIndex]
		if conditional then
			ConditionalHandler.evaluateCondtional(ConditionalHandler.conditionals[conditionalIndex])
		end
	end
end

function ConditionalHandler.init(car, conditionals: { ConditionalActivationWithFunctionName })
	ConditionalHandler.car = car
	for _, activation in conditionals do
		table.insert(ConditionalHandler.conditionals, activation)

		for _, conditionExpression in activation.conditionalExpressions do
			for _, condition in conditionExpression.conditions do
				registerCondition(#ConditionalHandler.conditionals, condition)
			end
			if
				conditionExpression.action.type == "Copy Function"
				and conditionExpression.action.functionName ~= nil
			then
				local expressionState = getExpressionState(
					ConditionalHandler.functionExpressions,
					conditionExpression.action.functionName,
					0
				)
				table.insert(expressionState.conditionals, #ConditionalHandler.conditionals)
			end
		end
	end

	if next(ConditionalHandler.clockTimeExpressions) then
		local Lighting = game:GetService("Lighting")
		Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
			local clockTime = Lighting.ClockTime
			for time, expressionState in ConditionalHandler.clockTimeExpressions do
				if expressionState.state ~= clockTime then
					expressionState.state = clockTime
					evaluateConditionalsFromIndexs(expressionState.conditionals)
				end
			end
		end)
	end
end

function ConditionalHandler.onInput(keybind: Enum.KeyCode)
	local expressionState = ConditionalHandler.keybindExpressions[keybind]
	if expressionState then
		expressionState.state = not expressionState.state
		evaluateConditionalsFromIndexs(expressionState.conditionals)
	end
end

function ConditionalHandler.onOverrideChange(mode: configurationTypes.BaseOverrideActivationModes, state: boolean)
	local expressionState = ConditionalHandler.overrideExpressions[mode]
	if expressionState and expressionState.state ~= state then
		expressionState.state = state
		evaluateConditionalsFromIndexs(expressionState.conditionals)
	end
end

function ConditionalHandler.onFunctionChange(functionName: string, state: number)
	local expressionState = ConditionalHandler.functionExpressions[functionName]
	if expressionState and expressionState.state ~= state then
		expressionState.state = state
		evaluateConditionalsFromIndexs(expressionState.conditionals)
	end
end

function ConditionalHandler.onSirenChange(sirenName: string, state: boolean)
	local expressionState = ConditionalHandler.sirenExpressions[sirenName]
	if expressionState and expressionState.state ~= state then
		expressionState.state = state
		evaluateConditionalsFromIndexs(expressionState.conditionals)
	end
end

function ConditionalHandler.onAGEventChange(mode: configurationTypes.AGEventActivationModes, state: number)
	local expressionState = ConditionalHandler.agEventExpressions[mode]
	if expressionState and expressionState.state ~= state then
		expressionState.state = state
		evaluateConditionalsFromIndexs(expressionState.conditionals)
	end
end

local function evaluateComparisonOperator(
	comparisonOperator: configurationTypes.ComparisonOperator,
	leftValue: any,
	rightValue: any
): boolean
	if comparisonOperator == "Is" then
		return leftValue == rightValue
	elseif comparisonOperator == "Is Not" then
		return leftValue ~= rightValue
	elseif
		typeof(leftValue) == "number"
		and typeof(rightValue) == "number"
		and comparisonOperator == "Greater Than"
	then
		return leftValue > rightValue
	elseif typeof(leftValue) == "number" and typeof(rightValue) == "number" and comparisonOperator == "Less Than" then
		return leftValue < rightValue
	end
	return false
end

local function evaluateConditionsImpl(conditions: { configurationTypes.Condition }, currentCondition: number): boolean
	local condition = conditions[currentCondition]
	if condition == nil then
		return true
	end

	local booleanExpression = condition.booleanExpression
	local state = false
	if booleanExpression.type == "Keybind" then
		for _, keybind in booleanExpression.keybinds do
			if keybind == Enum.KeyCode.None then
				continue
			end
			local expressionState = ConditionalHandler.keybindExpressions[keybind].state
			if expressionState == true then
				state = evaluateComparisonOperator(condition.comparisonOperator, expressionState, true)
				break
			end
		end
	elseif booleanExpression.type == "Override" then
		local expressionState = ConditionalHandler.overrideExpressions[booleanExpression.mode].state
		state = evaluateComparisonOperator(condition.comparisonOperator, expressionState, true)
	elseif booleanExpression.type == "Function" then
		local expressionState = ConditionalHandler.functionExpressions[booleanExpression.dependentFunction].state
		state = evaluateComparisonOperator(
			condition.comparisonOperator,
			expressionState,
			booleanExpression.dependentPattern
		)
	elseif booleanExpression.type == "Siren" then
		local expressionState = ConditionalHandler.sirenExpressions[booleanExpression.siren].state
		state = evaluateComparisonOperator(condition.comparisonOperator, expressionState, true)
	elseif booleanExpression.type == "Clock Time" then
		local expressionState = ConditionalHandler.clockTimeExpressions[booleanExpression.time].state
		state = evaluateComparisonOperator(condition.comparisonOperator, expressionState, booleanExpression.time)
	elseif booleanExpression.type == "AG-Event" then
		local expressionState = ConditionalHandler.agEventExpressions[booleanExpression.mode].state
		state = evaluateComparisonOperator(condition.comparisonOperator, expressionState, booleanExpression.state)
	end

	local nextCondition = conditions[currentCondition + 1]
	if nextCondition ~= nil then
		if nextCondition.logicalOperator == "And" then
			return state and evaluateConditionsImpl(conditions, currentCondition + 1)
		else
			return state or evaluateConditionsImpl(conditions, currentCondition + 1)
		end
	end

	return state
end

function ConditionalHandler.evaluateConditions(conditions: { configurationTypes.Condition }): boolean
	return evaluateConditionsImpl(conditions, 1)
end

function ConditionalHandler.evaluateCondtional(conditional: ConditionalActivationWithFunctionName)
	local conditionalExpressions = conditional.conditionalExpressions
	if #conditionalExpressions == 0 then
		return
	end

	for _, conditionalExpression in conditionalExpressions do
		if ConditionalHandler.evaluateConditions(conditionalExpression.conditions) then
			ConditionalHandler.executeAction(conditional, conditionalExpression.action)
			return
		end
	end

	ConditionalHandler.executeAction(conditional, conditional.falsyAction)
end

function ConditionalHandler.executeAction(
	conditional: ConditionalActivationWithFunctionName,
	action: configurationTypes.ConditionAction
)
	if ConditionalHandler.car == nil then
		return
	end

	if action.type == "Cycle" then
		local currentValue = ConditionalHandler.car:GetAttribute(conditional.functionName)
		if currentValue == nil or typeof(currentValue) ~= "number" then
			return
		end
		ConditionalHandler.car:SetAttribute(conditional.functionName, currentValue + 1)
	elseif action.type == "Set Pattern" then
		ConditionalHandler.car:SetAttribute(conditional.functionName, action.pattern)
	elseif action.type == "Copy Function" and action.functionName ~= nil then
		local sourceValue = ConditionalHandler.car:GetAttribute(action.functionName)
		if sourceValue == nil then
			return
		end
		ConditionalHandler.car:SetAttribute(conditional.functionName, sourceValue)
	end
end

return ConditionalHandler
