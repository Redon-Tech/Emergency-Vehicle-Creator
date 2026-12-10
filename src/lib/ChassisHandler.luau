-- Redon Tech Emergency Vehicle Creator, MIT License
local ConfigurationTypes = require("../handler/EVHEvent/loader/modules/configurationTypes")
local ConfigurationUpdater = require("../handler/EVHEvent/loader/modules/ConfigurationUpdater")
local log = require("../log")
local types = require("../types")
local VehicleHandler = require("./VehicleHandler")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ConfigurationCodec = require("./ConfigurationCodec")
local SimilarityChecker = require("./SimilarityChecker")
local typed = require("../../Packages/typed")
local LightDiscovery = require("./LightDiscovery")
local handler = script.Parent.Parent.handler
local exportHeader =
	"-- Redon Tech Emergency Vehicle Creator, MIT License\n\n--DO NOT MODIFY BELOW\n--SUPPORT WILL BE VOIDED IF MODIFIED\n\n"

local function encodeConfiguration(data: any): string
	local source, problem = ConfigurationCodec.encode(data)
	assert(source, problem)
	return source
end

local latestVersion = ConfigurationUpdater.version

export type EditorMetadata = {
	version: number,
	initialReviewComplete: boolean,
	lights: { [string]: boolean },
}
local editorMetadataSchema = typed.table({
	version = typed.literal(1),
	initialReviewComplete = typed.boolean(),
	lights = typed.iterable(typed.string(), typed.boolean()),
})

type ChassisHandler = {
	cache: {
		[Model]: {
			data: ConfigurationTypes.chassisConfiguration,
			functions: ModuleScript,
			sirens: ModuleScript,
			handlerConfiguration: ModuleScript,
		},
	},
	hasPluginInstalled: (self: ChassisHandler, model: Model) -> (boolean, LocalScript?),
	hasEVCChassisPluginInstalled: (self: ChassisHandler, model: Model) -> (boolean, LocalScript?),
	installPlugin: (self: ChassisHandler, model: Model) -> boolean,
	getConfiguration: (self: ChassisHandler, model: Model) -> ConfigurationTypes.chassisConfiguration?,
	saveConfiguration: (self: ChassisHandler, model: Model, data: ConfigurationTypes.chassisConfiguration) -> boolean,
	getLights: (
		currentConfiguration: ConfigurationTypes.chassisConfiguration,
		model: Instance?,
		metadata: EditorMetadata?
	) -> { string },
	getEditorMetadata: (self: ChassisHandler, model: Model) -> (EditorMetadata?, string?),
	saveEditorMetadata: (self: ChassisHandler, model: Model, data: EditorMetadata) -> (boolean, string?),
	getSirens: (model: Instance) -> { string },
	getBeepSounds: (model: Instance) -> { string },
	supportsVehicleLightsOverrides: (model: Model) -> boolean,
	defaults: ConfigurationTypes.chassisConfiguration,
}

local ChassisHandler = {
	cache = {},
	defaults = {
		functions = {
			{
				weight = 0,
				name = "default",
				activations = {
					{
						type = "Standard",
						mode = "Cycle",
						pattern = 0,
						keybinds = { Enum.KeyCode.J, Enum.KeyCode.DPadLeft },
					},
				},
				patterns = {
					{
						flashers = {},
						faders = {},
						rotators = {},
						patternSettings = {
							flashersStop = false,
						},
					},
				},
			},
		},
		sirens = {},
		handlerConfiguration = {
			version = latestVersion,
			colors = {
				{
					name = "Blue",
					partColor = Color3.fromRGB(110, 153, 202),
					lightColor = Color3.fromRGB(0, 0, 255),
					lightoColor = Color3.fromRGB(47, 71, 255),
					emissiveColor = Color3.fromRGB(47, 71, 255),
				},
				{
					name = "Red",
					partColor = Color3.fromRGB(190, 104, 98),
					lightColor = Color3.fromRGB(255, 0, 0),
					lightoColor = Color3.fromRGB(185, 58, 60),
					emissiveColor = Color3.fromRGB(185, 58, 60),
				},
				{
					name = "Yellow",
					partColor = Color3.fromRGB(226, 155, 64),
					lightColor = Color3.fromRGB(255, 200, 0),
					lightoColor = Color3.fromRGB(253, 194, 66),
					emissiveColor = Color3.fromRGB(253, 194, 66),
				},
				{
					name = "White",
					partColor = Color3.fromRGB(255, 255, 255),
					lightColor = Color3.fromRGB(255, 255, 255),
					lightoColor = Color3.fromRGB(255, 255, 255),
					emissiveColor = Color3.fromRGB(255, 255, 255),
				},
				{
					name = "Green",
					partColor = Color3.fromRGB(0, 255, 0),
					lightColor = Color3.fromRGB(0, 255, 0),
					lightoColor = Color3.fromRGB(75, 255, 75),
					emissiveColor = Color3.fromRGB(75, 255, 75),
				},
				{
					name = "Purple",
					partColor = Color3.fromRGB(170, 0, 170),
					lightColor = Color3.fromRGB(200, 0, 200),
					lightoColor = Color3.fromRGB(188, 12, 211),
					emissiveColor = Color3.fromRGB(188, 12, 211),
				},
			},
			lightConfiguration = {
				shouldChangeNeons = true,
				shouldChangeLights = true,
				shouldChangeLightos = true,
				shouldChangeEmissives = false,
				shouldChangeParticleEmitters = false,
				partTransparency = 0.011,
			},
			lightGroups = {},
			beepSound = "",
			sirensConfig = {
				killOnExit = false,
				killKeybind = Enum.KeyCode.None,
			},
		},
	},
} :: ChassisHandler
table.freeze(ChassisHandler.defaults)

