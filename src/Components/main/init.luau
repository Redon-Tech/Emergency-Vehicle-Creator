-- Redon Tech Emergency Vehicle Creator, MIT License

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local Fusion = require("../../Packages/fusion")
local RedonUI = require("../../Packages/redon-ui")
local types = require("../types")
local ChassisHandler = require("../lib/ChassisHandler")
local VehicleHandler = require("../lib/VehicleHandler")
local ConfigurationEditor = require("../lib/ConfigurationEditor")
local LightDiscovery = require("../lib/LightDiscovery")
local UIState = require("../lib/UIState")
local UserInputHelper = require("../lib/UserInputHelper")
local log = require("../log")
local popup = require("./popup")

local widget = require("./base/widget")
local topbar = require("@self/topbar")
local lightSelectionPopup = require("@self/lightSelectionPopup")
local components = {
	lightSelectionPopup = lightSelectionPopup,
	widget = widget,
	topbar = topbar,
}

local functions = require("@self/setup/functions")
local sirens = require("@self/setup/sirens")
local lightSettings = require("@self/setup/lightSettings")
local flashers = require("@self/els/flashers")
local faders = require("@self/els/faders")
local rotators = require("@self/els/rotators")

type props = {
	Name: string,
	Version: string,

	Enabled: Fusion.UsedAs<boolean>,
	Mode: Fusion.Value<types.mode>,
	CurrentVehicle: Fusion.Value<Model | string?>,
	PossibleVehicle: Fusion.Value<Model?>,

	ReturnTo: Fusion.Value<types.returnTo>,
	PopupShown: Fusion.Value<boolean>,
}

