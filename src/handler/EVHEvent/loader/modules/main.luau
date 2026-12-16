--!strict
--!optimize 2
--!native
--#selene: allow(global_usage)
-- Redon Tech Emergency Vehicle Creator, MIT License

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local handshake = require("./handshake")
local initializeVehicle = require("./initializeVehicle")
local types = require("./types")
local flashers = require("./els/flashers")
local faders = require("./els/faders")
local rotators = require("./els/rotators")

local vehicles: { [Instance]: types.vehicle } = {}
local runningPatterns: { types.pattern } = {}
type light = {
	lights: { Light },
	colorableLightos: { { lighto: LayerCollector, images: { ImageLabel } } },
	lightos: { [string]: { { lighto: LayerCollector, images: { ImageLabel } } } },
	particleEmitters: { ParticleEmitter },
	colorableEmissives: { SurfaceAppearance },
	emissives: { [string]: { BasePart } },
	connections: { RBXScriptConnection },
}
local lights: {
	[BasePart]: light,
} = {}
local version = 0
local isPrimary = false

local isBinded = false
local function bindToRender()
	if isBinded then
		return
	end
	isBinded = true
	RunService:BindToRenderStep(`EVHClient_{version}`, Enum.RenderPriority.Last.Value, function(deltaTime: number)
		for _, pattern in runningPatterns do
			pattern.patternTime += deltaTime
			faders.processPattern(pattern, vehicles[pattern.vehicle])
			rotators.processPattern(pattern, deltaTime)
			flashers.processPattern(pattern)
		end
		faders.advance(deltaTime)
		rotators.processReturnToZero(deltaTime)

		if #runningPatterns == 0 and #rotators.returnToZero == 0 and not faders.hasActiveFades() then
			RunService:UnbindFromRenderStep(`EVHClient_{version}`)
			isBinded = false
		end
	end)
end

-- Light Handling

--- Changes the color of a light and its associated parts.
local function changeColor(vehicle: Instance, functionId: number?, lightName: string, color: number)
	local vehicleData = vehicles[vehicle]
	if vehicleData == nil then
		return
	end
	local lightData = vehicleData.lights[lightName]
	local colorData = vehicleData.configuration.colors[color]
	if colorData == nil then
		return
	end

	for _, part in lightData.parts do
		if part.Name ~= lightName then
			if vehicleData.lights[part.Name].runningFunction ~= functionId then
				continue
			end
		end
		if vehicleData.configuration.lightConfiguration.shouldChangeNeons == true then
			part.Color = colorData.partColor
		end
		local lightInstances = lights[part]
		if lightInstances == nil then
			continue
		end
		if vehicleData.configuration.lightConfiguration.shouldChangeLights == true then
			for _, light in lightInstances.lights do
				light.Color = colorData.lightColor
			end
		end
		if vehicleData.configuration.lightConfiguration.shouldChangeLightos == true then
			for _, lighto in lightInstances.colorableLightos do
				for _, image in lighto.images do
					image.ImageColor3 = colorData.lightoColor
				end
			end

			for colorName, nonColorableLightos in lightInstances.lightos do
				if colorName == colorData.name then
					for _, lighto in nonColorableLightos do
						lighto.lighto.Enabled = true
					end
				else
					for _, lighto in nonColorableLightos do
						lighto.lighto.Enabled = false
					end
				end
			end
		end
		if vehicleData.configuration.lightConfiguration.shouldChangeEmissives == true then
			for _, emissive in lightInstances.colorableEmissives do
				emissive.Color = colorData.emissiveColor
			end

			for colorName, nonColorableEmissives in lightInstances.emissives do
				for _, emissive in nonColorableEmissives do
					emissive.Transparency = if colorName == colorData.name
						then vehicleData.configuration.lightConfiguration.partTransparency
						else 1
				end
			end
		end
	end
end

