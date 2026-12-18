local _, ns = ...

local ROW_HEIGHT = 23
local HEADER_HEIGHT = 40
local WIDTH = 240
local HEIGHT = 500
local TOP = -30
local PRIMARY = {
	ITEM_MOD_STRENGTH_SHORT = 1,
	ITEM_MOD_AGILITY_SHORT = 2,
	ITEM_MOD_STAMINA_SHORT = 3,
	ITEM_MOD_INTELLECT_SHORT = 4,
	ITEM_MOD_SPIRIT_SHORT = 5,
}
local SKIP = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = true }
local RESIST_ICONS = {
	RESISTANCE2_NAME = { 0, 0.11328125 },
	RESISTANCE3_NAME = { 0.11328125, 0.2265625 },
	RESISTANCE4_NAME = { 0.33984375, 0.453125 },
	RESISTANCE5_NAME = { 0.453125, 0.56640625 },
	RESISTANCE6_NAME = { 0.2265625, 0.33984375 },
}

local stats = CreateFrame("Frame", "ForeverGearingKitStats", ns.frame, "ButtonFrameTemplate")
ns.stats = stats
ButtonFrameTemplate_HidePortrait(stats)
ButtonFrameTemplate_HideButtonBar(stats)
stats:SetSize(WIDTH, HEIGHT)
stats:SetPoint("TOPRIGHT", ns.frame, "TOPLEFT", -2, 0)
stats:SetTitle("Stats with set")
stats:EnableMouse(true)
stats:Hide()
stats.Inset:ClearAllPoints()
stats.Inset:SetPoint("TOPLEFT", 4, -24)
stats.Inset:SetPoint("BOTTOMRIGHT", -6, 4)

local rows = {}

local function row(i)
	if rows[i] then return rows[i] end
	local r = CreateFrame("Frame", nil, stats)
	r:SetSize(WIDTH - 32, ROW_HEIGHT)
	r.header = r:CreateTexture(nil, "BACKGROUND")
	r.header:SetAllPoints()
	r.header:SetAtlas("UI-Character-Info-Title")
	r.stripe = r:CreateTexture(nil, "BACKGROUND")
	r.stripe:SetAllPoints()
	r.stripe:SetAtlas("UI-Character-Info-Line-Bounce2")
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(18, 18)
	r.icon:SetPoint("LEFT", 9, 0)
	r.icon:SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-ResistanceIcons")
	r.label = r:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	r.delta = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	r.delta:SetPoint("RIGHT", -8, 0)
	r.delta:SetWidth(40)
	r.delta:SetJustifyH("RIGHT")
	r.value = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	r.value:SetPoint("RIGHT", r.delta, "LEFT", -4, 0)
	rows[i] = r
	return r
end

local function place(r, y, header, striped, icon)
	r:ClearAllPoints()
	r:SetPoint("TOP", 0, y)
	r:SetHeight(header and HEADER_HEIGHT or ROW_HEIGHT)
	r.header:SetShown(header)
	r.stripe:SetShown(not header and striped)
	r.label:ClearAllPoints()
	if header then
		r.label:SetPoint("CENTER", 0, 1)
		r.label:SetFontObject("GameFontHighlight")
	else
		r.label:SetPoint("LEFT", icon and 32 or 11, 0)
		r.label:SetFontObject("GameFontNormal")
	end
	r.icon:SetShown(icon ~= nil)
	if icon then r.icon:SetTexCoord(0, 1, icon[1], icon[2]) end
	r.value:SetShown(not header)
	r.delta:SetShown(not header)
	r:Show()
end

local function itemStats(id, link)
	local result = ns.DB:GetStats(id)
	if link then
		for key, value in pairs(C_Item.GetItemStats(link) or {}) do result[key] = value end
	end
	return result
end

local function add(total, id, link)
	for key, value in pairs(itemStats(id, link)) do
		total[key] = (total[key] or 0) + (tonumber(value) or 0)
	end
end

local function isTwoHand(id)
	return id and select(5, ns.DB:GetInfo(id)) == "INVTYPE_2HWEAPON"
end

local function plannedGear()
	local items, gear = ns:Plan(), {}
	for _, slot in ipairs(ns.SLOTS) do
		gear[slot.id] = items[slot.id] or GetInventoryItemID("player", slot.id)
	end
	if isTwoHand(gear[16]) and not items[17] then gear[17] = nil end
	if items[17] and not items[16] and isTwoHand(gear[16]) then gear[16] = nil end
	return gear
end

local function totals()
	local current, planned = {}, {}
	for _, slot in ipairs(ns.SLOTS) do
		local id = GetInventoryItemID("player", slot.id)
		if id then add(current, id, GetInventoryItemLink("player", slot.id)) end
	end
	local items = ns:Plan()
	for slotID, id in pairs(plannedGear()) do
		local equipped = not items[slotID] and GetInventoryItemLink("player", slotID)
		add(planned, id, equipped or nil)
	end
	return current, planned
end

local function characterValue(key)
	if PRIMARY[key] then return select(2, UnitStat("player", PRIMARY[key])) end
	if key == "RESISTANCE0_NAME" then return select(2, UnitArmor("player")) end
end

local function number(key, value)
	if key:find("_PCT$") then return format("%g%%", value) end
	return format("%g", value)
end

function stats:Refresh()
	local current, planned = totals()
	local i, y, group, n = 0, TOP, nil, 0
	for _, entry in ipairs(ns.STATS) do
		local key = entry[2]
		local before, after = current[key] or 0, planned[key] or 0
		local base = characterValue(key)
		if not SKIP[key] and (base or before ~= 0 or after ~= 0) then
			if entry[4] ~= group then
				group, n = entry[4], 0
				i = i + 1
				local header = row(i)
				place(header, y, true)
				header.label:SetText(group)
				y = y - HEADER_HEIGHT
			end
			i, n = i + 1, n + 1
			local r = row(i)
			local delta = after - before
			place(r, y, false, n % 2 == 1, RESIST_ICONS[key])
			y = y - ROW_HEIGHT
			r.label:SetText((RESIST_ICONS[key] and entry[1]:gsub(" Resistance$", "") or entry[1]) .. ":")
			r.value:SetText(number(key, (base or before) + delta))
			if delta > 0 then
				r.delta:SetText(GREEN_FONT_COLOR:WrapTextInColorCode("+" .. number(key, delta)))
			elseif delta < 0 then
				r.delta:SetText(RED_FONT_COLOR:WrapTextInColorCode(number(key, delta)))
			else
				r.delta:SetText("")
			end
		end
	end
	for j = i + 1, #rows do rows[j]:Hide() end
	self:SetHeight(math.max(HEIGHT, 16 - y))
end

stats:SetScript("OnShow", stats.Refresh)
stats:SetScript("OnHide", function()
	if ns.frame:IsShown() then ns.db.hideStats = true end
end)

local toggle = CreateFrame("Button", nil, ns.frame, "UIPanelButtonTemplate")
toggle:SetSize(70, 22)
toggle:SetText("Stats")
toggle:SetPoint("RIGHT", ns.frame.searchButton, "LEFT", -2, 0)
toggle:SetScript("OnClick", function()
	ns.db.hideStats = stats:IsShown()
	stats:SetShown(not ns.db.hideStats)
end)

ns.frame:HookScript("OnShow", function()
	stats:SetShown(not ns.db.hideStats)
end)
