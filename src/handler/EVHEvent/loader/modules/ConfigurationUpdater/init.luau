-- Redon Tech Emergency Vehicle Creator, MIT License
local V0_02 = require("./ConfigurationUpdater/Versions/0.02")
local V0_05 = require("./ConfigurationUpdater/Versions/0.05")
local V0_093 = require("./ConfigurationUpdater/Versions/0.093")

-- Version format: minor.{if rc then 0 else 1}patch.
local ConfigurationUpdater = { version = 0.093 }
local updates = { V0_02, V0_05, V0_093 }

function ConfigurationUpdater.update(data: any)
	assert(type(data) == "table", "Configuration must be a table")
	local configuration = data.handlerConfiguration
	assert(type(configuration) == "table", "handlerConfiguration must be a table")
	if configuration.version == nil then
		configuration.version = 0
	end
	local sourceVersion = configuration.version
	assert(type(sourceVersion) == "number", "handlerConfiguration.version must be a number")

	for _, update in updates do
		if sourceVersion < update.version and update.version <= ConfigurationUpdater.version then
			print(string.format("Updating configuration from version %.3f to %.3f", sourceVersion, update.version))
			update.update(data)
		end
	end
end

return ConfigurationUpdater
