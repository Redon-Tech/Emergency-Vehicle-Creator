-- Redon Tech Emergency Vehicle Creator, MIT License

local types = require("@self/modules/types")
local ConfigurationTypes = require("@self/modules/configurationTypes")
local ConfigurationUpdater = require("@self/modules/ConfigurationUpdater")
local VehicleLightsHandler = require("@self/lib/VehicleLightsHandler")
local ConditionalHandler = require("@self/lib/ConditionalHandler")

-- version format: minor.{if rc then 1 else 0}patch
local configuration = script.Parent.configuration
local configurationModule = configuration:WaitForChild("handlerConfiguration")
local handlerConfiguration = (require :: any)(configurationModule) :: types.configuration
local version = handlerConfiguration.version or 0
local versionInstance = Instance.new("NumberValue")
versionInstance.Name = "version"
versionInstance.Value = version
versionInstance.Parent = script

-- TODO: Detect studio and run on server
-- Trigger the start of handshaking
local initiator = script.EVHClient
local newContainer = Instance.new("Folder")
newContainer.Name = `EmergencyVehicleHandler_{version}`
newContainer.Parent = workspace
versionInstance.Parent = newContainer
initiator.Parent = newContainer
script.modules.Parent = newContainer
initiator.Enabled = true

local Players = game:GetService("Players")
local HTTPService = game:GetService("HttpService")
local JointsService = game:GetService("JointsService")

local EVHEvent = script.Parent
local initialized = false
local car: Model
local driveSeat: VehicleSeat
local uuid: string
local sirenSounds: { Sound } = {}
local beepSounds: { Sound } = {}

local functions: { types.elsFunction } = {}
local keybindsToFunction: {
	{
		keybind: Enum.KeyCode,
		functionId: number,
		mode: "Cycle" | "Set Pattern",
		patternId: number?,
	}
} =
	{}
local sirens: { types.siren } = {}
local sirensByKeycode: {
	{
		keybind: Enum.KeyCode,
		mode: "Hold" | "Siren" | "Modifier",
		sirenId: number,
	}
} = {}
local sirenNames: { string } = {}
local changeSiren: (types.siren, boolean) -> ()

local function setupRotator(rotator: BasePart)
	--TODO: Allow to override usage of driveSeat so that rotators can be used in misc
	local motorPart = Instance.new("Part")
	motorPart.Name = `motor{rotator.Name}`
	motorPart.Size = Vector3.new(0.1, 0.1, 0.1)
	motorPart.CFrame = rotator.CFrame
	motorPart.Transparency = 1
	local weld = Instance.new("Weld")
	weld.Part0 = driveSeat
	weld.Part1 = motorPart
	weld.C0 = driveSeat.CFrame:Inverse() * driveSeat.CFrame
	weld.C1 = motorPart.CFrame:Inverse() * driveSeat.CFrame
	weld.Parent = driveSeat

	local inverse: Instance? = rotator:FindFirstChild("inverse")
	if inverse ~= nil and inverse:IsA("BasePart") == false then
		inverse = nil
	end

	local Center = if inverse ~= nil then CFrame.new((inverse :: BasePart).Position) else CFrame.new(rotator.Position)
	local XYZ = if inverse ~= nil
		then CFrame.Angles((inverse :: BasePart).CFrame:ToEulerAnglesXYZ())
		else CFrame.Angles(rotator.CFrame:ToEulerAnglesXYZ())
	local motor = Instance.new("Weld")
	motor.Name = "Weld"
	motor.Part0 = motorPart
	motor.Part1 = rotator
	motor.C0 = (motorPart.CFrame:Inverse() * Center) * XYZ
	motor.C1 = (rotator.CFrame:Inverse() * Center) * XYZ
	motor:SetAttribute("C1", motor.C1)
	motor.Parent = rotator

	for _, v in rotator:GetChildren() do
		if v:IsA("WeldConstraint") and v.Part1 == driveSeat then
			v:Destroy()
		end
	end

	for _, v in driveSeat:GetChildren() do
		if v:IsA("Weld") and v.Part1 == rotator then
			v:Destroy()
		end
	end

	for _, v in JointsService:GetDescendants() do
		if v:IsA("Weld") and v.Part1 == rotator then
			v:Destroy()
		end
	end

	motorPart.Parent = driveSeat
