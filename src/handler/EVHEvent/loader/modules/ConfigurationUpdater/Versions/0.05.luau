-- Redon Tech Emergency Vehicle Creator, MIT License
local V0_05 = { version = 0.05 }

function V0_05.update(data: any)
	local configuration = data.handlerConfiguration
	local lightConfiguration = configuration.lightConfiguration or configuration.configuration
	if lightConfiguration.shouldChangeParticleEmitters == nil then
		lightConfiguration.shouldChangeParticleEmitters = false
	end
end

return V0_05
