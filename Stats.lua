local _, ns = ...

local ROW_HEIGHT = 23
local HEADER_HEIGHT = 40
local WIDTH = 233
local TOP = -30
local OVERLAP = 4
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

local frame = ns.frame
local stats = CreateFrame("Frame", "ForeverGearingKitStats", frame, "ButtonFrameTemplate")
ns.stats = stats
ButtonFrameTemplate_HidePortrait(stats)
ButtonFrameTemplate_HideButtonBar(stats)
stats.CloseButton:Hide()
stats.Inset:Hide()
stats:SetWidth(WIDTH)
stats:SetPoint("TOPRIGHT", frame, "TOPLEFT", OVERLAP, 0)
stats:EnableMouse(true)
stats:Hide()

local background = stats:CreateTexture(nil, "BACKGROUND", nil, 1)
background:SetPoint("TOPLEFT", 2, -21)
background:SetPoint("BOTTOMRIGHT", -2, 2)
background:SetAtlas("UI-Character-Info-Stat-BG")

local rows = {}

local function hint(key, value)
	local index = PRIMARY[key]
	if index and PaperDollFrame_SetStatTooltip2 then
		local probe = {}
		if pcall(PaperDollFrame_SetStatTooltip2, probe, nil, index, value, "player") then return probe.tooltip2 end
	elseif key == "RESISTANCE0_NAME" and PaperDollFrame_GetArmorReduction then
		return format(STAT_ARMOR_TOOLTIP, PaperDollFrame_GetArmorReduction(value, UnitEffectiveLevel("player")))
	elseif RESIST_ICONS[key] and ExpectedSpellResistance then
		local level = UnitLevel("player")
		return format(RESISTANCE_TOOLTIP_SUBTEXT, _G["RESISTANCE_TYPE" .. key:match("%d")], level, math.floor(ExpectedSpellResistance(level, value) * 100))
	end
end

local function number(key, value)
	if key:find("_PCT$") then return format("%g%%", value) end
	return format("%g", value)
end

local function signed(text)
	return (text:find("^%-") and RED_FONT_COLOR or GREEN_FONT_COLOR):WrapTextInColorCode(text)
end

local function qualityColor(quality)
	local red, green, blue = C_Item.GetItemQualityColor(quality)
	local high, low = math.max(red, green, blue), math.min(red, green, blue)
	local function pop(value)
		return (value / high) ^ (value == low and 0.7 or 0.35)
	end
	return CreateColor(pop(red), pop(green), pop(blue))
end

local function plus(key, value)
	return (value > 0 and "+" or "") .. number(key, value)
end

local function rowEnter(r)
	if not r.key then return end
	local delta = r.planned - r.now
	local itemDelta = delta - r.setDelta
	local title = r.name .. " " .. number(r.key, r.planned)
	if delta ~= 0 then
		local change = itemDelta ~= 0 and signed(plus(r.key, itemDelta)) or ""
		if r.setDelta ~= 0 then change = change .. qualityColor(r.setQuality):WrapTextInColorCode(plus(r.key, r.setDelta)) end
		title = title .. " (" .. number(r.key, r.now) .. change .. ")"
	end
	GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
	GameTooltip:SetText(title, HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b)
	local now, planned = hint(r.key, r.now), hint(r.key, r.planned)
	if planned then
		local text = now and ns.Filter.gains(now, planned, signed) or planned
		GameTooltip:AddLine(text, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, true)
	end
	if r.sets then GameTooltip:AddLine(" ") end
	for _, bonus in ipairs(r.sets or {}) do
		local line = format("Set bonus: +%s (%s %d/%d)", number(r.key, bonus.value), bonus.name, bonus.pieces, bonus.size)
		local color = qualityColor(bonus.quality)
		GameTooltip:AddLine(line, color.r, color.g, color.b, true)
	end
	GameTooltip:Show()
