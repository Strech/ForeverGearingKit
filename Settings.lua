local _, ns = ...

local SOURCES = {
	{ "loot", "Loot windows" },
	{ "roll", "Group rolls" },
	{ "quest", "Quest rewards" },
	{ "vendor", "Vendors" },
}

local panel = CreateFrame("Frame")
local checks, children = {}, {}
local category, y

local function hint(widget, text)
	widget:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(text, nil, nil, nil, nil, true)
	end)
	widget:SetScript("OnLeave", GameTooltip_Hide)
end

local function checkbox(name, get, set, child, tooltip)
	local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
	check:SetPoint("TOPLEFT", child and 40 or 16, y)
	check.Text:SetFontObject("GameFontHighlight")
	check.Text:SetText(name)
	check.get = get
	check:SetScript("OnClick", function(self)
		set(self:GetChecked())
		panel:OnRefresh()
	end)
	if tooltip then hint(check, tooltip) end
	checks[#checks + 1] = check
	if child then children[#children + 1] = check end
	y = y - 30
end

local function header(text)
	local label = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	label:SetPoint("TOPLEFT", 20, y - 12)
	label:SetText(text)
	y = y - 44
end

function panel:OnRefresh()
	for _, check in ipairs(checks) do check:SetChecked(check.get()) end
	for _, check in ipairs(children) do
		check:SetEnabled(not ns.db.alertsOff)
		check.Text:SetFontObject(ns.db.alertsOff and "GameFontDisable" or "GameFontHighlight")
	end
end

function ns:SetupSettings()
	local title = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
	title:SetPoint("TOPLEFT", 7, -22)
	title:SetText("Forever Gearing Kit")
	local divider = panel:CreateTexture(nil, "ARTWORK")
	divider:SetAtlas("Options_HorizontalDivider", true)
	divider:SetPoint("TOP", 0, -50)

	y = -64
	checkbox("Show minimap button",
		function() return not ns.db.minimap.hide end,
		function(value) ns:SetMinimapShown(value) end)
	header("Drop alerts")
	checkbox("Enable drop alerts",
		function() return not ns.db.alertsOff end,
		function(value) ns.db.alertsOff = not value end,
		false, "Show a toast when a set item you don't own yet shows up")
	for _, source in ipairs(SOURCES) do
		local key = source[1]
		checkbox(source[2],
			function() return not ns.db.alertsMuted[key] end,
			function(value) ns.db.alertsMuted[key] = not value or nil end,
			true)
	end
	checkbox("Alternatives too",
		function() return not ns.db.alertsNoAlts end,
		function(value) ns.db.alertsNoAlts = not value or nil end,
		true, "Alert for alternatives, not only best in slot")
	checkbox("Play sound",
		function() return not ns.db.alertsSilent end,
		function(value) ns.db.alertsSilent = not value or nil end,
		true)

	local move = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	move:SetSize(140, 22)
	move:SetPoint("TOPLEFT", 20, y - 10)
	move:SetText("Move alert")
	move:SetScript("OnClick", function()
		HideUIPanel(SettingsPanel)
		ns:ConfigureAlerts()
	end)
	hint(move, "Drag the sample alert where you want it, right-click it when done")

	category = Settings.RegisterCanvasLayoutCategory(panel, "Forever Gearing Kit")
	Settings.RegisterAddOnCategory(category)
end

function ns:OpenSettings()
	Settings.OpenToCategory(category:GetID())
end