--- Turns on or off a light.
local function setLight(vehicleData: types.vehicle, part: BasePart, state: boolean)
	local lightInstances = lights[part]
	if lightInstances == nil then
		return
	end
	if
		vehicleData.configuration.lightConfiguration.shouldChangeNeons == true
		and (
			vehicleData.configuration.lightConfiguration.shouldChangeEmissives == false
			or next(lightInstances.emissives) == nil
		)
	then
		part.Transparency = if state == true then vehicleData.configuration.lightConfiguration.partTransparency else 1
	end
	if vehicleData.configuration.lightConfiguration.shouldChangeLights == true then
		for _, light in lightInstances.lights do
			light.Enabled = state
		end
	end
	if vehicleData.configuration.lightConfiguration.shouldChangeLightos == true then
		for _, lighto in lightInstances.colorableLightos do
			lighto.lighto.Enabled = state
		end

		if state == false then
			for _, nonColorableLightos in lightInstances.lightos do
				for _, lighto in nonColorableLightos do
					lighto.lighto.Enabled = false
				end
			end
		end
	end
	if vehicleData.configuration.lightConfiguration.shouldChangeParticleEmitters == true then
		for _, particleEmitter in lightInstances.particleEmitters do
			particleEmitter.Enabled = state
		end
	end
	if vehicleData.configuration.lightConfiguration.shouldChangeEmissives == true and state == false then
		for _, nonColorableEmissives in lightInstances.emissives do
			for _, emissive in nonColorableEmissives do
				emissive.Transparency = 1
			end
		end
	end
end

local function changeLight(vehicle: Instance, functionId: number?, lightName: string, state: boolean)
	local vehicleData = vehicles[vehicle]
	if vehicleData == nil then
		return
	end
	local lightData = vehicleData.lights[lightName]

	for _, part in lightData.parts do
		if part.Name ~= lightName then
			if vehicleData.lights[part.Name].runningFunction ~= functionId then
				continue
			end
		end

		setLight(vehicleData, part, state)
	end
end

local function getFlashSetting(settings: types.lightFlashSettings?, lightName: string): types.lightFlashSetting?
	return if settings then settings.lights[lightName] or settings.default else nil
end

--- Changes the color of a light and its associated parts, and toggles the light on or off.
local function flashLight(vehicle: Instance, functionId: number?, lightName: string, color: number)
	local vehicleData = vehicles[vehicle]
	if vehicleData == nil then
		return
	end
	local lightData = vehicleData.lights[lightName]
	if lightData.runningFunction ~= functionId then
		return
	end

	local activePattern = if functionId ~= nil then vehicleData.activePatterns[functionId] else nil
	local globalSettings = vehicleData.configuration.lightFlashSettings
	local patternSettings = if activePattern then activePattern.lightFlashSettings else nil

	if lightData.isLightGroup and (functionId == nil or globalSettings or patternSettings) then
		for _, part in lightData.parts do
			flashLight(vehicle, functionId, part.Name, color)
		end

		lightData.currentState = color
		return
	end

	local setting = if functionId ~= nil
		then getFlashSetting(patternSettings, lightName) or getFlashSetting(globalSettings, lightName)
		else nil

	if faders.flash(vehicle, lightData, lightName, functionId, color, setting) then
		return
	end

	if color == 0 and lightData.currentState ~= 0 then
		changeLight(vehicle, functionId, lightName, false)
	elseif color ~= 0 and lightData.currentState == 0 then
		changeLight(vehicle, functionId, lightName, true)
		changeColor(vehicle, functionId, lightName, color)
	elseif color ~= lightData.currentState then
		changeColor(vehicle, functionId, lightName, color)
	end
	lightData.currentState = color

	for _, part in lightData.parts do
		if part.Name ~= lightName then
			if vehicleData.lights[part.Name].currentState ~= color then
				flashLight(vehicle, functionId, part.Name, color)
			end
		end
	end
end

