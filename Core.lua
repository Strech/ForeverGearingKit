local addonName, ns = ...

ns.DB = LibStub("LibItemDB-1.0")

ns.SLOTS = {
	{ id = 1,  key = "HeadSlot",          side = "left",   locs = { INVTYPE_HEAD = true } },
	{ id = 2,  key = "NeckSlot",          side = "left",   locs = { INVTYPE_NECK = true } },
	{ id = 3,  key = "ShoulderSlot",      side = "left",   locs = { INVTYPE_SHOULDER = true } },
	{ id = 15, key = "BackSlot",          side = "left",   locs = { INVTYPE_CLOAK = true } },
	{ id = 5,  key = "ChestSlot",         side = "left",   locs = { INVTYPE_CHEST = true, INVTYPE_ROBE = true } },
	{ id = 9,  key = "WristSlot",         side = "left",   locs = { INVTYPE_WRIST = true } },
	{ id = 10, key = "HandsSlot",         side = "right",  locs = { INVTYPE_HAND = true } },
	{ id = 6,  key = "WaistSlot",         side = "right",  locs = { INVTYPE_WAIST = true } },
	{ id = 7,  key = "LegsSlot",          side = "right",  locs = { INVTYPE_LEGS = true } },
	{ id = 8,  key = "FeetSlot",          side = "right",  locs = { INVTYPE_FEET = true } },
	{ id = 11, key = "Finger0Slot",       side = "right",  locs = { INVTYPE_FINGER = true } },
	{ id = 12, key = "Finger1Slot",       side = "right",  locs = { INVTYPE_FINGER = true } },
	{ id = 13, key = "Trinket0Slot",      side = "right",  locs = { INVTYPE_TRINKET = true } },
	{ id = 14, key = "Trinket1Slot",      side = "right",  locs = { INVTYPE_TRINKET = true } },
	{ id = 16, key = "MainHandSlot",      side = "bottom", locs = { INVTYPE_WEAPON = true, INVTYPE_2HWEAPON = true, INVTYPE_WEAPONMAINHAND = true } },
	{ id = 17, key = "SecondaryHandSlot", side = "bottom", locs = { INVTYPE_WEAPON = true, INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true } },
	{ id = 18, key = "RangedSlot",        side = "bottom", locs = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true, INVTYPE_RELIC = true } },
}

ns.SLOT_BY_ID = {}
ns.EQUIP_LOCS = {}
for _, slot in ipairs(ns.SLOTS) do
	slot.name = _G[slot.key:upper()] or slot.key
	ns.SLOT_BY_ID[slot.id] = slot
	for loc in pairs(slot.locs) do ns.EQUIP_LOCS[loc] = true end
end

