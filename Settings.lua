local _, ns = ...

local SOURCES = {
	{ "loot", "Loot windows" },
	{ "roll", "Group rolls" },
	{ "quest", "Quest rewards" },
	{ "vendor", "Vendors" },
}

local category, layout

local function alertsOn()
	return not ns.db.alertsOff
end

local function checkbox(variable, name, tooltip, get, set, parent)
	local setting = Settings.RegisterProxySetting(category, "FOREVER_GEARING_KIT_" .. variable, Settings.VarType.Boolean, name, true, get, set)
	local initializer = Settings.CreateCheckbox(category, setting, tooltip)
	if parent then initializer:SetParentInitializer(parent, alertsOn) end
	return initializer
end

function ns:SetupSettings()
	category, layout = Settings.RegisterVerticalLayoutCategory("Forever Gearing Kit")
	checkbox("MINIMAP", "Show minimap button", nil,
		function() return not ns.db.minimap.hide end,
		function(value) ns:SetMinimapShown(value) end)
	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Drop alerts"))
	local alerts = checkbox("ALERTS", "Enable drop alerts", "Show a toast when a set item you don't own yet shows up",
		alertsOn,
		function(value) ns.db.alertsOff = not value end)
	for _, source in ipairs(SOURCES) do
		local key = source[1]
		checkbox("ALERTS_" .. key:upper(), source[2], nil,
			function() return not ns.db.alertsMuted[key] end,
			function(value) ns.db.alertsMuted[key] = not value or nil end,
			alerts)
	end
	checkbox("ALERTS_ALTS", "Stand-ins too", "Alert for stand-ins, not only best in slot",
		function() return not ns.db.alertsNoAlts end,
		function(value) ns.db.alertsNoAlts = not value or nil end,
		alerts)
	checkbox("ALERTS_SOUND", "Play sound", nil,
		function() return not ns.db.alertsSilent end,
		function(value) ns.db.alertsSilent = not value or nil end,
		alerts)
	layout:AddInitializer(CreateSettingsButtonInitializer("Alert position", "Move", function()
		HideUIPanel(SettingsPanel)
		ns:ConfigureAlerts()
	end, "Drag the sample alert where you want it, right-click it when done", true))
	Settings.RegisterAddOnCategory(category)
end

function ns:OpenSettings()
	Settings.OpenToCategory(category:GetID())
end
