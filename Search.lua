local _, ns = ...

local MAX_RESULTS = 300
local STAT_ROWS = 3
local ARMOR = { "Cloth", "Leather", "Mail", "Plate" }
local SHORT = {}
for _, stat in ipairs(ns.STATS) do SHORT[stat[2]] = stat[3] end

local search = CreateFrame("Frame", "ForeverGearingKitSearch", ns.frame, "ButtonFrameTemplate")
ns.search = search
ButtonFrameTemplate_HidePortrait(search)
search:SetSize(340, 514)
search:SetPoint("TOPLEFT", ns.frame, "TOPRIGHT", 2, 0)
search:SetTitle("Search")
search:EnableMouse(true)
search:Hide()
search.Inset:ClearAllPoints()
search.Inset:SetPoint("TOPLEFT", 4, -246)
search.Inset:SetPoint("BOTTOMRIGHT", -6, 40)

local function newFilters(kinds)
	local set = { stats = {}, sources = {} }
	for _, kind in ipairs(kinds) do set.sources[kind[1]] = true end
	for i = 1, STAT_ROWS do set.stats[i] = {} end
	return set
end

local byMode = { items = newFilters(ns.SOURCE_KINDS), enchant = newFilters(ns.ENCHANT_KINDS) }
local filters = { text = "", usable = true, stats = byMode.items.stats, sources = byMode.items.sources }

local index, byID

