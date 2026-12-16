--!strict
--!optimize 2
--!native
-- Redon Tech Emergency Vehicle Creator, MIT License

local types = require("../types")
local TweenService = game:GetService("TweenService")

type fadeState = "Idle" | "Playing" | "Returning" | "Reset"

type fade = {
	vehicle: Instance,
	lightName: string,
	functionId: number?,
	color: number,
	legacy: boolean,
	state: fadeState,
	output: number,
	startOutput: number,
	targetOutput: number,
	duration: number,
	elapsed: number,
	easingStyle: Enum.EasingStyle,
	easingDirection: Enum.EasingDirection,
	fadeOutTime: number,
}

type faders = {
	setLightOutput: (
		vehicle: Instance,
		functionId: number?,
		lightName: string,
		color: number,
		output: number,
		legacy: boolean
	) -> (),
	changeColor: (vehicle: Instance, functionId: number?, lightName: string, color: number) -> (),
	resetLightTransparency: (vehicle: Instance, lightName: string) -> (),
	flash: (
		vehicle: Instance,
		light: types.lightState,
		lightName: string,
		functionId: number?,
		color: number,
		setting: types.lightFlashSetting?
	) -> boolean,
	clear: (light: types.lightState) -> (),
	restore: (light: types.lightState) -> boolean,
	startLegacy: (light: types.lightState, section: types.faderSection) -> (),
	stopLegacy: (vehicle: Instance, light: types.lightState, section: types.faderSection) -> (),
	processPattern: (pattern: types.pattern, vehicleData: types.vehicle) -> (),
	advance: (deltaTime: number) -> (),
	hasActiveFades: () -> boolean,
}

local faders = {} :: faders
local fades: { [types.lightState]: fade? } = {}

local function getFade(vehicle: Instance, light: types.lightState, lightName: string, legacy: boolean): fade
	local current = fades[light]
	if current and current.legacy == legacy then
		return current
	end

	local output = if light.currentState == 0 then 0 else 1
	local newFade: fade = {
		vehicle = vehicle,
		lightName = lightName,
		functionId = light.runningFunction,
		color = light.currentState,
		legacy = legacy,
		state = "Idle",
		output = output,
		startOutput = output,
		targetOutput = output,
		duration = 0,
		elapsed = 0,
		easingStyle = Enum.EasingStyle.Linear,
		easingDirection = Enum.EasingDirection.InOut,
		fadeOutTime = 0,
	}

	fades[light] = newFade
	return newFade
end

local function sample(
	startOutput: number,
	targetOutput: number,
	progress: number,
	easingStyle: Enum.EasingStyle,
	easingDirection: Enum.EasingDirection
): number
	local easedProgress = if easingStyle == Enum.EasingStyle.Linear
		then progress
		else TweenService:GetValue(progress, easingStyle, easingDirection)
	return math.lerp(startOutput, targetOutput, easedProgress)
end

local function getEasing(tween: types.faderData): (Enum.EasingStyle, Enum.EasingDirection)
	if tween.type == "Advanced" then
		return tween.easingStyle or Enum.EasingStyle.Linear, tween.easingDirection or Enum.EasingDirection.InOut
	end

	return Enum.EasingStyle.Linear, Enum.EasingDirection.InOut
end

local function applyFade(transition: fade)
	faders.setLightOutput(
		transition.vehicle,
		transition.functionId,
		transition.lightName,
		transition.color,
		transition.output,
		transition.legacy
	)
end

local function startFade(transition: fade, targetOutput: number, duration: number, isReturning: boolean)
	transition.startOutput = transition.output
	transition.targetOutput = targetOutput
	transition.duration = duration
	transition.elapsed = 0
	transition.state = if isReturning then "Returning" else "Playing"
end

function faders.clear(light: types.lightState)
	local transition = fades[light]
	if not transition then
		return
	end

	fades[light] = nil

	if not transition.legacy then
		transition.functionId = light.runningFunction
		transition.output = 0
		applyFade(transition)
		light.currentState = 0
	end
end

function faders.restore(light: types.lightState): boolean
	local transition = fades[light]
	if not transition or transition.legacy then
		return false
	end

	if transition.color ~= 0 then
		faders.changeColor(transition.vehicle, light.runningFunction, transition.lightName, transition.color)
	end

	applyFade(transition)
	return true
end

