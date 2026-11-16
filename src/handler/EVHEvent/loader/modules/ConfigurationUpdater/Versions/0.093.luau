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
end

return V0_093
