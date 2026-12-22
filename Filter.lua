local _, ns = ...

local Filter = {}
ns.Filter = Filter

Filter.ROW_WEIGHTS = { 1, 0.15, 0.05 }
Filter.MAX_LEVEL = 60

function Filter.level(reqLevel, itemLevel)
	if reqLevel > 0 then return reqLevel end
	return math.max(0, math.min(Filter.MAX_LEVEL, (itemLevel or 0) - 5))
end

local RELIC_CLASS = { [7] = 2, [8] = 11, [9] = 7 }

function Filter.relicUsable(classID, itemClassID, subClassID)
	local owner = itemClassID == 4 and RELIC_CLASS[subClassID]
	return not owner or owner == classID
end

Filter.ALL_STATS = "ALL_STATS"
local PRIMARY = { "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_SPIRIT_SHORT" }

function Filter.statValue(item, key)
	if key == Filter.ALL_STATS then
		local lowest = math.huge
		for _, primary in ipairs(PRIMARY) do lowest = math.min(lowest, tonumber(item.stats[primary]) or 0) end
		return lowest
	end
	return tonumber(item.stats[key]) or 0
end

function Filter.hasStat(item, stat)
	return Filter.statValue(item, stat.key) >= (stat.min or 1)
end

function Filter.required(stats)
	local list = {}
	for _, stat in ipairs(stats) do
		if stat.key and stat.required then list[#list + 1] = stat end
	end
	return list
end

local function chosen(stats)
	local list = {}
	for i, stat in ipairs(stats) do
		if stat.key then list[#list + 1] = { key = stat.key, min = stat.min or 1, weight = Filter.ROW_WEIGHTS[i] } end
	end
	return list
end

local function counted(item, w)
	local value = Filter.statValue(item, w.key)
	return value >= w.min and value or 0
end

local function score(results, stats)
	local weights = chosen(stats)
	for _, w in ipairs(weights) do
		w.best = 0
		for _, item in ipairs(results) do w.best = math.max(w.best, counted(item, w)) end
	end
	for _, item in ipairs(results) do
		item.score = 0
		for _, w in ipairs(weights) do
			if w.best > 0 then item.score = item.score + w.weight * counted(item, w) / w.best end
		end
	end
end

function Filter.select(items, stats)
	local must, results = Filter.required(stats), {}
	for _, item in ipairs(items) do
		local ok = true
		for _, stat in ipairs(must) do
			if not Filter.hasStat(item, stat) then ok = false break end
		end
		if ok then results[#results + 1] = item end
	end
	score(results, stats)
	table.sort(results, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		if a.itemLevel ~= b.itemLevel then return a.itemLevel > b.itemLevel end
		return a.name < b.name
	end)
	return results
end

local EXTRA_GROUPS = { ITEM_MOD_HEALTH = "Defense", ITEM_MOD_MANA = "Spell" }
Filter.SPECIAL = "Special"

function Filter.category(stats, order)
	for _, entry in ipairs(order) do
		if tonumber(stats[entry[2]]) then return entry[4] end
	end
	for key, group in pairs(EXTRA_GROUPS) do
		if stats[key] then return group end
	end
	return Filter.SPECIAL
end

function Filter.group(results, order)
	local groups, names = {}, {}
	for _, entry in ipairs(order) do
		if not groups[entry[4]] then
			groups[entry[4]] = {}
			names[#names + 1] = entry[4]
		end
	end
	groups[Filter.SPECIAL] = {}
	names[#names + 1] = Filter.SPECIAL
	for _, item in ipairs(results) do
		local group = groups[Filter.category(item.stats, order)]
		group[#group + 1] = item
	end
	local list = {}
	for _, name in ipairs(names) do
		if #groups[name] > 0 then
			list[#list + 1] = { header = name }
			for _, item in ipairs(groups[name]) do list[#list + 1] = item end
		end
	end
	return list
end
