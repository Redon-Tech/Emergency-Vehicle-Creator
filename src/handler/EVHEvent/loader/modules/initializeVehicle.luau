--!strict
--!optimize 2
-- Redon Tech Emergency Vehicle Creator, MIT License

local types = require("./types")
local ConfigurationUpdater = require("./ConfigurationUpdater")

--- Initializes a vehicle by loading its configuration and lights.
return function(vehicle: Instance): types.vehicle?
	if vehicle:IsA("Model") == false then
		return
	end

	local EVHEvent = vehicle:WaitForChild("EVHEvent")

	local configuration = EVHEvent:WaitForChild("configuration")

	local functions = configuration:WaitForChild("functions")
	local handlerConfiguration = configuration:FindFirstChild("handlerConfiguration")
		or configuration:FindFirstChild("lightSettings")
		or configuration:WaitForChild("handlerConfiguration", 5)
		or configuration:WaitForChild("lightSettings", 5)
	if
		functions:IsA("ModuleScript") == false
		or handlerConfiguration == nil
		or handlerConfiguration:IsA("ModuleScript") == false
	then
		return
	end

	local currentConfiguration = {
		functions = (require :: any)(functions) :: { types.elsFunction },
		handlerConfiguration = (require :: any)(handlerConfiguration) :: types.configuration,
	}
	ConfigurationUpdater.update(currentConfiguration)

	local lights = {}
	local lightConnectedGroups = {}

	-- prepare config
	for _, currentFunction in currentConfiguration.functions do
		currentFunction.name = currentFunction.name:gsub("[^%a%d]", "")
		for _, pattern in currentFunction.patterns do
			pattern.patternTime = 0
			for _, flasher in pattern.flashers do
				if flasher.subPatterns ~= nil and #flasher.subPatterns > 0 then
					table.sort(flasher.subPatterns, function(a, b)
						return a.startRow < b.startRow
					end)

					local rowOrder = {}
					local row = 1
					for _, range in flasher.subPatterns do
						while row < range.startRow do
							table.insert(rowOrder, row)
							row += 1
						end
						for _ = 1, range.playCount do
							for repeatedRow = range.startRow, range.endRow do
								table.insert(rowOrder, repeatedRow)
							end
						end
						row = range.endRow + 1
					end

					while row <= flasher.rowCount do
						table.insert(rowOrder, row)
						row += 1
					end

					for _, column in flasher.columns do
						local rows = table.create(#rowOrder)
						for index, sourceRow in rowOrder do
							rows[index] = column.rows[sourceRow]
						end
						column.rows = rows
					end
					flasher.rowCount = #rowOrder
					flasher.subPatterns = nil
				end

				for _, columns in flasher.columns do
					if lights[columns.lightName] == nil then
						lights[columns.lightName] = {
							isLightGroup = false,
							possibleFunctions = {},
							parts = {},
							currentState = 0,
						}
					end
				end
			end

			for _, fader in pattern.faders do
				if lights[fader.lightName] == nil then
					lights[fader.lightName] = {
						isLightGroup = false,
						possibleFunctions = {},
						parts = {},
						currentState = 0,
					}
				end

				local totalTime = 0
				for _, data in fader.data do
					if data.time == nil or data.type == nil then
						continue
					end
					local timing = data :: types.FaderTiming
					timing.timeStart = totalTime
					totalTime += data.time
					timing.timeEnd = totalTime
				end
				fader.totalTime = totalTime
			end

			for _, rotator in pattern.rotators do
				if lights[rotator.lightName] == nil then
					lights[rotator.lightName] = {
						isLightGroup = false,
						possibleFunctions = {},
						parts = {},
						currentState = 0,
					}
				end
			end
		end
	end

	-- get light connected groups
	for _, lightGroup in currentConfiguration.handlerConfiguration.lightGroups do
		lights[lightGroup.name] = {
			isLightGroup = true,
			possibleFunctions = {},
			parts = {},
			currentState = 0,
		}
		for _, lightName in lightGroup.lights do
			if lightConnectedGroups[lightName] == nil then
				lightConnectedGroups[lightName] = {}
			end

			table.insert(lightConnectedGroups[lightName], lightGroup.name)

			if lights[lightName] == nil then
				lights[lightName] = {
					isLightGroup = false,
					possibleFunctions = {},
					parts = {},
					currentState = 0,
				}
			end
		end
	end

	return {
		configuration = {
			functions = currentConfiguration.functions,
			lightGroups = currentConfiguration.handlerConfiguration.lightGroups,
			colors = currentConfiguration.handlerConfiguration.colors,
			lightConfiguration = currentConfiguration.handlerConfiguration.lightConfiguration,
			lightFlashSettings = currentConfiguration.handlerConfiguration.lightFlashSettings,
			version = currentConfiguration.handlerConfiguration.version,
			sirensConfig = currentConfiguration.handlerConfiguration.sirensConfig,
			beepSound = currentConfiguration.handlerConfiguration.beepSound,
		} :: types.chassisConfiguration,
		lights = lights,
		activePatterns = {},
		lightConnectedGroups = lightConnectedGroups,
		connections = {},
		uuid = "",
	}
end
