--!strict
--!optimize 2
--!native
-- Redon Tech Emergency Vehicle Creator, MIT License

local types = require("../types")

type flashers = {
	flash: (vehicle: Instance, functionId: number, lightName: string, color: types.elsColor) -> (),
	processPattern: (pattern: types.pattern) -> (),
}
local flashers = {} :: flashers

function flashers.processPattern(pattern: types.pattern)
	for _, flasherSection in pairs(pattern.flashers) do
		if flasherSection.rowCount <= 0 then
			continue
		end
		local nextRow = if flasherSection.waitTime <= 0
			then ((flasherSection.currentRow or 0) % flasherSection.rowCount) + 1
			else math.floor(((pattern.patternTime / flasherSection.waitTime) % flasherSection.rowCount) + 1)
		if (flasherSection.currentRow or 0) >= flasherSection.rowCount and pattern.patternSettings.flashersStop then
			continue
		end
		if nextRow ~= flasherSection.currentRow then
			for _, column in pairs(flasherSection.columns) do
				flashers.flash(pattern.vehicle, pattern.functionId, column.lightName, column.rows[nextRow])
			end
			flasherSection.currentRow = nextRow
		end
	end
end

return flashers