local function setPartFadeOutput(
	vehicleData: types.vehicle,
	part: BasePart,
	colorName: string?,
	output: number,
	legacy: boolean,
	resetLegacy: boolean?
)
	local configuration = vehicleData.configuration.lightConfiguration
	local transparency = 1 - output

	local lightInstances = lights[part]
	if not lightInstances then
		return
	end

	if
		configuration.shouldChangeNeons
		and (
			vehicleData.configuration.lightConfiguration.shouldChangeEmissives == false
			or next(lightInstances.emissives) == nil
		)
	then
		part.Transparency = if legacy then transparency else 1 - (1 - configuration.partTransparency) * output
	end

	local enabled = legacy or output > 0
	local outputScale = if enabled then output else 1

	if configuration.shouldChangeLights then
		for _, light in lightInstances.lights do
			light.Brightness = (light:GetAttribute("defaultBrightness") :: number) * outputScale
			light.Enabled = enabled
		end
	end

	if configuration.shouldChangeLightos then
		for _, lighto in lightInstances.colorableLightos do
			for _, image in lighto.images do
				local defaultTransparency = image:GetAttribute("defaultImageTransparency") :: number
				image.ImageTransparency = if legacy then transparency else 1 - (1 - defaultTransparency) * outputScale
			end

			lighto.lighto.Enabled = enabled
		end

		for lightoColorName, lightos in lightInstances.lightos do
			local matchesColor = lightoColorName == colorName

			for _, lighto in lightos do
				if not legacy or matchesColor then
					for _, image in lighto.images do
						local defaultTransparency = image:GetAttribute("defaultImageTransparency") :: number
						image.ImageTransparency = if legacy
							then transparency
							else 1 - (1 - defaultTransparency) * outputScale
					end
				end

				lighto.lighto.Enabled = enabled and matchesColor
			end
		end
	end

	if configuration.shouldChangeParticleEmitters then
		for _, emitter in lightInstances.particleEmitters do
			if legacy or resetLegacy then
				emitter.Transparency = NumberSequence.new(if legacy then transparency else 0)
			else
				local defaultTransparency = emitter:GetAttribute("defaultParticleTransparency") :: NumberSequence

				if outputScale == 1 then
					emitter.Transparency = defaultTransparency
				else
					local keypoints = {}

					for index, point in defaultTransparency.Keypoints do
						keypoints[index] = NumberSequenceKeypoint.new(
							point.Time,
							1 - (1 - point.Value) * outputScale,
							point.Envelope * outputScale
						)
					end

					emitter.Transparency = NumberSequence.new(keypoints)
				end
			end

			emitter.Enabled = output > 0
		end
	end

	if configuration.shouldChangeEmissives then
		for emissiveColorName, emissives in lightInstances.emissives do
			for _, emissive in emissives do
				if emissiveColorName == colorName then
					emissive.Transparency = if legacy
						then transparency
						else 1 - (1 - configuration.partTransparency) * output
				else
					emissive.Transparency = 1
				end
			end
		end
	end
end

local function setLightOutput(
	vehicle: Instance,
	functionId: number?,
	lightName: string,
	color: number,
	output: number,
	legacy: boolean
)
	local vehicleData = vehicles[vehicle]
	if not vehicleData then
		return
	end

	local lightData = vehicleData.lights[lightName]
	local colorData = vehicleData.configuration.colors[color]
	if lightData.runningFunction ~= functionId or (legacy and not colorData) then
		return
	end

	if legacy and color ~= lightData.currentState then
		changeColor(vehicle, functionId, lightName, color)
	end

	local colorName = if colorData then colorData.name else nil
	for _, part in lightData.parts do
		if part.Name ~= lightName then
			local member = vehicleData.lights[part.Name]
			if member.runningFunction ~= functionId then
				continue
			end

			if legacy and member.currentState ~= color then
				changeColor(vehicle, functionId, part.Name, color)
			end
		end

		setPartFadeOutput(vehicleData, part, colorName, output, legacy)
	end

	if legacy then
		lightData.currentState = color
	end
end

--- Resets the transparency of a light and its associated parts to their default values.
local function resetLightTransparency(vehicle: Instance, lightName: string)
	local vehicleData = vehicles[vehicle]
	if not vehicleData then
		return
	end

	local lightData = vehicleData.lights[lightName]
	if lightData.returnToZero ~= true or lightData.runningFunction ~= nil then
		return
	end

	for _, part in lightData.parts do
		local member = vehicleData.lights[part.Name]
		if member.runningFunction == nil then
			setPartFadeOutput(vehicleData, part, nil, 0, false, true)
			member.currentState = 0
		end
	end

	lightData.currentState = 0
end

flashers.flash = flashLight
rotators.flash = flashLight
faders.changeColor = changeColor
faders.setLightOutput = setLightOutput
faders.resetLightTransparency = resetLightTransparency

--- Sets the rotation of a light and its associated parts.
local function setRotation(vehicle: Instance, functionId: number, lightName: string, rad: number)
	local vehicleData = vehicles[vehicle]
	if vehicleData == nil then
		return
	end
	local lightData = vehicleData.lights[lightName]
	if lightData.runningFunction ~= functionId then
		return
	end

	for _, part in lightData.parts do
		if part.Name ~= lightName then
			if vehicleData.lights[part.Name].runningFunction ~= functionId then
				continue
			end
		end
		local weld = part:FindFirstChild("Weld")
		if weld ~= nil and weld:IsA("Weld") then
			weld.C1 = (weld:GetAttribute("C1") :: CFrame) * CFrame.Angles(0, 0, rad)
			weld:SetAttribute("rad", rad)
		end
	end
