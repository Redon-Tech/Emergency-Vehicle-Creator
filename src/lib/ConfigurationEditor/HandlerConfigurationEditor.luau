-- Redon Tech Emergency Vehicle Creator, MIT License
local log = require("../../log")
local types = require("../../types")
local FunctionsEditor = require("./FunctionsEditor")
local FadersEditor = require("./FunctionsEditor/FadersEditor")
local RotatorsEditor = require("./FunctionsEditor/RotatorsEditor")
local UIState = require("../UIState")
local Fusion = require("../../../Packages/fusion")

export type ColorState = {
	name: Fusion.Value<string>,
	partColor: Fusion.Value<Color3>,
	lightColor: Fusion.Value<Color3>,
	lightoColor: Fusion.Value<Color3>,
	emissiveColor: Fusion.Value<Color3>,
}

export type LightGroupState = {
	name: Fusion.Value<string>,
	lights: Fusion.Value<{ string }>,
}

export type HandlerConfigurationState = {
	beepSound: Fusion.Value<string>,
	sirensConfig: {
		killOnExit: Fusion.Value<boolean>,
		killKeybind: Fusion.Value<Enum.KeyCode>,
	},
	colors: Fusion.Value<{ ColorState }>,
	lightConfiguration: {
		shouldChangeNeons: Fusion.Value<boolean>,
		shouldChangeLights: Fusion.Value<boolean>,
		shouldChangeLightos: Fusion.Value<boolean>,
		shouldChangeEmissives: Fusion.Value<boolean>,
		shouldChangeParticleEmitters: Fusion.Value<boolean>,
		partTransparency: Fusion.Value<number>,
	},
	lightGroups: Fusion.Value<{ LightGroupState }>,
	lightFlashSettings: Fusion.Value<types.lightFlashSettings?>,
}

export type LightSettingConfigurationKeys =
	"shouldChangeNeons"
	| "shouldChangeLights"
	| "shouldChangeLightos"
	| "shouldChangeEmissives"
	| "shouldChangeParticleEmitters"
	| "partTransparency"

local HandlerConfigurationEditor = {}

function HandlerConfigurationEditor.toState(
	scope: types.Scope,
	configuration: types.handlerConfiguration
): HandlerConfigurationState
	log.debug("HandlerConfigurationEditor.toState called with configuration", configuration)
	HandlerConfigurationEditor.version = configuration.version

	local colors = {}
	for _, color in ipairs(configuration.colors) do
		table.insert(colors, {
			name = scope:Value(color.name),
			partColor = scope:Value(color.partColor),
			lightColor = scope:Value(color.lightColor),
			lightoColor = scope:Value(color.lightoColor),
			emissiveColor = scope:Value(color.emissiveColor),
		})
	end

	local lightGroups = {}
	for _, group in ipairs(configuration.lightGroups) do
		table.insert(lightGroups, {
			name = scope:Value(group.name),
			lights = scope:Value(group.lights),
		})
	end

	return {
		colors = scope:Value(colors),
		beepSound = scope:Value(configuration.beepSound),
		sirensConfig = {
			killOnExit = scope:Value(configuration.sirensConfig.killOnExit),
			killKeybind = scope:Value(configuration.sirensConfig.killKeybind),
		},
		lightConfiguration = {
			shouldChangeNeons = scope:Value(configuration.lightConfiguration.shouldChangeNeons),
			shouldChangeLights = scope:Value(configuration.lightConfiguration.shouldChangeLights),
			shouldChangeLightos = scope:Value(configuration.lightConfiguration.shouldChangeLightos),
			shouldChangeEmissives = scope:Value(configuration.lightConfiguration.shouldChangeEmissives),
			shouldChangeParticleEmitters = scope:Value(configuration.lightConfiguration.shouldChangeParticleEmitters),
			partTransparency = scope:Value(configuration.lightConfiguration.partTransparency),
		},
		lightGroups = scope:Value(lightGroups),
		lightFlashSettings = scope:Value(configuration.lightFlashSettings),
	}