ns.STATS = {
	{ "All Stats", "ALL_STATS", "All", "Attributes" },
	{ "Stamina", "ITEM_MOD_STAMINA_SHORT", "Sta", "Attributes" },
	{ "Strength", "ITEM_MOD_STRENGTH_SHORT", "Str", "Attributes" },
	{ "Agility", "ITEM_MOD_AGILITY_SHORT", "Agi", "Attributes" },
	{ "Intellect", "ITEM_MOD_INTELLECT_SHORT", "Int", "Attributes" },
	{ "Spirit", "ITEM_MOD_SPIRIT_SHORT", "Spi", "Attributes" },
	{ "Attack Power", "ITEM_MOD_ATTACK_POWER_SHORT", "AP", "Physical" },
	{ "Ranged Attack Power", "ITEM_MOD_RANGED_ATTACK_POWER_SHORT", "RAP", "Physical" },
	{ "Crit %", "CRIT_PCT", "Crit%", "Physical" },
	{ "Hit %", "HIT_PCT", "Hit%", "Physical" },
	{ "Weapon DPS", "ITEM_MOD_DAMAGE_PER_SECOND_SHORT", "DPS", "Physical" },
	{ "Spell Power", "ITEM_MOD_SPELL_POWER", "SP", "Spell" },
	{ "Spell Damage", "ITEM_MOD_SPELL_DAMAGE_DONE", "Dmg", "Spell" },
	{ "Healing", "ITEM_MOD_SPELL_HEALING_DONE", "Heal", "Spell" },
	{ "Spell Crit %", "SPELL_CRIT_PCT", "SCrit%", "Spell" },
	{ "Spell Hit %", "SPELL_HIT_PCT", "SHit%", "Spell" },
	{ "Mana per 5 sec", "ITEM_MOD_POWER_REGEN0_SHORT", "MP5", "Spell" },
	{ "Armor", "RESISTANCE0_NAME", "Armor", "Defense" },
	{ "Defense", "DEFENSE", "Def", "Defense" },
	{ "Dodge %", "DODGE_PCT", "Dodge%", "Defense" },
	{ "Parry %", "PARRY_PCT", "Parry%", "Defense" },
	{ "Block %", "BLOCK_PCT", "Block%", "Defense" },
	{ "Block Value", "BLOCK_VALUE", "BV", "Defense" },
	{ "Health per 5 sec", "ITEM_MOD_HEALTH_REGEN_SHORT", "HP5", "Defense" },
	{ "Fire Resistance", "RESISTANCE2_NAME", "FR", "Resistances" },
	{ "Nature Resistance", "RESISTANCE3_NAME", "NR", "Resistances" },
	{ "Frost Resistance", "RESISTANCE4_NAME", "FrR", "Resistances" },
	{ "Shadow Resistance", "RESISTANCE5_NAME", "SR", "Resistances" },
	{ "Arcane Resistance", "RESISTANCE6_NAME", "AR", "Resistances" },
}

