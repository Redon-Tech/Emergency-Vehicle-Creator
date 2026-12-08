-- Redon Tech Emergency Vehicle Creator, MIT License

local Fusion = require("../../../../../Packages/fusion")
local RedonUI = require("../../../../../Packages/redon-ui")
local ConfigurationEditor = require("../../../../lib/ConfigurationEditor")
local types = require("../../../../types")
local controls = require("../controls")
local createChildren = require("../createChildren")

type LightEntry = { name: string? }
type FieldKey = "fadeIn" | "fadeOut" | "onOutput" | "offOutput"
type props = {
	GlobalSettings: Fusion.UsedAs<types.lightFlashSettings?>,
	PatternSettings: Fusion.UsedAs<types.lightFlashSettings?>?,
	Lights: Fusion.UsedAs<{ string }>,
	Scale: Fusion.UsedAs<number>?,
	ViewportHeight: Fusion.UsedAs<number>?,
	Title: string?,
	CloseText: string?,
	OnClose: (() -> ())?,
	Visible: Fusion.UsedAs<boolean>?,
	OnChange: (string?, types.lightFlashSetting?) -> boolean,
}

local settingFields: { { key: FieldKey, label: string, maximum: number } } = {
	{ key = "fadeIn", label = "Fade In (s)", maximum = math.huge },
	{ key = "fadeOut", label = "Fade Out (s)", maximum = math.huge },
	{ key = "onOutput", label = "On Output (%)", maximum = 100 },
	{ key = "offOutput", label = "Off Output (%)", maximum = 100 },
}

