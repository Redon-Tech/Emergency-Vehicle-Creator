-- Redon Tech Emergency Vehicle Creator, MIT License
local V0_02 = { version = 0.02 }

function V0_02.update(data: any)
	local configuration = data.handlerConfiguration
	local optimizations = configuration.optimizations
	if optimizations == nil then
		return
	end

	configuration.configuration = {
		shouldChangeNeons = optimizations.shouldChangeNeons,
		shouldChangeLights = optimizations.shouldChangeLights,
		shouldChangeLightos = optimizations.shouldChangeLightos,
		partTransparency = 0.011,
	}
	configuration.optimizations = nil
end

return V0_02
