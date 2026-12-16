-- Redon Tech Emergency Vehicle Creator, MIT License
local V0_093 = { version = 0.093 }

function V0_093.update(data: any)
	local configuration = data.handlerConfiguration
	if configuration.lightConfiguration == nil then
		configuration.lightConfiguration = configuration.configuration
	end
	configuration.configuration = nil
	if configuration.beepSound == nil then
		configuration.beepSound = ""
	end

	if configuration.sirensConfig == nil then
		configuration.sirensConfig = {
			killOnExit = false,
			killKeybind = Enum.KeyCode.None,
		}
	end

	for _, func in pairs(data.functions) do
		for _, pattern in pairs(func.patterns) do
			if pattern.patternSettings == nil then
				pattern.patternSettings = {
					flashersStop = false,
				}
			end
		end

		for _, activation in pairs(func.activations) do
			if activation.type == "Conditional" then
				-- Conditionals weren't avaliable but technically typed, so someone could have put them in the configuration.
				table.remove(func.activations, table.find(func.activations, activation))
			end
		end
	end

	if configuration.lightConfiguration.shouldChangeEmissives == nil then
		configuration.lightConfiguration.shouldChangeEmissives = false
	end

	for _, color in pairs(configuration.colors) do
		if color.emissiveColor == nil then
			color.emissiveColor = color.lightoColor
		end
	end
end

return V0_093
