-- Redon Tech Emergency Vehicle Creator, MIT License
local Fusion = require("../../../Packages/fusion")
local RedonUI = require("../../../Packages/redon-ui")
local LightDiscovery = require("../../lib/LightDiscovery")
local ChassisHandler = require("../../lib/ChassisHandler")
local UIState = require("../../lib/UIState")
local popup = require("../popup")
local types = require("../../types")
local lightSelector = require("./lightSelector")

type Props = {
	Vehicle: Model,
	Metadata: ChassisHandler.EditorMetadata,
	Scan: LightDiscovery.Scan,
	Manual: boolean,
	OnSaved: () -> (),
}

return function(scope: types.Scope, props: Props): Instance
	local metadata, scan, manual = props.Metadata, props.Scan, props.Manual
	local _, installedPlugin = ChassisHandler:hasPluginInstalled(props.Vehicle)
	local selectionPopup: Instance
	local theme = RedonUI.theme.theme:now()
	local search = scope:Value("")
	local showAll = scope:Value(false)
	local message = scope:Value("")
	local size = scope:Value(Vector2.one)
	local selectedNames = {}
	for name, accepted in metadata.lights do
		if accepted then
			table.insert(selectedNames, name)
		end
	end
	for name in scan.configured do
		if metadata.lights[name] == nil and not table.find(selectedNames, name) then
			table.insert(selectedNames, name)
		end
	end
	local selected = scope:Value(selectedNames)
	local initial: { string } = if manual or not metadata.initialReviewComplete then scan.suggested else scan.pending
	local reviewed = {}
	local visible = scope:Computed(function(use)
		local names: { string } = if use(showAll) then scan.all else initial
		local query = use(search):lower()
		local result = {}
		for _, name in names do
			if name:lower():find(query, 1, true) then
				table.insert(result, name)
			end
		end
		return result
	end)
	scope:Observer(visible):onBind(function()
		for _, name in scope.peek(visible) do
			reviewed[name] = true
		end
	end)

	local function save()
		local _, currentPlugin = ChassisHandler:hasPluginInstalled(props.Vehicle)

		if scope.peek(UIState.currentVehicle) ~= props.Vehicle or currentPlugin ~= installedPlugin then
			message:set("The active vehicle changed")
			return
		end

		local currentMetadata, readError = ChassisHandler:getEditorMetadata(props.Vehicle)
		if not currentMetadata then
			message:set(readError or "Could not read editor metadata")
			return
		end

		for name in reviewed do
			currentMetadata.lights[name] = table.find(scope.peek(selected), name) ~= nil
		end

		currentMetadata.initialReviewComplete = true
		local saved, problem = ChassisHandler:saveEditorMetadata(props.Vehicle, currentMetadata)
		if not saved then
			message:set(problem or "Could not save lights")
			return
		end

		props.OnSaved()
		popup:removePopup(selectionPopup)
	end

	selectionPopup = scope:base {
		Size = UDim2.fromScale(0.38, 0.4),
		BackgroundColor3 = theme.colors.base,
		Border = 1,
		CornerRadius = UDim.new(0, 15),
		ZIndex = 5001,

		[Fusion.Children] = {
			scope:textLabel {
				Size = UDim2.new(1, -24, 0, 36),
				Position = UDim2.fromOffset(12, 8),
				Text = if manual
					then "Select vehicle lights"
					elseif metadata.initialReviewComplete then "Are these new parts lights?"
					else "Select your vehicles emergency lights",
				TextScaled = true,
				MaxTextSize = 26,
				FontWeight = Enum.FontWeight.Bold,
				ZIndex = 5002,
			},
			scope:textBox {
				Size = UDim2.new(1, -180, 0, 32),
				Position = UDim2.fromOffset(12, 50),
				Text = search,
				[Fusion.Out "Text"] = search,
				PlaceholderText = "Search Parts",
				TextScaled = true,
				MaxTextSize = 25,
				ClearTextOnFocus = false,
				BackgroundColor3 = theme.colors.crust,
				Border = 1,
				CornerRadius = UDim.new(0, 5),
				ZIndex = 5002,
				TextXAlignment = Enum.TextXAlignment.Left,
			},
			scope:textButton {
				Size = UDim2.fromOffset(144, 32),
				Position = UDim2.new(1, -156, 0, 50),
				Text = scope:Computed(function(use)
					return if use(showAll) then "Show suggested" else "Show all parts"
				end),
				TextScaled = true,
				MaxTextSize = 20,
				Reactive = true,
				BackgroundColor3 = theme.colors.crust,
				Border = 1,
				CornerRadius = UDim.new(0, 5),
				ZIndex = 5002,
				[Fusion.OnEvent "Activated"] = function()
					showAll:set(not scope.peek(showAll))
				end,
			},
			scope:base {
				ClassName = "ScrollingFrame",
				Size = UDim2.new(1, -24, 1, -175),
				Position = UDim2.fromOffset(12, 94),
				BackgroundTransparency = 1,
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = theme.colors.text,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				ZIndex = 5002,
				[Fusion.Out "AbsoluteSize"] = size :: unknown,
				[Fusion.Children] = lightSelector(scope, {
					Names = visible,
					Selected = selected,
					Size = size,
					ZIndex = 5003,
					OnChange = function(names)
						selected:set(names)
					end,
				}),
			},
			scope:textLabel {
				Size = UDim2.new(1, -24, 0, 28),
				Position = UDim2.new(0, 12, 1, -76),
				Text = scope:Computed(function(use)
					local problem = use(message)
					return if problem ~= "" then problem elseif #use(visible) == 0 then "No matching parts" else ""
				end),
				TextScaled = true,
				MaxTextSize = 16,
				ZIndex = 5002,
			},
			scope:textButton {
				Size = UDim2.fromOffset(120, 34),
				Position = UDim2.new(0.5, -128, 1, -44),
				Text = "Cancel",
				TextScaled = true,
				MaxTextSize = 22,
				Reactive = true,
				BackgroundColor3 = theme.colors.crust,
				Border = 1,
				CornerRadius = UDim.new(0, 5),
				ZIndex = 5002,
				[Fusion.OnEvent "Activated"] = function()
					popup:removePopup(selectionPopup)
				end,
			},
			scope:textButton {
				Size = UDim2.fromOffset(120, 34),
				Position = UDim2.new(0.5, 8, 1, -44),
				Text = "Confirm",
				TextScaled = true,
				MaxTextSize = 22,
				Reactive = true,
				BackgroundColor3 = theme.colors.crust,
				Border = 1,
				CornerRadius = UDim.new(0, 5),
				ZIndex = 5002,
				[Fusion.OnEvent "Activated"] = save,
			},
		},
	}

	return selectionPopup
end