local CARRIED = { 0, 1, 2, 3, 4, 5 }
local BANK = {}
for _, index in pairs(Enum.BagIndex) do
	if index < 0 and index ~= Enum.BagIndex.Keyring or index > Enum.BagIndex.ReagentBag then
		BANK[#BANK + 1] = index
	end
end

local function scanContainers(bags)
	local found = {}
	for _, bag in ipairs(bags) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local id = C_Container.GetContainerItemID(bag, slot)
			if id then found[id] = true end
		end
	end
	return found
end

function ns:ScanEquipped()
	local found = {}
	for slot = 1, 19 do
		local id = GetInventoryItemID("player", slot)
		if id then found[id] = true end
	end
	self.db.owned.equipped = found
end

function ns:ScanBags()
	self.db.owned.bags = scanContainers(CARRIED)
end

function ns:ScanBank()
	self.db.owned.bank = scanContainers(BANK)
end

function ns:Owned(id)
	local owned = self.db.owned
	if owned.equipped[id] then return "equipped" end
	if owned.bags[id] then return "bags" end
	if owned.bank[id] then return "bank" end
end

local CLASSES = "^" .. (ITEM_CLASSES_ALLOWED or "Classes: %s"):gsub("%%s", "(.+)")
local classUsable, classPending = {}, {}

function ns:ClassUsable(id)
	if classUsable[id] ~= nil then return classUsable[id] end
	if not C_Item.IsItemDataCachedByID(id) then
		classPending[id] = true
		C_Item.RequestLoadItemDataByID(id)
		return true
	end
	local result = true
	local data = C_TooltipInfo.GetItemByID(id)
	for _, line in ipairs(data and data.lines or {}) do
		local classes = line.leftText and line.leftText:match(CLASSES)
		if classes then
			result = classes:find(UnitClass("player"), 1, true) ~= nil
			break
		end
	end
	classUsable[id] = result
	return result
end

function ns:CanUse(id)
	local _, _, itemClassID, subClassID, equipLoc = self.DB:GetInfo(id)
	local classID = self.DB:GetPlayerClass()
	return self.DB:ClassProficient(classID, itemClassID, subClassID, equipLoc, UnitLevel("player"))
		and self.Filter.relicUsable(classID, tonumber(itemClassID), tonumber(subClassID))
		and self:ClassUsable(id)
end

function ns:CurrentSet()
	return self.db.sets[self.db.current]
end

function ns:SelectSet(index)
	self.db.current = index
	self:Changed()
end

local function newSet(name)
	return { name = name, items = {}, alts = {}, selected = {}, enchants = {} }
end

function ns:NewSet(name)
	table.insert(self.db.sets, newSet(name))
	self:SelectSet(#self.db.sets)
end

function ns:ActiveSpec()
	return C_SpecializationInfo.GetActiveSpecGroup()
end

function ns:SpecName(spec)
	return spec == 1 and DUAL_SPEC_PRIMARY or DUAL_SPEC_SECONDARY
end

function ns:LinkSpec(linked)
	self.Filter.linkSpec(self.db.sets, self.db.current, self:ActiveSpec(), linked)
	self:Changed()
end

function ns:SelectSpecSet()
	local index = self.Filter.specSet(self.db.sets, self:ActiveSpec())
	if index then self:SelectSet(index) end
end

function ns:RenameSet(name)
	self:CurrentSet().name = name
	self:Changed()
end

function ns:DeleteSet()
	table.remove(self.db.sets, self.db.current)
	if #self.db.sets == 0 then
		table.insert(self.db.sets, newSet("Default"))
	end
	self:SelectSet(math.min(self.db.current, #self.db.sets))
end

local function isTwoHand(id)
	return id and select(5, ns.DB:GetInfo(id)) == "INVTYPE_2HWEAPON"
end

ns.MAX_ALTS = 2

function ns:Alts(slotID)
	local alts = self:CurrentSet().alts
	alts[slotID] = alts[slotID] or {}
	return alts[slotID]
end

function ns:Ranked(slotID)
	local alts = self:Alts(slotID)
	local list = { [1] = self:CurrentSet().items[slotID] }
	for i = 1, self.MAX_ALTS do list[i + 1] = alts[i] end
	return list
end

function ns:RankOf(slotID, itemID)
	local list = self:Ranked(slotID)
	for rank = 1, self.MAX_ALTS + 1 do
		if list[rank] == itemID then return rank end
	end
end

function ns:FreeAlt(slotID, rank)
	return self.Filter.altIndex(self:Alts(slotID), rank, self.MAX_ALTS)
end

function ns:Selected(slotID)
	local list = self:Ranked(slotID)
	return list[self:CurrentSet().selected[slotID] or 1] or list[1]
end

function ns:TwoHanded()
	return isTwoHand(self:Selected(16))
end

function ns:Active(slotID)
	if slotID == 17 and self:TwoHanded() then return nil end
	return self:Selected(slotID)
end

function ns:Plan()
	local plan = {}
	for _, slot in ipairs(self.SLOTS) do plan[slot.id] = self:Active(slot.id) end
	return plan
end

function ns:PlannedGear()
	local items, gear = self:Plan(), {}
	for _, slot in ipairs(self.SLOTS) do
		gear[slot.id] = items[slot.id] or GetInventoryItemID("player", slot.id)
	end
	if isTwoHand(gear[16]) and not items[17] then gear[17] = nil end
	if items[17] and not items[16] and isTwoHand(gear[16]) then gear[16] = nil end
	return gear
end

function ns:SetOf(itemID)
	local setID = self.DB:GetItemSet(itemID) or select(16, C_Item.GetItemInfo(itemID))
	if setID and self.DB:GetSet(setID) then return setID end
end

function ns:SetPieces(gear)
	return self.Filter.setCounts(gear, function(id) return self:SetOf(id) end)
end

function ns:Move(slotID, from, to)
	local set, list = self:CurrentSet(), self:Ranked(slotID)
	if from == to or not list[from] then return end
	local current, moved = self:Selected(slotID), list[from]
	if list[to] then
		local step = from < to and 1 or -1
		for i = from, to - step, step do list[i] = list[i + step] end
	else
		list[from] = nil
	end
	list[to] = moved
	set.items[slotID] = list[1]
	local alts = self:Alts(slotID)
	for i = 1, self.MAX_ALTS do alts[i] = list[i + 1] end
	local rank = current and self:RankOf(slotID, current)
	set.selected[slotID] = rank and rank > 1 and rank or nil
	self:Changed()
end

function ns:Select(slotID, rank)
	self:CurrentSet().selected[slotID] = rank > 1 and rank or nil
	self:Changed()
end

function ns:SetItem(slotID, itemID)
	local set = self:CurrentSet()
	local items, alts = set.items, self:Alts(slotID)
	set.selected[slotID] = nil
	for i = 1, self.MAX_ALTS do
		if alts[i] == itemID then alts[i] = nil end
	end
	items[slotID] = itemID
	if slotID == 16 and isTwoHand(items[16]) then items[17] = nil end
	if slotID == 17 and items[17] and isTwoHand(items[16]) then items[16] = nil end
	self:Changed()
end

function ns:AddAlt(slotID, itemID, rank)
	if not self:CurrentSet().items[slotID] and not rank then return self:SetItem(slotID, itemID) end
	if self:RankOf(slotID, itemID) then return end
	local index = self:FreeAlt(slotID, rank)
	if not index then
		UIErrorsFrame:AddMessage(format("%s already has %d alternatives", self.SLOT_BY_ID[slotID].name, self.MAX_ALTS), 1, 0.1, 0.1)
		return
	end
	self:Alts(slotID)[index] = itemID
	self:Changed()
end

function ns:RemoveAlt(slotID, index)
	self:Alts(slotID)[index] = nil
	self:CurrentSet().selected[slotID] = nil
	self:Changed()
end

ns.ENCHANT_SLOTS = {
	[1] = "HEAD", [3] = "SHOULDER", [15] = "BACK", [5] = "CHEST", [9] = "WRIST",
	[10] = "HANDS", [7] = "LEGS", [8] = "FEET", [16] = "WEAPON1H", [17] = "WEAPON1H",
}

local function professions()
	return LibStub("LibProfessionDB-1.0", true)
end

function ns:EnchantSlots(slotID)
	local base = self.ENCHANT_SLOTS[slotID]
	if not base or not professions() then return nil end
	if slotID < 16 then return { base } end
	if slotID == 17 and self:TwoHanded() then return nil end
	local id = self:Active(slotID) or GetInventoryItemID("player", slotID)
	if slotID == 17 and not id then return { "WEAPON1H", "SHIELD", "OFFHAND" } end
	local equipLoc = id and (select(5, self.DB:GetInfo(id)) or select(4, C_Item.GetItemInfoInstant(id)))
	if slotID == 16 then
		return equipLoc == "INVTYPE_2HWEAPON" and { "WEAPON1H", "WEAPON2H" } or { "WEAPON1H" }
	end
	if equipLoc == "INVTYPE_SHIELD" then return { "SHIELD" } end
	if equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_WEAPONOFFHAND" then return { "WEAPON1H" } end
	if equipLoc == "INVTYPE_HOLDABLE" then return { "OFFHAND" } end
end

local function slotEnchants(key)
	if key ~= "OFFHAND" then return professions():EnchantsForSlot(key) end
	local list = {}
	for _, entry in professions():IterateEnchants() do
		if not entry.slots and (entry.name or ""):find("Off%-Hand") then list[#list + 1] = entry end
	end
	return list
end

local function enchantText(entry)
	return entry.effect or entry.name or ("Enchant " .. entry.id)
end
ns.EnchantText = enchantText

function ns:Enchants(slotID)
	local slots, list, seen = self:EnchantSlots(slotID), {}, {}
	for _, key in ipairs(slots or {}) do
		for _, entry in ipairs(slotEnchants(key)) do
			if not seen[entry.id] then
				seen[entry.id] = true
				list[#list + 1] = entry
			end
		end
	end
	table.sort(list, function(a, b) return enchantText(a) < enchantText(b) end)
	return list
end

function ns.EnchantDescription(entry)
	if not entry.recipeId then return "" end
	if not C_Spell.IsSpellDataCached(entry.recipeId) then C_Spell.RequestLoadSpellData(entry.recipeId) end
	return C_Spell.GetSpellDescription(entry.recipeId) or ""
end

function ns:Enchant(slotID)
	local id = self:CurrentSet().enchants[slotID]
	if not id then return nil end
	for _, entry in ipairs(self:Enchants(slotID)) do
		if entry.id == id then return entry end
	end
end

function ns:SetEnchant(slotID, enchantID)
	self:CurrentSet().enchants[slotID] = enchantID
	self:Changed()
end

function ns:AppliedEnchant(slotID)
	local link = GetInventoryItemLink("player", slotID)
	local id = link and tonumber(link:match("item:%d+:(%d+)"))
	return id ~= 0 and id or nil
end

function ns:EnchantStats(enchantID)
	local entry = enchantID and professions() and professions():GetEnchant(enchantID)
	return entry and entry.stats
end

function ns:Coverage(slotID)
	local goal = self:CurrentSet().items[slotID]
	if goal and self:Owned(goal) then return "goal" end
	for _, id in pairs(self:Alts(slotID)) do
		if self:Owned(id) then return "alt" end
	end
end

function ns:Fits(slot, equipLoc)
	return self.Filter.fits(slot, equipLoc, CanDualWield())
end

function ns:SlotFor(itemID, preferred)
	local equipLoc = select(5, self.DB:GetInfo(itemID))
	if preferred and self:Fits(self.SLOT_BY_ID[preferred], equipLoc) then return preferred end
	local items, fallback = self:CurrentSet().items
	for _, slot in ipairs(self.SLOTS) do
		if self:Fits(slot, equipLoc) then
			if not items[slot.id] then return slot.id end
			fallback = fallback or slot.id
		end
	end
	return fallback
end

function ns:Changed()
	if self.frame and self.frame:IsShown() then self.frame:Refresh() end
	if self.search and self.search:IsShown() then self.search:Refresh() end
	if self.stats and self.stats:IsShown() then self.stats:Refresh() end
end

function ns:Toggle()
	self.frame:SetShown(not self.frame:IsShown())
end

local function setupMinimap()
	local broker = LibStub("LibDataBroker-1.1"):NewDataObject(addonName, {
		type = "launcher",
		icon = "Interface\\Icons\\INV_Jewelry_Ring_59",
		OnClick = function(_, button)
			if button == "RightButton" then ns:OpenSettings() else ns:Toggle() end
		end,
		OnTooltipShow = function(tooltip)
			tooltip:AddLine("Forever Gearing Kit")
			tooltip:AddLine("Click: open  Right-click: settings", 1, 1, 1)
		end,
	})
	LibStub("LibDBIcon-1.0"):Register(addonName, broker, ns.db.minimap)
end

function ns:SetMinimapShown(shown)
	local icon = LibStub("LibDBIcon-1.0")
	self.db.minimap.hide = not shown
	if shown then icon:Show(addonName) else icon:Hide(addonName) end
end

local function placeZone(place)
	if not place then return nil end
	if place.instance then return place.instance end
	local info = place.uiMapID and C_Map.GetMapInfo(place.uiMapID)
	return info and info.name
end

local function percent(value)
	return value and format(" (%.1f%%)", value) or ""
end

local PLACE_LINE = {
	drop = function(row) return format("Drop: %s%s", row.name, percent(row.chance)) end,
	vendor = function(row) return format("Vendor: %s", row.name) end,
	object = function(row) return format("%s%s", row.name, percent(row.chance)) end,
	quest = function(row) return format("Quest: %s", row.name) end,
}

function ns:SourceLines(id, limit)
	local lines = {}
	for _, source in ipairs(self.DB:GetSources(id) or {}) do
		if source.boss then
			lines[#lines + 1] = format("%s - %s%s", source.boss, source.instance or "", percent(source.rate))
		elseif source.instance then
			lines[#lines + 1] = source.source and format("%s (%s)", source.instance, source.source) or source.instance
		end
	end
	if #lines == 0 then
		for _, row in ipairs(self.DB:GetItemPlaces(id) or {}) do
			local zone = placeZone(row.places[1])
			lines[#lines + 1] = PLACE_LINE[row.kind](row) .. (zone and (" - " .. zone) or "")
		end
	end
	local more = #lines - limit
	for i = #lines, limit + 1, -1 do lines[i] = nil end
	if more > 0 then lines[#lines + 1] = format("...and %d more", more) end
	return lines
end

local PROFESSIONS = {
	[129] = "First Aid", [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy",
	[185] = "Cooking", [197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting",
}

function ns:Recipe(itemID)
	local professions = LibStub("LibProfessionDB-1.0", true)
	if not professions then return nil end
	if not self.recipes then
		self.recipes = {}
		for profession, _, entry in professions:Iterate() do
			local id = entry.craftedItemId
			if id and entry.reagents and not self.recipes[id] then
				self.recipes[id] = { profession = profession, skill = entry.requiredSkill, reagents = entry.reagents }
			end
		end
	end
	return self.recipes[itemID]
end

local function addMaterials(recipe)
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(format("Crafted: %s (%d)", PROFESSIONS[recipe.profession] or "Profession", recipe.skill or 0), 1, 0.82, 0)
	for id, need in pairs(recipe.reagents) do
		local have = C_Item.GetItemCount(id, true)
		local r, g, b = 1, 0.3, 0.3
		if have >= need then r, g, b = 0.1, 1, 0.1 end
		GameTooltip:AddDoubleLine(ns.DB:GetName(id) or ("item " .. id), format("%d/%d", have, need), 1, 1, 1, r, g, b)
	end
end

function ns:AddEnchantLines(entry, slotID)
	if entry.name and entry.name ~= entry.effect then GameTooltip:AddLine(entry.name, 1, 1, 1) end
	local description = ns.EnchantDescription(entry)
	if description ~= "" then GameTooltip:AddLine(description, 1, 0.82, 0, true) end
	if slotID then
		if self:AppliedEnchant(slotID) == entry.id then
			GameTooltip:AddLine("Applied", 0.1, 1, 0.1)
		else
			GameTooltip:AddLine("Not applied yet", 0.6, 0.6, 0.6)
		end
	end
	local db = professions()
	if entry.source == "craft" then
		addMaterials({ profession = entry.profId, skill = db:GetRequiredSkill(entry.profId, entry.recipeId), reagents = db:GetReagents(entry.profId, entry.recipeId) or {} })
	elseif entry.itemId then
		local have = C_Item.GetItemCount(entry.itemId, true)
		GameTooltip:AddLine(" ")
		GameTooltip:AddDoubleLine("Applied with: " .. (self.DB:GetName(entry.itemId) or ("item " .. entry.itemId)), format("%d/1", have), 1, 0.82, 0, have > 0 and 0.1 or 1, have > 0 and 1 or 0.3, have > 0 and 0.1 or 0.3)
		for _, line in ipairs(self:SourceLines(entry.itemId, 3)) do GameTooltip:AddLine(line, 1, 1, 1) end
	end
	local formula = entry.source == "craft" and db:GetRecipeItem(entry.recipeId)
	if entry.source == "craft" then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Where to get it:", 1, 0.82, 0)
		if self:EnchantKinds(entry).trainer then GameTooltip:AddLine("Trainer", 1, 1, 1) end
	end
	if formula then
		GameTooltip:AddLine("Formula: " .. (self.DB:GetName(formula) or ("item " .. formula)), 1, 1, 1)
		for _, line in ipairs(self:SourceLines(formula, 3)) do GameTooltip:AddLine(line, 1, 1, 1) end
	end
end

ns.SOURCE_KINDS = {
	{ "dungeon", "Dungeon" },
	{ "raid", "Raid" },
	{ "world", "World drop" },
	{ "quest", "Quest" },
	{ "vendor", "Vendor / Reputation" },
	{ "crafted", "Crafted" },
	{ "pvp", "PvP" },
	{ "unknown", "Unknown" },
}

local LOCATION_KIND = { quest = "quest", vendor = "vendor", reputation = "vendor", crafted = "crafted", pvp = "pvp", gathered = "world" }
local PLACE_KIND = { drop = "world", object = "world", vendor = "vendor", quest = "quest" }
local instanceKinds

local function instanceKind(name)
	if not instanceKinds then
		instanceKinds = {}
		for _, instance in ipairs(ns.DB:GetInstances()) do
			instanceKinds[instance.name] = instance.kind or "dungeon"
		end
	end
	return instanceKinds[name] or instanceKinds[name:match("^(.-) %- ") or ""]
end

function ns:SourceKinds(id)
	local kinds = {}
	for _, source in ipairs(self.DB:GetSources(id) or {}) do
		if source.boss then
			kinds[source.instanceKey and self.DB:GetInstanceKind(source.instanceKey) or "dungeon"] = true
		elseif source.instance then
			kinds[LOCATION_KIND[source.source] or instanceKind(source.instance) or "world"] = true
		end
	end
	for _, row in ipairs(self.DB:GetItemPlaces(id) or {}) do
		local place = row.places[1]
		kinds[place and place.instance and instanceKind(place.instance) or PLACE_KIND[row.kind]] = true
	end
	if self:Recipe(id) then kinds.crafted = true end
	if not next(kinds) then kinds.unknown = true end
	return self.Filter.pvpVendors(kinds)
end

ns.ENCHANT_KINDS = { { "trainer", "Trainer" } }
for _, kind in ipairs(ns.SOURCE_KINDS) do
	if kind[1] ~= "crafted" then ns.ENCHANT_KINDS[#ns.ENCHANT_KINDS + 1] = kind end
end

local RECIPE_KIND = { trainer = "trainer", vendor = "vendor", quest = "quest", drop = "world", container = "world" }
local enchantKinds = {}

function ns:EnchantKinds(entry)
	if enchantKinds[entry] then return enchantKinds[entry] end
	local db, kinds = professions(), {}
	if entry.source == "craft" then
		local recipeKinds = db:GetRecipeSourceKinds(entry.recipeId) or {}
		if recipeKinds.trainer or db:GetAcquireMethod(entry.recipeId) == 1 then kinds.trainer = true end
		local formula = db:GetRecipeItem(entry.recipeId)
		if formula then
			for kind in pairs(self:SourceKinds(formula)) do kinds[kind] = true end
		else
			for kind in pairs(recipeKinds) do kinds[RECIPE_KIND[kind] or "unknown"] = true end
		end
	elseif entry.itemId then
		for kind in pairs(self:SourceKinds(entry.itemId)) do kinds[kind] = true end
	end
	kinds.unknown = nil
	if not next(kinds) then kinds.unknown = true end
	enchantKinds[entry] = kinds
	return kinds
end

function ns:KindNames(kinds, list)
	local names = {}
	for _, kind in ipairs(list) do
		if kinds[kind[1]] then names[#names + 1] = kind[2] end
	end
	return table.concat(names, ", ")
end

local WORN_PIECE = CreateColor(1, 1, 0.6)

function ns:ColorSetLines(itemID)
	local setID = self:SetOf(itemID)
	if not setID then return end
	local setName, setBonusGray = self.Filter.formatPattern(ITEM_SET_NAME), self.Filter.formatPattern(ITEM_SET_BONUS_GRAY)
	local gear, names = self:PlannedGear(), {}
	local pieces = self:SetPieces(gear)[setID] or 0
	for _, id in pairs(gear) do
		if self:SetOf(id) == setID then names[C_Item.GetItemNameByID(id) or self.DB:GetInfo(id)] = true end
	end
	local inSet = false
	for i = 2, GameTooltip:NumLines() do
		local line = _G["GameTooltipTextLeft" .. i]
		local text = line:GetText() or ""
		local name, _, size = text:match(setName)
		local threshold, bonus = text:match(setBonusGray)
		if name then
			inSet = true
			line:SetText(ITEM_SET_NAME:format(name, pieces, size))
		elseif threshold and tonumber(threshold) <= pieces then
			line:SetText(ITEM_SET_BONUS:format(bonus))
			line:SetTextColor(GREEN_FONT_COLOR:GetRGB())
		elseif inSet and names[text:match("^%s*(.-)%s*$")] then
			line:SetTextColor(WORN_PIECE:GetRGB())
		end
	end
end

function ns:ShowItemTooltip(owner, itemID)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:SetItemByID(itemID)
	self:ColorSetLines(itemID)
	local where = self:Owned(itemID)
	if where then
		GameTooltip:AddLine("Owned: " .. where, 0.1, 1, 0.1)
	end
	local lines = self:SourceLines(itemID, 4)
	if #lines > 0 then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Where to get it:", 1, 0.82, 0)
		for _, line in ipairs(lines) do GameTooltip:AddLine(line, 1, 1, 1) end
	end
	local recipe = self:Recipe(itemID)
	if recipe then addMaterials(recipe) end
	GameTooltip:Show()
end

local events = CreateFrame("Frame")

function events:PLAYER_LOGIN()
	if UnitHasRelicSlot("player") then
		local ranged = ns.SLOT_BY_ID[18]
		ranged.name, ranged.locs, ranged.relic = INVTYPE_RELIC, { INVTYPE_RELIC = true }, true
	end
	ns.returning = ForeverGearingKitDB ~= nil
	ForeverGearingKitDB = ForeverGearingKitDB or {}
	local db = ForeverGearingKitDB
	if not db.sets then
		local primary, secondary = newSet(DUAL_SPEC_PRIMARY), newSet(DUAL_SPEC_SECONDARY)
		primary.spec, secondary.spec = 1, 2
		db.sets = { primary, secondary }
	end
	for _, set in ipairs(db.sets) do
		set.alts = set.alts or {}
		set.selected = set.selected or {}
		set.enchants = set.enchants or {}
	end
	db.current = math.min(db.current or 1, #db.sets)
	db.owned = db.owned or {}
	db.owned.equipped = db.owned.equipped or {}
	db.owned.bags = db.owned.bags or {}
	db.owned.bank = db.owned.bank or {}
	db.minimap = db.minimap or {}
	db.alertsMuted = db.alertsMuted or {}
	ns.db = db
	setupMinimap()
	ns:SetupSettings()
	ns:ScanEquipped()
	ns:ScanBags()
	ns:SelectSpecSet()
end

function events:ACTIVE_TALENT_GROUP_CHANGED()
	if ns.db then ns:SelectSpecSet() end
end

function events:PLAYER_EQUIPMENT_CHANGED()
	ns:ScanEquipped()
	ns:Changed()
end

function events:BAG_UPDATE_DELAYED()
	ns:ScanBags()
	if ns.bankOpen then ns:ScanBank() end
	ns:Changed()
end

function events:GET_ITEM_INFO_RECEIVED(id)
	if not classPending[id] then return end
	classPending[id] = nil
	if ns.search:IsShown() then ns.search:Refresh() end
end

function events:BANKFRAME_OPENED()
	ns.bankOpen = true
	ns:ScanBank()
	ns:Changed()
end

function events:BANKFRAME_CLOSED()
	ns.bankOpen = false
end

function events:PLAYERBANKSLOTS_CHANGED()
	ns:ScanBank()
	ns:Changed()
end

events:SetScript("OnEvent", function(self, event, ...) self[event](self, ...) end)
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "GET_ITEM_INFO_RECEIVED", "ACTIVE_TALENT_GROUP_CHANGED" }) do
	events:RegisterEvent(event)
end

SLASH_FOREVERGEARINGKIT1 = "/fgk"
SlashCmdList.FOREVERGEARINGKIT = function(msg)
	local command, rest = strtrim(msg):match("^(%S*)%s*(.-)$")
	if command == "minimap" then
		ns:SetMinimapShown(ns.db.minimap.hide)
	elseif command == "alerts" then
		ns:AlertsCommand(rest)
	else
		ns:Toggle()
	end
end
