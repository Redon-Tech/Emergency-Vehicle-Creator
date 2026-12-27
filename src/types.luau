--# selene: allow(unused_variable)
-- Redon Tech Emergency Vehicle Creator, MIT License

local ConfigurationTypes = require("./handler/EVHEvent/loader/modules/configurationTypes")
local Fusion = require("../Packages/fusion")
local RedonUI = require("../Packages/redon-ui")
local utils = require("./lib/utils")
local Units = require("./lib/Units")

-- Code Types

export type Scope = Fusion.Scope<
	typeof(Fusion) & typeof(RedonUI.Components) & typeof(RedonUI.Util) & typeof(Units) & typeof(utils)
>

export type mode = "menu" | "main" | "viewport"

export type menuPanels = "Home" | "Vehicle" | "Settings" | "Help" | "Credits" | "Permission Needed"

export type mainPanels = "Vehicle Setup" | "ELS Setup"
export type vehicleSetupPages = "Functions" | "Sirens" | "Light Settings"
export type lightSettingsPages = "settings" | "colors" | "light groups" | "flash settings"
export type elsSetupPages = "Flashers" | "Faders" | "Rotators"
export type pages = vehicleSetupPages | elsSetupPages

export type returnTo = "menu" | "customizer" | "vehicleSetup"

-- Settings Types

export type theme = "Auto" | "Latte" | "Frappe" | "Macchiato" | "Mocha"

export type keybinds = "Q-Y" | "1-6" | "NumPad 1-6"

export type saveBackupMode = "Encrypted" | "Unencrypted" | "None"

-- ELS Types

export type color = ConfigurationTypes.color
export type lightGroup = ConfigurationTypes.lightGroup
export type lightFlashSetting = ConfigurationTypes.lightFlashSetting
export type lightFlashSettings = ConfigurationTypes.lightFlashSettings
export type handlerConfiguration = ConfigurationTypes.handlerConfiguration
export type chassisConfiguration = ConfigurationTypes.chassisConfiguration
export type elsColor = ConfigurationTypes.elsColor
export type flasherColumn = ConfigurationTypes.flasherColumn
export type flasherSection = ConfigurationTypes.flasherSection
export type subPattern = ConfigurationTypes.subPattern
export type faderData = ConfigurationTypes.faderData
export type faderSection = ConfigurationTypes.faderSection
export type rotatorData = ConfigurationTypes.rotatorData
export type rotatorSection = ConfigurationTypes.rotatorSection
export type patternSettings = ConfigurationTypes.patternSettings
export type pattern = ConfigurationTypes.pattern
export type StandardActivationModes = ConfigurationTypes.StandardActivationModes
export type BaseOverrideActivationModes = ConfigurationTypes.BaseOverrideActivationModes
export type OverrideActivationModes = ConfigurationTypes.OverrideActivationModes
export type AGEventActivationModes = ConfigurationTypes.AGEventActivationModes
export type ConditionActionType = ConfigurationTypes.ConditionActionType
export type ConditionAction = ConfigurationTypes.ConditionAction
export type ComparisonOperator = ConfigurationTypes.ComparisonOperator
export type BooleanExpression = ConfigurationTypes.BooleanExpression
export type ConditionalActivation = ConfigurationTypes.ConditionalActivation
export type BooleanExpressionType = ConfigurationTypes.BooleanExpressionType
export type activation = ConfigurationTypes.activation
export type elsFunction = ConfigurationTypes.elsFunction
export type ModifierParentSoundBehavior = ConfigurationTypes.ModifierParentSoundBehavior
export type ModifierBehavior = ConfigurationTypes.ModifierBehavior
export type modifier = ConfigurationTypes.modifier
export type SirenBehavior = ConfigurationTypes.SirenBehavior
export type siren = ConfigurationTypes.siren

export type selectedPattern = { functionId: number, patternId: number }

return nil