end

rotators.setRotation = setRotation

-- Vehicle Handling

--- Updates the rotation of a rotator section based on the weld's rad attribute.
local function updateRotatorRad(vehicleData: types.vehicle, rotator: types.rotatorSection)
	if #vehicleData.lights[rotator.lightName].parts ~= 0 then
		local light = vehicleData.lights[rotator.lightName].parts[1]
		local weld = light:FindFirstChild("Weld")
		if weld ~= nil then
			local rad = weld:GetAttribute("rad")
			if rad ~= nil and typeof(rad) == "number" then
				rad = rad % (math.pi * 2)
				rotator.currentValue = rad
				rotator.previousGoal = rad
			end
		end
	end
end

--- Updates the running function of a light based on the function ID and whether it is being added or removed.
--- If the light is a group, it will update all connected lights in that group
local function updateLightRunningFunction(vehicle: Instance, lightName: string, functionId: number, adding: boolean)
	local vehicleData = vehicles[vehicle]
	if vehicleData == nil then
		return
	end

	local lightData = vehicleData.lights[lightName]

	if lightData.isLightGroup == true then
		for childLightName, light in vehicleData.lightConnectedGroups do
			if table.find(light, lightName) then
				updateLightRunningFunction(vehicle, childLightName, functionId, adding)
			end
		end
	end

	if adding == false then
		local positionInPossible = table.find(lightData.possibleFunctions, functionId)
		if positionInPossible then
			table.remove(lightData.possibleFunctions, positionInPossible)
		end

		if lightData.runningFunction == functionId then
			lightData.runningFunction = nil

			local highestFunction = nil
			local highestWeight = -math.huge
			for _, possibleFunction in lightData.possibleFunctions do
				local possibleFunctionData = vehicleData.configuration.functions[possibleFunction]
				if possibleFunctionData.weight > highestWeight then
					highestFunction = possibleFunction
					highestWeight = possibleFunctionData.weight
				end
			end
			if highestFunction ~= nil then
				faders.clear(lightData)
				lightData.returnToZero = true
				resetLightTransparency(vehicle, lightName)
			end
			lightData.runningFunction = highestFunction
			if highestFunction ~= nil then
				table.remove(lightData.possibleFunctions, table.find(lightData.possibleFunctions, highestFunction))
				vehicleData.lights[lightName].returnToZero = true
				for _, pattern in vehicleData.configuration.functions[highestFunction].patterns do
					for _, flasher in pattern.flashers do
						flasher.currentRow = nil
					end
					for _, rotator in pattern.rotators do
						updateRotatorRad(vehicleData, rotator)
						vehicleData.lights[rotator.lightName].returnToZero = false
					end
				end
			end
		end

		if lightData.runningFunction == nil and #lightData.possibleFunctions == 0 then
			flashLight(vehicle, nil, lightName, 0)
			vehicleData.lights[lightName].returnToZero = true
		end
	elseif adding == true then
		if lightData.runningFunction == functionId or table.find(lightData.possibleFunctions, functionId) then
			return
		end
		if lightData.runningFunction == nil then
			lightData.runningFunction = functionId
		else
			local currentFunction = vehicleData.configuration.functions[functionId]
			local currentWeight = currentFunction.weight
			local runningFunction = vehicleData.configuration.functions[lightData.runningFunction]
			local runningWeight = runningFunction.weight

			if currentWeight > runningWeight then
				faders.clear(lightData)
				table.insert(lightData.possibleFunctions, lightData.runningFunction)
				lightData.runningFunction = functionId
			else
				table.insert(lightData.possibleFunctions, functionId)
			end
		end
	end
end

