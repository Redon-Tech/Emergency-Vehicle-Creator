-- Redon Tech Emergency Vehicle Creator, MIT License
local log = require("../../../log")
local types = require("../../../types")
local UIState = require("../../UIState")
local Fusion = require("../../../../Packages/fusion")

export type FlasherColumnState = {
	lightName: Fusion.Value<string>,
	rows: Fusion.Value<{ number }>,
}

export type FlasherSectionState = {
	subPatterns: Fusion.Value<{ types.subPattern }>,
	waitTime: Fusion.Value<number>,
	rowCount: Fusion.Value<number>,
	columns: Fusion.Value<{ FlasherColumnState }>,
}

export type FlashersState = Fusion.Value<{ FlasherSectionState }>

local FlashersEditor = {}

local function flasherColumnToState(scope: types.Scope, column: types.flasherColumn): FlasherColumnState
	return {
		lightName = scope:Value(column.lightName),
		rows = scope:Value(table.clone(column.rows)),
	}
end

local function flasherSectionToState(scope: types.Scope, section: types.flasherSection): FlasherSectionState
	local subPatterns: { types.subPattern } = section.subPatterns or {}
	table.sort(subPatterns, function(a, b)
		return a.startRow < b.startRow
	end)

	local columns = {}
	for _, column in ipairs(section.columns) do
		table.insert(columns, flasherColumnToState(scope, column))
	end

	return {
		waitTime = scope:Value(section.waitTime),
		subPatterns = scope:Value(subPatterns),
		rowCount = scope:Value(section.rowCount),
		columns = scope:Value(columns),
	}
end

function FlashersEditor.toState(scope: types.Scope, flashers: { types.flasherSection }): FlashersState
	local flasherSections = {}
	for _, section in ipairs(flashers) do
		table.insert(flasherSections, flasherSectionToState(scope, section))
	end

	return scope:Value(flasherSections)
end

function FlashersEditor.fromState(scope: types.Scope, flashersState: FlashersState): { types.flasherSection }
	local flashers: { types.flasherSection } = {}
	for _, flasherSectionState in ipairs(scope.peek(flashersState)) do
		local subPatterns = scope.peek(flasherSectionState.subPatterns)
		local columns: { types.flasherColumn } = {}
		for _, columnState in ipairs(scope.peek(flasherSectionState.columns)) do
			table.insert(columns, {
				lightName = scope.peek(columnState.lightName),
				rows = table.clone(scope.peek(columnState.rows)),
			})
		end
		table.insert(flashers, {
			waitTime = scope.peek(flasherSectionState.waitTime),
			subPatterns = if #subPatterns > 0 then subPatterns else nil,
			rowCount = scope.peek(flasherSectionState.rowCount),
			columns = columns,
		})
	end
	return flashers
end

