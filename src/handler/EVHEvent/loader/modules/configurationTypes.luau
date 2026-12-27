--!strict
-- Redon Tech Emergency Vehicle Creator, MIT License

export type color = {
	name: string,
	partColor: Color3,
	lightColor: Color3,
	lightoColor: Color3,
	emissiveColor: Color3,
}

export type lightGroup = { name: string, lights: { string } }

export type lightFlashSetting = {
	fadeIn: number,
	fadeOut: number,
	onOutput: number,
	offOutput: number,
}

export type lightFlashSettings = {
	default: lightFlashSetting?,
	lights: { [string]: lightFlashSetting? },
}

export type handlerConfiguration = {
	version: number,
	colors: { color },
	lightConfiguration: {
		shouldChangeNeons: boolean,
		shouldChangeLights: boolean,
		shouldChangeLightos: boolean,
		shouldChangeEmissives: boolean,
		shouldChangeParticleEmitters: boolean,
		partTransparency: number,
	},
	lightGroups: { lightGroup },
	lightFlashSettings: lightFlashSettings?,
	beepSound: string,
	sirensConfig: {
		killOnExit: boolean,
		killKeybind: Enum.KeyCode,
	},
}

export type chassisConfiguration = {
	handlerConfiguration: handlerConfiguration,
	functions: { elsFunction },
	sirens: { siren },
}

export type elsColor = number

export type flasherColumn = {
	lightName: string,
	rows: { elsColor },
}

export type subPattern = {
	startRow: number,
	endRow: number,
	playCount: number,
}

export type flasherSection = {
	subPatterns: { subPattern }?,
	waitTime: number,
	rowCount: number,
	columns: { [number]: flasherColumn },
}

export type simpleFaderData = { type: "Simple", time: number, goal: number, color: elsColor }
export type advancedFaderData = {
	type: "Advanced",
	time: number,
	goal: number,
	color: elsColor,
	easingStyle: Enum.EasingStyle,
	easingDirection: Enum.EasingDirection,
}
export type waitFaderData = { type: "Wait", time: number }
export type faderData = simpleFaderData | advancedFaderData | waitFaderData

export type faderSectionData<Data> = {
	lightName: string,
	data: { Data },
}

export type faderSection = faderSectionData<faderData>

export type rotatorData =
	{
		type: "Angle",
		color: elsColor,
		velocity: number,
		angle: number,
	}
	| {
		type: "Infinite",
		color: elsColor,
		velocity: number,
	}
	| {
		type: "Wait",
		time: number,
	}

export type rotatorSection = {
	lightName: string,
	data: { rotatorData },
}

export type patternSettings = {
	flashersStop: boolean,
}

export type patternData<Flasher, Fader, Rotator> = {
	flashers: { Flasher },
	faders: { Fader },
	rotators: { Rotator },
	patternSettings: patternSettings,
	lightFlashSettings: lightFlashSettings?,
}

export type pattern = patternData<flasherSection, faderSection, rotatorSection>

export type StandardActivationModes = "Cycle" | "Set Pattern"
export type BaseOverrideActivationModes = "Park" | "Brake" | "Reverse" | "Left Signal" | "Right Signal" | "Headlights"
export type OverrideActivationModes = "Siren Override" | BaseOverrideActivationModes
export type AGEventActivationModes = "Stages" | "Traffic Advisor" | "Scene" | "Ally Left" | "Ally Right" | "Rear Scene"

export type BooleanExpressionType = "Keybind" | "Override" | "Function" | "Siren" | "Clock Time" | "AG-Event"
export type BooleanExpression =
	{
		type: "Keybind",
		keybinds: { Enum.KeyCode },
	}
	| {
		type: "Override",
		mode: BaseOverrideActivationModes,
	}
	| {
		type: "Function",
		dependentFunction: string,
		dependentPattern: number,
	}
	| {
		type: "Siren",
		siren: string,
	}
	| {
		type: "Clock Time",
		time: number,
	}
	| {
		type: "AG-Event",
		mode: AGEventActivationModes,
		state: number,
	}
export type ComparisonOperator = "Is" | "Is Not" | "Greater Than" | "Less Than"
export type Condition = {
	logicalOperator: "And" | "Or",
	comparisonOperator: ComparisonOperator,
	booleanExpression: BooleanExpression,
}
export type ConditionActionType = StandardActivationModes | "Copy Function"
export type ConditionAction = {
	type: ConditionActionType,
	functionName: string?,
	pattern: number,
}

export type ConditionalExpression = {
	conditions: { Condition },
	action: ConditionAction,
}

export type ConditionalActivation = {
	type: "Conditional",
	mode: never,
	conditionalExpressions: { ConditionalExpression },
	falsyAction: ConditionAction,
}

export type activation = {
	type: "Standard",
	mode: StandardActivationModes,
	pattern: number,
	keybinds: { Enum.KeyCode },
} | {
	type: "Default",
	pattern: number,
} | {
	type: "Override",
	mode: OverrideActivationModes,
	siren: string?,
	dependentFunction: string,
	dependentPattern: number,
} | ConditionalActivation | {
	type: "AG-Event",
	mode: AGEventActivationModes,
}

export type functionData<Pattern> = {
	weight: number,
	name: string,
	activations: { activation },
	patterns: { Pattern },
}

export type elsFunction = functionData<pattern>

-- Siren Types

export type ModifierParentSoundBehavior = "Play Parent Sound" | "Plays Simultaneously"
export type ModifierBehavior = "Play Automatically" | "Require Parent Replay"

export type modifier = {
	name: string,
	modifiedSirenName: string,
	parentSoundBehavior: ModifierParentSoundBehavior,
	behavoir: ModifierBehavior,
	delay: number,
}

export type SirenBehavior = "Overrides Other Sounds" | "Plays Simultaneously"

export type sirenHold = {
	name: string,
	type: "Siren" | "Hold",
	behavoir: SirenBehavior,
	keybinds: { Enum.KeyCode },
	modifiers: { modifier },
}
export type sirenModifier = { name: string, type: "Modifier", keybinds: { Enum.KeyCode } }
export type siren = sirenHold | sirenModifier

return {}
