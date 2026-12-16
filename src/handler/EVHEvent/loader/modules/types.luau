--!strict

local ConfigurationTypes = require("./configurationTypes")

export type vehicle = {
	configuration: chassisConfiguration,
	lights: lights,
	activePatterns: { [number]: pattern? },
	lightConnectedGroups: { [string]: { string } }, -- light: { group }
	connections: { RBXScriptConnection },
	uuid: string,
}

export type lightState = {
	isLightGroup: boolean,
	runningFunction: number?,
	possibleFunctions: { number },
	parts: { BasePart },
	currentState: number,
	returnToZero: boolean?,
}

export type lights = { [string]: lightState }

export type color = ConfigurationTypes.color
export type lightFlashSetting = ConfigurationTypes.lightFlashSetting
export type lightFlashSettings = ConfigurationTypes.lightFlashSettings
export type configuration = ConfigurationTypes.handlerConfiguration

-- The handler initializes ELS separately from siren playback.
export type chassisConfiguration = configuration & {
	functions: { elsFunction },
}

export type elsColor = ConfigurationTypes.elsColor
export type flasherSection = ConfigurationTypes.flasherSection & { currentRow: number? }
export type FaderTiming = { timeStart: number, timeEnd: number }
export type faderData =
	(ConfigurationTypes.simpleFaderData & FaderTiming)
	| (ConfigurationTypes.advancedFaderData & FaderTiming)
	| (ConfigurationTypes.waitFaderData & FaderTiming)
export type faderSection = ConfigurationTypes.faderSectionData<faderData> & {
	currentTween: number?,
	currentValue: number?,
	totalTime: number,
}
export type rotatorSection = ConfigurationTypes.rotatorSection & {
	currentAngle: number?,
	currentPercentage: number?,
	currentValue: number?,
	previousGoal: number?,
	currentLightState: number?,
}
export type pattern = ConfigurationTypes.patternData<flasherSection, faderSection, rotatorSection> & {
	vehicle: Instance,
	functionId: number,
	patternTime: number,
	patternId: number,
}
export type selectedPattern = { functionId: number, patternId: number, pattern: pattern }
export type activation = ConfigurationTypes.activation
export type elsFunction = ConfigurationTypes.functionData<pattern>
export type modifier = ConfigurationTypes.modifier
export type siren =
	(ConfigurationTypes.sirenHold & { enabled: boolean? })
	| (ConfigurationTypes.sirenModifier & { enabled: boolean? })

return {}