local function getPluginsFolder(model: Model): Folder?
	local vehicleType = VehicleHandler:isValidVehicle(model)
	if vehicleType == false then
		return nil
	end

	local tune
	if vehicleType == "a" or vehicleType == "ag" then
		tune = model:FindFirstChild("A-Chassis Tune")
	elseif vehicleType == "m" then
		tune = model:FindFirstChild("Tuner")
	elseif vehicleType == "mg" then
		tune = model:FindFirstChild("MG-Chassis Tune")
	end

	if tune == nil then
		return nil
	end
	local plugins = tune:FindFirstChild("Plugins")
	if plugins == nil or plugins:IsA("Folder") == false then
		return nil
	end

	return plugins :: Folder
end

--- Checks if the Emergency Vehicle Handler plugin is installed on the given model.
function ChassisHandler.hasPluginInstalled(_: ChassisHandler, model: Model): (boolean, LocalScript?)
	local plugins = getPluginsFolder(model)
	if plugins == nil then
		return false
	end
	local Plugin = plugins:FindFirstChild("Emergency Vehicle Handler") :: LocalScript?
	if Plugin == nil or Plugin:IsA("LocalScript") == false then
		return false
	end

	return true, Plugin
end

--- Checks if the EVC Chassis Plugin is installed on the given model.
--- This is a legacy plugin that was used before the Emergency Vehicle Handler plugin.
function ChassisHandler.hasEVCChassisPluginInstalled(_: ChassisHandler, model: Model): (boolean, LocalScript?)
	local plugins = getPluginsFolder(model)
	if plugins == nil then
		return false
	end
	local Plugin = plugins:FindFirstChild("EVCPlugin_Client") :: LocalScript?
	if Plugin == nil or Plugin:IsA("LocalScript") == false then
		return false
	end

	return true, Plugin
end

type oldSiren =
	{
		_Type: "Hold" | "Siren",
		Name: string,
		OverrideOtherSounds: boolean,
		Modifiers: {
			[string]: {
				Name: string,
				PlayNonModified: boolean,
				PlayOnModifierChange: boolean,
				Delay: number,
			},
		}?,
	}
	| {
		_Type: "Modifier",
		Name: string,
	}

