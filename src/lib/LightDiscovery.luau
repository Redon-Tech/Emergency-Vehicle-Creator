-- Redon Tech Emergency Vehicle Creator, MIT License
local ConfigurationTypes = require("../handler/EVHEvent/loader/modules/configurationTypes")
local LightDiscovery = {}

export type Scan = {
	all: { string },
	suggested: { string },
	pending: { string },
	configured: { [string]: boolean },
}

type Family = {
	scores: { [string]: number },
	count: number,
	hasKnownLight: boolean,
}

LightDiscovery.threshold = 3

local function normalizeName(name: string): string
	return name:gsub("(%l)(%u)", "%1 %2")
		:gsub("(%a)(%d)", "%1 %2")
		:gsub("(%d)(%a)", "%1 %2")
		:lower()
		:gsub("[^%w]+", " ")
end

local function hasLightingWord(name: string): boolean
	local normalized = normalizeName(name)

	for _, word in { "light", "lamp", "strobe", "beacon", "alley", "takedown", "flasher" } do
		if normalized:find(word, 1, true) then
			return true
		end
	end

	return normalized:match("%f[%a]leds?%f[%A]") ~= nil
end

local function lightPriority(name: string): number
	local normalized = normalizeName(name)
	local compact = normalized:gsub("%s", "")

	if not compact:find("%a") then
		return 0
	end

	for _, word in { "emergency", "warning", "strobe", "beacon", "alley", "takedown", "lightbar" } do
		if compact:find(word, 1, true) then
			return 2
		end
	end

	for _, word in
		{
			"brake",
			"reverse",
			"reversing",
			"headlight",
			"headlamp",
			"taillight",
			"taillamp",
			"highbeam",
			"lowbeam",
			"foglight",
			"foglamp",
			"turnsignal",
			"indicator",
			"parkinglight",
			"runninglight",
			"drl",
		}
	do
		if compact:find(word, 1, true) then
			return 1
		end
	end

	local position = compact:match("^(%a+)led%d*$") or compact:match("^(%a+)halogen%d*$")
	if position == "left" or position == "right" or position == "front" or position == "rear" then
		return 1
	end

	return 2
end

local function inspectPart(part: BasePart): (number, boolean)
	local name = part.Name:gsub("[%s_%-]", "")
	local score = 0

	if name:match("^%a%a?%d+$") or name:match("^[A-Z][A-Z]?[A-Z]?$") then
		score = 3
	else
		if name:match("%a.*%d") or name:match("%d.*%a") then
			score += 1
		end
		if hasLightingWord(part.Name) then
			score += 1
		end
	end
	if part.Material == Enum.Material.Neon then
		score += 2
	end

	local hasLight, hasLighto, hasParticles = false, false, false
	for _, effect in part:GetDescendants() do
		if effect:IsA("Light") and not hasLight then
			hasLight = true
			score += 5
		elseif effect:IsA("ParticleEmitter") and not hasParticles then
			hasParticles = true
			score += 2
		elseif not hasLighto and (effect:IsA("ImageLabel") or effect:IsA("ImageButton")) then
			local gui = effect:FindFirstAncestorWhichIsA("LayerCollector")
			if gui and gui:IsDescendantOf(part) then
				hasLighto = true
				score += 3
			end
		end
	end

	return score, hasLight or hasLighto
end

function LightDiscovery.configuredNames(configuration: ConfigurationTypes.chassisConfiguration): { [string]: boolean }
	local names = {}
	local groups = {}

	for _, group in configuration.handlerConfiguration.lightGroups do
		groups[group.name] = true
		for _, name in group.lights do
			names[name] = true
		end
	end

	for _, fn in configuration.functions do
		for _, pattern in fn.patterns do
			for _, section in pattern.flashers do
				for _, column in section.columns do
					if not groups[column.lightName] then
						names[column.lightName] = true
					end
				end
			end
			for _, entry in pattern.faders do
				if not groups[entry.lightName] then
					names[entry.lightName] = true
				end
			end
			for _, entry in pattern.rotators do
				if not groups[entry.lightName] then
					names[entry.lightName] = true
				end
			end
		end
	end

	return names
end

function LightDiscovery.sort(names: { string }, scores: { [string]: number }?)
	local keys: { [string]: string } = {}
	local priorities: { [string]: number } = {}
	local families: { [string]: string } = {}
	local familyScores: { [string]: number } = {}

	for _, name in names do
		keys[name] = name:lower():gsub("%d+", function(number: string): string
			local digits = number:gsub("^0+", "")
			return string.format("%04d:%s", #digits, digits)
		end)
	end

	if scores then
		for name, score in scores do
			local family = if name:find("%a") and name:find("%d") then normalizeName(name):gsub("%d+", "#") else name

			priorities[name] = lightPriority(name)
			families[name] = family
			familyScores[family] = math.max(familyScores[family] or 0, score)
		end
	end

	table.sort(names, function(a, b)
		if scores then
			if priorities[a] ~= priorities[b] then
				return priorities[a] > priorities[b]
			end

			local scoreA, scoreB = familyScores[families[a]], familyScores[families[b]]
			if scoreA ~= scoreB then
				return scoreA > scoreB
			end
		end

		return if keys[a] == keys[b] then a < b else keys[a] < keys[b]
	end)
end

function LightDiscovery.scan(
	model: Instance,
	configuration: ConfigurationTypes.chassisConfiguration,
	decisions: { [string]: boolean }
): Scan
	local configured = LightDiscovery.configuredNames(configuration)
	local scores: { [string]: number } = {}

	local familiesByParent: { [Instance]: { [string]: Family } } = {}

	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		local parent = part.Parent
		if not parent then
			continue
		end
		local families = familiesByParent[parent]
		if not families then
			families = {}
			familiesByParent[parent] = families
		end

		local name = part.Name
		local familyName = normalizeName(name):gsub("%d+", "#"):gsub("%s+[a-z]$", " #")
		local family = families[familyName]
		if not family then
			family = { scores = {}, count = 0, hasKnownLight = false }
			families[familyName] = family
		end
		if family.scores[name] == nil then
			family.count += 1
		end

		local score, hasEmitter = inspectPart(part)
		family.scores[name] = math.max(family.scores[name] or 0, score)

		if hasEmitter or configured[name] or decisions[name] == true then
			family.hasKnownLight = true
		end
	end

	for parent, families in familiesByParent do
		local context: Instance? = parent
		local contextScore = 0

		for _ = 1, 2 do
			if not context or context == model then
				break
			end

			if hasLightingWord(context.Name) then
				contextScore = 1
				break
			end

			context = context.Parent
		end

		for _, family in families do
			local bonus = contextScore
			if family.count >= 2 and family.hasKnownLight then
				bonus += 3
			elseif family.count >= 3 then
				bonus += 2
			end

			for name, score in family.scores do
				scores[name] = math.max(scores[name] or 0, score + bonus)
			end
		end
	end

	local all, suggested, pending = {}, {}, {}

	for name, score in scores do
		table.insert(all, name)
		if score >= LightDiscovery.threshold or configured[name] or decisions[name] == true then
			table.insert(suggested, name)
			if decisions[name] == nil then
				table.insert(pending, name)
			end
		end
	end

	LightDiscovery.sort(all)
	LightDiscovery.sort(suggested, scores)
	LightDiscovery.sort(pending, scores)
	print(suggested)

	return { all = all, suggested = suggested, pending = pending, configured = configured }
end

return LightDiscovery