end

local function killSirens()
	for _, siren in sirens do
		local state: { enabled: boolean? } = siren
		state.enabled = false
	end
	for _, siren in sirens do
		changeSiren(siren, false)
	end
	for _, sound in sirenSounds do
		sound:Stop()
	end
end

local function load()
	car = EVHEvent.Parent :: Model
	local possibleDriveSeat = car:WaitForChild("DriveSeat")
	if possibleDriveSeat:IsA("VehicleSeat") == false then
		return
	end
	driveSeat = possibleDriveSeat :: VehicleSeat

	local functionsModule = configuration:WaitForChild("functions")
	local sirensModule = configuration:WaitForChild("sirens")
	if functionsModule:IsA("ModuleScript") == false or sirensModule:IsA("ModuleScript") == false then
		return
	end

	functions = (require :: any)(functionsModule) :: { types.elsFunction }
	sirens = (require :: any)(sirensModule) :: { types.siren }
	ConfigurationUpdater.update({
		functions = functions,
		sirens = sirens,
		handlerConfiguration = handlerConfiguration,
	})

	driveSeat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if driveSeat.Occupant == nil and handlerConfiguration.sirensConfig.killOnExit then
			killSirens()
			return
		end
		for _, siren in sirens do
			if siren.type == "Hold" and siren.enabled == true then
				changeSiren(siren, false)
			end
		end
	end)
	uuid = HTTPService:GenerateGUID(false)
	car:SetAttribute("uuid", uuid)
	car:SetAttribute("version", version)

	for i, siren in sirens do
		if siren.keybinds == nil or siren.name == nil or siren.type == nil then
			continue
		end
		table.insert(sirenNames, siren.name)
		for _, keybind in siren.keybinds :: { Enum.KeyCode } do
			if keybind == Enum.KeyCode.None then
				continue
			end
			table.insert(sirensByKeycode, {
				keybind = keybind,
				mode = siren.type,
				sirenId = i,
			})
		end
	end

	local lightTemplate = car:FindFirstChild("lightTemplate")
	if lightTemplate ~= nil then
		if lightTemplate:IsA("BasePart") == false then
			lightTemplate = nil
		end
	end

	local conditionalActivations: { ConditionalHandler.ConditionalActivationWithFunctionName } = {}
	local possibleLights = {}
	local possibleRotators = {}
	for functionId, currentFunction in functions do
		currentFunction.name = currentFunction.name:gsub("[^%a%d]", "")
		car:SetAttribute(currentFunction.name, 0)
		car:GetAttributeChangedSignal(currentFunction.name):Connect(function()
			local currentPatternId = car:GetAttribute(currentFunction.name)
			if currentPatternId == nil or typeof(currentPatternId) ~= "number" then
				car:SetAttribute(currentFunction.name, 0)
				return
			end

			if
				currentPatternId ~= currentPatternId
				or currentPatternId < 0
				or currentPatternId % 1 ~= 0
				or currentPatternId > #currentFunction.patterns
			then
				car:SetAttribute(currentFunction.name, 0)
				return
			end

			ConditionalHandler.onFunctionChange(currentFunction.name, currentPatternId)
		end)

		for _, activation in currentFunction.activations do
			if activation.type == "Standard" then
				if activation.keybinds then
					for _, keybind in activation.keybinds do
						if keybind == Enum.KeyCode.None then
							continue
						end
						table.insert(keybindsToFunction, {
							keybind = keybind,
							functionId = functionId,
							mode = activation.mode :: "Cycle" | "Set Pattern",
							patternId = activation.pattern,
						})
					end
				end
			elseif
				activation.type == "Override"
				and activation.dependentFunction ~= nil
				and activation.dependentFunction ~= ""
				and activation.dependentPattern ~= nil
			then
				if activation.dependentFunction == "No Dependent Function" then
					activation.dependentFunction = nil :: any
					continue
				end
				activation.dependentFunction = activation.dependentFunction:gsub("[^%a%d]", "")
				car:GetAttributeChangedSignal(activation.dependentFunction):Connect(function()
					local dependentValue = car:GetAttribute(activation.dependentFunction)
					if dependentValue == nil or typeof(dependentValue) ~= "number" then
						return
					end
					if dependentValue >= activation.dependentPattern then
						car:SetAttribute(
							currentFunction.name,
							if car:GetAttribute(`shouldOverride{currentFunction.name}`) == true then 1 else 0
						)
					else
						car:SetAttribute(currentFunction.name, 0)
					end
				end)
			elseif activation.type == "Default" and activation.pattern ~= nil then
				car:SetAttribute(currentFunction.name, activation.pattern)
			elseif activation.type == "Conditional" then
				for _, conditionalExpression in activation.conditionalExpressions do
					for _, condition in conditionalExpression.conditions do
						if condition.booleanExpression.type == "Function" then
							condition.booleanExpression.dependentFunction =
								condition.booleanExpression.dependentFunction:gsub("[^%a%d]", "")
						end
					end
					if
						conditionalExpression.action.type == "Copy Function"
						and conditionalExpression.action.functionName ~= nil
					then
						conditionalExpression.action.functionName =
							conditionalExpression.action.functionName:gsub("[^%a%d]", "")
					end
				end
				if activation.falsyAction.type == "Copy Function" and activation.falsyAction.functionName ~= nil then
					activation.falsyAction.functionName = activation.falsyAction.functionName:gsub("[^%a%d]", "")
				end
				local conditionalActivation: ConditionalHandler.ConditionalActivationWithFunctionName = {
					functionName = currentFunction.name,
					type = activation.type,
					mode = activation.mode,
					conditionalExpressions = activation.conditionalExpressions,
					falsyAction = activation.falsyAction,
				}
				table.insert(conditionalActivations, conditionalActivation)
			end
		end

		for _, pattern in currentFunction.patterns do
			for _, flasher in pattern.flashers do
				for _, columns in flasher.columns do
					if table.find(possibleLights, columns.lightName) == nil then
						table.insert(possibleLights, columns.lightName)
					end
				end
			end

			for _, fader in pattern.faders do
				if table.find(possibleLights, fader.lightName) == nil then
					table.insert(possibleLights, fader.lightName)
				end
			end

			for _, rotator in pattern.rotators do
				if table.find(possibleLights, rotator.lightName) == nil then
					table.insert(possibleLights, rotator.lightName)
				end
				if table.find(possibleRotators, rotator.lightName) == nil then
					table.insert(possibleRotators, rotator.lightName)
				end
			end
		end
	end
	for _, lightGroup in handlerConfiguration.lightGroups do
		local isRotator = if table.find(possibleRotators, lightGroup.name) ~= nil then true else false
		for _, lightName in lightGroup.lights do
			if table.find(possibleLights, lightName) == nil then
				table.insert(possibleLights, lightName)
			end
			if isRotator then
				if table.find(possibleRotators, lightName) == nil then
					table.insert(possibleRotators, lightName)
				end
			end
		end
	end

	local exclusionParents = {}
	for _, possibleExclusion in car:GetDescendants() do
		if possibleExclusion:GetAttribute("EVH_Ignore") == true then
			table.insert(exclusionParents, possibleExclusion)
		end
	end

	for _, v in car:GetDescendants() do
		if v:IsA("BasePart") then
			local excluded = false
			for _, exclusionParent in exclusionParents do
				if v == exclusionParent or v:IsDescendantOf(exclusionParent) then
					excluded = true
					break
				end
			end
			if excluded then
				continue
			end
			if table.find(possibleLights, v.Name) ~= nil then
				v:AddTag(`{uuid}_LIGHT`)
				if lightTemplate ~= nil then
					v.Material = (lightTemplate :: BasePart).Material
					for _, child in lightTemplate:GetChildren() do
						local newChild = child:Clone()
						newChild.Parent = v
					end
				end
			end
			if table.find(possibleRotators, v.Name) ~= nil then
				setupRotator(v)
			end
		elseif v:IsA("Sound") then
			if handlerConfiguration.beepSound ~= "" and v.Name == handlerConfiguration.beepSound then
				table.insert(beepSounds, v)
			end

			-- TODO: add some way for other scripts to find what sounds we are using
			-- this could also be done by just searching for the defaultVolume attribute
			for _, sirenData in sirens do
				if sirenData.name ~= v.Name then
					if sirenData.type ~= "Modifier" then
						for _, modifierData in sirenData.modifiers do
							if modifierData.modifiedSirenName == v.Name then
								table.insert(sirenSounds, v)
								v:SetAttribute("defaultVolume", v.Volume)
								v:SetAttribute("parentSound", sirenData.name)
								break
							end
						end
					end

					continue
				end

				table.insert(sirenSounds, v)
				v:SetAttribute("defaultVolume", v.Volume)

				break
			end
		end
	end
	if lightTemplate ~= nil then
		lightTemplate:Destroy()
	end

	-- AG-Chassis Handling
	local Body = car:FindFirstChild("Body")
	if Body then
		local ELS = Body:FindFirstChild("ELS")
		if ELS then
			local PTRNS = ELS:FindFirstChild("PTRNS")
			if PTRNS then
				local ELSRunning = PTRNS:FindFirstChild("ELSRunning")
				local PatternNumber = PTRNS:FindFirstChild("PatternNumber")
				if ELSRunning and ELSRunning:IsA("BoolValue") and PatternNumber and PatternNumber:IsA("IntValue") then
					local function AGELSChange()
						for _, currentFunction in functions do
							for _, activation in currentFunction.activations do
								if activation.type == "AG-Event" then
									if activation.mode == "Stages" then
										car:SetAttribute(
											currentFunction.name,
											if ELSRunning.Value then PatternNumber.Value + 1 else 0
										)
									end
								end
							end
						end

						ConditionalHandler.onAGEventChange(
							"Stages",
							if ELSRunning.Value then PatternNumber.Value + 1 else 0
						)
					end
					ELSRunning:GetPropertyChangedSignal("Value"):Connect(AGELSChange)
					PatternNumber:GetPropertyChangedSignal("Value"):Connect(AGELSChange)
					AGELSChange()
				end

				local TARunning = PTRNS:FindFirstChild("TARunning")
				local TAPatternNumber = PTRNS:FindFirstChild("TAPatternNumber")
				if TARunning and TARunning:IsA("BoolValue") and TAPatternNumber and TAPatternNumber:IsA("IntValue") then
					local function AGTAChange()
						for _, currentFunction in functions do
							for _, activation in currentFunction.activations do
								if activation.type == "AG-Event" then
									if activation.mode == "Traffic Advisor" then
										car:SetAttribute(
											currentFunction.name,
											if TARunning.Value then TAPatternNumber.Value + 1 else 0
										)
									end
								end
							end
						end

						ConditionalHandler.onAGEventChange(
							"Traffic Advisor",
							if TARunning.Value then TAPatternNumber.Value + 1 else 0
						)
					end
					TARunning:GetPropertyChangedSignal("Value"):Connect(AGTAChange)
					TAPatternNumber:GetPropertyChangedSignal("Value"):Connect(AGTAChange)
					AGTAChange()
				end
			end
		end
	end

	VehicleLightsHandler.init(car)
	ConditionalHandler.init(car, conditionalActivations)

	car:AddTag("EVHVehicle")
	initialized = true