local function buildIndex()
	index, byID = {}, {}
	for _, item in ipairs(ns.DB:Search({ max = math.huge })) do
		if ns.EQUIP_LOCS[item.equipLoc] then
			item.reqLevel = ns.DB:GetRequiredLevel(item.id) or 0
			item.level = ns.Filter.level(item.reqLevel, item.itemLevel)
			index[#index + 1] = item
			byID[item.id] = item
		end
	end
end

local function equippedItem()
	local slotID = search.target
	local item = slotID and byID[GetInventoryItemID("player", slotID)]
	if not item or ns:RankOf(slotID, item.id) then return nil end
	if slotID == 17 and ns:TwoHanded() then return nil end
	if slotID == 16 and item.equipLoc == "INVTYPE_2HWEAPON" and ns:Selected(17) then return nil end
	return item
end

local function isArmorPiece(item)
	return item.classID == 4 and item.subClassID >= 1 and item.subClassID <= 4 and item.equipLoc ~= "INVTYPE_CLOAK"
end

local function kindList()
	return search.mode == "enchant" and ns.ENCHANT_KINDS or ns.SOURCE_KINDS
end

local function allSources()
	for _, kind in ipairs(kindList()) do
		if not filters.sources[kind[1]] then return false end
	end
	return true
end

local function kindsMatch(kinds)
	for kind in pairs(kinds) do
		if filters.sources[kind] then return true end
	end
	return false
end

local function sourceMatch(item)
	item.sources = item.sources or ns:SourceKinds(item.id)
	return kindsMatch(item.sources)
end

local function baseMatch(item)
	if filters.slot and not ns:Fits(ns.SLOT_BY_ID[filters.slot], item.equipLoc) then return false end
	if filters.slot == 17 and ns:TwoHanded() then return false end
	if filters.armor and isArmorPiece(item) and item.subClassID ~= filters.armor then return false end
	if filters.quality and item.quality < filters.quality then return false end
	if filters.minLevel and item.level < filters.minLevel then return false end
	if filters.maxLevel and item.level > filters.maxLevel then return false end
	if filters.text ~= "" and not item.name:lower():find(filters.text, 1, true) then return false end
	if not (allSources() or sourceMatch(item)) then return false end
	return not filters.usable or ns:CanUse(item.id)
end

local function statName(key)
	for _, entry in ipairs(ns.STATS) do
		if entry[2] == key then return entry[1] end
	end
end

local function explainEmpty(base, must)
	if filters.slot == 17 and ns:TwoHanded() then return "Main hand is two-handed" end
	if #base == 0 then return "No items match" end
	local names = {}
	for _, stat in ipairs(must) do
		local found = false
		for _, item in ipairs(base) do
			if ns.Filter.hasStat(item, stat) then found = true break end
		end
		if not found then return format("No item has %s%s", statName(stat.key), stat.min and format(" %d+", stat.min) or "") end
		names[#names + 1] = statName(stat.key)
	end
	return format("No item has %s together, untick Req on one", table.concat(names, " + "))
end

local function statText(item)
	local shown, parts = {}, {}
	for _, stat in ipairs(filters.stats) do
		if stat.key and not shown[stat.key] then
			shown[stat.key] = true
			parts[#parts + 1] = format("%g %s", ns.Filter.statValue(item, stat.key), SHORT[stat.key])
		end
	end
	for _, stat in ipairs(ns.STATS) do
		if #parts >= 3 then break end
		local key = stat[2]
		if not shown[key] and key ~= "RESISTANCE0_NAME" and ns.Filter.statValue(item, key) > 0 then
			parts[#parts + 1] = format("%g %s", ns.Filter.statValue(item, key), stat[3])
		end
	end
	return table.concat(parts, "  ")
end

local function enchantMatch(entry, text)
	if filters.text ~= "" then
		local haystack = (text .. " " .. (entry.name or "") .. " " .. ns.EnchantDescription(entry)):lower()
		if not haystack:find(filters.text, 1, true) then return false end
	end
	return allSources() or kindsMatch(ns:EnchantKinds(entry))
end

local function enchantRows()
	local slotID, planned = search.target, ns:CurrentSet().enchants[search.target]
	local applied = ns:AppliedEnchant(slotID)
	local list, pinned = {}, nil
	for _, entry in ipairs(ns:Enchants(slotID)) do
		local text = ns.EnchantText(entry)
		local row = { enchant = entry, id = entry.id, name = text, stats = entry.stats or {}, itemLevel = 0 }
		if entry.id == applied and entry.id ~= planned then
			pinned = row
		elseif enchantMatch(entry, text) then
			list[#list + 1] = row
		end
	end
	return list, pinned
end

local function enchantEnter(row)
	local entry = row.item.enchant
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(ns.EnchantText(entry))
	ns:AddEnchantLines(entry, search.target)
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine("Click: plan this enchant", 0.6, 0.6, 0.6)
	GameTooltip:Show()
end

local function rowClick(row, mouse)
	local item = row.item
	if item.enchant then return ns:SetEnchant(search.target, item.id) end
	if IsModifiedClick() then
		HandleModifiedItemClick(item.link)
	elseif mouse == "RightButton" or search.alt then
		ns:AddAlt(ns:SlotFor(item.id, search.target), item.id, search.alt or nil)
	else
		ns:SetItem(ns:SlotFor(item.id, search.target), item.id)
	end
end

local function rowEnter(row)
	if row.item.enchant then return enchantEnter(row) end
	ns:ShowItemTooltip(row, row.item.id)
	GameTooltip:AddLine(search.alt and "Click: add alternative" or "Click: set as goal  Right-click: add alternative", 0.6, 0.6, 0.6)
	GameTooltip:Show()
end

local function buildRow(row)
	if not row.icon then
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(30, 30)
		row.icon:SetPoint("LEFT", 2, 0)
		row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, -1)
		row.name:SetPoint("RIGHT", -22, 0)
		row.name:SetJustifyH("LEFT")
		row.name:SetWordWrap(false)
		row.info = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.info:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 6, 1)
		row.info:SetPoint("RIGHT", -4, 0)
		row.info:SetJustifyH("LEFT")
		row.info:SetWordWrap(false)
		row.check = row:CreateTexture(nil, "OVERLAY")
		row.check:SetSize(16, 16)
		row.check:SetPoint("TOPRIGHT", -4, -2)
		row.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
		row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		row:SetScript("OnClick", rowClick)
		row:SetScript("OnEnter", rowEnter)
		row:SetScript("OnLeave", GameTooltip_Hide)
	end
end

local function initEnchant(row, data)
	buildRow(row)
	row.item = data
	local entry = data.enchant
	row.icon:SetTexture(entry.itemId and C_Item.GetItemIconByID(entry.itemId) or "Interface\\Icons\\Trade_Engraving")
	row.name:SetText(data == search.pinned and "|cff999999Applied:|r " .. data.name or data.name)
	row.name:SetTextColor(1, 1, 1)
	local where = ns:KindNames(ns:EnchantKinds(entry), ns.ENCHANT_KINDS)
	if entry.source == "craft" then
		local skill = LibStub("LibProfessionDB-1.0"):GetRequiredSkill(entry.profId, entry.recipeId)
		row.info:SetText(format("Enchanting %d  %s", skill or 0, where))
	else
		row.info:SetText(format("%s  %s", entry.itemId and ns.DB:GetName(entry.itemId) or "", where))
	end
	row.check:SetShown(ns:CurrentSet().enchants[search.target] == entry.id)
end

local function initHeader(frame, data)
	if not frame.label then
		frame.background = frame:CreateTexture(nil, "BACKGROUND")
		frame.background:SetAllPoints()
		frame.background:SetAtlas("UI-Character-Info-Title")
		frame.label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		frame.label:SetPoint("CENTER", 0, 1)
	end
	frame.label:SetText(data.header)
end

local function initRow(row, item)
	buildRow(row)
	row.item = item
	row.icon:SetTexture(C_Item.GetItemIconByID(item.id))
	row.name:SetText(item == search.pinned and "|cff999999Equipped:|r " .. item.name or item.name)
	local r, g, b = C_Item.GetItemQualityColor(item.quality)
	row.name:SetTextColor(r, g, b)
	local level = item.reqLevel > 0 and format("Req %d  ", item.reqLevel) or ""
	row.info:SetText(format("%s%s %s  %s", level, item.subName or "", _G[item.equipLoc] or "", statText(item)))
	row.check:SetShown(ns:Owned(item.id) ~= nil)
end

local scrollBox = CreateFrame("Frame", nil, search.Inset, "WowScrollBoxList")
scrollBox:SetPoint("TOPLEFT", 4, -4)
scrollBox:SetPoint("BOTTOMRIGHT", -20, 4)
local scrollBar = CreateFrame("EventFrame", nil, search.Inset, "MinimalScrollBar")
scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 4, 0)
scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 4, 0)
local view = CreateScrollBoxListLinearView()
view:SetElementExtentCalculator(function(_, data) return data.header and 30 or 36 end)
view:SetElementFactory(function(factory, data)
	if data.header then
		factory("Frame", initHeader)
	elseif data.enchant then
		factory("Button", initEnchant)
	else
		factory("Button", initRow)
	end
end)
ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)

