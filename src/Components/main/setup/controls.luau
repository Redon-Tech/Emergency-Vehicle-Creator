--!strict
-- Redon Tech Emergency Vehicle Creator, MIT License

local Fusion = require("../../../../Packages/fusion")
local RedonUI = require("../../../../Packages/redon-ui")
local types = require("../../../types")
local assets = require("../../../assets")
local createChildren = require("./createChildren")
local colorPicker = require("../../base/colorPicker")

local gamepadKeycodes = {
	Enum.KeyCode.None,
	Enum.KeyCode.ButtonX,
	Enum.KeyCode.ButtonY,
	Enum.KeyCode.ButtonA,
	Enum.KeyCode.ButtonB,
	Enum.KeyCode.ButtonR1,
	Enum.KeyCode.ButtonL1,
	Enum.KeyCode.ButtonR2,
	Enum.KeyCode.ButtonL2,
	Enum.KeyCode.ButtonR3,
	Enum.KeyCode.ButtonL3,
	Enum.KeyCode.ButtonStart,
	Enum.KeyCode.ButtonSelect,
	Enum.KeyCode.DPadLeft,
	Enum.KeyCode.DPadRight,
	Enum.KeyCode.DPadUp,
	Enum.KeyCode.DPadDown,
	Enum.KeyCode.Thumbstick1Up,
	Enum.KeyCode.Thumbstick1Down,
	Enum.KeyCode.Thumbstick1Left,
	Enum.KeyCode.Thumbstick1Right,
	Enum.KeyCode.Thumbstick2Up,
	Enum.KeyCode.Thumbstick2Down,
	Enum.KeyCode.Thumbstick2Left,
	Enum.KeyCode.Thumbstick2Right,
}

local characterToKeycode: { [string]: Enum.KeyCode } = {
	[" "] = Enum.KeyCode.Space,
	["\n"] = Enum.KeyCode.Return,
	["\t"] = Enum.KeyCode.Tab,
	["1"] = Enum.KeyCode.One,
	["2"] = Enum.KeyCode.Two,
	["3"] = Enum.KeyCode.Three,
	["4"] = Enum.KeyCode.Four,
	["5"] = Enum.KeyCode.Five,
	["6"] = Enum.KeyCode.Six,
	["7"] = Enum.KeyCode.Seven,
	["8"] = Enum.KeyCode.Eight,
	["9"] = Enum.KeyCode.Nine,
	["0"] = Enum.KeyCode.Zero,
	["-"] = Enum.KeyCode.Minus,
	["="] = Enum.KeyCode.Equals,
	["["] = Enum.KeyCode.LeftBracket,
	["]"] = Enum.KeyCode.RightBracket,
	["\\"] = Enum.KeyCode.BackSlash,
	[";"] = Enum.KeyCode.Semicolon,
	["'"] = Enum.KeyCode.Quote,
	[","] = Enum.KeyCode.Comma,
	["."] = Enum.KeyCode.Period,
	["/"] = Enum.KeyCode.Slash,
}

type InputProps<T> = {
	Value: Fusion.UsedAs<T>,
	OnChange: (T) -> (),
	Disabled: Fusion.UsedAs<boolean>?,
	Scale: Fusion.UsedAs<number>?,
	TextXAlignment: Enum.TextXAlignment?,
	Height: number?,
	TextColor3: Fusion.UsedAs<Color3>?,
}

local Controls = {}

function Controls.booleanInput(scope: types.Scope, props: InputProps<boolean>): Instance
	local theme = RedonUI.theme.theme:now()

	return scope:checkBox {
		Size = scope:Computed(function(use)
			local size = (props.Height or 33) * (use(props.Scale) or 1)
			return UDim2.fromOffset(size, size)
		end),
		Enabled = props.Value,
		Interactable = scope:Computed(function(use)
			return not use(props.Disabled)
		end),
		BackgroundColor3 = scope:Computed(function(use)
			return if use(props.Disabled) then theme.colors.base else theme.colors.crust
		end),
		BorderColor3 = scope:Computed(function(use)
			return if use(props.Disabled) then theme.colors.overlay0 else theme.colors.white
		end),
		CornerRadius = UDim.new(0, 5),
		Border = 1,
		SelectedColor3 = theme.colors.blue,
		SelectedCheckColor3 = theme.colors.crust,
		Reactive = true,
		[Fusion.OnEvent "Activated"] = function()
			if not Fusion.peek(props.Disabled) then
				props.OnChange(not Fusion.peek(props.Value))
			end
		end,
	}
