-- Redon Tech Emergency Vehicle Creator, MIT License

local Types = require("@self/Types")

local VehicleLightsHandler = {
	TurnSignalCallbacks = {} :: { Types.TurnSignalCallback },
	HeadlightCallbacks = {} :: { Types.HeadlightCallback },
}

function VehicleLightsHandler.onTurnSignal(
	self: typeof(VehicleLightsHandler),
	callback: Types.TurnSignalCallback
): () -> ()
	table.insert(self.TurnSignalCallbacks, callback)
	return function()
		local index = table.find(self.TurnSignalCallbacks, callback)
		if index then
			table.remove(self.TurnSignalCallbacks, index)
		end
	end
end

function VehicleLightsHandler.onHeadlight(
	self: typeof(VehicleLightsHandler),
	callback: Types.HeadlightCallback
): () -> ()
	table.insert(self.HeadlightCallbacks, callback)
	return function()
		local index = table.find(self.HeadlightCallbacks, callback)
		if index then
			table.remove(self.HeadlightCallbacks, index)
		end
	end
end

function VehicleLightsHandler.init(vehicle: Instance)
	local callbacks: Types.Callbacks = {
		TurnSignal = function(...)
			for _, callback in ipairs(VehicleLightsHandler.TurnSignalCallbacks) do
				callback(...)
			end
		end,
		Headlight = function(...)
			for _, callback in ipairs(VehicleLightsHandler.HeadlightCallbacks) do
				callback(...)
			end
		end,
	}

	for _, adapter in pairs(script.adapters:GetChildren()) do
		if adapter:IsA("ModuleScript") then
			local adapterFunction = require(adapter) :: any
			if typeof(adapterFunction) == "function" then
				adapterFunction(vehicle, callbacks)
			end
		end
	end
end

return VehicleLightsHandler