end

-- Wait until we are in the car
if EVHEvent.Parent == nil or EVHEvent.Parent:IsA("Model") == false then
	local connection
	connection = EVHEvent.AncestryChanged:Connect(function(child: Instance, parent: Instance?)
		if child == EVHEvent and parent ~= nil and parent:IsA("Model") then
			connection:Disconnect()
			load()
		end
	end)
else
	load()
end

local function updateModifiers(siren: types.siren, sirenTriggered: boolean)
	if siren.type == "Modifier" then
		return
	end

	local suppressParent = false
	local resumeDelay: number? = nil
	for _, modifier in siren.modifiers do
		local modifierId = table.find(sirenNames, modifier.name)
		if modifierId == nil then
			continue
		end
		local modifierData = sirens[modifierId]
		if modifierData == nil then
			continue
		end

		if modifierData.enabled == true and siren.enabled == true then
			if modifier.parentSoundBehavior ~= "Plays Simultaneously" then
				suppressParent = true
			end
			if modifier.behavoir == "Play Automatically" or sirenTriggered == true then
				for _, sound in sirenSounds do
					if sound:IsA("Sound") and sound.Name == modifier.modifiedSirenName then
						sound:Play()
						sound.TimePosition += modifier.delay
						local originalVolume = sound:GetAttribute("defaultVolume")
						if originalVolume ~= nil and typeof(originalVolume) == "number" then
							sound.Volume = originalVolume
						end
					end
				end

				if modifier.parentSoundBehavior ~= "Plays Simultaneously" then
					for _, sound in sirenSounds do
						if sound:IsA("Sound") and sound.Name == siren.name then
							sound:Stop()
						end
					end
				end
			end
		else
			for _, sound in sirenSounds do
				if sound:IsA("Sound") and sound.Name == modifier.modifiedSirenName then
					sound:Stop()
				end
			end

			if modifier.parentSoundBehavior ~= "Plays Simultaneously" then
				resumeDelay = modifier.delay
			end
		end
	end
	if not suppressParent and resumeDelay ~= nil and siren.enabled == true then
		for _, sound in sirenSounds do
			if sound.Name == siren.name and not sound.IsPlaying then
				sound:Play()
				sound.TimePosition = math.max(0, sound.TimePosition - resumeDelay)
				local originalVolume = sound:GetAttribute("defaultVolume")
				if originalVolume ~= nil and typeof(originalVolume) == "number" then
					sound.Volume = originalVolume
				end
			end
		end
	end