end

function Controls.button(scope: types.Scope, props: InputProps<string>): Instance
	local theme = RedonUI.theme.theme:now()

	return scope:textButton {
		Size = scope:Computed(function(use)
			return UDim2.new(1, 0, 0, (props.Height or 50) * (use(props.Scale) or 1))
		end),
		MaxSize = Vector2.new(300, 50),
		BackgroundColor3 = scope:Computed(function(use)
			return if use(props.Disabled) then theme.colors.base else theme.colors.crust
		end),
		BorderColor3 = scope:Computed(function(use)
			return if use(props.Disabled) then theme.colors.overlay0 else theme.colors.white
		end),
		Interactable = scope:Computed(function(use)
			return not use(props.Disabled)
		end),
		Reactive = true,
		CornerRadius = UDim.new(0, 5),
		Border = 1,
		Text = props.Value,
		TextScaled = true,
		MaxTextSize = 20,
		FontWeight = Enum.FontWeight.Regular,
		TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center,
		[Fusion.OnEvent "Activated"] = function()
			if not Fusion.peek(props.Disabled) then
				props.OnChange("")
			end
		end,
	}
end

function Controls.textInput(scope: types.Scope, props: InputProps<string>): Instance
	local theme = RedonUI.theme.theme:now()
	local draft = scope:Value(Fusion.peek(props.Value))
	scope:Observer(props.Value):onChange(function()
		draft:set(Fusion.peek(props.Value))
	end)

	return scope:textBox {
		Size = scope:Computed(function(use)
			return UDim2.new(1, 0, 0, (props.Height or 50) * (use(props.Scale) or 1))
		end),
		MaxSize = Vector2.new(300, 50),
		BackgroundColor3 = scope:Computed(function(use)
			return if use(props.Disabled) then theme.colors.base else theme.colors.crust
		end),
		BorderColor3 = scope:Computed(function(use)
			local regularColor = use(props.TextColor3) or theme.colors.white
			return if use(props.Disabled) then theme.colors.overlay0 else regularColor
		end),
		Interactable = scope:Computed(function(use)
			return not use(props.Disabled)
		end),
		TextColor3 = props.TextColor3,
		CornerRadius = UDim.new(0, 5),
		Border = 1,
		Text = draft,
		TextScaled = true,
		MaxTextSize = 20,
		FontWeight = Enum.FontWeight.Regular,
		TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left,
		PaddingTop = UDim.new(0.2, 0),
		PaddingBottom = UDim.new(0.2, 0),
		PaddingLeft = scope:Computed(function(use)
			return UDim.new(0, 10 * (use(props.Scale) or 1))
		end),
		PaddingRight = scope:Computed(function(use)
			return UDim.new(0, 10 * (use(props.Scale) or 1))
		end),
		[Fusion.Out "Text"] = draft :: unknown,
		[Fusion.OnEvent "FocusLost"] = function()
			local value = Fusion.peek(draft)
			draft:set(Fusion.peek(props.Value))
			if not Fusion.peek(props.Disabled) then
				props.OnChange(value)
			end
		end,
	}
end

function Controls.numberInput(scope: types.Scope, props: InputProps<number>): Instance
	return Controls.textInput(scope, {
		Value = scope:Computed(function(use)
			return tostring(use(props.Value))
		end),
		TextColor3 = props.TextColor3,
		Disabled = props.Disabled,
		Scale = props.Scale,
		Height = props.Height,
		TextXAlignment = props.TextXAlignment,
		OnChange = function(text)
			local value = tonumber(text)
			if value ~= nil and value == value and math.abs(value) < math.huge then
				props.OnChange(value)
			end
		end,
	})
end

