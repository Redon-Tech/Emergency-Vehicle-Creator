-- Redon Tech Emergency Vehicle Creator, MIT License
local Fusion = require("../../Packages/fusion")

local Units = {}

function Units.init(scope: Fusion.Scope)
	Units.referenceSize = scope:Value(Vector2.new(1920, 1080))
	Units.viewportSize = scope:Value(Vector2.new(1920, 1080))
	Units.scale = scope:Computed(function(use)
		local referenceSize = use(Units.referenceSize)
		local viewportSize = use(Units.viewportSize)
		return Vector2.new(viewportSize.X / referenceSize.X, viewportSize.Y / referenceSize.Y)
	end)
end

function Units.setReferenceSize(_: Fusion.Scope, referenceSize: Vector2)
	Units.referenceSize:set(referenceSize)
end

function Units.updateViewportSize(_: Fusion.Scope, viewportSize: Vector2)
	Units.viewportSize:set(viewportSize)
end

function Units.UDim2(scope: Fusion.Scope, xScale: number, xOffset: number, yScale: number, yOffset: number)
	return scope:Computed(function(use)
		local currentScale = use(Units.scale)
		return UDim2.new(xScale, xOffset * currentScale.X, yScale, yOffset * currentScale.Y)
	end)
end

function Units.pxToUdim2(scope: Fusion.Scope, xOffset: number, yOffset: number)
	return scope:Computed(function(use)
		local currentScale = use(Units.scale)
		return UDim2.fromOffset(xOffset * currentScale.X, yOffset * currentScale.Y)
	end)
end

function Units.UDim(scope: Fusion.Scope, scale: number, offset: number)
	return scope:Computed(function(use)
		local currentScale = use(Units.scale)
		return UDim.new(scale, offset * currentScale.X)
	end)
end

return Units