--- Installs the Emergency Vehicle Handler plugin on the given model.
--- This will convert any old EVC Chassis Plugin data to the new format.
function ChassisHandler.installPlugin(self: ChassisHandler, model: Model): boolean
	local plugins = getPluginsFolder(model)
	if plugins == nil then
		return false
	end

	local newHandler = handler:Clone()
	newHandler.Name = "Emergency Vehicle Handler"

	local isOldPluginInstalled, oldPlugin = self:hasEVCChassisPluginInstalled(model)
	if isOldPluginInstalled == true and oldPlugin ~= nil then
		local oldSettings = oldPlugin:FindFirstChild("Settings", true) :: ModuleScript?
		if oldSettings == nil then
			log.warn("Old plugin installed but Settings not found")
			newHandler:Destroy()
			return false
		end
		local loadedSettings = (require :: any)(oldSettings)
		local secondaryKeybinds: { [Enum.KeyCode]: Enum.KeyCode } = {}
		if loadedSettings.SecondaryKeybinds ~= nil and typeof(loadedSettings.SecondaryKeybinds) == "table" then
			for keybind: Enum.KeyCode, secondaryKeybind: Enum.KeyCode in loadedSettings.SecondaryKeybinds do
				secondaryKeybinds[keybind] = secondaryKeybind
			end
		end

		local convertedSirens: { types.siren } = {}
		if loadedSettings.Sirens ~= nil and typeof(loadedSettings.Sirens) == "table" then
			for keybind: Enum.KeyCode, siren: oldSiren in loadedSettings.Sirens do
				if siren._Type ~= "Modifier" then
					local newSiren: types.siren = {
						name = siren.Name,
						type = siren._Type,
						behavoir = if siren.OverrideOtherSounds
							then "Overrides Other Sounds"
							else "Plays Simultaneously",
						keybinds = { keybind },
						modifiers = {},
					}
					if
						siren.Modifiers ~= nil
						and typeof(siren.Modifiers) == "table"
						and newSiren.type ~= "Modifier" -- satisfy the type engine
					then
						for modifierName, modifier in siren.Modifiers do
							table.insert(newSiren.modifiers, {
								name = modifierName,
								modifiedSirenName = modifier.Name,
								parentSoundBehavior = if modifier.PlayNonModified
									then "Play Parent Sound"
									else "Plays Simultaneously",
								behavoir = if modifier.PlayOnModifierChange
									then "Play Automatically"
									else "Require Parent Replay",
								delay = modifier.Delay,
							})
						end
					end

					for secondaryKeybind, originalKeybind in secondaryKeybinds do
						if originalKeybind == keybind then
							table.insert(newSiren.keybinds, secondaryKeybind)
						end
					end

					table.insert(convertedSirens, newSiren)
				elseif siren._Type == "Modifier" then
					local newModifier: types.siren = {
						name = siren.Name,
						type = "Modifier",
						keybinds = { keybind },
					}

					for secondaryKeybind, originalKeybind in secondaryKeybinds do
						if originalKeybind == keybind then
							table.insert(newModifier.keybinds, secondaryKeybind)
						end
					end

					table.insert(convertedSirens, newModifier)
				end
			end
		end
		newHandler.EVHEvent.configuration.sirens.Source = exportHeader .. encodeConfiguration(convertedSirens)

		local convertedFunctions: { types.elsFunction } = {}
		local lightbarName = loadedSettings.LightbarName or loadedSettings.LightbarLocation or "Lightbar"
		local car = oldPlugin:FindFirstAncestorWhichIsA("Model")

		if car ~= nil then
			local body = car:FindFirstChild("Body")
			if body ~= nil then
				local lightbar = body:FindFirstChild(lightbarName)
				if lightbar ~= nil then
					local moduleStore = lightbar:FindFirstChild("ModuleStore")
					if moduleStore ~= nil then
						for _, functionFolder in moduleStore:GetChildren() do
							if functionFolder:IsA("Folder") then
								local newFunction: types.elsFunction = {
									weight = 0,
									name = functionFolder.Name,
									activations = {},
									patterns = {},
								}
								for _, patternFolder in functionFolder:GetChildren() do
									if patternFolder:IsA("Folder") then
										local newPattern: types.pattern = {
											flashers = {},
											faders = {},
											rotators = {},
											patternSettings = {
												flashersStop = false,
											},
										}
										for _, moduleScript in patternFolder:GetChildren() do
											if moduleScript:IsA("ModuleScript") then
												local loadedModule = (require :: any)(moduleScript)
												if typeof(loadedModule) ~= "table" then
													continue
												end

												local waitTime = 0.1
												if
													loadedModule.Settings ~= nil
													and typeof(loadedModule.Settings) == "table"
												then
													waitTime = loadedModule.Settings.WaitTime or waitTime
													if newFunction.weight == 0 then
														newFunction.weight = loadedModule.Settings.Weight or 0
													end
												end

												local newFlasher: types.flasherSection = {
													columns = {},
													rowCount = 1,
													waitTime = waitTime,
												}
												local sortedNames: { string } = {}
												local unsortedColumns: { [string]: { [any]: any } } = {}
												if
													loadedModule.Lights ~= nil
													and typeof(loadedModule.Lights) == "table"
												then
													for lightName, lightData in loadedModule.Lights do
														local newColumn = {
															lightName = lightName,
															rows = {},
														}
														for _, color in lightData do
															table.insert(newColumn.rows, color)
														end

														table.insert(sortedNames, lightName)
														unsortedColumns[lightName] = newColumn
														if newFlasher.rowCount < #newColumn.rows then
															newFlasher.rowCount = #newColumn.rows
														end
													end

													table.sort(sortedNames)
													for _, lightName in sortedNames do
														table.insert(newFlasher.columns, unsortedColumns[lightName])
													end

													table.insert(newPattern.flashers, newFlasher)
												end

												if
													loadedModule.Rotators ~= nil
													and typeof(loadedModule.Rotators) == "table"
												then
													for lightName, lightData in loadedModule.Rotators do
														local newRotator: types.rotatorSection = {
															lightName = lightName,
															data = {},
														}
														for _, data in lightData do
															local newData = {
																type = "Angle" :: "Angle",
																color = data.Color,
																velocity = data.Velocity,
																angle = data.Angle,
															}
															table.insert(newRotator.data, newData)
														end
														table.insert(newPattern.rotators, newRotator)
													end
												end

												if
													loadedModule.Faders ~= nil
													and typeof(loadedModule.Faders) == "table"
												then
													for lightName, lightData in loadedModule.Faders do
														local newFader: types.faderSection = {
															lightName = lightName,
															data = {},
														}
														for _, data in lightData do
															local newData = {
																type = "Advanced" :: "Advanced",
																time = data.Time,
																goal = data.Transparency,
																color = data.Color,
																easingStyle = data.EasingStyle,
																easingDirection = data.EasingDirection,
															}
															table.insert(newFader.data, newData)
														end
														table.insert(newPattern.faders, newFader)
													end
												end
											end
										end

										table.insert(newFunction.patterns, newPattern)
									end
								end

								if loadedSettings.Keybinds ~= nil and typeof(loadedSettings.Keybinds) == "table" then
									for keybind, functionToCyle in loadedSettings.Keybinds do
										if functionToCyle == functionFolder.Name then
											local newActivation: types.activation = {
												type = "Standard",
												mode = "Cycle",
												pattern = 0,
												keybinds = { keybind },
											}

											for secondaryKeybind, originalKeybind in secondaryKeybinds do
												if originalKeybind == keybind then
													table.insert((newActivation :: any).keybinds, secondaryKeybind)
												end
											end

											table.insert(newFunction.activations, newActivation)
										end
									end
								end

								table.insert(convertedFunctions, newFunction)
							end
						end

						newHandler.EVHEvent.configuration.functions.Source = exportHeader
							.. encodeConfiguration(convertedFunctions)
						moduleStore.Name = "NO LONGER USED, KEPT AS A BACKUP -> ModuleStore"
					end
				end
			end
		end

		oldPlugin:Destroy()
	end

	newHandler.Parent = plugins
	newHandler.Enabled = true
	ChangeHistoryService:SetWaypoint("Installed EVH")
	-- newHandler.EVHEvent.loader.Enabled = true
	return true