function Controls.keybindInput(scope: types.Scope, props: InputProps<Enum.KeyCode> & { Gamepad: boolean? }): Instance
	local currentTheme = RedonUI.theme.theme:now()
	if props.Gamepad then
		local overrides = {}
		for i, _ in ipairs(gamepadKeycodes) do
			overrides[gamepadKeycodes[i]] = {
				TextColor3 = currentTheme.colors.text,
			}
		end
		return createChildren.Dropdown<<Enum.KeyCode>>(scope, {
			Selected = props.Value,
			Options = gamepadKeycodes,
			Format = function(keycode)
				return keycode.Name
			end,
			Height = props.Height or 50,
			Scale = props.Scale,
			Disabled = props.Disabled,
			OnSelect = props.OnChange,
			TextColor3 = props.TextColor3,
			OptionOverrides = overrides,
		})
	end
	local theme = RedonUI.theme.theme:now()
	local capturing = scope:Value(false)
	local manuallyEntering = scope:Value(false)
	local input: TextBox
	input = scope:textBox {
		Size = scope:Computed(function(use)
			return UDim2.new(1, 0, 0, (props.Height or 50) * (use(props.Scale) or 1))
		end),
		TextColor3 = props.TextColor3,
		BorderColor3 = scope:Computed(function(use)
			local regularColor = use(props.TextColor3) or theme.colors.white
			return if use(props.Disabled) then theme.colors.overlay0 else regularColor
		end),
		MaxSize = Vector2.new(300, 50),
		BackgroundColor3 = theme.colors.crust,
		CornerRadius = UDim.new(0, 5),
		Border = 1,
		Interactable = scope:Computed(function(use)
			return not use(props.Disabled)
		end),
		TextScaled = true,
		MaxTextSize = 20,
		FontWeight = Enum.FontWeight.Regular,
		TextXAlignment = Enum.TextXAlignment.Left,
		PaddingTop = UDim.new(0.2, 0),
		PaddingBottom = UDim.new(0.2, 0),
		PaddingLeft = scope:Computed(function(use)
			return UDim.new(0, 10 * (use(props.Scale) or 1))
		end),
		PaddingRight = scope:Computed(function(use)
			return UDim.new(0, 10 * (use(props.Scale) or 1))
		end),
		Text = "",
		PlaceholderText = scope:Computed(function(use)
			return if use(manuallyEntering)
				then "Enter a keycode name"
				else if use(capturing) then "Escape to cancel..." else use(props.Value).Name
		end),
		PlaceholderColor3 = theme.colors.text,
		[Fusion.OnEvent "Focused"] = function()
			capturing:set(not Fusion.peek(props.Disabled))
		end :: unknown,
		[Fusion.OnEvent "FocusLost"] = function(enterPressed)
			if enterPressed and scope.peek(manuallyEntering) == false then
				manuallyEntering:set(true)
				input:CaptureFocus()
				task.delay(0.1, function()
					input.Text = ""
				end)
			elseif enterPressed then
				local keycode = Enum.KeyCode:FromName(input.Text) or characterToKeycode[input.Text]
				if keycode ~= nil then
					if not Fusion.peek(props.Disabled) then
						props.OnChange(keycode)
					end
				end
				capturing:set(false)
			else
				capturing:set(false)
			end
		end,
		[Fusion.OnChange "Text"] = function(newText)
			if not scope.peek(manuallyEntering) then
				input.Text = ""
				local keycode: Enum.KeyCode? = Enum.KeyCode:FromName(newText:upper()) or characterToKeycode[newText]
				if keycode ~= nil then
					capturing:set(false)
					if not Fusion.peek(props.Disabled) then
						props.OnChange(keycode)
					end
				end
			end
		end,
	} :: TextBox
	scope:Observer(capturing):onChange(function()
		local isCapturing = Fusion.peek(capturing)
		if isCapturing == false then
			input:ReleaseFocus()
			manuallyEntering:set(false)
			input.Text = ""
		end
	end)
	return input
end

