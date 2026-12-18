local _, ns = ...

local Filter = {}
ns.Filter = Filter

Filter.ROW_WEIGHTS = { 1, 0.15, 0.05 }
Filter.MAX_LEVEL = 60

function Filter.level(reqLevel, itemLevel)
	if reqLevel > 0 then return reqLevel end
	return math.max(0, math.min(Filter.MAX_LEVEL, (itemLevel or 0) - 5))
end

function Filter.statValue(item, key)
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
