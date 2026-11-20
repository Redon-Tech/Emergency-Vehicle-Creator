-- Redon Tech Emergency Vehicle Creator, MIT License
local RunService = game:GetService("RunService")
local Fusion = require("../../../../../Packages/fusion")
local RedonUI = require("../../../../../Packages/redon-ui")
local types = require("../../../../types")
local Editor = require("../../../../lib/ConfigurationEditor/FunctionsEditor/FlashersEditor")
local ConfigurationEditor = require("../../../../lib/ConfigurationEditor")
local UserInputHelper = require("../../../../lib/UserInputHelper")
local assets = require("../../../../assets")
local popup = require("../../../popup")
local subPatternEditor = require("./subPatternEditor")

local components = { subPatternEditor = subPatternEditor }
local ROW_HEIGHT = 0.0447761194
local ROW_PITCH = ROW_HEIGHT + 0.0114285714

type Gesture = {
	index: number?,
	anchor: number,
	position: Vector2,
	endpoint: "start" | "end"?,
	original: types.subPattern?,
	moved: boolean,
}

return function(
	baseScope: types.Scope,
	props: {
		section: Editor.FlasherSectionState,
		sectionIndex: number,
		selected: types.selectedPattern,
		size: Fusion.UsedAs<Vector2>,
		viewportPosition: Fusion.UsedAs<Vector2>,
		viewportSize: Fusion.UsedAs<Vector2>,
		selectingRange: Fusion.Value<boolean>,
		drawing: Fusion.Value<number>,
		Enabled: Fusion.UsedAs<boolean>,
	}
): Instance
	local scope = baseScope:innerScope(components)
	local theme = RedonUI.theme.theme:now()
	local position = scope:Value(Vector2.zero)
	local size = scope:Value(Vector2.one)
	local draft = scope:Value(nil :: types.subPattern?)
	local editingIndex = scope:Value(nil :: number?)
	local gesture: Gesture? = nil
	local container: Instance? = nil
	local movementConnection: RBXScriptConnection? = nil

	local function cancel()
		if movementConnection ~= nil then
			movementConnection:Disconnect()
			movementConnection = nil
		end
		if gesture ~= nil then
			gesture = nil
			props.drawing:set(0)
			props.selectingRange:set(false)
		end
		draft:set(nil)
		editingIndex:set(nil)
	end
	table.insert(scope, cancel)
	scope:Observer(props.Enabled):onChange(cancel)
	scope:Observer(props.section.rowCount):onChange(cancel)
	scope:Observer(props.section.subPatterns):onChange(cancel)

	local function save(range: types.subPattern, index: number?)
		ConfigurationEditor.setFlasherSubPattern(
			props.selected.functionId,
			props.selected.patternId,
			props.sectionIndex,
			range,
			index
		)
	end

	local function openEditor(index: number)
		local range = scope.peek(props.section.subPatterns)[index]
		if range == nil then
			return
		end

		popup:customPopup(
			scope,
			scope:subPatternEditor {
				playCount = range.playCount,
				OnSave = function(count)
					local current = scope.peek(props.section.subPatterns)[index]
					if current ~= nil then
						current.playCount = count
						save(current, index)
					end
				end,
				OnRemove = function()
					ConfigurationEditor.removeFlasherSubPattern(
						props.selected.functionId,
						props.selected.patternId,
						props.sectionIndex,
						index
					)
				end,
			}
		)
	end

	local function update(pointer: Vector2)
		if gesture == nil then
			return
		end

		gesture.moved = gesture.moved or (pointer - gesture.position).Magnitude > 3
		if gesture.original ~= nil and (gesture.endpoint == nil or not gesture.moved) then
			return
		end

		local row = math.clamp(
			math.floor((pointer.Y - scope.peek(position).Y) / (scope.peek(size).Y * ROW_PITCH)) + 1,
			1,
			scope.peek(props.section.rowCount)
		)
		local lower = 1
		local upper = scope.peek(props.section.rowCount)
		for index, range in scope.peek(props.section.subPatterns) do
			if index ~= gesture.index then
				if range.endRow < gesture.anchor then
					lower = math.max(lower, range.endRow + 1)
				elseif range.startRow > gesture.anchor then
					upper = math.min(upper, range.startRow - 1)
				end
			end
		end
		row = math.clamp(row, lower, upper)

		local original = gesture.original
		draft:set({
			startRow = if gesture.endpoint == "start" and original
				then math.min(row, original.endRow)
				elseif gesture.endpoint == "end" and original then original.startRow
				else math.min(gesture.anchor, row),
			endRow = if gesture.endpoint == "end" and original
				then math.max(row, original.startRow)
				elseif gesture.endpoint == "start" and original then original.endRow
				else math.max(gesture.anchor, row),
			playCount = if original then original.playCount else 2,
		})
	end

	UserInputHelper.InputBegan(scope, function(input)
		if
			input.UserInputType ~= Enum.UserInputType.MouseButton1
			or not scope.peek(props.Enabled)
			or scope.peek(popup.enabled)
			or scope.peek(props.selectingRange)
		then
			return
		end

		local pointer = Vector2.new(input.Position.X, input.Position.Y)
		local ancestor = if container then container.Parent else nil
		while ancestor ~= nil do
			if ancestor:IsA("GuiObject") then
				if not ancestor.Visible or not ancestor.Interactable then
					return
				end
				local origin = ancestor.AbsolutePosition
				local dimensions = ancestor.AbsoluteSize
				if
					ancestor.ClipsDescendants
					and (
						pointer.X < origin.X
						or pointer.X > origin.X + dimensions.X
						or pointer.Y < origin.Y
						or pointer.Y > origin.Y + dimensions.Y
					)
				then
					return
				end
			end
			ancestor = ancestor.Parent
		end

		local origin = scope.peek(position)
		local dimensions = scope.peek(size)
		local viewport = scope.peek(props.viewportPosition)
		local viewportSize = scope.peek(props.viewportSize)
		if
			pointer.X < origin.X
			or pointer.X > origin.X + dimensions.X
			or pointer.Y < viewport.Y
			or pointer.Y > viewport.Y + viewportSize.Y
		then
			return
		end

		local row = math.floor((pointer.Y - origin.Y) / (dimensions.Y * ROW_PITCH)) + 1
		if row < 1 or row > scope.peek(props.section.rowCount) then
			return
		end

		local active: Gesture = { anchor = row, position = pointer, moved = false }
		for index, range in scope.peek(props.section.subPatterns) do
			if row >= range.startRow and row <= range.endRow then
				active.index = index
				active.original = range
				local top = origin.Y + range.startRow * dimensions.Y * ROW_PITCH
				local bottom = origin.Y + (range.endRow - 1) * dimensions.Y * ROW_PITCH
				if pointer.Y <= top + ROW_HEIGHT then
					active.endpoint = "start"
				elseif pointer.Y >= bottom - ROW_HEIGHT then
					active.endpoint = "end"
				end
				break
			end
		end
		gesture = active
		props.drawing:set(0)
		props.selectingRange:set(true)
		editingIndex:set(active.index)
		update(pointer)

		local widget = if container then container:FindFirstAncestorWhichIsA("PluginGui") else nil
		if widget then
			movementConnection = RunService.Heartbeat:Connect(function()
				update(widget:GetRelativeMousePosition())
			end)
		end
	end)

	UserInputHelper.InputEnded(scope, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 or gesture == nil then
			return
		end

		update(Vector2.new(input.Position.X, input.Position.Y))
		local active = gesture
		local range = scope.peek(draft)
		cancel()

		if active == nil then
			return
		end

		if active.index ~= nil and not active.moved then
			openEditor(active.index)
		elseif range ~= nil then
			local original = active.original
			if original == nil or range.startRow ~= original.startRow or range.endRow ~= original.endRow then
				save(range, active.index)
			end
		end
	end)

	container = scope:base {
		Name = "RowGutter",
		Size = scope:Computed(function(use)
			return UDim2.new(0, 0.0187165775 * use(props.size).X, 1, 0)
		end),
		LayoutOrder = 0,
		BackgroundTransparency = 1,
		[Fusion.Out "AbsolutePosition"] = position :: unknown,
		[Fusion.Out "AbsoluteSize"] = size :: unknown,

		[Fusion.Children] = Fusion.Child {
			scope:base {
				Name = "RowNumbers",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 3,
				[Fusion.Children] = Fusion.Child {
					scope:New("UIListLayout") {
						Padding = UDim.new(0.0114285714, 0),
						SortOrder = Enum.SortOrder.LayoutOrder,
					},

					scope:ForPairs(
						scope:Computed(function(use)
							return table.create(use(props.section.rowCount), true)
						end),
						function(_, rowScope: types.Scope, row: number)
							return row,
								rowScope:textLabel {
									Size = UDim2.fromScale(1, ROW_HEIGHT),
									BackgroundTransparency = 1,
									Text = tostring(row),
									TextColor3 = theme.colors.subtext0,
									TextScaled = true,
									MaxTextSize = 17,
									TextXAlignment = Enum.TextXAlignment.Center,
									FontWeight = Enum.FontWeight.Regular,
									LayoutOrder = row,
									ZIndex = 4,
								}
						end
					),
				},
			},

			scope:ForPairs(
				scope:Computed(function(use)
					return table.create(#use(props.section.subPatterns) + 1, true)
				end),
				function(use, rangeScope: types.Scope, index: number): (number, Instance?)
					local ranges = use(props.section.subPatterns)
					local currentDraft = use(draft)
					local range = if currentDraft and index == (use(editingIndex) or (#ranges + 1))
						then currentDraft
						else ranges[index]
					if range == nil then
						return index, nil
					end

					return index,
						rangeScope:New("ImageLabel") {
							Name = "SubPattern",
							Position = UDim2.fromScale(0.05, (range.startRow - 1) * ROW_PITCH),
							Size = UDim2.fromScale(1, (range.endRow - range.startRow) * ROW_PITCH + ROW_HEIGHT),
							BackgroundTransparency = 1,
							Image = assets.images.elsCreator.box,
							ImageColor3 = theme.colors.text,
							ResampleMode = Enum.ResamplerMode.Pixelated,
							ScaleType = Enum.ScaleType.Slice,
							SliceCenter = Rect.new(2, 2, 18, 33),
							ZIndex = 2,
						}
				end
			),
		},
	}

	return container :: Instance
end