--- Updates the internal state of a vehicle's function based on the function name and ID.
local function vehicleFunctionUpdate(vehicle: Instance, functionName: string, functionId: number)
	local patternId = vehicle:GetAttribute(functionName)
	if patternId == nil or typeof(patternId) ~= "number" then
		return
	end

	local vehicleData = vehicles[vehicle]
	if vehicleData == nil then
		return
	end
	local lastActivePattern = vehicleData.activePatterns[functionId]
	if lastActivePattern ~= nil and lastActivePattern.patternId == patternId then
		return
	end
	local currentFunction = vehicleData.configuration.functions[functionId]
	vehicleData.activePatterns[functionId] = currentFunction.patterns[patternId]

	for i, pattern: types.pattern in currentFunction.patterns do
		if i == patternId then
			continue
		end

		for _, flasher in pattern.flashers do
			for _, columns in flasher.columns do
				updateLightRunningFunction(vehicle, columns.lightName, functionId, false)
			end
		end

		for _, fader in pattern.faders do
			updateLightRunningFunction(vehicle, fader.lightName, functionId, false)
			faders.stopLegacy(vehicle, vehicleData.lights[fader.lightName], fader)
		end

		for _, rotator in pattern.rotators do
			updateLightRunningFunction(vehicle, rotator.lightName, functionId, false)
			table.insert(rotators.returnToZero, { vehicle = vehicle, section = rotator })
		end
	end

	for _, pattern in runningPatterns do
		if pattern.vehicle == vehicle and pattern.functionId == functionId then
			table.remove(runningPatterns, table.find(runningPatterns, pattern))
		end
	end

	if patternId ~= 0 then
		local pattern = currentFunction.patterns[patternId]
		for _, flasher in pattern.flashers do
			for _, columns in flasher.columns do
				updateLightRunningFunction(vehicle, columns.lightName, functionId, true)
			end
		end

		for _, fader in pattern.faders do
			updateLightRunningFunction(vehicle, fader.lightName, functionId, true)
			vehicleData.lights[fader.lightName].returnToZero = false
		end

		for _, rotator in pattern.rotators do
			for i, pendingReturn in rotators.returnToZero do
				if pendingReturn.vehicle == vehicle and pendingReturn.section == rotator then
					table.remove(rotators.returnToZero, i)
				end
			end
			updateLightRunningFunction(vehicle, rotator.lightName, functionId, true)
			updateRotatorRad(vehicleData, rotator)
			vehicleData.lights[rotator.lightName].returnToZero = false
		end
		pattern.patternTime = 0
		for _, fader in pattern.faders do
			faders.startLegacy(vehicleData.lights[fader.lightName], fader)
		end
		for _, rotator in pattern.rotators do
			rotator.currentAngle = 1
			rotator.currentPercentage = 0
			rotator.previousGoal = rotator.currentValue or 0
		end

		for _, flasherSection in pairs(pattern.flashers) do
			flasherSection.currentRow = nil
		end

		table.insert(runningPatterns, pattern)
		bindToRender()
	end
end

--- Registers the descendants added to a light
local function lightDescendantAdded(
	vehicleData: types.vehicle,
	lighto: Instance,
	lightData: light,
	colorNames: { string }
)
	if lighto:IsA("Light") and vehicleData.configuration.lightConfiguration.shouldChangeLights then
		lighto.Enabled = false
		lighto:SetAttribute("defaultBrightness", lighto.Brightness)
		table.insert(lightData.lights, lighto)
	elseif lighto:IsA("LayerCollector") and vehicleData.configuration.lightConfiguration.shouldChangeLightos then
		lighto.Enabled = false

		local images = {}
		for _, image in lighto:GetDescendants() do
			if image:IsA("ImageLabel") or image:IsA("ImageButton") then
				image:SetAttribute("defaultImageTransparency", image.ImageTransparency)
				table.insert(images, image :: ImageLabel)
			end
		end

		if table.find(colorNames, lighto.Name) == nil then
			table.insert(lightData.colorableLightos, { lighto = lighto, images = images })
		else
			if lightData.lightos[lighto.Name] == nil then
				lightData.lightos[lighto.Name] = {}
			end
			table.insert(lightData.lightos[lighto.Name], { lighto = lighto, images = images })
		end
	elseif
		lighto:IsA("ParticleEmitter") and vehicleData.configuration.lightConfiguration.shouldChangeParticleEmitters
	then
		lighto.Enabled = false
		if lighto:GetAttribute("defaultParticleTransparency") == nil then
			lighto:SetAttribute("defaultParticleTransparency", lighto.Transparency)
		end
		lighto.Transparency = NumberSequence.new(0)
		table.insert(lightData.particleEmitters, lighto)
	elseif
		(lighto:IsA("ImageLabel") or lighto:IsA("ImageButton"))
		and vehicleData.configuration.lightConfiguration.shouldChangeLightos
	then
		if lighto:GetAttribute("defaultImageTransparency") == nil then
			lighto:SetAttribute("defaultImageTransparency", lighto.ImageTransparency)
		end
		local lightoCollector = lighto:FindFirstAncestorWhichIsA("LayerCollector")
		for _, colorableLighto in pairs(lightData.colorableLightos) do
			if
				colorableLighto.lighto == lightoCollector
				and table.find(colorableLighto.images, lighto :: ImageLabel) == nil
			then
				table.insert(colorableLighto.images, lighto :: ImageLabel)
			end
		end
		for _, collectors in lightData.lightos do
			for _, collector in collectors do
				if
					collector.lighto == lightoCollector
					and table.find(collector.images, lighto :: ImageLabel) == nil
				then
					table.insert(collector.images, lighto :: ImageLabel)
				end
			end
		end
	elseif lighto:IsA("SurfaceAppearance") and vehicleData.configuration.lightConfiguration.shouldChangeEmissives then
		if table.find(colorNames, lighto.Name) == nil then
			table.insert(lightData.colorableEmissives, lighto)
		elseif lighto.Parent and lighto.Parent:IsA("BasePart") then
			if lightData.emissives[lighto.Name] == nil then
				lightData.emissives[lighto.Name] = {}
			end
			table.insert(lightData.emissives[lighto.Name], lighto.Parent)
		end
	end