local SPRING_SPEED = 20
local SPRING_DAMPING = 0.75
return function(scope: types.Scope, props: props): Instance
	local theme = RedonUI.theme.theme:now()
	local editableSettings: Fusion.UsedAs<types.lightFlashSettings?> = props.PatternSettings or props.GlobalSettings
	local selectedLight = scope:Value<<LightEntry?>>(nil)
	local draft = scope:Value(ConfigurationEditor.resolveLightFlashSetting(nil, nil, nil))
	local inLightSettings = props.ViewportHeight ~= nil
	local editButtonHeight = if inLightSettings then 48 else 38
	local titleHeight = if inLightSettings then 30 else 22
	local numberInputHeight = if inLightSettings then 50 else 44
	local footerButtonHeight = if inLightSettings then 48 else 42
	local horizontalPadding = if inLightSettings then 24 else 10
	local rowPadding = if inLightSettings then 8 else 5
	local footerButtonCornerRadius = UDim.new(0, if inLightSettings then 5 else 10)

	local editButtonSize = scope:Computed(function(use)
		local scale = use(props.Scale) or 1
		local width = if inLightSettings then 145 else 110
		return UDim2.fromOffset(width * scale, editButtonHeight * scale)
	end)
	local numberInputSize = scope:Computed(function(use)
		local scale = use(props.Scale) or 1
		local width = if inLightSettings then 210 else 180
		return UDim2.fromOffset(width * scale, numberInputHeight * scale)
	end)
	local footerButtonSize = scope:Computed(function(use)
		local scale = use(props.Scale) or 1
		local width = if inLightSettings then 125 else 90
		return UDim2.fromOffset(width * scale, footerButtonHeight * scale)
	end)
	local lightEntries = scope:Computed(function(use): { LightEntry }
		local entries: { LightEntry } = { {} }

		for _, lightName in use(props.Lights) do
			table.insert(entries, { name = lightName })
		end

		return entries
	end)

	local lightRows = scope:ForPairs(
		lightEntries,
		function(_, rowScope: types.Scope, index: number, entry: LightEntry): (number, createChildren.Row)
			local lightName = entry.name

			return index,
				{
					BackgroundColor3 = if index % 2 == 0 then theme.colors.base else theme.colors.mantle,
					Cells = {
						name = rowScope:base {
							Size = rowScope:Computed(function(use)
								return UDim2.new(1, 0, 0, editButtonHeight * (use(props.Scale) or 1))
							end),
							BackgroundTransparency = 1,

							[Fusion.Children] = Fusion.Child {
								rowScope:textLabel {
									Size = rowScope:Computed(function(use)
										local height = if lightName then titleHeight else editButtonHeight
										return UDim2.new(1, 0, 0, height * (use(props.Scale) or 1))
									end),
									Text = lightName or "Default",
									BackgroundTransparency = 1,
									TextXAlignment = Enum.TextXAlignment.Left,
									TextScaled = true,
									MaxTextSize = if inLightSettings then 26 else 21,
								},
								if lightName
									then rowScope:textLabel {
										Size = rowScope:Computed(function(use)
											return UDim2.new(
												1,
												0,
												0,
												(editButtonHeight - titleHeight) * (use(props.Scale) or 1)
											)
										end),
										Position = rowScope:Computed(function(use)
											return UDim2.fromOffset(0, titleHeight * (use(props.Scale) or 1))
										end),
										Text = rowScope:Computed(function(use): string
											local currentSettings: types.lightFlashSettings? = use(editableSettings)
											return if currentSettings ~= nil
													and currentSettings.lights ~= nil
													and currentSettings.lights[lightName]
												then "Configured"
												else "Inherited"
										end),
										BackgroundTransparency = 1,
										TextColor3 = theme.colors.subtext0,
										TextXAlignment = Enum.TextXAlignment.Left,
										TextScaled = true,
										MaxTextSize = 15,
									}
									else {},
							},
						},
						control = rowScope:base {
							Size = editButtonSize,
							BackgroundTransparency = 1,
							[Fusion.Children] = controls.button(rowScope, {
								Value = "Edit",
								Height = editButtonHeight,
								Scale = props.Scale,
								OnChange = function()
									local globalSettings = scope.peek(props.GlobalSettings)
									local patternSettings = if props.PatternSettings
										then scope.peek(props.PatternSettings)
										else nil
									local setting = ConfigurationEditor.resolveLightFlashSetting(
										globalSettings,
										patternSettings,
										lightName
									)

									draft:set(table.clone(setting))
									selectedLight:set(entry)
								end,
							}),
						},
					},
				}
		end
	)

	local settingRows: { createChildren.Row } = {}
	for index, field in settingFields do
		settingRows[index] = {
			BackgroundColor3 = if index % 2 == 0 then theme.colors.base else theme.colors.mantle,
			Cells = {
				name = scope:textLabel {
					Size = scope:Computed(function(use)
						return UDim2.new(1, 0, 0, numberInputHeight * (use(props.Scale) or 1))
					end),
					Text = field.label,
					TextXAlignment = Enum.TextXAlignment.Left,
					BackgroundTransparency = 1,
					TextScaled = true,
					MaxTextSize = if inLightSettings then 26 else 22,
				},
				control = scope:base {
					Size = numberInputSize,
					BackgroundTransparency = 1,
					[Fusion.Children] = controls.numberInput(scope, {
						Value = scope:Computed(function(use)
							return use(draft)[field.key]
						end),
						Height = numberInputHeight,
						Scale = props.Scale,
						TextXAlignment = Enum.TextXAlignment.Right,
						OnChange = function(value)
							local setting = table.clone(scope.peek(draft))
							setting[field.key] = math.clamp(value, 0, field.maximum)
							draft:set(setting)
						end,
					}),
				},
			},
		}
	end

	local editing = scope:Computed(function(use)
		return use(selectedLight) ~= nil
	end)
	local canClear = scope:Computed(function(use): boolean
		local entry = use(selectedLight)
		local currentSettings: types.lightFlashSettings? = use(editableSettings)
		if not entry or not currentSettings then
			return false
		end

		return (
			if entry.name and currentSettings.lights
				then currentSettings.lights[entry.name]
				else currentSettings.default
		) ~= nil
	end)

	return scope:base {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = props.Visible,

		[Fusion.Children] = {
			scope:New("UIListLayout") {
				Padding = UDim.new(0, 10),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			},
			scope:base {
				Size = UDim2.new(1, 0, 0, 50),
				BackgroundTransparency = 1,
				LayoutOrder = 0,
				Visible = scope:Computed(function(use)
					return if props.Title ~= nil then true else use(editing)
				end),

				[Fusion.Children] = {
					scope:textLabel {
						Size = UDim2.fromScale(1, 1),
						AnchorPoint = Vector2.new(0.5, 0),
						Position = scope:Spring(
							scope:Computed(function(use)
								return if props.Title or use(editing)
									then UDim2.fromScale(0.5, 0)
									else UDim2.fromScale(1.5, 0)
							end),
							SPRING_SPEED,
							SPRING_DAMPING
						),
						Text = scope:Computed(function(use): string
							local entry = use(selectedLight)
							if entry then
								return entry.name or "Default"
							end

							return props.Title or ""
						end),
						TextScaled = true,
						MaxTextSize = 30,
						FontWeight = Enum.FontWeight.Bold,
					},
				},
			},
			scope:base {
				Size = scope:Computed(function(use)
					local height = use(props.ViewportHeight)
					return UDim2.new(
						1,
						0,
						0,
						height or math.min(#use(lightEntries), 6) * (editButtonHeight + 2 * rowPadding)
					)
				end),
				BackgroundTransparency = 1,
				LayoutOrder = 1,
				Visible = scope:Computed(function(use)
					return not use(editing)
				end),

				[Fusion.Children] = {
					scope:base {
						ClassName = "ScrollingFrame",
						Size = UDim2.fromScale(1, 1),
						AnchorPoint = Vector2.new(0.5, 0),
						Position = scope:Spring(
							scope:Computed(function(use)
								return if use(editing) then UDim2.fromScale(-1.5, 0) else UDim2.fromScale(0.5, 0)
							end),
							SPRING_SPEED,
							SPRING_DAMPING
						),
						AutomaticCanvasSize = Enum.AutomaticSize.Y,
						CanvasSize = UDim2.new(),
						ScrollBarThickness = 4,
						ScrollBarImageColor3 = theme.colors.text,
						BackgroundTransparency = 1,

						[Fusion.Children] = createChildren.Table(scope, {
							Scale = props.Scale,
							Columns = {
								{ key = "name", width = UDim.new(0.55, 0) },
								{ key = "control", rightAligned = true },
							},
							Rows = lightRows,
							Padding = horizontalPadding,
							RowPadding = rowPadding,
						}),
					},
				},
			},
			scope:base {
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				LayoutOrder = 1,
				Visible = editing,

				[Fusion.Children] = {
					scope:base {
						Size = UDim2.fromScale(1, 0),
						AnchorPoint = Vector2.new(0.5, 0),
						Position = scope:Spring(
							scope:Computed(function(use)
								return if use(editing) then UDim2.fromScale(0.5, 0) else UDim2.fromScale(1.5, 0)
							end),
							SPRING_SPEED,
							SPRING_DAMPING
						),
						AutomaticSize = Enum.AutomaticSize.Y,
						BackgroundTransparency = 1,

						[Fusion.Children] = createChildren.Table(scope, {
							Scale = props.Scale,
							Columns = {
								{ key = "name", width = UDim.new(0.55, 0) },
								{ key = "control", rightAligned = true },
							},
							Rows = settingRows,
							Padding = horizontalPadding,
							RowPadding = rowPadding,
						}),
					},
				},
			},
			scope:base {
				Size = scope:Computed(function(use)
					return UDim2.new(1, 0, 0, footerButtonHeight * (use(props.Scale) or 1))
				end),
				BackgroundTransparency = 1,
				LayoutOrder = 2,
				Visible = scope:Computed(function(use)
					return if props.OnClose ~= nil then true else use(editing)
				end),

				[Fusion.Children] = {
					scope:base {
						Size = UDim2.fromScale(1, 1),
						AnchorPoint = Vector2.new(0.5, 0),
						Position = scope:Spring(
							scope:Computed(function(use)
								return if props.OnClose or use(editing)
									then UDim2.fromScale(0.5, 0)
									else UDim2.fromScale(1.5, 0)
							end),
							SPRING_SPEED,
							SPRING_DAMPING
						),
						BackgroundTransparency = 1,

						[Fusion.Children] = {
							scope:New("UIListLayout") {
								Padding = UDim.new(0, 8),
								FillDirection = Enum.FillDirection.Horizontal,
								HorizontalAlignment = Enum.HorizontalAlignment.Center,
								SortOrder = Enum.SortOrder.LayoutOrder,
							},
							scope:textButton {
								Size = footerButtonSize,
								Text = "Clear",
								TextScaled = true,
								MaxTextSize = 22,
								BackgroundColor3 = theme.colors.crust,
								Border = 2,
								CornerRadius = footerButtonCornerRadius,
								Reactive = true,
								LayoutOrder = 0,
								Visible = canClear,
								[Fusion.OnEvent "Activated"] = function()
									local entry = scope.peek(selectedLight)
									if entry and props.OnChange(entry.name, nil) then
										selectedLight:set(nil)
									end
								end,
							},
							scope:textButton {
								Size = footerButtonSize,
								Text = scope:Computed(function(use)
									return if use(editing) then "Back" else props.CloseText or "Done"
								end),
								TextScaled = true,
								MaxTextSize = 22,
								BackgroundColor3 = theme.colors.crust,
								Border = 2,
								CornerRadius = footerButtonCornerRadius,
								Reactive = true,
								LayoutOrder = 1,
								[Fusion.OnEvent "Activated"] = function()
									if scope.peek(editing) then
										selectedLight:set(nil)
									elseif props.OnClose then
										props.OnClose()
									end
								end,
							},
							scope:textButton {
								Size = footerButtonSize,
								Text = "Set",
								TextScaled = true,
								MaxTextSize = 22,
								BackgroundColor3 = theme.colors.crust,
								Border = 2,
								CornerRadius = footerButtonCornerRadius,
								Reactive = true,
								LayoutOrder = 2,
								Visible = editing,
								[Fusion.OnEvent "Activated"] = function()
									local entry = scope.peek(selectedLight)
									if entry and props.OnChange(entry.name, scope.peek(draft)) then
										selectedLight:set(nil)
									end
								end,
							},
						},
					},
				},
			},
		},
	}
end
