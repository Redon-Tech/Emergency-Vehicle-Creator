-- Redon Tech Emergency Vehicle Creator, MIT License

local Types = require("../Types")

local function registerLight(light: Instance?, callback: (state: boolean) -> ())
	if light then
		local state = light:FindFirstChild("on")
		if state and state:IsA("BoolValue") then
			state:GetPropertyChangedSignal("Value"):Connect(function()
				callback(state.Value)
			end)
			callback(state.Value)
		end
	end
end

return function(car: Instance, callbacks: Types.Callbacks)
	local Body = car:FindFirstChild("Body")
	if not Body then
		return
	end
	local Lights = Body:FindFirstChild("Lights")
	if not Lights then
		return
	end

	registerLight(Lights:FindFirstChild("Headlight") or Lights:FindFirstChild("Lowbeam"), function(state)
		callbacks.Headlight(state)
	end)

	registerLight(Lights:FindFirstChild("Left"), function(state)
		callbacks.TurnSignal("Left", state)
	end)
	registerLight(Lights:FindFirstChild("Right"), function(state)
		callbacks.TurnSignal("Right", state)
	end)
	registerLight(Lights:FindFirstChild("Hazard"), function(state)
		callbacks.TurnSignal("Hazard", state)
	end)
end
