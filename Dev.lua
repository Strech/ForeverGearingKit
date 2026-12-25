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

local FILLS = {
	"Experience", "Rested", "Prediction", "ArtifactPower", "Honor",
	"Reputation-Faction-Green", "Reputation-Faction-Blue", "Reputation-Faction-Yellow",
	"Reputation-Faction-Orange", "Reputation-Faction-Red",
}

local barsWindow

local function bars()
	if not barsWindow then
		barsWindow = CreateFrame("Frame", "ForeverGearingKitDevBars", UIParent, "ButtonFrameTemplate")
		ButtonFrameTemplate_HidePortrait(barsWindow)
		barsWindow.Inset:Hide()
		barsWindow:SetTitle("Bar fills")
		barsWindow:SetSize(440, 80 + #FILLS * 26)
		barsWindow:SetPoint("CENTER")
		barsWindow:SetToplevel(true)
		for i, fill in ipairs(FILLS) do
			local bar = ns.XpBar("UI-HUD-ExperienceBar-Fill-" .. fill, 12, barsWindow)
			bar:SetPoint("TOPLEFT", 160, -50 - (i - 1) * 26)
			bar.tooltip = fill
			ns.FillBar(bar, i, #FILLS + 2)
			local label = barsWindow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			label:SetPoint("RIGHT", bar, "LEFT", -10, 0)
			label:SetText(fill)
		end
	end
	barsWindow:Show()
end

local PURPLES = {
	{ 0.64, 0.21, 0.93 },
	{ 0.88, 0.35, 1.00 },
	{ 0.80, 0.40, 1.00 },
	{ 0.85, 0.50, 1.00 },
	{ 0.93, 0.45, 1.00 },
	{ 1.00, 0.40, 1.00 },
	{ 0.95, 0.55, 1.00 },
	{ 1.00, 0.50, 0.90 },
	{ 0.75, 0.55, 1.00 },
	{ 0.70, 0.60, 1.00 },
}

local purplesTooltip

local function purples()
	purplesTooltip = purplesTooltip or CreateFrame("GameTooltip", "ForeverGearingKitDevPurples", UIParent, "GameTooltipTemplate")
	if purplesTooltip:IsShown() then return purplesTooltip:Hide() end
	purplesTooltip:SetOwner(UIParent, "ANCHOR_NONE")
	purplesTooltip:SetPoint("CENTER")
	purplesTooltip:SetText("Set colours")
	for i, rgb in ipairs(PURPLES) do
		local color = CreateColor(unpack(rgb))
		local sample = format("%d. Fire Resistance 13 (0%s%s)", i, GREEN_FONT_COLOR:WrapTextInColorCode("+5"), color:WrapTextInColorCode("+8"))
		purplesTooltip:AddDoubleLine(sample, format("%.2f %.2f %.2f", unpack(rgb)), 1, 1, 1, 0.6, 0.6, 0.6)
		purplesTooltip:AddLine("Set bonus: +8 (Feralheart Raiment 5/8)", color.r, color.g, color.b)
	end
	purplesTooltip:Show()
end

SLASH_FOREVERGEARINGKITDEV1 = "/fgkdev"
SlashCmdList.FOREVERGEARINGKITDEV = function(msg)
	local command, rest = strtrim(msg):match("^(%S*)%s*(.-)$")
	if command == "whatsnew" then
		whatsNew(rest)
	elseif command == "seed" then
		seed()
	elseif command == "bars" then
		bars()
	elseif command == "purples" then
		purples()
	else
		print("/fgkdev whatsnew [seen version] | seed | bars | purples")
	end
end
