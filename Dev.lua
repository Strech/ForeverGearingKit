local _, ns = ...

local function whatsNew(seen)
	ns.frame:Show()
	ns.BuildWhatsNew(seen ~= "" and seen or nil):Show()
end

local function seed()
	local byLoc = {}
	for _, item in ipairs(ns.DB:Search({ max = math.huge })) do
		byLoc[item.equipLoc] = byLoc[item.equipLoc] or {}
		table.insert(byLoc[item.equipLoc], item)
	end
	ns:NewSet("Test")
	for _, slot in ipairs(ns.SLOTS) do
		local list = {}
		for loc in pairs(slot.locs) do
			if loc ~= "INVTYPE_2HWEAPON" then
				for _, item in ipairs(byLoc[loc] or {}) do list[#list + 1] = item end
			end
		end
		table.sort(list, function(a, b) return (a.itemLevel or 0) > (b.itemLevel or 0) end)
		local picked = 0
		for _, item in ipairs(list) do
			if picked > ns.MAX_ALTS then break end
			if ns:CanUse(item.id) then
				if picked == 0 then ns:SetItem(slot.id, item.id) else ns:AddAlt(slot.id, item.id) end
				picked = picked + 1
			end
		end
		local enchant = ns:Enchants(slot.id)[1]
		if enchant then ns:SetEnchant(slot.id, enchant.id) end
	end
	ns.frame:Show()
end

SLASH_FOREVERGEARINGKITDEV1 = "/fgkdev"
SlashCmdList.FOREVERGEARINGKITDEV = function(msg)
	local command, rest = strtrim(msg):match("^(%S*)%s*(.-)$")
	if command == "whatsnew" then
		whatsNew(rest)
	elseif command == "seed" then
		seed()
	else
		print("/fgkdev whatsnew [seen version] | seed")
	end
end