end

function HandlerConfigurationEditor.toConfiguration(
	scope: types.Scope,
	state: HandlerConfigurationState
): types.handlerConfiguration
	log.debug("HandlerConfigurationEditor.toConfiguration called with state", state)
	local colors = {}
	for _, colorState in ipairs(scope.peek(state.colors)) do
		table.insert(colors, {
			name = scope.peek(colorState.name),
			partColor = scope.peek(colorState.partColor),
			lightColor = scope.peek(colorState.lightColor),
			lightoColor = scope.peek(colorState.lightoColor),
			emissiveColor = scope.peek(colorState.emissiveColor),
		})
	end

	local lightGroups = {}
	for _, groupState in ipairs(scope.peek(state.lightGroups)) do
		table.insert(lightGroups, {
			name = scope.peek(groupState.name),
			lights = table.clone(scope.peek(groupState.lights)),
		})
	end

	return {
		version = HandlerConfigurationEditor.version,
		beepSound = scope.peek(state.beepSound),
		sirensConfig = {
			killOnExit = scope.peek(state.sirensConfig.killOnExit),
			killKeybind = scope.peek(state.sirensConfig.killKeybind),
		},
		colors = colors,
		lightConfiguration = {
			shouldChangeNeons = scope.peek(state.lightConfiguration.shouldChangeNeons),
			shouldChangeLights = scope.peek(state.lightConfiguration.shouldChangeLights),
			shouldChangeLightos = scope.peek(state.lightConfiguration.shouldChangeLightos),
			shouldChangeEmissives = scope.peek(state.lightConfiguration.shouldChangeEmissives),
			shouldChangeParticleEmitters = scope.peek(state.lightConfiguration.shouldChangeParticleEmitters),
			partTransparency = scope.peek(state.lightConfiguration.partTransparency),
		},
		lightGroups = lightGroups,
		lightFlashSettings = scope.peek(state.lightFlashSettings),
	}
end

function HandlerConfigurationEditor.removeColorReferences(
	scope: types.Scope,
	functions: FunctionsEditor.FunctionsState,
	removedId: number
)
	local function remap(color: number): number
		return if color == removedId then 0 elseif color > removedId then color - 1 else color
	end
	for _, func in scope.peek(functions) do
		for _, pattern in scope.peek(func.patterns) do
			for _, section in scope.peek(pattern.flashers) do
				for _, column in scope.peek(section.columns) do
					local rows = table.clone(scope.peek(column.rows))
					for row, color in rows do
						rows[row] = remap(color)
					end
					column.rows:set(rows)
					UIState.unsavedChanges:set(true)
				end
			end
			for _, section in scope.peek(pattern.faders) do
				for _, step in scope.peek(section.data) do
					if scope.peek(step.type) ~= "Wait" then
						local color = (step :: FadersEditor.SimpleFaderState).color
						color:set(remap(scope.peek(color)))
						UIState.unsavedChanges:set(true)
					end
				end
			end
			for _, section in scope.peek(pattern.rotators) do
				for _, step in scope.peek(section.data) do
					if scope.peek(step.type) ~= "Wait" then
						local color = (step :: RotatorsEditor.AngleRotatorState).color
						color:set(remap(scope.peek(color)))
						UIState.unsavedChanges:set(true)
					end
				end
			end
		end
	end
end

