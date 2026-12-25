local _, ns = ...

local SOUND = SOUNDKIT.UI_LEGENDARY_LOOT_TOAST
local STYLES = {
	bis = { label = "BiS", color = { 1, 0.82, 0 }, atlas = "LootToast-MoreAwesome", glow = true },
	alt = { label = "Alternative", color = { 0.85, 0.85, 0.9 }, atlas = "LootToast-LessAwesome" },
}
local TITLES = {
	loot = "%s in loot!",
	roll = "Roll on %s!",
	quest = "%s quest reward!",
	vendor = "%s at vendor!",
}

function ns:Tracked(id)
	local found
	for _, set in ipairs(self.db.sets) do
		for _, slot in ipairs(self.SLOTS) do
			if set.items[slot.id] == id then
				return { kind = "bis", slot = slot.name, set = set.name }
			end
			for _, alt in pairs(set.alts[slot.id] or {}) do
				if not found and alt == id then
					found = { kind = "alt", slot = slot.name, set = set.name }
				end
			end
		end
	end
	return found
end

local open, frames = {}, {}

local holder = CreateFrame("Frame", "ForeverGearingKitAlerts", UIParent)
holder:SetSize(276, 96)
holder:SetMovable(true)
holder:SetClampedToScreen(true)

local function layout()
	local previous
	for _, frame in ipairs(frames) do
		if frame:IsShown() then
			frame:ClearAllPoints()
			if previous then
				frame:SetPoint("TOP", previous, "BOTTOM", 0, 4)
			else
				frame:SetPoint("TOP", holder, "TOP")
			end
			previous = frame
		end
	end
end

local function stopMoving()
	holder:StopMovingOrSizing()
	local point, _, relativePoint, x, y = holder:GetPoint()
	ns.db.alertPoint = { point, relativePoint, x, y }
end