end

changeSiren = function(siren: types.siren, state: boolean)
	if siren.type ~= "Modifier" then
		for _, sound in sirenSounds do
			if sound:IsA("Sound") then
				local sirenId = table.find(sirenNames, sound.Name)
				if sound.Name == siren.name then
					if state == true then
						sound:Play()
						local originalVolume = sound:GetAttribute("defaultVolume")
						if originalVolume ~= nil and typeof(originalVolume) == "number" then
							sound.Volume = originalVolume
						end
					else
						sound:Stop()
					end
				elseif siren.behavoir == "Overrides Other Sounds" and sirenId ~= nil then
					if state == true then
						if siren.type == "Hold" then
							sound.Volume = 0
						else
							local sirenData = sirens[sirenId]
							changeSiren(sirenData, false)
						end
					else
						if siren.type == "Hold" then
							local originalVolume = sound:GetAttribute("defaultVolume")
							if originalVolume ~= nil and typeof(originalVolume) == "number" then
								sound.Volume = originalVolume
							end
						end
					end
				elseif
					siren.behavoir == "Overrides Other Sounds" and sound:GetAttribute("parentSound") ~= siren.name
				then
					if state == true then
						sound.Volume = 0
					else
						local originalVolume = sound:GetAttribute("defaultVolume")
						if originalVolume ~= nil and typeof(originalVolume) == "number" then
							sound.Volume = originalVolume
						end
					end
				end
			end
		end

		siren.enabled = state
		updateModifiers(siren, true)
	else
		siren.enabled = state
		for _, sirenData in sirens do
			updateModifiers(sirenData, false)
		end
	end

	for _, currentFunction in functions do
		for _, activation in currentFunction.activations do
			if
				activation.type == "Override"
				and activation.mode == "Siren Override"
				and activation.siren == siren.name
			then
				if activation.dependentFunction ~= nil and activation.dependentFunction ~= "" then
					if car:GetAttribute(activation.dependentFunction) >= activation.dependentPattern then
						car:SetAttribute(currentFunction.name, if state then 1 else 0)
					end
					car:SetAttribute(`shouldOverride{currentFunction.name}`, state)
				else
					car:SetAttribute(currentFunction.name, if state then 1 else 0)
				end
			end
		end
	end

	ConditionalHandler.onSirenChange(siren.name, state)