end

--- Require a fresh clone to bypass Roblox's ModuleScript result cache.
local function readConfigurationModule(module: ModuleScript): unknown
	local clone = module:Clone()
	local success, result = pcall(function()
		return (require :: any)(clone)
	end)
	clone:Destroy()

	if not success then
		log.warn("Failed to load configuration module", module:GetFullName(), result)
		return nil
	end

	return result
end

--- Retrieves the configuration for the given model.
--- If the configuration is already cached, it will return the cached data.
function ChassisHandler.getConfiguration(self: ChassisHandler, model: Model): types.chassisConfiguration?
	if self.cache[model] then
		return self.cache[model].data
	end

	local installed, Plugin = self:hasPluginInstalled(model)
	if installed == false or Plugin == nil then
		return
	end

	local event = Plugin:FindFirstChild("EVHEvent")
	if event == nil then
		log.warn("Plugin installed but EVHEvent not found")
		return
	end
	local configuration = event:FindFirstChild("configuration")
	if configuration == nil then
		log.warn("Plugin installed but configuration not found")
		return
	end

	local oldLightSettings = configuration:FindFirstChild("lightSettings") :: ModuleScript?
	if oldLightSettings ~= nil then
		oldLightSettings.Name = "handlerConfiguration"
	end

	local functions = configuration:FindFirstChild("functions") :: ModuleScript?
	local sirens = configuration:FindFirstChild("sirens") :: ModuleScript?
	local handlerConfiguration = configuration:FindFirstChild("handlerConfiguration") :: ModuleScript?
	if
		functions == nil
		or sirens == nil
		or handlerConfiguration == nil
		or functions:IsA("ModuleScript") == false
		or sirens:IsA("ModuleScript") == false
		or handlerConfiguration:IsA("ModuleScript") == false
	then
		log.warn("Plugin installed but configuration is invalid")
		return
	end

	local functionsData = readConfigurationModule(functions) :: { types.elsFunction }?
	if functionsData == nil then
		return
	end
	local sirensData = readConfigurationModule(sirens) :: { types.siren }?
	if sirensData == nil then
		return
	end
	local handlerConfigurationData = readConfigurationModule(handlerConfiguration) :: types.handlerConfiguration?
	if handlerConfigurationData == nil then
		return
	end
	local data = {
		functions = functionsData,
		sirens = sirensData,
		handlerConfiguration = handlerConfigurationData,
	}
	ConfigurationUpdater.update(data)
	log.debug("Loaded configuration for", model.Name, data)

	if data.handlerConfiguration.version ~= latestVersion then
		local oldLoader = event:FindFirstChild("loader")
		if oldLoader ~= nil then
			oldLoader:Destroy()
		end
		local newLoader = handler.EVHEvent.loader:Clone()
		newLoader.Parent = event

		Plugin.Source = handler.Source
		ChangeHistoryService:SetWaypoint("Updated EVH")
	end
	data.handlerConfiguration.version = latestVersion

	self.cache[model] = {
		data = data,
		functions = functions,
		sirens = sirens,
		handlerConfiguration = handlerConfiguration,
	}
	return data