local count = search:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
count:SetPoint("BOTTOMLEFT", 14, 15)

function search:RunEnchants()
	local list, pinned = enchantRows()
	local selected = ns.Filter.select(list, filters.stats)
	local results = ns.Filter.group(selected, ns.STATS)
	self.pinned = pinned
	if pinned then table.insert(results, 1, pinned) end
	count:SetText(#selected == 0 and "No enchant matches" or format("%d enchants", #selected))
	scrollBox:SetDataProvider(CreateDataProvider(results), ScrollBoxConstants.RetainScrollPosition)
end

function search:Run()
	if self.mode == "enchant" then return self:RunEnchants() end
	if not index then buildIndex() end
	local base = {}
	for _, item in ipairs(index) do
		if baseMatch(item) then base[#base + 1] = item end
	end
	local results = ns.Filter.select(base, filters.stats)
	local must = ns.Filter.required(filters.stats)
	local total = #results
	for i = total, MAX_RESULTS + 1, -1 do results[i] = nil end
	self.pinned = equippedItem()
	if self.pinned then
		tDeleteItem(results, self.pinned)
		table.insert(results, 1, self.pinned)
	end
	if total == 0 then
		count:SetText(explainEmpty(base, must))
	else
		count:SetFormattedText(total > MAX_RESULTS and "%d items (showing %d)" or "%d items", total, MAX_RESULTS)
	end
	scrollBox:SetDataProvider(CreateDataProvider(results), ScrollBoxConstants.RetainScrollPosition)
end

function search:Refresh()
	if self.pending then return end
	self.pending = true
	C_Timer.After(0.1, function()
		self.pending = false
		if self:IsShown() then self:Run() end
	end)
end

local function dropdown(width, build)
	local d = CreateFrame("DropdownButton", nil, search, "WowStyle1DropdownTemplate")
	d:SetWidth(width)
	d:SetupMenu(function(_, root)
		build(root, function(text, get, set)
			root:CreateRadio(text, get, function()
				set()
				search:Refresh()
			end)
		end)
	end)
	return d
end

local function numberBox(width, onChange)
	local box = CreateFrame("EditBox", nil, search, "InputBoxTemplate")
	box:SetSize(width, 20)
	box:SetAutoFocus(false)
	box:SetNumeric(true)
	box:SetMaxLetters(3)
	box:SetScript("OnTextChanged", function(self, userInput)
		onChange(tonumber(self:GetText()), userInput)
		search:Refresh()
	end)
	return box
end

local function label(text, anchor, x)
	local fs = search:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	fs:SetPoint("LEFT", anchor, "RIGHT", x or 6, 0)
	fs:SetText(text)
	return fs
end

local nameBox = CreateFrame("EditBox", nil, search, "SearchBoxTemplate")
nameBox:SetSize(300, 20)
nameBox:SetPoint("TOPLEFT", 18, -32)
nameBox:HookScript("OnTextChanged", function(self)
	filters.text = strtrim(self:GetText()):lower()
	search:Refresh()
end)

local usable = CreateFrame("CheckButton", nil, search, "UICheckButtonTemplate")
usable:SetSize(24, 24)
usable:SetChecked(true)
usable:SetScript("OnClick", function(self)
	filters.usable = self:GetChecked()
	search:Refresh()
end)
local usableLabel = label("Usable", usable, 2)

local slotDropdown = dropdown(150, function(root, radio)
	radio("Any slot", function() return filters.slot == nil end, function() filters.slot, search.target = nil, nil end)
	for _, slot in ipairs(ns.SLOTS) do
		if slot.id ~= 12 and slot.id ~= 14 then
			radio(slot.name, function() return filters.slot == slot.id end, function() filters.slot, search.target = slot.id, slot.id end)
		end
	end
end)
slotDropdown:SetPoint("TOPLEFT", 12, -60)

local armorDropdown = dropdown(150, function(root, radio)
	radio("Any armor", function() return filters.armor == nil end, function() filters.armor = nil end)
	for subClassID, name in ipairs(ARMOR) do
		radio(name, function() return filters.armor == subClassID end, function() filters.armor = subClassID end)
	end
end)
armorDropdown:SetPoint("LEFT", slotDropdown, "RIGHT", 8, 0)

local qualityDropdown = dropdown(150, function(root, radio)
	radio("Any quality", function() return filters.quality == nil end, function() filters.quality = nil end)
	for quality = 1, 4 do
		local color = select(4, C_Item.GetItemQualityColor(quality))
		radio(format("|c%s%s|r or better", color, _G["ITEM_QUALITY" .. quality .. "_DESC"]),
			function() return filters.quality == quality end, function() filters.quality = quality end)
	end
end)
qualityDropdown:SetPoint("TOPLEFT", slotDropdown, "BOTTOMLEFT", 0, -6)

local levelLabel = search:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
levelLabel:SetPoint("LEFT", qualityDropdown, "RIGHT", 12, 0)
levelLabel:SetText("Req level")
local minLevel = numberBox(30, function(value) filters.minLevel = value end)
minLevel:SetPoint("LEFT", levelLabel, "RIGHT", 10, 0)
local dash = label("-", minLevel, 4)
local maxLevel = numberBox(30, function(value) filters.maxLevel = value end)
maxLevel:SetPoint("LEFT", dash, "RIGHT", 8, 0)

local sourcesButton = CreateFrame("Button", nil, search, "UIPanelButtonTemplate")
sourcesButton:SetSize(150, 24)
sourcesButton:SetPoint("TOPLEFT", qualityDropdown, "BOTTOMLEFT", 0, -6)

local function updateSourcesText()
	local list, on = kindList(), 0
	for _, kind in ipairs(list) do
		if filters.sources[kind[1]] then on = on + 1 end
	end
	sourcesButton:SetText(on == #list and "Sources: all" or format("Sources: %d of %d", on, #list))
end
updateSourcesText()

sourcesButton:SetScript("OnClick", function(self)
	MenuUtil.CreateContextMenu(self, function(_, root)
		for _, kind in ipairs(kindList()) do
			root:CreateCheckbox(kind[2], function() return filters.sources[kind[1]] end, function()
				filters.sources[kind[1]] = not filters.sources[kind[1]]
				updateSourcesText()
				search:Refresh()
			end)
		end
	end)
end)

usable:SetPoint("LEFT", sourcesButton, "RIGHT", 12, 0)

local previous, statRows = sourcesButton, {}
for i = 1, STAT_ROWS do
	local function stat() return filters.stats[i] end
	local requiredCheck = CreateFrame("CheckButton", nil, search, "UICheckButtonTemplate")
	local function pick(key)
		if key and not stat().key then
			stat().required = true
			requiredCheck:SetChecked(true)
		end
		stat().key = key
	end
	local statDropdown = dropdown(170, function(root, radio)
		radio("Any stat", function() return stat().key == nil end, function() pick(nil) end)
		local group
		for _, entry in ipairs(ns.STATS) do
			if entry[4] ~= group then
				group = entry[4]
				root:CreateTitle(group)
			end
			radio(entry[1], function() return stat().key == entry[2] end, function() pick(entry[2]) end)
		end
	end)
	statDropdown:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -4)
	local minLabel = label("min", statDropdown, 8)
	local minBox = numberBox(32, function(value, userInput)
		if userInput and value and not stat().min then
			stat().required = true
			requiredCheck:SetChecked(true)
		end
		stat().min = value
	end)
	minBox:SetPoint("LEFT", minLabel, "RIGHT", 8, 0)
	requiredCheck:SetSize(22, 22)
	requiredCheck:SetPoint("LEFT", minBox, "RIGHT", 4, 0)
	requiredCheck:SetChecked(false)
	requiredCheck:SetScript("OnClick", function(self)
		stat().required = self:GetChecked()
		search:Refresh()
	end)
	statRows[i] = { dropdown = statDropdown, min = minBox, required = requiredCheck }
	requiredCheck:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Required")
		GameTooltip:AddLine("Checked: items must have this stat at min or more.", 1, 1, 1)
		GameTooltip:AddLine("Unchecked: optional, counts for ranking only at min or more.", 1, 1, 1)
		GameTooltip:AddLine("Higher rows weigh more in ranking.", 1, 1, 1)
		GameTooltip:Show()
	end)
	requiredCheck:SetScript("OnLeave", GameTooltip_Hide)
	label("Req", requiredCheck, 0)
	previous = statDropdown
end

search:SetScript("OnHide", function()
	if ns.frame.flyout:IsShown() then ns.frame.flyout:Refresh() end
	ns.frame:MarkEnchant()
end)

local ITEM_WIDGETS = { slotDropdown, armorDropdown, qualityDropdown, levelLabel, minLevel, dash, maxLevel, usable, usableLabel }

local function setMode(mode)
	if search.mode ~= mode then nameBox:SetText("") end
	search.mode = mode
	filters.stats, filters.sources = byMode[mode].stats, byMode[mode].sources
	for i, row in ipairs(statRows) do
		local stat = filters.stats[i]
		row.min:SetText(stat.min and tostring(stat.min) or "")
		row.required:SetChecked(stat.required or false)
		row.dropdown:GenerateMenu()
	end
	local items = mode == "items"
	for _, widget in ipairs(ITEM_WIDGETS) do widget:SetShown(items) end
	sourcesButton:ClearAllPoints()
	if items then
		sourcesButton:SetPoint("TOPLEFT", qualityDropdown, "BOTTOMLEFT", 0, -6)
	else
		sourcesButton:SetPoint("TOPLEFT", nameBox, "BOTTOMLEFT", -6, -6)
	end
	updateSourcesText()
	search.Inset:SetPoint("TOPLEFT", 4, items and -246 or -186)
end

function search:OpenEnchant(slotID)
	setMode("enchant")
	self.target, self.alt = slotID, nil
	self:SetTitle("Enchant: " .. ns.SLOT_BY_ID[slotID].name)
	self:Show()
	self:Run()
	ns.frame:MarkEnchant()
	if ns.frame.flyout:IsShown() then ns.frame.flyout:Refresh() end
end

function search:Open(slotID, alt)
	setMode("items")
	filters.slot, self.target, self.alt = slotID, slotID, alt
	self:SetTitle(alt and ("Alternative: " .. ns.SLOT_BY_ID[slotID].name) or "Search")
	slotDropdown:GenerateMenu()
	self:Show()
	self:Run()
	if ns.frame.flyout:IsShown() then ns.frame.flyout:Refresh() end
	ns.frame:MarkEnchant()
end