end

local function playBeep()
	for _, sound in beepSounds do
		sound.TimePosition = 0
		sound:Play()
	end
end

local function handleOverride(activationMode: ConfigurationTypes.OverrideActivationModes, state: boolean)
	for _, currentFunction in functions do
		for _, activation in currentFunction.activations do
			if activation.type == "Override" and activation.mode == activationMode then
				if activation.dependentFunction ~= nil and activation.dependentFunction ~= "" then
					if car:GetAttribute(activation.dependentFunction) >= activation.dependentPattern then
						car:SetAttribute(currentFunction.name, if state then 1 else 0)
					end
					car:SetAttribute(`shouldOverride{currentFunction.name}`, state)
				else
					car:SetAttribute(currentFunction.name, if state then 1 else 0)
				end
			end
		end
	end

	if activationMode ~= "Siren Override" then
		ConditionalHandler.onOverrideChange(activationMode, state)
	end
end
--HACK: Scuffed interlocking for park gear support for AC 1.7, really should refactor the override handling
--me when I didn't use hexagonal architecture
local vehicleState = {
	PBrake = false,
	Brake = 0,
	Gear = 0,
}

VehicleLightsHandler:onTurnSignal(function(signalName: string, state: boolean)
	if signalName == "Left" then
		handleOverride("Left Signal", state)
	elseif signalName == "Right" then
		handleOverride("Right Signal", state)
	end
end)

