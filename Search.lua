local _, ns = ...

local MAX_RESULTS = 300
local STAT_ROWS = 3
local ROW_WEIGHTS = { 1, 0.15, 0.05 }
local ARMOR = { "Cloth", "Leather", "Mail", "Plate" }
local SHORT = {}
for _, stat in ipairs(ns.STATS) do SHORT[stat[2]] = stat[3] end

local search = CreateFrame("Frame", "ForeverGearingKitSearch", ns.frame, "ButtonFrameTemplate")
ns.search = search
ButtonFrameTemplate_HidePortrait(search)
search:SetSize(340, 500)
search:SetPoint("TOPLEFT", ns.frame, "TOPRIGHT", 2, 0)
search:SetTitle("Search")
search:EnableMouse(true)
search:Hide()
search.Inset:ClearAllPoints()
search.Inset:SetPoint("TOPLEFT", 4, -246)
search.Inset:SetPoint("BOTTOMRIGHT", -6, 26)

local filters = { text = "", usable = true, stats = {}, sources = {} }
for _, kind in ipairs(ns.SOURCE_KINDS) do filters.sources[kind[1]] = true end
for i = 1, STAT_ROWS do filters.stats[i] = {} end

local index, byID

local function buildIndex()
	index, byID = {}, {}
	for _, item in ipairs(ns.DB:Search({ max = math.huge })) do
		if ns.EQUIP_LOCS[item.equipLoc] then
			item.reqLevel = ns.DB:GetRequiredLevel(item.id) or 0
			item.level = item.reqLevel > 0 and item.reqLevel or math.max(0, math.min(60, (item.itemLevel or 0) - 5))
			index[#index + 1] = item
			byID[item.id] = item
		end
	end
end

local function equippedItem()
	local slotID = search.target
	local item = slotID and byID[GetInventoryItemID("player", slotID)]
	if not item or tContains(ns:Ranked(slotID), item.id) then return nil end
	if slotID == 17 and ns:TwoHanded() then return nil end
	if slotID == 16 and item.equipLoc == "INVTYPE_2HWEAPON" and ns:Selected(17) then return nil end
	return item
end

local function statValue(item, key)
	return tonumber(item.stats[key]) or 0
end

local function isArmorPiece(item)
	return item.classID == 4 and item.subClassID >= 1 and item.subClassID <= 4 and item.equipLoc ~= "INVTYPE_CLOAK"
end

local function allSources()
	for _, enabled in pairs(filters.sources) do
		if not enabled then return false end
	end
	return true
end

local function sourceMatch(item)
	item.sources = item.sources or ns:SourceKinds(item.id)
	for kind in pairs(item.sources) do
		if filters.sources[kind] then return true end
	end
	return false
end

local function baseMatch(item)
	if filters.slot and not ns.SLOT_BY_ID[filters.slot].locs[item.equipLoc] then return false end
	if filters.slot == 16 and item.equipLoc == "INVTYPE_2HWEAPON" and ns:Selected(17) then return false end
	if filters.slot == 17 and ns:TwoHanded() then return false end
	if filters.armor and isArmorPiece(item) and item.subClassID ~= filters.armor then return false end
	if filters.quality and item.quality < filters.quality then return false end
	if filters.minLevel and item.level < filters.minLevel then return false end
	if filters.maxLevel and item.level > filters.maxLevel then return false end
	if filters.text ~= "" and not item.name:lower():find(filters.text, 1, true) then return false end
	if not (allSources() or sourceMatch(item)) then return false end
	return not filters.usable or ns:CanUse(item.id)
end

local function hasStat(item, stat)
	return statValue(item, stat.key) >= (stat.min or 1)
end

local function required()
	local list = {}
	for _, stat in ipairs(filters.stats) do
		if stat.key and stat.required then list[#list + 1] = stat end
	end
	return list
end

local function chosen()
	local list = {}
	for i, stat in ipairs(filters.stats) do
		if stat.key then list[#list + 1] = { key = stat.key, min = stat.min or 1, weight = ROW_WEIGHTS[i] } end
	end
	return list
end

local function counted(item, w)
	local value = statValue(item, w.key)
	return value >= w.min and value or 0
end

local function score(results)
	local weights = chosen()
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
			if hasStat(item, stat) then found = true break end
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
			parts[#parts + 1] = format("%g %s", statValue(item, stat.key), SHORT[stat.key])
		end
	end
	for _, stat in ipairs(ns.STATS) do
		if #parts >= 3 then break end
		local key = stat[2]
		if not shown[key] and key ~= "RESISTANCE0_NAME" and statValue(item, key) > 0 then
			parts[#parts + 1] = format("%g %s", statValue(item, key), stat[3])
		end
	end
	return table.concat(parts, "  ")
end

local function rowClick(row, mouse)
	local item = row.item
	if IsModifiedClick() then
		HandleModifiedItemClick(item.link)
	elseif mouse == "RightButton" or search.alt then
		ns:AddAlt(ns:SlotFor(item.id, search.target), item.id)
	else
		ns:SetItem(ns:SlotFor(item.id, search.target), item.id)
	end
end

local function rowEnter(row)
	ns:ShowItemTooltip(row, row.item.id)
	GameTooltip:AddLine(search.alt and "Click: add alternative" or "Click: set as goal  Right-click: add alternative", 0.6, 0.6, 0.6)
	GameTooltip:Show()
end

local function initRow(row, item)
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
view:SetElementExtent(36)
view:SetElementInitializer("Button", initRow)
ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)

local count = search:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
count:SetPoint("BOTTOMLEFT", 14, 9)

function search:Run()
	if not index then buildIndex() end
	local must, base, results = required(), {}, {}
	for _, item in ipairs(index) do
		if baseMatch(item) then base[#base + 1] = item end
	end
	for _, item in ipairs(base) do
		local ok = true
		for _, stat in ipairs(must) do
			if not hasStat(item, stat) then ok = false break end
		end
		if ok then results[#results + 1] = item end
	end
	score(results)
	table.sort(results, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		if a.itemLevel ~= b.itemLevel then return a.itemLevel > b.itemLevel end
		return a.name < b.name
	end)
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
label("Usable", usable, 2)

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
	local on = 0
	for _, kind in ipairs(ns.SOURCE_KINDS) do
		if filters.sources[kind[1]] then on = on + 1 end
	end
	sourcesButton:SetText(on == #ns.SOURCE_KINDS and "Sources: all" or format("Sources: %d of %d", on, #ns.SOURCE_KINDS))
end
updateSourcesText()

sourcesButton:SetScript("OnClick", function(self)
	MenuUtil.CreateContextMenu(self, function(_, root)
		for _, kind in ipairs(ns.SOURCE_KINDS) do
			root:CreateCheckbox(kind[2], function() return filters.sources[kind[1]] end, function()
				filters.sources[kind[1]] = not filters.sources[kind[1]]
				updateSourcesText()
				search:Refresh()
			end)
		end
	end)
end)

usable:SetPoint("LEFT", sourcesButton, "RIGHT", 12, 0)

local previous = sourcesButton
for i = 1, STAT_ROWS do
	local stat = filters.stats[i]
	local statDropdown = dropdown(170, function(root, radio)
		root:SetScrollMode(420)
		radio("Any stat", function() return stat.key == nil end, function() stat.key = nil end)
		local group
		for _, entry in ipairs(ns.STATS) do
			if entry[4] ~= group then
				group = entry[4]
				root:CreateTitle(group)
			end
			radio(entry[1], function() return stat.key == entry[2] end, function() stat.key = entry[2] end)
		end
	end)
	statDropdown:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -4)
	local minLabel = label("min", statDropdown, 8)
	local requiredCheck = CreateFrame("CheckButton", nil, search, "UICheckButtonTemplate")
	local minBox = numberBox(32, function(value, userInput)
		if userInput and value and not stat.min then
			stat.required = true
			requiredCheck:SetChecked(true)
		end
		stat.min = value
	end)
	minBox:SetPoint("LEFT", minLabel, "RIGHT", 8, 0)
	requiredCheck:SetSize(22, 22)
	requiredCheck:SetPoint("LEFT", minBox, "RIGHT", 4, 0)
	requiredCheck:SetChecked(false)
	requiredCheck:SetScript("OnClick", function(self)
		stat.required = self:GetChecked()
		search:Refresh()
	end)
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
end)

function search:Open(slotID, alt)
	filters.slot, self.target, self.alt = slotID, slotID, alt
	self:SetTitle(alt and ("Alternative: " .. ns.SLOT_BY_ID[slotID].name) or "Search")
	slotDropdown:GenerateMenu()
	self:Show()
	self:Run()
	if ns.frame.flyout:IsShown() then ns.frame.flyout:Refresh() end
end