end

--- Saves the current configuration for the given model.
function ChassisHandler.saveConfiguration(self: ChassisHandler, model: Model, data: types.chassisConfiguration): boolean
	local configuration = self.cache[model]
	if configuration == nil then
		return false
	end

	local functionsSourceBase, functionsError = ConfigurationCodec.encode(data.functions)
	local sirensSourceBase, sirensError = ConfigurationCodec.encode(data.sirens)
	local handlerConfigurationSourceBase, handlerConfigurationError =
		ConfigurationCodec.encode(data.handlerConfiguration)
	if not functionsSourceBase or not sirensSourceBase or not handlerConfigurationSourceBase then
		log.warn("Could not encode configuration", functionsError, sirensError, handlerConfigurationError)
		return false
	end

	log.debug(
		"Saved configuration for",
		model.Name,
		data,
		{ functionsSourceBase },
		{ sirensSourceBase },
		{ handlerConfigurationSourceBase }
	)
	configuration.functions.Source = exportHeader .. functionsSourceBase
	configuration.sirens.Source = exportHeader .. sirensSourceBase
	configuration.handlerConfiguration.Source = exportHeader .. handlerConfigurationSourceBase
	ChangeHistoryService:SetWaypoint("Saved configuration")
	configuration.data = data

	return true
end

function ChassisHandler.getEditorMetadata(self: ChassisHandler, model: Model): (EditorMetadata?, string?)
	local _, Plugin = self:hasPluginInstalled(model)
	if not Plugin then
		return nil, "EVH is not installed"
	end
	local module = Plugin:FindFirstChild("editorMetadata")
	if not module then
		return { version = 1, initialReviewComplete = false, lights = {} }, nil
	end
	if not module:IsA("ModuleScript") then
		return nil, "Invalid EVH editor metadata module"
	end
	local data, problem = ConfigurationCodec.decode(module.Source)
	if not data then
		return nil, problem
	end
	local parsed = editorMetadataSchema.parse(data)
	if not parsed.ok then
		return nil, typed.formatIssues(parsed.issues)
	end
	return parsed.value :: EditorMetadata, nil
end