end

--- Adds a light to the vehicle data and sets up its connections.
local function addLight(vehicleData: types.vehicle, light: Instance, vehicle: Instance)
	if light:IsA("BasePart") then
		table.insert(vehicleData.lights[light.Name].parts, light)
		if vehicleData.lightConnectedGroups[light.Name] ~= nil then
			for _, group in vehicleData.lightConnectedGroups[light.Name] do
				table.insert(vehicleData.lights[group].parts, light)
			end
		end

		local lightData = {
			lights = {},
			colorableLightos = {},
			lightos = {},
			particleEmitters = {},
			colorableEmissives = {},
			emissives = {},
			connections = {},
		}
		local colorNames = {}
		for _, color in vehicleData.configuration.colors do
			table.insert(colorNames, color.name)
		end
		for _, lighto in light:GetDescendants() do
			lightDescendantAdded(vehicleData, lighto, lightData, colorNames)
		end
		table.insert(
			lightData.connections,
			light.DescendantAdded:Connect(function(lighto: Instance)
				lightDescendantAdded(vehicleData, lighto, lightData, colorNames)
			end)
		)
		table.insert(
			lightData.connections,
			light.DescendantRemoving:Connect(function(lighto: Instance)
				if lighto:IsA("Light") then
					table.remove(lightData.lights, table.find(lightData.lights, lighto))
				elseif lighto:IsA("LayerCollector") then
					for _, colorableLighto in lightData.colorableLightos do
						if colorableLighto.lighto == lighto then
							table.remove(
								lightData.colorableLightos,
								table.find(lightData.colorableLightos, colorableLighto)
							)
							break
						end
					end

					for _, nonColorableLightos in lightData.lightos do
						for _, nonColorableLighto in nonColorableLightos do
							if nonColorableLighto.lighto == lighto then
								table.remove(nonColorableLightos, table.find(nonColorableLightos, nonColorableLighto))
								break
							end
						end
					end
				elseif lighto:IsA("ParticleEmitter") then
					table.remove(lightData.particleEmitters, table.find(lightData.particleEmitters, lighto))
				end
			end)
		)

		lights[light] = lightData

		local state = vehicleData.lights[light.Name]
		setLight(vehicleData, light, state.currentState ~= 0)

		if not faders.restore(state) and state.currentState ~= 0 then
			changeColor(vehicle, state.runningFunction, light.Name, state.currentState)
		end
	end
end

--- Removes a light from the vehicle data and disconnects its connections.
local function removeLight(vehicleData: types.vehicle, light: Instance)
	if light:IsA("BasePart") then
		table.remove(vehicleData.lights[light.Name].parts, table.find(vehicleData.lights[light.Name].parts, light))
		if vehicleData.lightConnectedGroups[light.Name] ~= nil then
			for _, group in vehicleData.lightConnectedGroups[light.Name] do
				table.remove(vehicleData.lights[group].parts, table.find(vehicleData.lights[group].parts, light))
			end
		end
		for _, connection in lights[light].connections do
			connection:Disconnect()
		end
		lights[light] = nil
	end
