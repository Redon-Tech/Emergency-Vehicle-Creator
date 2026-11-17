-- Redon Tech Emergency Vehicle Creator, MIT License
local Fusion = require("../../../Packages/fusion")
local RedonUI = require("../../../Packages/redon-ui")
local UserInputHelper = require("../../lib/UserInputHelper")
local types = require("../../types")

type Props = {
	Names: Fusion.UsedAs<{ string }>,
	Selected: Fusion.UsedAs<{ string }>,
	OnChange: ({ string }) -> (),
	Size: Fusion.UsedAs<Vector2>,
	ZIndex: number?,
}

return function(scope: types.Scope, props: Props): Fusion.Child
	local theme = RedonUI.theme.theme:now()
	local lastName: string? = nil
	local shiftHeld = false

	UserInputHelper.InputBegan(scope, function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift then
			shiftHeld = true
		end
	end)

	UserInputHelper.InputEnded(scope, function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift then
			shiftHeld = false
		end
	end)

	local function clicked(index: number, name: string)
		local names = scope.peek(props.Names)
		local selected = table.clone(scope.peek(props.Selected))
		local adding = table.find(selected, name) == nil
		local first = index

		if shiftHeld then
			first = if lastName then table.find(names, lastName) or index else index
		end

		for i = math.min(first, index), math.max(first, index) do
			local found = table.find(selected, names[i])
			if adding and not found then
				table.insert(selected, names[i])
			elseif not adding and found then
				table.remove(selected, found)
			end
		end

		lastName = name
		props.OnChange(selected)
	end

	return Fusion.Child {
		scope:New("UIGridLayout") {
			CellSize = scope:Computed(function(use)
				local size: Vector2 = use(props.Size)
				local width = math.max(1, size.X - 16)
				local columns = math.max(1, math.floor(width / 110))
				return UDim2.fromOffset((width - (columns - 1) * 8) / columns, 36)
			end),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		},
		scope:New("UIPadding") {
			PaddingLeft = UDim.new(0, 5),
			PaddingRight = UDim.new(0, 5),
			PaddingTop = UDim.new(0, 5),
			PaddingBottom = UDim.new(0, 5),
		},
		scope:ForPairs(props.Names, function(_, rowScope: types.Scope, index: number, name: string)
			return index,
				rowScope:textButton {
					Text = name,
					TextScaled = true,
					MaxTextSize = 20,
					FontWeight = Enum.FontWeight.Regular,
					TextXAlignment = Enum.TextXAlignment.Left,
					BackgroundColor3 = theme.colors.crust,
					Border = 1,
					CornerRadius = UDim.new(0, 5),
					Reactive = true,
					LayoutOrder = index,
					ZIndex = props.ZIndex or 1,
					[Fusion.OnEvent "Activated"] = function()
						clicked(index, name)
					end :: unknown,
					[Fusion.Children] = Fusion.Child {
						rowScope:checkBox {
							Size = UDim2.fromOffset(22, 22),
							AnchorPoint = Vector2.new(1, 0.5),
							Position = UDim2.new(1, -5, 0.5, 0),
							BackgroundColor3 = theme.colors.crust,
							CornerRadius = UDim.new(0, 4),
							Border = 1,
							BorderColor3 = theme.colors.white,
							SelectedColor3 = theme.colors.blue,
							SelectedCheckColor3 = theme.colors.crust,
							ZIndex = (props.ZIndex or 1) + 1,
							Enabled = rowScope:Computed(function(use)
								return table.find(use(props.Selected), name) ~= nil
							end),
							[Fusion.OnEvent "Activated"] = function()
								clicked(index, name)
							end,
						},
					},
				}
		end),
	}
end