function ChassisHandler.saveEditorMetadata(self: ChassisHandler, model: Model, data: EditorMetadata): (boolean, string?)
	local _, Plugin = self:hasPluginInstalled(model)
	if not Plugin then
		return false, "EVH is not installed"
	end
	local parsed = editorMetadataSchema.parse(data)
	if not parsed.ok then
		return false, typed.formatIssues(parsed.issues)
	end
	local source, problem = ConfigurationCodec.encode(parsed.value, true)
	if not source then
		return false, problem
	end
	local existing = Plugin:FindFirstChild("editorMetadata")
	if existing and not existing:IsA("ModuleScript") then
		return false, "Invalid EVH editor metadata module"
	end
	local module = if existing and existing:IsA("ModuleScript") then existing else Instance.new("ModuleScript")
	module.Name = "editorMetadata"
	module.Source = source
	module.Parent = Plugin
	ChangeHistoryService:SetWaypoint("Saved editor metadata")
	return true, nil
end

--- Retrieves the list of possible lights from the current configuration.
--- This includes lights from the configuration, light groups, and any other light names referenced.
function ChassisHandler.getLights(
	currentConfiguration: types.chassisConfiguration,
	model: Instance?,
	metadata: EditorMetadata?
): { string }
	local possibleLights = {}
	for name in LightDiscovery.configuredNames(currentConfiguration) do
		table.insert(possibleLights, name)
	end
	if metadata then
		for name, accepted in metadata.lights do
			if accepted and not table.find(possibleLights, name) then
				table.insert(possibleLights, name)
			end
		end
	end
	if model and VehicleHandler:isValidVehicle(model) then
		if VehicleHandler:isVehicleCustomizable(model) then
			local outfittingFolder = VehicleHandler:getOutfitting(model)
			if outfittingFolder ~= nil then
				for _, lightPart in outfittingFolder.model:GetDescendants() do
					if lightPart:IsA("BasePart") and lightPart.Parent ~= nil and lightPart.Parent.Name == "_LIGHTS" then
						if table.find(possibleLights, lightPart.Name) == nil then
							table.insert(possibleLights, lightPart.Name)
						end
					end
				end
			end
		end
	end

	for _, lightGroup in currentConfiguration.handlerConfiguration.lightGroups do
		local possibleIndex = table.find(possibleLights, lightGroup.name)
		if possibleIndex ~= nil then
			table.remove(possibleLights, possibleIndex)
		end
	end

	LightDiscovery.sort(possibleLights)
	return possibleLights
end

function ChassisHandler.getSirens(model: Instance): { string }
	local sirens: { string } = {}
	for _, sound in model:GetDescendants() do
		if sound:IsA("Sound") then
			table.insert(sirens, sound.Name)
		end
	end
	return SimilarityChecker.sortStringsBySimilarity(sirens, {
		"wail",
		"yelp",
		"priority",
		"phaser",
		"horn",
		"airhorn",
		"hilo",
		"hyper hilo",
		"powercall",
		"pc",
		"powercall plus",
		"pc plus",
		"manual",
		"siren",
		"dual",
	})
end

function ChassisHandler.getBeepSounds(model: Instance): { string }
	local sounds: { string } = {}
	for _, sound in model:GetDescendants() do
		if sound:IsA("Sound") then
			table.insert(sounds, sound.Name)
		end
	end
	return SimilarityChecker.sortStringsBySimilarity(sounds, { "beep", "beep", "click" })
end

type hierarchy = { [string]: hierarchy | boolean }

local function checkForValidHierarchy(parent: Instance, children: hierarchy): boolean
	for name, subChildren in children do
		local child = parent:FindFirstChild(name)
		if not child then
			return false
		end
		if type(subChildren) == "table" then
			if not checkForValidHierarchy(child, subChildren) then
				return false
			end
		end
	end

	return true
end

--- Checks if the given model supports vehicle lights overrides. This is not 100% accurate, it's for warning the user only.
function ChassisHandler.supportsVehicleLightsOverrides(model: Model): boolean
	local plugins = getPluginsFolder(model)
	if plugins == nil then
		return false
	end

	local validTrees: { hierarchy } = {
		-- Epic Lights
		{
			LIGHTS = {
				Values = {
					Lights = true,
					Indicators = {
						Left = true,
						Right = true,
						Hazard = true,
					},
				},
			},
		},
		-- Smeers Lights
		{
			Body = {
				Lights = {
					-- Check only for left and right since not all smeers lights are created equal
					Left = {
						on = true,
					},
					Right = {
						on = true,
					},
				},
			},
		},
	}

	for _, tree in validTrees do
		if checkForValidHierarchy(model, tree) then
			return true
		end
	end

	return false
end

return ChassisHandler
