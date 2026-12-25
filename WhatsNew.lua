local addonName, ns = ...

local NOTES = {
	{ "1.4.0", {
		"Progress bars for owned gear and applied enchants.",
		"Sets can be tied to a spec and switch with it.",
		"Set bonuses count in the stats panel and show in item tooltips.",
		"The character model fills the whole window.",
		"Two-handers show in main-hand search.",
	} },
	{ "1.3.2", {
		"Alternatives stay where you put them: removing one leaves a gap, and you can drag an item into any empty slot.",
		"Enchant search keeps its own stat and source filters, separate from gear search.",
		"The stat list is a single list with group headers again.",
		"A half green circle on a slot means you own one of its other items. The green check still means you own the one shown.",
		"Usable search hides librams, idols and totems your class cannot equip.",
	} },
	{ "1.3.0", {
		"Plan an enchant for every slot: click the round button next to it, right-click to clear.",
		"The stats panel sits next to the window and counts your planned enchants.",
		"Alerts now catch set items sold by vendors, once per item until you relog.",
		"New settings page: right-click the minimap button to pick which alerts you get and move the toast.",
	} },
}

local WIDTH, PAD = 360, 24

local function parts(version)
	local list = {}
	for number in tostring(version):gmatch("%d+") do list[#list + 1] = tonumber(number) end
	return list
end

local function newer(a, b)
	local x, y = parts(a), parts(b)
	for i = 1, math.max(#x, #y) do
		if (x[i] or 0) ~= (y[i] or 0) then return (x[i] or 0) > (y[i] or 0) end
	end
	return false
end

local VERSION = C_AddOns.GetAddOnMetadata(addonName, "Version")
if not VERSION or VERSION:find("@") then VERSION = NOTES[1][1] end

local function build(seen)
	local window = CreateFrame("Frame", "ForeverGearingKitWhatsNew", ns.frame)
	window:SetWidth(WIDTH)
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	window:EnableMouse(true)
	CreateFrame("Frame", nil, window, "DialogBorderOpaqueTemplate"):SetAllPoints()
	CreateFrame("Frame", nil, window, "DialogHeaderTemplate"):Setup("What's new")

	local y = 34
	local function add(font, value)
		local text = window:CreateFontString(nil, "ARTWORK", font)
		text:SetWidth(WIDTH - 2 * PAD)
		text:SetJustifyH("LEFT")
		text:SetPoint("TOPLEFT", PAD, -y)
		text:SetText(value)
		y = y + text:GetStringHeight() + 8
	end
	for _, entry in ipairs(NOTES) do
		if seen and not newer(entry[1], seen) then break end
		add("GameFontNormal", "Version " .. entry[1])
		for _, note in ipairs(entry[2]) do add("GameFontHighlight", "• " .. note) end
		y = y + 6
		if not seen then break end
	end

	local close = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
	close:SetSize(120, 22)
	close:SetPoint("BOTTOM", 0, 18)
	close:SetText(OKAY)
	close:SetScript("OnClick", function() window:Hide() end)
	window:SetHeight(y + 44)
	return window
end

ns.frame:HookScript("OnShow", function()
	local seen = ns.db.seenVersion
	if seen == VERSION then return end
	ns.db.seenVersion = VERSION
	if not seen and not ns.returning then return end
	if seen and not newer(VERSION, seen) then return end
	build(seen):Show()
end)

--@do-not-package@
ns.BuildWhatsNew = build
--@end-do-not-package@