end

--- Initializes a vehicle and its lights, setting up the necessary connections and data structures.
local function vehicleAdded(vehicle: Instance)
	if vehicles[vehicle] then
		return
	end

	if
		(isPrimary == true and vehicle:GetAttribute("version") <= version)
		or (isPrimary == false and vehicle:GetAttribute("version") == version)
	then
		local uuid = vehicle:GetAttribute("uuid")
		if uuid == nil or typeof(uuid) ~= "string" then
			return
		end

		local vehicleData = initializeVehicle(vehicle)
		if vehicleData then
			vehicleData.uuid = uuid

			table.insert(
				vehicleData.connections,
				CollectionService:GetInstanceAddedSignal(`{uuid}_LIGHT`):Connect(function(light: Instance)
					addLight(vehicleData, light, vehicle)
				end)
			)
			for _, light in CollectionService:GetTagged(`{uuid}_LIGHT`) do
				addLight(vehicleData, light, vehicle)
			end

			table.insert(
				vehicleData.connections,
				CollectionService:GetInstanceRemovedSignal(`{uuid}_LIGHT`):Connect(function(light: Instance)
					removeLight(vehicleData, light)
				end)
			)
			for functionId, functionData in vehicleData.configuration.functions do
				for patternId, pattern in functionData.patterns do
					pattern.vehicle = vehicle
					pattern.functionId = functionId
					pattern.patternId = patternId
				end

				table.insert(
					vehicleData.connections,
					vehicle:GetAttributeChangedSignal(functionData.name):Connect(function()
						vehicleFunctionUpdate(vehicle, functionData.name, functionId)
					end)
				)
			end

			vehicles[vehicle] = vehicleData

			-- Check for existing function values
			for functionId, functionData in vehicleData.configuration.functions do
				vehicleFunctionUpdate(vehicle, functionData.name, functionId)
			end
		end
	end
end

--- Removes a vehicle and its associated data, disconnecting all connections.
local function vehicleRemoved(vehicle: Instance)
	local vehicleData = vehicles[vehicle]
	if vehicleData == nil then
		return
	end

	for _, connection in vehicleData.connections do
		connection:Disconnect()
	end

	for i = #runningPatterns, 1, -1 do
		if runningPatterns[i].vehicle == vehicle then
			table.remove(runningPatterns, i)
		end
	end
	for i = #rotators.returnToZero, 1, -1 do
		if rotators.returnToZero[i].vehicle == vehicle then
			table.remove(rotators.returnToZero, i)
		end
	end
	for _, lightData in vehicleData.lights do
		faders.clear(lightData)
		if not lightData.isLightGroup then
			for i = #lightData.parts, 1, -1 do
				removeLight(vehicleData, lightData.parts[i])
			end
		end
	end
	if isBinded and #runningPatterns == 0 and #rotators.returnToZero == 0 and not faders.hasActiveFades() then
		RunService:UnbindFromRenderStep(`EVHClient_{version}`)
		isBinded = false
	end
	vehicles[vehicle] = nil
end

--- Sets up the event listeners for vehicle addition and removal, and initializes the heartbeat functions.
local function setup()
	CollectionService:GetInstanceAddedSignal("EVHVehicle"):Connect(vehicleAdded)
	CollectionService:GetInstanceRemovedSignal("EVHVehicle"):Connect(vehicleRemoved)
	for _, vehicle in CollectionService:GetTagged("EVHVehicle") do
		vehicleAdded(vehicle)
	end
end

--- The main function that initializes the EVH system.
--- It performs a handshake to determine if this is the primary instance and sets up the necessary data structures.
return function(actualVersion: number)
	version = actualVersion
	if handshake(version) == true then
		isPrimary = true
	else
		if _G.EVHHANDSHAKE.version < version then
			if _G.RUNNINGEVH[version] == true then
				script.Parent.Parent:Destroy()
				return
			end

			_G.RUNNINGEVH[version] = true
			isPrimary = false
		else
			script.Parent.Parent:Destroy()
			return
		end
	end

	setup()
end