local function acquire()
	for _, frame in ipairs(frames) do
		if not frame:IsShown() then return frame end
	end
	local frame = CreateFrame("ContainedAlertFrame", nil, UIParent, "LootWonAlertFrameTemplate")
	frame:SetFrameStrata("HIGH")
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function() holder:StartMoving() end)
	frame:SetScript("OnDragStop", stopMoving)
	frame:HookScript("OnHide", function(self)
		if self.source == "config" then open.config = nil end
		layout()
	end)
	frames[#frames + 1] = frame
	return frame
end

local function setUp(frame, id, label, kind, source)
	local style = STYLES[kind]
	frame.source = source
	frame:SetExternallyManagedOutroAnimation(open[source] == true)
	local link = select(2, C_Item.GetItemInfo(id))
	frame.isCurrency = false
	frame.PvPBackground:Hide()
	frame.RatedPvPBackground:Hide()
	frame.Background:Hide()
	frame.BGAtlas:SetAtlas(style.atlas)
	frame.BGAtlas:SetPoint("CENTER", 0, 0)
	frame.BGAtlas:Show()
	frame.glow.suppressGlow = not style.glow or nil
	frame.glow:SetAtlas("loottoast-glow")
	frame.Label:SetText(label)
	frame.Label:SetTextColor(unpack(style.color))
	frame.Label:SetPoint("TOPLEFT", frame.lootItem.Icon, "TOPRIGHT", 7, 5)
	frame.ItemName:SetText(ns.DB:GetName(id) or "")
	local r, g, b = C_Item.GetItemQualityColor(ns.DB:GetQuality(id) or 1)
	frame.ItemName:SetVertexColor(r, g, b)
	frame.lootItem:Init(link, 1, nil, false, false, true, false, "BORDER")
	frame.RollTypeIcon:Hide()
	frame.RollValue:Hide()
	frame.hyperlink = link
	if source ~= "config" and not ns.db.alertsSilent then PlaySound(SOUND) end
end

local function place()
	local p = ns.db.alertPoint
	holder:ClearAllPoints()
	if p then
		holder:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	else
		holder:SetPoint("TOP", UIParent, "TOP", 0, -170)
	end
end

local function show(id, label, kind, source)
	place()
	local frame = acquire()
	setUp(frame, id, label, kind, source)
	frame:Show()
	layout()
	AlertFrame_PlayAnimations(frame)
end

local function release(source)
	open[source] = nil
	for _, frame in ipairs(frames) do
		if frame.source == source and frame:IsShown() then
			frame:SetExternallyManagedOutroAnimation(false)
			AlertFrame_PlayOutAnimation(frame, 1)
		end
	end
end

local function announce(id, event, force, source)
	if not force and (ns.db.alertsOff or ns.db.alertsMuted[event]) then return end
	local tracked = ns:Tracked(id)
	if not tracked then return end
	if tracked.kind == "alt" and ns.db.alertsNoAlts and not force then return end
	local label = format(TITLES[event], STYLES[tracked.kind].label) .. "  " .. tracked.slot
	Item:CreateFromItemID(id):ContinueOnItemLoad(function()
		show(id, label, tracked.kind, source)
	end)
end

local looted, offered = {}, {}
local events = CreateFrame("Frame")
events:RegisterEvent("LOOT_READY")
events:RegisterEvent("LOOT_CLOSED")
events:RegisterEvent("START_LOOT_ROLL")
events:RegisterEvent("QUEST_COMPLETE")
events:RegisterEvent("QUEST_FINISHED")
events:RegisterEvent("CANCEL_LOOT_ROLL")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_CLOSED")
events:SetScript("OnEvent", function(_, event, arg)
	if event == "LOOT_CLOSED" then
		wipe(looted)
		return release("loot")
	end
	if event == "MERCHANT_CLOSED" then return release("vendor") end
	if event == "MERCHANT_SHOW" then
		open.vendor = true
		for index = 1, GetMerchantNumItems() do
			local id = GetMerchantItemID(index)
			if id and not ns:Owned(id) and not offered[id] then
				offered[id] = true
				announce(id, "vendor", false, "vendor")
			end
		end
		return
	end
	if event == "QUEST_FINISHED" then return release("quest") end
	if event == "CANCEL_LOOT_ROLL" then return release("roll" .. arg) end
	if event == "QUEST_COMPLETE" then
		open.quest = true
		for _, kind in ipairs({ "choice", "reward" }) do
			for index = 1, kind == "choice" and GetNumQuestChoices() or GetNumQuestRewards() do
				local id = select(6, GetQuestItemInfo(kind, index))
				if id and not ns:Owned(id) then announce(id, "quest", false, "quest") end
			end
		end
		return
	end
	if event == "START_LOOT_ROLL" then
		open["roll" .. arg] = true
		local link = GetLootRollItemLink(arg)
		local id = link and C_Item.GetItemInfoInstant(link)
		if id and not ns:Owned(id) then announce(id, "roll", false, "roll" .. arg) end
		return
	end
	open.loot = true
	for slot = 1, GetNumLootItems() do
		local link = GetLootSlotLink(slot)
		local id = link and C_Item.GetItemInfoInstant(link)
		if id and not ns:Owned(id) and not looted[id] then
			looted[id] = true
			announce(id, "loot", false, "loot")
		end
	end
end)

function ns:TestAlert(kind)
	local set = self:CurrentSet()
	for _, slot in ipairs(self.SLOTS) do
		local id = kind == "alt" and select(2, next(set.alts[slot.id] or {})) or kind ~= "alt" and set.items[slot.id]
		if id then return announce(id, "loot", true, "test") end
	end
	print(format("Forever Gearing Kit: no %s in this set to test with", kind == "alt" and "alternative" or "BiS"))
end

function ns:ConfigureAlerts()
	if open.config then return release("config") end
	open.config = true
	local id = 6948
	Item:CreateFromItemID(id):ContinueOnItemLoad(function()
		show(id, "Drag to place alerts, right-click when done", "bis", "config")
	end)
end

function ns:AlertsCommand(args)
	local action, kind = args:match("^(%S*)%s*(%S*)")
	if action == "on" or action == "off" then
		self.db.alertsOff = action == "off"
		print(format("Forever Gearing Kit: drop alerts %s", action))
	elseif action == "test" then
		self:TestAlert(kind)
	else
		self:ConfigureAlerts()
	end
end
