-- Redon Tech Emergency Vehicle Creator, MIT License

local Types = require("../Types")

local function registerLight<T>(state: Instance?, callback: (state: T) -> ())
	if state then
		if state:IsA("BoolValue") or state:IsA("NumberValue") then
			state:GetPropertyChangedSignal("Value"):Connect(function()
				callback(state.Value :: any)
			end)
			callback(state.Value :: any)
		end
	end
end

return function(car: Instance, callbacks: Types.Callbacks)
	local LIGHTS = car:FindFirstChild("LIGHTS")
	if not LIGHTS then
		return
	end
	local Values = LIGHTS:FindFirstChild("Values")
	if not Values then
		return
	end

	registerLight(Values:FindFirstChild("Lights"), function(state)
		callbacks.Headlight(if typeof(state) == "number" then state > 0 else state)
	end)

	local Indicators = Values:FindFirstChild("Indicators")
	if not Indicators then
		return
	end

	registerLight(Indicators:FindFirstChild("Left"), function(state)
		callbacks.TurnSignal("Left", state)
	end)
	registerLight(Indicators:FindFirstChild("Right"), function(state)
		callbacks.TurnSignal("Right", state)
	end)
	registerLight(Indicators:FindFirstChild("Hazard"), function(state)
		callbacks.TurnSignal("Hazard", state)
	end)
end