function Controls.colorInput(scope: types.Scope, props: InputProps<Color3>): Instance
	local theme = RedonUI.theme.theme:now()
	return scope:textButton {
		Size = scope:Computed(function(use)
			return UDim2.new(1, 0, 0, 50 * (use(props.Scale) or 1))
		end),
		MaxSize = Vector2.new(300, 50),
		BackgroundColor3 = theme.colors.crust,
		CornerRadius = UDim.new(0, 5),
		Border = 1,
		TextScaled = true,
		MaxTextSize = 20,
		FontWeight = Enum.FontWeight.Regular,
		TextLabelSize = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = scope:Computed(function(use)
			local color: Color3 = use(props.Value)
			return ("%d, %d, %d"):format(color.R * 255, color.G * 255, color.B * 255)
		end),
		Reactive = true,
		[Fusion.OnEvent "Activated"] = function()
			local color = colorPicker(scope, { id = "evcColorPicker", initialColor = Fusion.peek(props.Value) })
			if color ~= nil then
				props.OnChange(color)
			end
		end :: unknown,
		[Fusion.Children] = Fusion.Child {
			scope:New("UIPadding") {
				PaddingTop = UDim.new(0.2, 0),
				PaddingBottom = UDim.new(0.2, 0),
				PaddingLeft = scope:Computed(function(use)
					return UDim.new(0, 10 * (use(props.Scale) or 1))
				end),
				PaddingRight = scope:Computed(function(use)
					return UDim.new(0, 10 * (use(props.Scale) or 1))
				end),
			},
			scope:base {
				Size = scope:Computed(function(use)
					local size = 30 * (use(props.Scale) or 1)
					return UDim2.fromOffset(size, size)
				end),
				Position = UDim2.fromScale(1, 0.5),
				AnchorPoint = Vector2.new(1, 0.5),
				CornerRadius = UDim.new(1, 0),
				BackgroundColor3 = props.Value,
			},
		},
	}
end

function Controls.actions(
	scope: types.Scope,
	props: {
		OnEdit: (() -> ())?,
		Save: Fusion.Child?,
		OnDelete: () -> (),
		Scale: Fusion.UsedAs<number>?,
		Height: Fusion.UsedAs<number>?,
	}
): Instance
	local theme = RedonUI.theme.theme:now()
	local function icon(image: string, hoveredImage: string, order: number, callback: () -> ()): Instance
		local hovered = scope:Value(false)
		return scope:iconButton {
			Size = scope:Computed(function(use)
				local scale = use(props.Scale) or 1
				return UDim2.fromOffset(40 * scale, (use(props.Height) or 50) * scale)
			end),
			BackgroundTransparency = 1,
			Image = scope:Computed(function(use)
				return if use(hovered) then hoveredImage else image
			end),
			MouseEnter = function()
				hovered:set(true)
			end,
			MouseLeave = function()
				hovered:set(false)
			end,
			ScaleType = Enum.ScaleType.Fit,
			Reactive = true,
			LayoutOrder = order,
			[Fusion.OnEvent "Activated"] = callback,
		}
	end
	return scope:New("Frame") {
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		BackgroundTransparency = 1,
		[Fusion.Children] = Fusion.Child {
			scope:New("UIListLayout") {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = scope:Computed(function(use)
					return UDim.new(0, 15 * (use(props.Scale) or 1))
				end),
			},
			if props.OnEdit ~= nil
				then scope:textButton {
					Size = scope:Computed(function(use)
						local scale = use(props.Scale) or 1
						return UDim2.fromOffset(200 * scale, (use(props.Height) or 50) * scale)
					end),
					MaxSize = Vector2.new(200, 50),
					BackgroundColor3 = theme.colors.crust,
					CornerRadius = UDim.new(0, 5),
					Border = 1,
					Text = "Edit",
					TextScaled = true,
					MaxTextSize = 30,
					FontWeight = Enum.FontWeight.Medium,
					TextXAlignment = Enum.TextXAlignment.Center,
					Shadow = true,
					ShadowColor3 = theme.colors.mantle,
					ButtonGlow = true,
					ButtonGlowColor3 = theme.colors.mantle,
					Reactive = true,
					LayoutOrder = 1,
					[Fusion.OnEvent "Activated"] = props.OnEdit,
				}
				else {},
			props.Save or {},
			icon(assets.images.redonUI.trash, assets.images.redonUI.trashFilled, 3, props.OnDelete),
		},
	}
end

return Controls