function faders.flash(
	vehicle: Instance,
	light: types.lightState,
	lightName: string,
	functionId: number?,
	color: number,
	setting: types.lightFlashSetting?
): boolean
	local current = fades[light]
	if current and current.legacy then
		current = nil
	end

	if functionId == nil and current then
		if current.state ~= "Returning" then
			current.functionId = nil
			light.currentState = 0
			startFade(current, 0, current.fadeOutTime, true)

			if current.duration == 0 or current.output == 0 then
				faders.clear(light)
			end
		end

		return true
	end

	if not setting then
		if current then
			faders.clear(light)
		end

		return false
	end

	local isOn = color ~= 0
	local wasReturning = current ~= nil and current.state == "Returning"
	if (not isOn and light.currentState == 0) and (not current or wasReturning) then
		if current then
			faders.clear(light)
		end

		return true
	end

	if current and not wasReturning and light.currentState == color then
		return true
	end

	local transition = getFade(vehicle, light, lightName, false)
	local colorChanged = isOn and transition.color ~= color
	if colorChanged then
		faders.changeColor(vehicle, functionId, lightName, color)
		transition.color = color
	end

	transition.functionId = functionId
	transition.fadeOutTime = setting.fadeOut
	light.currentState = color

	local targetOutput = (if isOn then setting.onOutput else setting.offOutput) / 100
	if not wasReturning and transition.targetOutput == targetOutput and transition.state == "Playing" then
		if colorChanged then
			applyFade(transition)
		end

		return true
	end

	startFade(transition, targetOutput, if isOn then setting.fadeIn else setting.fadeOut, false)
	if transition.duration == 0 or transition.output == targetOutput then
		transition.output = targetOutput
		transition.state = "Idle"
	end

	applyFade(transition)
	return true
end

function faders.startLegacy(light: types.lightState, section: types.faderSection)
	local transition = fades[light]
	if transition and transition.legacy then
		fades[light] = nil
	end

	section.currentTween = 1
	section.currentValue = 1
end

function faders.stopLegacy(vehicle: Instance, light: types.lightState, section: types.faderSection)
	local steps = section.data
	if light.runningFunction ~= nil or #steps == 0 then
		return
	end

	local lastTweenId = math.min(section.currentTween or 1, #steps)
	local lastTween = steps[lastTweenId]

	if lastTween.type == "Wait" then
		for offset = 1, #steps do
			local candidate = steps[((lastTweenId - offset - 1) % #steps) + 1]
			if candidate.type ~= "Wait" then
				lastTween = candidate
				break
			end
		end
	end

	local transition = getFade(vehicle, light, section.lightName, true)
	transition.functionId = nil
	transition.color = if lastTween.type == "Wait" then 0 else lastTween.color or 0
	transition.output = 1 - (section.currentValue or 1)
	transition.easingStyle, transition.easingDirection = getEasing(lastTween)

	startFade(transition, 0, lastTween.time, true)
end

function faders.processPattern(pattern: types.pattern, vehicleData: types.vehicle)
	for _, section in pattern.faders do
		local steps = section.data
		if #steps == 0 then
			continue
		end

		local cycleTime = if section.totalTime > 0 then pattern.patternTime % section.totalTime else 0
		local tweenId = #steps
		local previousGoal = 1
		local previousColor = 0

		if section.totalTime > 0 and pattern.patternTime >= section.totalTime then
			for index = #steps, 1, -1 do
				local tween = steps[index]
				if tween.type ~= "Wait" then
					previousGoal = tween.goal or 0
					previousColor = tween.color or 0
					break
				end
			end
		end

		for index, tween in steps do
			if cycleTime < tween.timeEnd then
				tweenId = index
				break
			end

			if tween.type ~= "Wait" then
				previousGoal = tween.goal or 0
				previousColor = tween.color or 0
			end
		end

		local tween = steps[tweenId]
		local progress = if tween.time <= 0
			then if cycleTime >= tween.timeStart then 1 else -1
			else (math.min(cycleTime, tween.timeEnd) - tween.timeStart) / tween.time

		section.currentTween = if progress >= 1 then tweenId + 1 else tweenId
		if tween.type ~= "Wait" and progress < 0 then
			continue
		end

		local output = 1 - previousGoal
		if tween.type ~= "Wait" then
			local easingStyle, easingDirection = getEasing(tween)
			output = sample(output, 1 - (tween.goal or 0), progress, easingStyle, easingDirection)
		end

		section.currentValue = 1 - output

		local light = vehicleData.lights[section.lightName]
		if light.runningFunction == pattern.functionId then
			local transition = getFade(pattern.vehicle, light, section.lightName, true)
			transition.functionId = pattern.functionId
			transition.color = if tween.type == "Wait" then previousColor else tween.color or 0
			transition.output = output
			transition.state = "Idle"
			applyFade(transition)
		end
	end
end

function faders.advance(deltaTime: number)
	for light, transition in fades do
		if not transition or transition.state == "Idle" then
			continue
		end

		if transition.state == "Reset" then
			fades[light] = nil
			faders.resetLightTransparency(transition.vehicle, transition.lightName)
		else
			transition.elapsed += deltaTime
			local progress = if transition.duration <= 0
				then 1
				else math.min(transition.elapsed / transition.duration, 1)
			transition.output = sample(
				transition.startOutput,
				transition.targetOutput,
				progress,
				transition.easingStyle,
				transition.easingDirection
			)
			applyFade(transition)

			if progress == 1 then
				if transition.state == "Returning" then
					if transition.legacy then
						transition.state = "Reset"
					else
						fades[light] = nil
					end
				else
					transition.state = "Idle"
				end
			end
		end
	end
end

function faders.hasActiveFades(): boolean
	for _, transition in fades do
		if transition and transition.state ~= "Idle" then
			return true
		end
	end

	return false
end

return faders