function FlashersEditor.createActions(
	getContext: (functionId: number, patternIndex: number) -> (types.Scope, FlashersState)
)
	local actions = {}

	function actions.addFlasherSection(
		functionId: number,
		patternIndex: number,
		section: types.flasherSection,
		atPoint: number?
	)
		local scope, state = getContext(functionId, patternIndex)

		local flasherSections = scope.peek(state)
		table.insert(flasherSections, atPoint or #flasherSections + 1, flasherSectionToState(scope, section))
		state:set(flasherSections)
		UIState.unsavedChanges:set(true)
	end

	function actions.removeFlasherSection(functionId: number, patternIndex: number, sectionIndex: number)
		local scope, state = getContext(functionId, patternIndex)

		local flasherSections = scope.peek(state)
		table.remove(flasherSections, sectionIndex)
		state:set(flasherSections)
		UIState.unsavedChanges:set(true)
	end

	local function getFlasherSectionState(
		functionId: number,
		patternIndex: number,
		sectionIndex: number
	): FlasherSectionState
		local scope, state = getContext(functionId, patternIndex)

		local flasherSections = scope.peek(state)
		local sectionState = flasherSections[sectionIndex]
		if sectionState == nil then
			error(
				`No flasher section found at index {sectionIndex} for patternIndex {patternIndex} and functionId {functionId}`
			)
		end

		return sectionState
	end

	function actions.setFlasherSubPattern(
		functionId: number,
		patternIndex: number,
		sectionIndex: number,
		range: types.subPattern,
		rangeIndex: number?
	)
		local scope = getContext(functionId, patternIndex)
		local section = getFlasherSectionState(functionId, patternIndex, sectionIndex)
		local ranges = scope.peek(section.subPatterns)
		if rangeIndex ~= nil and ranges[rangeIndex] == nil then
			return
		end
		if
			range.startRow % 1 ~= 0
			or range.endRow % 1 ~= 0
			or range.playCount % 1 ~= 0
			or range.startRow < 1
			or range.endRow < range.startRow
			or range.endRow > scope.peek(section.rowCount)
			or range.playCount < 1
			or range.playCount >= math.huge
		then
			log.warn("Invalid flasher sub-pattern")
			return
		end

		for index, existing in ranges do
			if index ~= rangeIndex and range.startRow <= existing.endRow and range.endRow >= existing.startRow then
				log.warn("Flasher sub-patterns cannot overlap")
				return
			end
		end

		ranges[rangeIndex or (#ranges + 1)] = range
		table.sort(ranges, function(a, b)
			return a.startRow < b.startRow
		end)
		section.subPatterns:set(ranges)
		UIState.unsavedChanges:set(true)
	end

	function actions.removeFlasherSubPattern(
		functionId: number,
		patternIndex: number,
		sectionIndex: number,
		rangeIndex: number
	)
		local scope = getContext(functionId, patternIndex)
		local section = getFlasherSectionState(functionId, patternIndex, sectionIndex)
		local ranges = scope.peek(section.subPatterns)
		if ranges[rangeIndex] == nil then
			return
		end

		table.remove(ranges, rangeIndex)
		section.subPatterns:set(ranges)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateFlasherSectionWaitTime(
		functionId: number,
		patternIndex: number,
		sectionIndex: number,
		newWaitTime: number
	)
		local sectionState = getFlasherSectionState(functionId, patternIndex, sectionIndex)

		sectionState.waitTime:set(newWaitTime)
		UIState.unsavedChanges:set(true)
	end

	function actions.addSectionRow(functionId: number, patternIndex: number, sectionIndex: number)
		local scope = getContext(functionId, patternIndex)
		local sectionState = getFlasherSectionState(functionId, patternIndex, sectionIndex)

		local currentRowCount = scope.peek(sectionState.rowCount)
		sectionState.rowCount:set(currentRowCount + 1)
		UIState.unsavedChanges:set(true)

		local columns = scope.peek(sectionState.columns)
		for _, column in ipairs(columns) do
			local rows = scope.peek(column.rows)
			table.insert(rows, 0)
			column.rows:set(rows)
			UIState.unsavedChanges:set(true)
		end
	end

	function actions.removeSectionRow(functionId: number, patternIndex: number, sectionIndex: number, rowIndex: number)
		local scope = getContext(functionId, patternIndex)
		local sectionState = getFlasherSectionState(functionId, patternIndex, sectionIndex)

		local currentRowCount = scope.peek(sectionState.rowCount)
		if rowIndex < 1 or rowIndex > currentRowCount or rowIndex % 1 ~= 0 then
			log.warn(
				`Cannot remove invalid row {rowIndex} from section with {currentRowCount} rows for sectionIndex {sectionIndex}, patternIndex {patternIndex}, and functionId {functionId}`
			)
			return
		end
		local columns = scope.peek(sectionState.columns)
		for _, column in ipairs(columns) do
			local rows = scope.peek(column.rows)
			if rowIndex < 1 or rowIndex > #rows then
				log.warn(
					`Row index {rowIndex} is out of bounds for column with {#rows} rows in sectionIndex {sectionIndex}, patternIndex {patternIndex}, and functionId {functionId}`
				)
				return
			end
		end

		local ranges = scope.peek(sectionState.subPatterns)
		local rangesChanged = false
		for index = #ranges, 1, -1 do
			local range = ranges[index]
			rangesChanged = rangesChanged or rowIndex <= range.endRow
			if rowIndex < range.startRow then
				range.startRow -= 1
				range.endRow -= 1
			elseif rowIndex <= range.endRow then
				range.endRow -= 1
			end
			if range.startRow > range.endRow then
				table.remove(ranges, index)
			end
		end
		if rangesChanged then
			sectionState.subPatterns:set(ranges)
		end
		sectionState.rowCount:set(currentRowCount - 1)
		UIState.unsavedChanges:set(true)
		for _, column in ipairs(columns) do
			local rows = scope.peek(column.rows)
			table.remove(rows, rowIndex)
			column.rows:set(rows)
			UIState.unsavedChanges:set(true)
		end
	end

	function actions.addFlasherColumn(
		functionId: number,
		patternIndex: number,
		sectionIndex: number,
		column: types.flasherColumn,
		atPoint: number?
	)
		local scope = getContext(functionId, patternIndex)
		local sectionState = getFlasherSectionState(functionId, patternIndex, sectionIndex)

		local columns = scope.peek(sectionState.columns)
		table.insert(columns, atPoint or #columns + 1, flasherColumnToState(scope, column))
		sectionState.columns:set(columns)
		UIState.unsavedChanges:set(true)
	end

	function actions.removeFlasherColumn(
		functionId: number,
		patternIndex: number,
		sectionIndex: number,
		columnIndex: number
	)
		local scope = getContext(functionId, patternIndex)
		local sectionState = getFlasherSectionState(functionId, patternIndex, sectionIndex)

		local columns = scope.peek(sectionState.columns)
		table.remove(columns, columnIndex)
		sectionState.columns:set(columns)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateFlasherColumnLightName(
		functionId: number,
		patternIndex: number,
		sectionIndex: number,
		columnIndex: number,
		newLightName: string
	)
		local scope = getContext(functionId, patternIndex)
		local sectionState = getFlasherSectionState(functionId, patternIndex, sectionIndex)

		local columns = scope.peek(sectionState.columns)
		local columnState = columns[columnIndex]
		if columnState == nil then
			log.warn(
				`No flasher column found at index {columnIndex} for sectionIndex {sectionIndex}, patternIndex {patternIndex}, and functionId {functionId}`
			)
			return
		end

		columnState.lightName:set(newLightName)
		UIState.unsavedChanges:set(true)
	end

	function actions.updateFlasherColumnRow(
		functionId: number,
		patternIndex: number,
		sectionIndex: number,
		columnIndex: number,
		rowIndex: number,
		newRowValue: number
	)
		local scope = getContext(functionId, patternIndex)
		local sectionState = getFlasherSectionState(functionId, patternIndex, sectionIndex)

		local columns = scope.peek(sectionState.columns)
		local columnState = columns[columnIndex]
		if columnState == nil then
			log.warn(
				`No flasher column found at index {columnIndex} for sectionIndex {sectionIndex}, patternIndex {patternIndex}, and functionId {functionId}`
			)
			return
		end

		local rows = table.clone(scope.peek(columnState.rows))
		if rows[rowIndex] == nil then
			log.warn(
				`No flasher row found at index {rowIndex} for columnIndex {columnIndex}, sectionIndex {sectionIndex}, patternIndex {patternIndex}, and functionId {functionId}`
			)
			return
		end
		rows[rowIndex] = newRowValue
		columnState.rows:set(rows)
		UIState.unsavedChanges:set(true)
	end

	return actions
end

return FlashersEditor
