local _, ns = ...

local SLOT_SIZE, SLOT_STEP, SIDE_X, TOP_Y = 37, 43, 16, -86

local frame = CreateFrame("Frame", "ForeverGearingKitFrame", UIParent, "ButtonFrameTemplate")
ns.frame = frame
frame:SetSize(384, 514)
frame.Inset:SetPoint("BOTTOMRIGHT", -6, 40)
frame:SetPoint("CENTER", -180, 0)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:SetToplevel(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:SetTitle("Forever Gearing Kit")
frame:Hide()
tinsert(UISpecialFrames, frame:GetName())

local function hideTooltip()
	GameTooltip:Hide()
end

local function askName(title, current, accept)
	StaticPopup_Show("FOREVERGEARINGKIT_SET_NAME", title, nil, { text = current, accept = accept })
end

local function nameBox(dialog)
	return dialog.EditBox or dialog.editBox
end

local function acceptName(dialog, data)
	local name = strtrim(nameBox(dialog):GetText())
	if name ~= "" then data.accept(name) end
end

StaticPopupDialogs.FOREVERGEARINGKIT_SET_NAME = {
	text = "%s",
	button1 = ACCEPT,
	button2 = CANCEL,
	hasEditBox = true,
	maxLetters = 32,
	OnShow = function(self, data)
		nameBox(self):SetText(data.text or "")
		nameBox(self):HighlightText()
	end,
	OnAccept = acceptName,
	EditBoxOnEnterPressed = function(self, data)
		acceptName(self:GetParent(), data)
		self:GetParent():Hide()
	end,
	EditBoxOnEscapePressed = function(self)
		self:GetParent():Hide()
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
}

StaticPopupDialogs.FOREVERGEARINGKIT_DELETE_SET = {
	text = "Delete set \"%s\"?",
	button1 = DELETE,
	button2 = CANCEL,
	OnAccept = function() ns:DeleteSet() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
}

local dropdown = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
dropdown:SetPoint("TOPLEFT", 92, -32)
dropdown:SetWidth(104)
dropdown:SetupMenu(function(_, root)
	if not ns.db then return end
	for index, set in ipairs(ns.db.sets) do
		local tagged = set.spec and set.name ~= ns:SpecName(set.spec)
		local label = tagged and format("%s (%s)", set.name, ns:SpecName(set.spec)) or set.name
		root:CreateRadio(label, function() return ns.db.current == index end, function() ns:SelectSet(index) end)
	end
	local spec = ns:ActiveSpec()
	root:CreateDivider()
	root:CreateCheckbox(format("Use for %s spec", ns:SpecName(spec)), function()
		return ns:CurrentSet().spec == spec
	end, function()
		ns:LinkSpec(ns:CurrentSet().spec ~= spec)
	end)
end)
frame.dropdown = dropdown

local function button(text, width, onClick)
	local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	b:SetSize(width, 22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return b
end

local newButton = button("New", 46, function()
	askName("New set name:", "", function(name) ns:NewSet(name) end)
end)
newButton:SetPoint("LEFT", dropdown, "RIGHT", 4, 0)

local renameButton = button("Rename", 64, function()
	askName("Rename set:", ns:CurrentSet().name, function(name) ns:RenameSet(name) end)
end)
renameButton:SetPoint("LEFT", newButton, "RIGHT", 2, 0)

local deleteButton = button("Delete", 58, function()
	StaticPopup_Show("FOREVERGEARINGKIT_DELETE_SET", ns:CurrentSet().name)
end)
deleteButton:SetPoint("LEFT", renameButton, "RIGHT", 2, 0)

local searchButton = button("Search", 80, function()
	ns.search:Open()
end)
searchButton:SetPoint("BOTTOMRIGHT", -6, 9)
frame.searchButton = searchButton

local BAR_WIDTH, RIM_CAP, RIM_PAD = 250, 16, 2

local function rim(bar, barHeight)
	local info = C_Texture.GetAtlasInfo("UI-HUD-ExperienceBar-Frame")
	local height = barHeight + 2 * RIM_PAD
	local cap = RIM_CAP * height / info.height
	local u = (info.rightTexCoord - info.leftTexCoord) * RIM_CAP / info.width
	local pieces = {
		{ info.leftTexCoord, info.leftTexCoord + u },
		{ info.leftTexCoord + u, info.rightTexCoord - u },
		{ info.rightTexCoord - u, info.rightTexCoord },
	}
	for i, coords in ipairs(pieces) do
		local texture = bar:CreateTexture(nil, "OVERLAY", nil, 1)
		texture:SetTexture(info.file)
		texture:SetTexCoord(coords[1], coords[2], info.topTexCoord, info.bottomTexCoord)
		texture:SetHeight(height)
		pieces[i] = texture
	end
	pieces[1]:SetWidth(cap)
	pieces[1]:SetPoint("LEFT", -RIM_PAD, 0)
	pieces[3]:SetWidth(cap)
	pieces[3]:SetPoint("RIGHT", RIM_PAD, 0)
	pieces[2]:SetPoint("LEFT", pieces[1], "RIGHT")
	pieces[2]:SetPoint("RIGHT", pieces[3], "LEFT")
end

local function xpBar(fill, height, parent)
	local bar = CreateFrame("StatusBar", nil, parent or frame)
	PixelUtil.SetSize(bar, BAR_WIDTH, height)
	bar:SetStatusBarTexture(fill)
	local background = bar:CreateTexture(nil, "BACKGROUND")
	background:SetAtlas("UI-HUD-ExperienceBar-Background")
	background:SetAllPoints()
	bar.dividers = {}
	rim(bar, height)
	bar:SetMouseMotionEnabled(true)
	bar:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(self.tooltip, HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b)
		GameTooltip:Show()
	end)
	bar:SetScript("OnLeave", GameTooltip_Hide)
	return bar
end

local gearBar = xpBar("UI-HUD-ExperienceBar-Fill-Reputation-Faction-Yellow", 14)
PixelUtil.SetPoint(gearBar, "BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 21)
local enchantBar = xpBar("UI-HUD-ExperienceBar-Fill-Rested", 8)
PixelUtil.SetPoint(enchantBar, "TOPLEFT", gearBar, "BOTTOMLEFT", 0, -4)

local function fillBar(bar, done, total)
	bar:SetMinMaxValues(0, math.max(total, 1))
	bar:SetValue(done)
	for i = 1, math.max(total - 1, #bar.dividers) do
		local divider = bar.dividers[i]
		if not divider then
			divider = bar:CreateTexture(nil, "OVERLAY")
			divider:SetAtlas("ui-hud-experiencebar-divider")
			divider:SetSize(3, bar:GetHeight())
			bar.dividers[i] = divider
		end
		divider:SetShown(i < total)
		if i < total then divider:SetPoint("CENTER", bar, "LEFT", BAR_WIDTH * i / total, 0) end
	end
end

--@do-not-package@
ns.XpBar, ns.FillBar = xpBar, fillBar
--@end-do-not-package@

local model = CreateFrame("DressUpModel", nil, frame)
model:SetPoint("TOPLEFT", frame.Inset, 2, -2)
model:SetPoint("BOTTOMRIGHT", frame.Inset, -2, 2)
model:EnableMouse(true)
model:SetScript("OnMouseDown", function(self) self.dragX = GetCursorPosition() end)
model:SetScript("OnMouseUp", function(self) self.dragX = nil end)
model:SetScript("OnUpdate", function(self)
	if not self.dragX then return end
	local x = GetCursorPosition()
	self:SetFacing(self:GetFacing() + (x - self.dragX) * 0.01)
	self.dragX = x
end)
frame.model = model

local backdrop = CreateFrame("Frame", nil, frame)
backdrop:SetAllPoints(model)
backdrop:SetFrameLevel(frame.Inset:GetFrameLevel() + 1)
model:SetFrameLevel(backdrop:GetFrameLevel() + 1)

local function piece(index, point)
	local texture = backdrop:CreateTexture(nil, "BACKGROUND")
	texture:SetPoint(point)
	texture.index = index
	return texture
end

local bottomLeft = piece(3, "BOTTOMLEFT")
bottomLeft:SetPoint("BOTTOMRIGHT", -54, 0)
bottomLeft:SetHeight(80)
bottomLeft:SetTexCoord(0, 1, 0, 0.588)
local bottomRight = piece(4, "BOTTOMRIGHT")
bottomRight:SetSize(54, 80)
bottomRight:SetTexCoord(0, 1, 0, 0.588)
local topLeft = piece(1, "TOPLEFT")
topLeft:SetPoint("BOTTOMRIGHT", bottomLeft, "TOPRIGHT")
local topRight = piece(2, "TOPRIGHT")
topRight:SetPoint("BOTTOMLEFT", bottomRight, "TOPLEFT")

local function paintBackdrop()
	local path = "Interface\\DressUpFrame\\DressUpBackground-" .. select(2, UnitRace("player"))
	for _, texture in ipairs({ topLeft, topRight, bottomLeft, bottomRight }) do
		texture:SetTexture(path .. texture.index)
	end
end

local flyout = CreateFrame("Frame", nil, frame, "BackdropTemplate")
flyout:SetBackdrop({
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 16,
	insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
flyout:SetBackdropColor(0, 0, 0, 0.9)
flyout:SetFrameStrata("DIALOG")
flyout:Hide()
flyout.buttons = {}
frame.flyout = flyout

local function markOwned(check, where)
	check:SetShown(where and true or false)
end

local function circle(b, sublevel, size, shade, alpha)
	local texture = b:CreateTexture(nil, "OVERLAY", nil, sublevel)
	texture:SetSize(size, size)
	texture:SetPoint("CENTER", b.check)
	texture:SetColorTexture(shade, shade, shade, alpha or 1)
	local mask = b:CreateMaskTexture()
	mask:SetSize(size, size)
	mask:SetPoint("CENTER", b.check)
	mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	texture:AddMaskTexture(mask)
	return texture
end

local function addProgress(b)
	b.progress = { circle(b, 3, 14, 0, 0.35), circle(b, 4, 11, 0, 0.8), circle(b, 5, 8, 0.2), circle(b, 6, 8, 1) }
	local half = b.progress[4]
	half:ClearAllPoints()
	half:SetSize(4, 8)
	half:SetPoint("RIGHT", b.check, "CENTER")
	half:SetVertexColor(0.35, 0.85, 0.2)
end

local function setProgress(b, shown)
	for _, texture in ipairs(b.progress) do texture:SetShown(shown and true or false) end
end

local function otherOwned(slotID, shown)
	local list = ns:Ranked(slotID)
	for rank = 1, ns.MAX_ALTS + 1 do
		if list[rank] and list[rank] ~= shown and ns:Owned(list[rank]) then return rank end
	end
end

local function addCheck(b)
	b.check = b:CreateTexture(nil, "OVERLAY", nil, 7)
	b.check:SetSize(16, 16)
	b.check:SetPoint("BOTTOMRIGHT", 2, -2)
	b.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
end

local function flyoutClick(self, mouse)
	local slotID = flyout.slot.id
	local id = ns:Ranked(slotID)[self.rank]
	if not id then
		ns.search:Open(slotID, self.rank > 1 and self.rank)
	elseif IsModifiedClick() then
		HandleModifiedItemClick(ns.DB:GetLink(id))
	elseif mouse == "RightButton" then
		if self.rank == 1 then ns:SetItem(slotID, nil) else ns:RemoveAlt(slotID, self.rank - 1) end
	else
		ns:Select(slotID, self.rank)
		flyout:Hide()
	end
end

local dragIcon = CreateFrame("Frame", nil, UIParent)
dragIcon:SetSize(SLOT_SIZE, SLOT_SIZE)
dragIcon:SetFrameStrata("TOOLTIP")
dragIcon.texture = dragIcon:CreateTexture(nil, "OVERLAY")
dragIcon.texture:SetAllPoints()
dragIcon:Hide()
dragIcon:SetScript("OnUpdate", function(self)
	local x, y = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale()
	self:ClearAllPoints()
	self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end)

local function flyoutDragStart(self)
	local id = ns:Ranked(flyout.slot.id)[self.rank]
	if not id then return end
	flyout.dragging = self.rank
	GameTooltip:Hide()
	dragIcon.texture:SetTexture(C_Item.GetItemIconByID(id))
	dragIcon:Show()
end

local function flyoutDragStop()
	local from = flyout.dragging
	flyout.dragging = nil
	dragIcon:Hide()
	if not from then return end
	for rank, b in ipairs(flyout.buttons) do
		if b:IsMouseOver() then return ns:Move(flyout.slot.id, from, rank) end
	end
end

local function flyoutEnter(self)
	local id = ns:Ranked(flyout.slot.id)[self.rank]
	if id then
		ns:ShowItemTooltip(self, id)
		GameTooltip:AddLine("Click: show this one  Right-click: remove", 0.6, 0.6, 0.6)
		GameTooltip:AddLine("Drag: reorder", 0.6, 0.6, 0.6)
	else
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.rank == 1 and "Choose item" or "Add alternative")
		GameTooltip:AddLine("Click to search", 1, 1, 1)
	end
	GameTooltip:Show()
end

local function flyoutButton(rank)
	local b = flyout.buttons[rank]
	if b then return b end
	b = CreateFrame("ItemButton", nil, flyout)
	b:SetSize(SLOT_SIZE, SLOT_SIZE)
	b:SetPoint("LEFT", 8 + (rank - 1) * (SLOT_SIZE + 4), 0)
	b.rank = rank
	addCheck(b)
	b.number = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.number:SetPoint("TOPLEFT", 3, -2)
	b.number:SetText(rank)
	b.selected = b:CreateTexture(nil, "OVERLAY", nil, 6)
	b.selected:SetPoint("TOPLEFT", -3, 3)
	b.selected:SetPoint("BOTTOMRIGHT", 3, -3)
	b.selected:SetTexture("Interface\\Buttons\\CheckButtonHilight")
	b.selected:SetBlendMode("ADD")
	b.filling = b:CreateTexture(nil, "OVERLAY", nil, 6)
	b.filling:SetSize(SLOT_SIZE * 1.8, SLOT_SIZE * 1.8)
	b.filling:SetPoint("CENTER")
	b.filling:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
	b.filling:SetBlendMode("ADD")
	b.plus = b:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
	b.plus:SetPoint("CENTER")
	b.plus:SetText("+")
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	b:SetScript("OnClick", flyoutClick)
	b:SetScript("OnDragStart", flyoutDragStart)
	b:SetScript("OnDragStop", flyoutDragStop)
	b:SetScript("OnEnter", flyoutEnter)
	b:SetScript("OnLeave", hideTooltip)
	flyout.buttons[rank] = b
	return b
end

local function fillRank(slotID)
	local search = ns.search
	if not (search:IsShown() and search.mode == "items" and search.target == slotID) then return end
	if not search.alt then return 1 end
	local index = ns:FreeAlt(slotID, search.alt)
	return index and index + 1
end

function flyout:Refresh()
	local list, current = ns:Ranked(self.slot.id), ns:Selected(self.slot.id)
	local fill = fillRank(self.slot.id)
	for rank = 1, ns.MAX_ALTS + 1 do
		local b, id = flyoutButton(rank), list[rank]
		b:SetItem(id)
		b.selected:SetShown(id ~= nil and id == current)
		b.plus:SetShown(not id)
		b.filling:SetShown(rank == fill)
		markOwned(b.check, id and ns:Owned(id))
	end
	self:SetSize(16 + (ns.MAX_ALTS + 1) * (SLOT_SIZE + 4) - 4, SLOT_SIZE + 16)
end

function flyout:Open(slotButton)
	if self:IsShown() and self.slot == slotButton.slot then return self:Hide() end
	self.slot = slotButton.slot
	self:ClearAllPoints()
	if self.slot.side == "left" then
		self:SetPoint("LEFT", slotButton, "RIGHT", 22, 0)
	elseif self.slot.side == "right" then
		self:SetPoint("RIGHT", slotButton, "LEFT", -22, 0)
	else
		self:SetPoint("BOTTOM", slotButton, "TOP", 0, 16)
	end
	self:Show()
	self:Refresh()
end

local function equippedFor(slotID)
	if ns:Active(slotID) or (slotID == 17 and ns:TwoHanded()) then return nil end
	return GetInventoryItemID("player", slotID)
end

local function slotClick(self, mouse)
	local id, equipped = ns:Active(self.slot.id), equippedFor(self.slot.id)
	if (id or equipped) and IsModifiedClick() then
		HandleModifiedItemClick(ns.DB:GetLink(id or equipped))
	elseif mouse == "RightButton" then
		flyout:Hide()
		ns:SetItem(self.slot.id, nil)
	elseif id then
		flyout:Open(self)
	else
		flyout:Hide()
		ns.search:Open(self.slot.id)
	end
end

local function slotEnter(self)
	local id, equipped = ns:Active(self.slot.id), equippedFor(self.slot.id)
	if id then
		ns:ShowItemTooltip(self, id)
	elseif equipped then
		ns:ShowItemTooltip(self, equipped)
		GameTooltip:AddLine("Equipped, not in set. Click to search", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	else
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.slot.name)
		GameTooltip:AddLine("Click to search", 1, 1, 1)
		GameTooltip:Show()
	end
end

local ARROW_POINT = {
	left = { "LEFT", "RIGHT", 4, 0, 0 },
	right = { "RIGHT", "LEFT", -4, 0, math.pi },
	bottom = { "BOTTOM", "TOP", 0, 4, math.pi / 2 },
}

local function addArrow(b)
	local point = ARROW_POINT[b.slot.side]
	local arrow = CreateFrame("Button", nil, b)
	arrow:SetSize(20, 20)
	arrow:SetPoint(point[1], b, point[2], point[3], point[4])
	arrow:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
	arrow:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down")
	arrow:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	arrow:GetNormalTexture():SetRotation(point[5])
	arrow:GetPushedTexture():SetRotation(point[5])
	arrow:SetScript("OnClick", function() flyout:Open(b) end)
	arrow:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Alternatives")
		GameTooltip:AddLine(format("Up to %d alternative items for this slot", ns.MAX_ALTS), 1, 1, 1)
		GameTooltip:Show()
	end)
	arrow:SetScript("OnLeave", hideTooltip)
	b.arrow = arrow
end

local function enchantIcon(entry)
	if entry and entry.itemId then return C_Item.GetItemIconByID(entry.itemId) end
	return entry and entry.recipeId and C_Spell.GetSpellTexture(entry.recipeId) or "Interface\\Icons\\Trade_Engraving"
end

local function setEnchantShown(button, entry, applied)
	local planned = entry ~= nil
	local shade = planned and 1 or 0.45
	button.icon:SetTexture(enchantIcon(entry))
	for _, texture in ipairs({ button.icon, button.border, button.background }) do
		texture:SetDesaturated(not planned)
		texture:SetVertexColor(shade, shade, shade)
	end
	button.icon:SetDesaturated(not (planned and applied == entry.id))
	markOwned(button.check, planned and applied == entry.id)
	setProgress(button, planned and applied ~= nil and applied ~= entry.id)
end

local function enchantClick(self, mouse)
	if mouse == "RightButton" then
		ns:SetEnchant(self:GetParent().slot.id, nil)
	else
		ns.search:OpenEnchant(self:GetParent().slot.id)
	end
end

local function enchantEnter(self)
	local slotID = self:GetParent().slot.id
	local entry = ns:Enchant(slotID)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if entry then
		GameTooltip:SetText(ns.EnchantText(entry))
		ns:AddEnchantLines(entry, slotID)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Click: change  Right-click: clear", 0.6, 0.6, 0.6)
	else
		GameTooltip:SetText("Enchant")
		GameTooltip:AddLine("Click to search enchants", 1, 1, 1)
	end
	GameTooltip:Show()
end

local function addEnchant(b)
	if not ns.ENCHANT_SLOTS[b.slot.id] then return end
	local button = CreateFrame("Button", nil, b)
	button:SetSize(31, 31)
	button:SetScale(0.95)
	if b.slot.side == "bottom" then
		button:SetPoint("BOTTOM", b.arrow, "TOP", 0, 0)
	elseif b.slot.side == "right" then
		button:SetPoint("RIGHT", b.arrow, "LEFT", 0, 0)
	else
		button:SetPoint("LEFT", b.arrow, "RIGHT", 0, 0)
	end
	button.background = button:CreateTexture(nil, "BACKGROUND")
	button.background:SetSize(20, 20)
	button.background:SetPoint("TOPLEFT", 7, -5)
	button.background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetSize(17, 17)
	button.icon:SetPoint("TOPLEFT", 7, -6)
	button.icon:SetTexCoord(0.12, 0.88, 0.12, 0.88)
	local mask = button:CreateMaskTexture()
	mask:SetAllPoints(button.icon)
	mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	button.icon:AddMaskTexture(mask)
	button.border = button:CreateTexture(nil, "OVERLAY")
	button.border:SetSize(53, 53)
	button.border:SetPoint("TOPLEFT", 0, 0)
	button.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	button.check = button:CreateTexture(nil, "OVERLAY", nil, 7)
	button.check:SetSize(16, 16)
	button.check:SetPoint("TOPLEFT", 18, -15)
	button.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
	addProgress(button)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnClick", enchantClick)
	button:SetScript("OnEnter", enchantEnter)
	button:SetScript("OnLeave", hideTooltip)
	b.enchant = button
end

frame.slots = {}
local counts = { left = 0, right = 0, bottom = 0 }
for _, slot in ipairs(ns.SLOTS) do
	local b = CreateFrame("ItemButton", nil, frame)
	b:SetSize(SLOT_SIZE, SLOT_SIZE)
	b:SetFrameLevel(model:GetFrameLevel() + 2)
	b.slot = slot
	local row = counts[slot.side]
	counts[slot.side] = row + 1
	if slot.side == "left" then
		b:SetPoint("TOPLEFT", SIDE_X, TOP_Y - row * SLOT_STEP)
	elseif slot.side == "right" then
		b:SetPoint("TOPRIGHT", -SIDE_X, TOP_Y - row * SLOT_STEP)
	else
		b:SetPoint("BOTTOM", (row - 1) * SLOT_STEP, 48)
	end
	b.border = b:CreateTexture(nil, "BACKGROUND", nil, -8)
	b.border:SetPoint("CENTER")
	b.border:SetAtlas("UI-Character-Info-GearSlot", true)
	b.empty = b:CreateTexture(nil, "BACKGROUND")
	b.empty:SetAllPoints()
	b.empty:SetTexture(select(2, GetInventorySlotInfo(slot.key)))
	addCheck(b)
	b.crafted = b:CreateTexture(nil, "OVERLAY", nil, 7)
	b.crafted:SetSize(14, 14)
	b.crafted:SetPoint("TOPLEFT", -2, 2)
	b.crafted:SetTexture("Interface\\Icons\\Trade_BlackSmithing")
	addProgress(b)
	addArrow(b)
	addEnchant(b)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", slotClick)
	b:SetScript("OnEnter", slotEnter)
	b:SetScript("OnLeave", hideTooltip)
	frame.slots[#frame.slots + 1] = b
end

function frame:MarkEnchant()
	local search = ns.search
	for _, b in ipairs(self.slots) do
		if b.enchant then
			local open = search:IsShown() and search.mode == "enchant" and search.target == b.slot.id
			if open then b.enchant:LockHighlight() else b.enchant:UnlockHighlight() end
		end
	end
end

local HAND = { [16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT" }

function frame:Dress()
	model:Undress()
	for slotID, id in pairs(ns:Plan()) do
		model:TryOn("item:" .. id, HAND[slotID])
	end
end

function frame:Refresh()
	local owned, standIns, total = 0, 0, 0
	local enchanted, planned = 0, 0
	for _, b in ipairs(self.slots) do
		local id = ns:Active(b.slot.id)
		local equipped = not id and equippedFor(b.slot.id) or nil
		local coverage = id and ns:Coverage(b.slot.id)
		b:SetItem(id or equipped)
		b.empty:SetShown(not (id or equipped))
		b.icon:SetAlpha(equipped and 0.6 or 1)
		b.IconBorder:SetAlpha(equipped and 0.6 or 1)
		markOwned(b.check, id and ns:Owned(id))
		setProgress(b, id and not ns:Owned(id) and otherOwned(b.slot.id, id))
		b.icon:SetDesaturated(id ~= nil and not ns:Owned(id))
		b.crafted:SetShown(id ~= nil and ns:Recipe(id) ~= nil)
		if b.enchant then
			local entry = ns:Enchant(b.slot.id)
			b.enchant:SetShown(ns:EnchantSlots(b.slot.id) ~= nil)
			local applied = ns:AppliedEnchant(b.slot.id)
			setEnchantShown(b.enchant, entry, applied)
			if entry and ns:EnchantSlots(b.slot.id) then
				planned = planned + 1
				if applied == entry.id then enchanted = enchanted + 1 end
			end
		end
		if id then
			total = total + 1
			if coverage == "goal" then owned = owned + 1 end
			if coverage == "alt" then standIns = standIns + 1 end
		end
	end
	gearBar.tooltip = standIns > 0 and format("Owned %d / %d  (+%d alternative)", owned, total, standIns) or format("Owned %d / %d", owned, total)
	enchantBar.tooltip = format("Enchanted %d / %d", enchanted, planned)
	fillBar(gearBar, owned, total)
	fillBar(enchantBar, enchanted, planned)
	if flyout:IsShown() then flyout:Refresh() end
	dropdown:GenerateMenu()
	self:Dress()
end

frame:SetScript("OnShow", function(self)
	self:SetPortraitToClassIcon(select(2, UnitClass("player")))
	for _, b in ipairs(self.slots) do
		if b.slot.relic then b.empty:SetTexture("Interface\\Paperdoll\\UI-PaperDoll-Slot-Relic") end
	end
	paintBackdrop()
	model:SetUnit("player")
	self:Refresh()
	C_Timer.After(0, function() self:Dress() end)
end)

frame:SetScript("OnHide", function()
	ns.search:Hide()
end)