VehicleLightsHandler:onHeadlight(function(state: boolean)
	handleOverride("Headlights", state)
end)

script.Parent.OnServerEvent:Connect(function(player: Player, type: string, ...)
	if initialized == false then
		return
	end
	if driveSeat.Occupant == nil or player ~= Players:GetPlayerFromCharacter(driveSeat.Occupant.Parent) then
		return
	end

	if type == "Input" then
		local UserInputState: Enum.UserInputState, UserInputType: Enum.UserInputType, KeyCode: Enum.KeyCode = ...
		if UserInputState == nil or UserInputType == nil or KeyCode == nil then
			return
		end
		if
			typeof(UserInputState) ~= "EnumItem"
			or typeof(UserInputType) ~= "EnumItem"
			or typeof(KeyCode) ~= "EnumItem"
		then
			return
		end

		if UserInputState == Enum.UserInputState.Begin then
			local killKeybind = handlerConfiguration.sirensConfig.killKeybind
			if killKeybind ~= Enum.KeyCode.None and KeyCode == killKeybind then
				killSirens()
				playBeep()
				return
			end

			local accepted = false
			for _, data in keybindsToFunction do
				if data.keybind == KeyCode then
					local currentFunction = functions[data.functionId]
					if data.mode == "Cycle" then
						local currentValue = car:GetAttribute(currentFunction.name)
						if currentValue == nil or typeof(currentValue) ~= "number" then
							continue
						end
						car:SetAttribute(currentFunction.name, currentValue + 1)
						accepted = true
					elseif data.mode == "Set Pattern" then
						car:SetAttribute(currentFunction.name, data.patternId or 0)
						accepted = true
					end
				end
			end

			for _, data in sirensByKeycode do
				if data.keybind == KeyCode then
					local siren = sirens[data.sirenId]
					if siren == nil then
						continue
					end
					changeSiren(
						siren,
						if siren.type ~= "Hold" then if siren.enabled == true then false else true else true
					)
					accepted = true
				end
			end

			for keybind, _ in ConditionalHandler.keybindExpressions do
				if keybind == KeyCode then
					ConditionalHandler.onInput(KeyCode)
					accepted = true
				end
			end
			if accepted then
				playBeep()
			end
		elseif UserInputState == Enum.UserInputState.End then
			for _, data in sirensByKeycode do
				if data.keybind == KeyCode then
					if data.mode == "Hold" then
						local siren = sirens[data.sirenId]
						if siren == nil then
							continue
						end
						changeSiren(siren, false)
					end
				end
			end
		end
	elseif type == "Values" then
		local Value: string, State: unknown = ...
		if Value == "PBrake" and typeof(State) == "boolean" then
			vehicleState.PBrake = State
			if State == true then
				handleOverride("Park", true)
			elseif vehicleState.Gear ~= -2 then
				handleOverride("Park", false)
			end
		elseif Value == "Brake" and typeof(State) == "number" then
			vehicleState.Brake = State
			handleOverride("Brake", State > 0)
		elseif Value == "Gear" and typeof(State) == "number" then
			vehicleState.Gear = State
			handleOverride("Reverse", State == -1)
			if State == -2 then
				handleOverride("Park", true)
			elseif vehicleState.PBrake == false then
				handleOverride("Park", false)
			end
		end
	elseif type == "AGSceneLights" then
		local Scene: boolean, AllyLeft: boolean, AllyRight: boolean, RearScene: boolean = ...
		if Scene == nil or AllyLeft == nil or AllyRight == nil or RearScene == nil then
			return
		end
		if
			typeof(Scene) ~= "boolean"
			or typeof(AllyLeft) ~= "boolean"
			or typeof(AllyRight) ~= "boolean"
			or typeof(RearScene) ~= "boolean"
		then
			return
		end

		for _, currentFunction in functions do
			for _, activation in currentFunction.activations do
				if activation.type == "AG-Event" then
					if activation.mode == "Scene" then
						car:SetAttribute(currentFunction.name, if Scene then 1 else 0)
						ConditionalHandler.onAGEventChange(activation.mode, if Scene then 1 else 0)
					elseif activation.mode == "Ally Left" then
						car:SetAttribute(currentFunction.name, if AllyLeft then 1 else 0)
						ConditionalHandler.onAGEventChange(activation.mode, if AllyLeft then 1 else 0)
					elseif activation.mode == "Ally Right" then
						car:SetAttribute(currentFunction.name, if AllyRight then 1 else 0)
						ConditionalHandler.onAGEventChange(activation.mode, if AllyRight then 1 else 0)
					elseif activation.mode == "Rear Scene" then
						car:SetAttribute(currentFunction.name, if RearScene then 1 else 0)
						ConditionalHandler.onAGEventChange(activation.mode, if RearScene then 1 else 0)
					end
				end
			end
		end
	elseif type == "UpdateFunction" then
		local functionName: string, pattern: number = ...
		if functionName == nil or pattern == nil or typeof(pattern) ~= "number" then
			return
		end
		-- This is to prevent setting other attributes that may not be EVC related
		for _, currentFunction in functions do
			if currentFunction.name == functionName then
				car:SetAttribute(currentFunction.name, pattern)
				break
			end
		end
	end
end)
