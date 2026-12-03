-- Redon Tech Emergency Vehicle Creator, MIT License

local RunService = game:GetService("RunService")

local Fusion = require("../../../../Packages/fusion")
local ConfigurationEditor = require("../../../lib/ConfigurationEditor")
local types = require("../../../types")

return function(
	scope: types.Scope,
	playing: Fusion.UsedAs<boolean>,
	lightName: Fusion.UsedAs<string>,
	colorCommand: Fusion.UsedAs<number?>,
	patternSettings: Fusion.UsedAs<types.lightFlashSettings?>
)
	local previewColorId = scope:Value<<number?>>(nil)
	local output = scope:Value(0)
	local targetOutput = 0
	local fadeOutDuration = 0
	local hasOnCommand = false
	local fadeConnection: RBXScriptConnection? = nil

	local function stopFade()
		if fadeConnection then
			fadeConnection:Disconnect()
			fadeConnection = nil
		end
	end
	table.insert(scope, stopFade)

	local fadeRequest = scope:Computed(function(use): {
		colorId: number,
		targetOutput: number,
		duration: number,
		fadeOutDuration: number,
	}?
		if not use(playing) then
			return nil
		end

		local colorId = use(colorCommand)
		if colorId == nil then
			return nil
		end

		local configuration = use(ConfigurationEditor.current)
		local globalSettings = if configuration then use(configuration.handlerConfiguration.lightFlashSettings) else nil
		local setting =
			ConfigurationEditor.resolveLightFlashSetting(globalSettings, use(patternSettings), use(lightName))

		return {
			colorId = colorId,
			targetOutput = (if colorId == 0 then setting.offOutput else setting.onOutput) / 100,
			duration = if colorId == 0 then setting.fadeOut else setting.fadeIn,
			fadeOutDuration = setting.fadeOut,
		}
	end)

	scope:Observer(fadeRequest):onBind(function()
		local request = scope.peek(fadeRequest)
		local startOutput = scope.peek(output)
		local stopping = not scope.peek(playing)

		if request then
			fadeOutDuration = request.fadeOutDuration
			if request.colorId ~= 0 then
				hasOnCommand = true
				previewColorId:set(request.colorId)
			end
		elseif stopping then
			hasOnCommand = false
		else
			return
		end

		local nextOutput = if request and hasOnCommand then request.targetOutput else 0
		if nextOutput == targetOutput and not stopping and (hasOnCommand or startOutput == 0) then
			return
		end

		stopFade()
		targetOutput = nextOutput

		local duration = if request then (if hasOnCommand then request.duration else 0) else fadeOutDuration
		if duration == 0 or startOutput == targetOutput then
			output:set(targetOutput)
			if not hasOnCommand then
				previewColorId:set(nil)
			end

			return
		end

		local elapsedTime = 0
		fadeConnection = RunService.Heartbeat:Connect(function(deltaTime)
			elapsedTime += deltaTime
			local progress = math.min(elapsedTime / duration, 1)
			output:set(math.lerp(startOutput, targetOutput, progress))

			if progress == 1 then
				stopFade()
				if not scope.peek(playing) then
					previewColorId:set(nil)
				end
			end
		end)
	end)

	return previewColorId, output
end