function HandlerConfigurationEditor.createActions(
	getContext: (
	) -> (types.Scope, HandlerConfigurationState, FunctionsEditor.FunctionsState)
)
	local actions = {}

	--[[
		Colors
	]]

	function actions.addColor(color: types.color)
		local scope, state = getContext()

		local colors = scope.peek(state.colors)
		table.insert(colors, {
			name = scope:Value(color.name),
			partColor = scope:Value(color.partColor),
			lightColor = scope:Value(color.lightColor),
			lightoColor = scope:Value(color.lightoColor),
			emissiveColor = scope:Value(color.emissiveColor),
		})
		state.colors:set(colors)
		UIState.unsavedChanges:set(true)
	end

	function actions.removeColor(index: number)
		local scope, state, functions = getContext()
		local colors = scope.peek(state.colors)
		if colors[index] == nil then
			return
		end
		HandlerConfigurationEditor.removeColorReferences(scope, functions, index)
		table.remove(colors, index)
		state.colors:set(colors)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateColor(
		index: number,
		colorType: "partColor" | "lightColor" | "lightoColor" | "emissiveColor",
		value: Color3
	)
		local scope, state = getContext()

		local colors = scope.peek(state.colors)
		local colorState = colors[index]
		if colorState then
			colorState[colorType]:set(value)
			UIState.unsavedChanges:set(true)
		end
	end

	function actions.updateColorName(index: number, name: string)
		local scope, state = getContext()

		local colors = scope.peek(state.colors)
		local colorState = colors[index]
		if colorState then
			colorState.name:set(name)
			UIState.unsavedChanges:set(true)
		end
	end

	--[[
		Configuration
	]]

	function actions.getConfiguration(key: LightSettingConfigurationKeys): unknown
		local scope, state = getContext()
		return scope.peek(state.lightConfiguration[key])
	end

	function actions.updateConfiguration(key: LightSettingConfigurationKeys, value: unknown)
		local _, state = getContext()

		state.lightConfiguration[key]:set(value)
		UIState.unsavedChanges:set(true)
	end

	function actions.setGlobalLightFlashSetting(lightName: string?, setting: types.lightFlashSetting?)
		local scope, state = getContext()

		local previousSettings = scope.peek(state.lightFlashSettings)
		state.lightFlashSettings:set(FunctionsEditor.withLightFlashSetting(previousSettings, lightName, setting))
		UIState.unsavedChanges:set(true)
	end

	function actions.setBeepSound(value: string)
		local _, state = getContext()
		state.beepSound:set(value)
		UIState.unsavedChanges:set(true)
	end

	function actions.setSirenKillOnExit(value: boolean)
		local _, state = getContext()
		state.sirensConfig.killOnExit:set(value)
		UIState.unsavedChanges:set(true)
	end

	function actions.setSirenKillKeybind(value: Enum.KeyCode)
		local _, state = getContext()
		state.sirensConfig.killKeybind:set(value)
		UIState.unsavedChanges:set(true)
	end

	--[[
		Light Groups
	]]

	function actions.addLightGroup(group: { name: string, lights: { string } })
		local scope, state = getContext()

		local lightGroups = scope.peek(state.lightGroups)
		table.insert(lightGroups, {
			name = scope:Value(group.name),
			lights = scope:Value(group.lights),
		})
		state.lightGroups:set(lightGroups)
		UIState.unsavedChanges:set(true)
	end

	function actions.removeLightGroup(index: number)
		local scope, state = getContext()

		local lightGroups = scope.peek(state.lightGroups)
		table.remove(lightGroups, index)
		state.lightGroups:set(lightGroups)
		UIState.unsavedChanges:set(true)
	end

	function actions.setLightGroupLights(groupIndex: number, lights: { string })
		local scope, state = getContext()

		local lightGroups = scope.peek(state.lightGroups)
		local groupState = lightGroups[groupIndex]
		if groupState then
			groupState.lights:set(lights)
			UIState.unsavedChanges:set(true)
		end
	end

	function actions.updateLightGroupName(groupIndex: number, name: string)
		local scope, state = getContext()

		local lightGroups = scope.peek(state.lightGroups)
		local groupState = lightGroups[groupIndex]
		if groupState then
			groupState.name:set(name)
			UIState.unsavedChanges:set(true)
		end
	end

	return actions
end

return HandlerConfigurationEditor