end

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
	r:SetScript("OnEnter", rowEnter)
	r:SetScript("OnLeave", GameTooltip_Hide)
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

local function addEnchant(total, enchantID)
	for key, value in pairs(ns:EnchantStats(enchantID) or {}) do
		total[key] = (total[key] or 0) + value
	end
end

local function addSets(total, gear)
	local bonuses = {}
	for setID, pieces in pairs(ns:SetPieces(gear)) do
		local set = ns.DB:GetSet(setID)
		local quality = ns.Filter.bestQuality(set.items, function(id) return ns.DB:GetQuality(id) end) or Enum.ItemQuality.Common
		for key, value in pairs(ns.DB:GetSetBonusStats(setID, pieces)) do
			value = tonumber(value) or 0
			total[key] = (total[key] or 0) + value
			bonuses[key] = bonuses[key] or {}
			table.insert(bonuses[key], { name = set.name, pieces = pieces, size = #set.items, value = value, quality = quality })
		end
	end
	return bonuses
end

local function totals()
	local current, planned, worn = {}, {}, {}
	for _, slot in ipairs(ns.SLOTS) do
		local id = GetInventoryItemID("player", slot.id)
		if id then
			worn[slot.id] = id
			add(current, id, GetInventoryItemLink("player", slot.id))
			addEnchant(current, ns:AppliedEnchant(slot.id))
		end
	end
	local wornSets = addSets(current, worn)
	local items, gear = ns:Plan(), ns:PlannedGear()
	for slotID, id in pairs(gear) do
		local equipped = not items[slotID] and GetInventoryItemLink("player", slotID)
		add(planned, id, equipped or nil)
		local enchant = ns:Enchant(slotID)
		if enchant then
			addEnchant(planned, enchant.id)
		elseif id == GetInventoryItemID("player", slotID) then
			addEnchant(planned, ns:AppliedEnchant(slotID))
		end
	end
	return current, planned, addSets(planned, gear), wornSets
end

local known = {}

local function characterValue(key)
	local value
	if PRIMARY[key] then value = select(2, UnitStat("player", PRIMARY[key])) end
	if key == "RESISTANCE0_NAME" then value = select(2, UnitArmor("player")) end
	if value ~= nil and not issecretvalue(value) then known[key] = value end
	return known[key]
end

function stats:Refresh()
	local current, planned, sets, wornSets = totals()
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
				header.key = nil
				y = y - HEADER_HEIGHT
			end
			i, n = i + 1, n + 1
			local r = row(i)
			local delta = after - before
			place(r, y, false, n % 2 == 1, RESIST_ICONS[key])
			y = y - ROW_HEIGHT
			r.label:SetText((RESIST_ICONS[key] and entry[1]:gsub(" Resistance$", "") or entry[1]) .. ":")
			r.key, r.name, r.now, r.planned, r.sets = key, entry[1], base or before, (base or before) + delta, sets[key]
			r.setDelta, r.setQuality = ns.Filter.setChange(sets[key], wornSets[key])
			r.value:SetText(number(key, r.planned))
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
	self:SetHeight(math.max(frame:GetHeight(), 16 - y))
end

stats:SetScript("OnShow", stats.Refresh)

local toggle = CreateFrame("Button", nil, frame)
toggle:SetSize(28, 28)
toggle:SetPoint("TOPLEFT", 60, -31)
toggle:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")

local function setShown(shown)
	ns.db.hideStats = not shown
	stats:SetShown(shown)
	local page = shown and "NextPage" or "PrevPage"
	toggle:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. page .. "-Up")
	toggle:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. page .. "-Down")
end

toggle:SetScript("OnClick", function() setShown(not stats:IsShown()) end)
toggle:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(stats:IsShown() and "Hide stats" or "Show stats")
	GameTooltip:Show()
end)
toggle:SetScript("OnLeave", GameTooltip_Hide)

frame:HookScript("OnShow", function()
	setShown(not ns.db.hideStats)
end)