--[[
	Main
	Creates the main app for the plugin
]]
return function(baseScope: types.Scope, props: props): Fusion.Child
	local scope = Fusion.innerScope(baseScope, components)
	local currentTheme = RedonUI.theme.theme:now()

	local currentPanel = UIState.mainPanel
	local currentPage = UIState.mainPage
	local unsavedChanges = UIState.unsavedChanges
	local currentPattern = UIState.currentPattern
	local installAutoLoader = game:FindFirstChild("Emergency Vehicle Handler - Auto Loader") == nil

	local editorMetadata = scope:Value(nil) :: Fusion.Value<ChassisHandler.EditorMetadata?>
	local lightReview: Instance? = nil
	local reviewScope: Fusion.Scope<typeof(scope)>? = nil
	local reviewPending = false

	local function refreshEditorMetadata()
		local vehicle = scope.peek(props.CurrentVehicle)
		local metadata = if typeof(vehicle) == "Instance" then ChassisHandler:getEditorMetadata(vehicle) else nil
		editorMetadata:set(metadata)
	end

	local function reviewVehicleLights(manual: boolean)
		if scope.peek(props.PopupShown) then
			return
		end

		reviewPending = false
		local vehicle = scope.peek(props.CurrentVehicle)
		if typeof(vehicle) ~= "Instance" or VehicleHandler:isVehicleCustomizable(vehicle) then
			return
		end

		local configuration = ConfigurationEditor.toConfiguration()
		if not configuration then
			return
		end

		local metadata, problem = ChassisHandler:getEditorMetadata(vehicle)
		editorMetadata:set(metadata)
		if not metadata then
			log.warn("Could not read editor metadata", problem)
			return
		end

		local scan = LightDiscovery.scan(vehicle, configuration, metadata.lights)
		if not manual and metadata.initialReviewComplete and #scan.pending == 0 then
			return
		end

		local previousScope = reviewScope
		local newScope = scope:innerScope()
		reviewScope = newScope

		local selection = newScope:lightSelectionPopup {
			Vehicle = vehicle,
			Metadata = metadata,
			Scan = scan,
			Manual = manual,
			OnSaved = refreshEditorMetadata,
		}
		lightReview = selection
		popup:customPopup(newScope, selection)

		if previousScope then
			previousScope:doCleanup()
		end
	end
	table.insert(scope, ChangeHistoryService.OnUndo:Connect(refreshEditorMetadata))
	table.insert(scope, ChangeHistoryService.OnRedo:Connect(refreshEditorMetadata))

	local function configurePossibleVehicle()
		if installAutoLoader then
			return
		end

		local currentPossibleVehicle = scope.peek(props.PossibleVehicle)
		if currentPossibleVehicle ~= nil then
			local currentConfiguration = ChassisHandler:getConfiguration(currentPossibleVehicle)
			if currentConfiguration ~= nil then
				log.debug("Found vehicle configuration for possible vehicle")
				props.CurrentVehicle:set(currentPossibleVehicle)
				props.PossibleVehicle:set(nil)
				currentPanel:set("Vehicle Setup")
				currentPage:set("Functions")
			else
				local hasOldPlugin = ChassisHandler:hasEVCChassisPluginInstalled(currentPossibleVehicle)
				popup:addPopup(scope, {
					title = "Install Emergency Vehicle Handler",
					description = if hasOldPlugin
						then "Would you like to automatically update your EVC Chassis Plugin to Emergency Vehicle Handler?\n\n<b>Backup your vehicle before upgrading, data loss may occur.</b>"
						else "Would you like to install Emergency Vehicle Handler?",
					actions = {
						{
							text = "Cancel",
							type = "danger",
							key = 1,
							callback = function(newPopup)
								props.PossibleVehicle:set(nil)
								popup:removePopup(newPopup)
								props.Mode:set("main")
							end,
						},
						{
							text = if hasOldPlugin then "Upgrade" else "Install",
							type = "primary",
							key = 2,
							callback = function(newPopup)
								local vehicle = scope.peek(props.PossibleVehicle)
								if vehicle ~= nil then
									local installed = ChassisHandler:installPlugin(vehicle)
									if installed then
										props.CurrentVehicle:set(vehicle)
										props.PossibleVehicle:set(nil)
										popup:removePopup(newPopup)
									else
										log.warn("Failed to install plugin")
										props.PossibleVehicle:set(nil)
										popup:removePopup(newPopup)
										props.Mode:set("main")
									end
								end
							end,
						},
					},
				})
				currentPanel:set("Vehicle Setup")
				currentPage:set("Functions")
			end
		end
	end

	scope:Observer(props.PossibleVehicle):onBind(configurePossibleVehicle)

	if installAutoLoader then
		popup:addPopup(scope, {
			title = "Install EVH Auto Loader",
			description = "Would you like to install the Emergency Vehicle Handler Auto Loader?",
			actions = {
				{
					text = "Cancel",
					type = "danger",
					key = 1,
					callback = function(newPopup)
						popup:removePopup(newPopup)
						installAutoLoader = false
						configurePossibleVehicle()
					end,
				},
				{
					text = "Install",
					type = "primary",
					key = 2,
					callback = function(newPopup)
						popup:removePopup(newPopup)

						local file = script.Parent.Parent.loader:Clone()
						file.Parent = game:GetService("ServerScriptService")
						file.Name = "Emergency Vehicle Handler - Auto Loader"
						file.Disabled = false
						file.Sandboxed = false

						installAutoLoader = false
						configurePossibleVehicle()
					end,
				},
			},
		})
	end

	local reviewVehicle = scope:Computed(function(use): Model?
		local vehicle = use(props.CurrentVehicle)
		if use(props.Enabled) and use(props.Mode) == "main" and use(ConfigurationEditor.current) ~= nil then
			return if typeof(vehicle) == "Instance" then vehicle else nil
		end

		return nil
	end)

	scope:Observer(reviewVehicle):onBind(function()
		reviewPending = false
		if lightReview and popup.currentCustomPopup == lightReview then
			popup:removePopup(lightReview)
		end

		refreshEditorMetadata()
		reviewPending = scope.peek(reviewVehicle) ~= nil
		if reviewPending then
			reviewVehicleLights(false)
		end
	end)

	scope:Observer(props.PopupShown):onChange(function()
		if reviewPending and not scope.peek(props.PopupShown) then
			reviewVehicleLights(false)
		end
	end)

	local AbsoluteSize = scope:Value(Vector2.one)
	scope:Observer(AbsoluteSize):onBind(function()
		local size = scope.peek(AbsoluteSize)
		scope:updateViewportSize(size)
	end)

	return scope:widget {
		pluginGuiId = `{props.Name}_Main`,
		InitialDockState = Enum.InitialDockState.Float,
		InitialEnabled = false,
		FloatingYSize = 648,
		FloatingXSize = 1152,
		InitialEnabledShouldOverrideRestore = true,
		[Fusion.Out "AbsoluteSize"] = AbsoluteSize,

		Title = scope:Computed(function(use)
			return `EVC {use(currentPanel)} ({use(props.Version)}) {if use(unsavedChanges)
				then "Unsaved Changes*"
				else ""}`
		end),

		Enabled = scope:Computed(function(use)
			return use(props.Enabled) == true and use(props.Mode) == "main"
		end),

		[Fusion.Children] = {
			scope:base {
				Name = "Main",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = currentTheme.colors.base,
				Interactable = scope:Computed(function(use)
					return not use(props.PopupShown)
				end),

				[Fusion.OnEvent "InputBegan"] = function(input)
					UserInputHelper.CallInputBegan(input)
				end :: unknown,
				[Fusion.OnEvent "InputChanged"] = function(input)
					UserInputHelper.CallInputChanged(input)
				end,
				[Fusion.OnEvent "InputEnded"] = function(input)
					UserInputHelper.CallInputEnded(input)
				end,

				[Fusion.Children] = Fusion.Child {
					scope:topbar {
						CurrentPanel = currentPanel,
						CurrentPage = currentPage,
						CurrentVehicle = props.CurrentVehicle,
						PossibleVehicle = props.PossibleVehicle,
						ReturnTo = props.ReturnTo,
						Mode = props.Mode,
						CurrentPattern = currentPattern,
					},

					functions(scope, {
						CurrentPanel = currentPanel,
						CurrentPage = currentPage,
						Mode = props.Mode,
						CurrentVehicle = props.CurrentVehicle,
						CurrentPattern = currentPattern,
						ReturnTo = props.ReturnTo,
					}),

					sirens(scope, {
						CurrentPanel = currentPanel,
						CurrentPage = currentPage,
						Mode = props.Mode,
						CurrentVehicle = props.CurrentVehicle,
					}),

					lightSettings(scope, {
						OnManageLights = function()
							reviewVehicleLights(true)
						end,
						EditorMetadata = editorMetadata,
						CurrentPattern = currentPattern,
						CurrentPanel = currentPanel,
						CurrentPage = currentPage,
						Mode = props.Mode,
						CurrentVehicle = props.CurrentVehicle,
					}),

					flashers(scope, {
						EditorMetadata = editorMetadata,
						CurrentPanel = currentPanel,
						CurrentPage = currentPage,
						Mode = props.Mode,
						CurrentVehicle = props.CurrentVehicle,
						CurrentPattern = currentPattern,
						Enabled = props.Enabled,
					}),

					faders(scope, {
						CurrentPanel = currentPanel,
						CurrentPage = currentPage,
						Mode = props.Mode,
						CurrentVehicle = props.CurrentVehicle,
						CurrentPattern = currentPattern,
						Enabled = props.Enabled,
					}),

					rotators(scope, {
						EditorMetadata = editorMetadata,
						CurrentPanel = currentPanel,
						CurrentPage = currentPage,
						Mode = props.Mode,
						CurrentVehicle = props.CurrentVehicle,
						CurrentPattern = currentPattern,
						Enabled = props.Enabled,
					}),
				},
			},

			scope:textLabel {
				Name = "Version",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 5, 1, -5),
				Size = UDim2.fromOffset(240, 12),
				BackgroundTransparency = 1,

				Text = props.Version,
				TextSize = 9,
				FontWeight = Enum.FontWeight.Regular,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Bottom,
				TextTransparency = 0.5,
			},

			props[Fusion.Children],
		},
	}
end
