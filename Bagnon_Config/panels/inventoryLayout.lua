--[[
	inventoryLayout.lua
		Presentation-only item slot mapping. Physical WoW bag/slot identities are
		never changed; this panel only controls where their Bagnon buttons appear.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon-Config')

local InventoryLayoutOptions = Bagnon.OptionsPanel:New(
	'BagnonOptions_InventoryLayout',
	'Bagnon',
	'Inventory Layout',
	'Map physical WoW inventory slots to Bagnon visual positions without moving any items.'
)
InventoryLayoutOptions:Hide()
Bagnon.InventoryLayoutOptions = InventoryLayoutOptions

local CONTENT_WIDTH = 360
local ROW_HEIGHT = 22

local function createBackdrop(parent, name)
	local frame = CreateFrame('Frame', name, parent)
	frame:SetBackdrop{
		bgFile = [[Interface\ChatFrame\ChatFrameBackground]],
		edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 12,
		tile = true,
		tileSize = 16,
		insets = {left = 3, right = 3, top = 3, bottom = 3}
	}
	frame:SetBackdropColor(0, 0, 0, 0.42)
	frame:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.75)
	return frame
end

local function createButton(parent, text, width)
	local button = CreateFrame('Button', nil, parent, 'UIPanelButtonTemplate')
	button:SetWidth(width or 90)
	button:SetHeight(21)
	button:SetText(text)
	return button
end

local function makeSlotKey(bag, slot)
	return tostring(bag) .. ':' .. tostring(slot)
end

local function parseSlotKey(key)
	local bag, slot = tostring(key or ''):match('^(-?%d+):(%d+)$')
	return tonumber(bag), tonumber(slot)
end

local function getBagLabel(bag)
	if bag == BACKPACK_CONTAINER then
		return BACKPACK_TOOLTIP or 'Backpack'
	elseif bag == KEYRING_CONTAINER then
		return KEYRING or 'Keyring'
	elseif bag == BANK_CONTAINER then
		return BANK or 'Bank'
	elseif bag >= 1 and bag <= NUM_BAG_SLOTS then
		return format('Bag %d', bag)
	elseif bag > NUM_BAG_SLOTS and bag <= (NUM_BAG_SLOTS + NUM_BANKBAGSLOTS) then
		return format('Bank Bag %d', bag - NUM_BAG_SLOTS)
	end
	return format('Bag %d', bag or 0)
end

local function getSlotLabel(key)
	local bag, slot = parseSlotKey(key)
	if not bag or not slot then return tostring(key) end
	return format('%s / Slot %d', getBagLabel(bag), slot)
end

function InventoryLayoutOptions:Load()
	self.frameID = 'inventory'
	self.selectedIndex = 1
	self:SetScript('OnShow', self.OnShow)
	self:AddWidgets()
end

function InventoryLayoutOptions:OnShow()
	self:UpdateWidgets()
end

function InventoryLayoutOptions:GetFrameID()
	return self.frameID or 'inventory'
end

function InventoryLayoutOptions:SetFrameID(frameID)
	if frameID ~= 'inventory' and frameID ~= 'bank' then
		frameID = 'inventory'
	end
	self.frameID = frameID
	self.selectedIndex = 1
	self:UpdateWidgets()
end

function InventoryLayoutOptions:GetSettings()
	return Bagnon.FrameSettings:Get(self:GetFrameID())
end

function InventoryLayoutOptions:GetPhysicalOrder()
	local result = {}
	local settings = self:GetSettings()
	local player = UnitName('player')

	for _, bag in settings:GetVisibleBagSlots() do
		local size = Bagnon.BagSlotInfo:GetSize(player, bag) or 0
		for slot = 1, size do
			table.insert(result, makeSlotKey(bag, slot))
		end
	end
	return result
end

function InventoryLayoutOptions:GetMergedCustomOrder()
	local physical = self:GetPhysicalOrder()
	local available, seen, result = {}, {}, {}
	for _, key in ipairs(physical) do available[key] = true end

	for _, key in ipairs(self:GetSettings():GetCustomItemSlotOrder()) do
		if available[key] and not seen[key] then
			table.insert(result, key)
			seen[key] = true
		end
	end
	for _, key in ipairs(physical) do
		if not seen[key] then
			table.insert(result, key)
			seen[key] = true
		end
	end
	return result
end

function InventoryLayoutOptions:SetCustomOrder(order)
	self:GetSettings():SetCustomItemSlotOrder(order)
	self:GetSettings():SetItemLayoutMode('custom')
	self.selectedIndex = math.max(1, math.min(self.selectedIndex or 1, #order))
	self:UpdateWidgets()
end

function InventoryLayoutOptions:MoveSelected(destination)
	local order = self:GetMergedCustomOrder()
	local count = #order
	if count < 1 then return end

	local index = math.max(1, math.min(self.selectedIndex or 1, count))
	local newIndex = index
	if type(destination) == 'number' then
		newIndex = math.max(1, math.min(count, math.floor(destination)))
	elseif destination == 'top' then
		newIndex = 1
	elseif destination == 'up' then
		newIndex = math.max(1, index - 1)
	elseif destination == 'down' then
		newIndex = math.min(count, index + 1)
	elseif destination == 'bottom' then
		newIndex = count
	end

	if newIndex ~= index then
		local moved = table.remove(order, index)
		table.insert(order, newIndex, moved)
		self.selectedIndex = newIndex
		self:SetCustomOrder(order)
	else
		self:UpdateRows()
	end
end

function InventoryLayoutOptions:UseNaturalCustomPreset()
	local order = self:GetPhysicalOrder()
	self.selectedIndex = 1
	self:SetCustomOrder(order)
end

function InventoryLayoutOptions:UseReverseCustomPreset()
	local physical = self:GetPhysicalOrder()
	local order = {}
	for i = #physical, 1, -1 do
		table.insert(order, physical[i])
	end
	self.selectedIndex = 1
	self:SetCustomOrder(order)
end

function InventoryLayoutOptions:AddWidgets()
	local scroll = CreateFrame('ScrollFrame', self:GetName() .. 'Scroll', self, 'UIPanelScrollFrameTemplate')
	scroll:SetPoint('TOPLEFT', self, 'TOPLEFT', 4, -62)
	scroll:SetPoint('BOTTOMRIGHT', self, 'BOTTOMRIGHT', -28, 12)
	self.scroll = scroll

	local content = CreateFrame('Frame', self:GetName() .. 'Content', scroll)
	content:SetWidth(CONTENT_WIDTH)
	content:SetHeight(700)
	scroll:SetScrollChild(content)
	self.content = content

	local framePanel = createBackdrop(content, self:GetName() .. 'FramePanel')
	framePanel:SetPoint('TOPLEFT', content, 'TOPLEFT', 4, -4)
	framePanel:SetPoint('TOPRIGHT', content, 'TOPRIGHT', -4, -4)
	framePanel:SetHeight(72)

	local frameTitle = framePanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
	frameTitle:SetPoint('TOPLEFT', framePanel, 'TOPLEFT', 12, -12)
	frameTitle:SetText(L.Frame or 'Frame')

	local selector = Bagnon.OptionsDropdown:New('InventoryLayoutFrame', framePanel, 150)
	selector.titleText:Hide()
	selector:SetPoint('TOPLEFT', framePanel, 'TOPLEFT', -2, -31)
	selector.Initialize = function(dropdown)
		dropdown:AddItem(L.Inventory or 'Inventory', 'inventory')
		dropdown:AddItem(L.Bank or 'Bank', 'bank')
	end
	selector.SetSavedValue = function(dropdown, value)
		InventoryLayoutOptions:SetFrameID(value)
	end
	selector.GetSavedValue = function()
		return InventoryLayoutOptions:GetFrameID()
	end
	self.frameSelector = selector

	local frameHint = framePanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	frameHint:SetPoint('TOPLEFT', framePanel, 'TOPLEFT', 185, -18)
	frameHint:SetPoint('RIGHT', framePanel, 'RIGHT', -12, 0)
	frameHint:SetHeight(38)
	frameHint:SetJustifyH('LEFT')
	frameHint:SetJustifyV('TOP')
	frameHint:SetNonSpaceWrap(true)
	frameHint:SetText('Inventory and Bank keep independent visual slot maps.')

	local modePanel = createBackdrop(content, self:GetName() .. 'ModePanel')
	modePanel:SetPoint('TOPLEFT', framePanel, 'BOTTOMLEFT', 0, -10)
	modePanel:SetPoint('TOPRIGHT', framePanel, 'BOTTOMRIGHT', 0, -10)
	modePanel:SetHeight(180)
	self.modePanel = modePanel

	local modeTitle = modePanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
	modeTitle:SetPoint('TOPLEFT', modePanel, 'TOPLEFT', 12, -12)
	modeTitle:SetText('Virtual item layout')

	local mode = Bagnon.OptionsDropdown:New('ItemLayoutMode', modePanel, 180)
	mode.titleText:SetText('Layout mode')
	mode:SetPoint('TOPLEFT', modePanel, 'TOPLEFT', -2, -48)
	mode.Initialize = function(dropdown)
		dropdown:AddItem('Natural', 'natural')
		dropdown:AddItem('Reverse bag order (legacy)', 'bagreverse')
		dropdown:AddItem('Reverse all visual slots', 'reverse')
		dropdown:AddItem('Custom', 'custom')
	end
	mode.SetSavedValue = function(dropdown, value)
		InventoryLayoutOptions:GetSettings():SetItemLayoutMode(value)
		InventoryLayoutOptions:UpdateWidgets()
	end
	mode.GetSavedValue = function()
		return InventoryLayoutOptions:GetSettings():GetItemLayoutMode()
	end
	self.modeDropdown = mode

	local modeHelp = modePanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	modeHelp:SetPoint('TOPLEFT', modePanel, 'TOPLEFT', 12, -88)
	modeHelp:SetPoint('RIGHT', modePanel, 'RIGHT', -12, 0)
	modeHelp:SetHeight(42)
	modeHelp:SetJustifyH('LEFT')
	modeHelp:SetJustifyV('TOP')
	modeHelp:SetNonSpaceWrap(true)
	self.modeHelp = modeHelp

	local presetLabel = modePanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
	presetLabel:SetPoint('BOTTOMLEFT', modePanel, 'BOTTOMLEFT', 12, 38)
	presetLabel:SetText('Incoming-item visual preset')

	local topPreset = createButton(modePanel, 'Top first', 88)
	topPreset:SetPoint('BOTTOMLEFT', modePanel, 'BOTTOMLEFT', 12, 10)
	topPreset:SetScript('OnClick', function()
		InventoryLayoutOptions:GetSettings():SetItemLayoutMode('natural')
		InventoryLayoutOptions:UpdateWidgets()
	end)
	self.topPreset = topPreset

	local bottomPreset = createButton(modePanel, 'Bottom first', 96)
	bottomPreset:SetPoint('LEFT', topPreset, 'RIGHT', 8, 0)
	bottomPreset:SetScript('OnClick', function()
		InventoryLayoutOptions:GetSettings():SetItemLayoutMode('reverse')
		InventoryLayoutOptions:UpdateWidgets()
	end)
	self.bottomPreset = bottomPreset

	local fixedHint = modePanel:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
	fixedHint:SetPoint('LEFT', bottomPreset, 'RIGHT', 10, 0)
	fixedHint:SetPoint('RIGHT', modePanel, 'RIGHT', -10, 0)
	fixedHint:SetJustifyH('LEFT')
	fixedHint:SetText('Top/Bottom presets use full virtual mapping; no live item shuffling.')

	local customPanel = createBackdrop(content, self:GetName() .. 'CustomPanel')
	customPanel:SetPoint('TOPLEFT', modePanel, 'BOTTOMLEFT', 0, -10)
	customPanel:SetPoint('TOPRIGHT', modePanel, 'BOTTOMRIGHT', 0, -10)
	self.customPanel = customPanel

	local customTitle = customPanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
	customTitle:SetPoint('TOPLEFT', customPanel, 'TOPLEFT', 12, -12)
	customTitle:SetText('Custom visual slot map')

	local customHelp = customPanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	customHelp:SetPoint('TOPLEFT', customPanel, 'TOPLEFT', 12, -34)
	customHelp:SetPoint('RIGHT', customPanel, 'RIGHT', -12, 0)
	customHelp:SetHeight(44)
	customHelp:SetJustifyH('LEFT')
	customHelp:SetJustifyV('TOP')
	customHelp:SetNonSpaceWrap(true)
	customHelp:SetText('Each row is a visual position pointing at a real WoW bag slot. Select a row, then move it. Clicking a custom control automatically enables Custom mode.')

	local naturalCustom = createButton(customPanel, 'Natural preset', 100)
	naturalCustom:SetPoint('TOPLEFT', customPanel, 'TOPLEFT', 12, -82)
	naturalCustom:SetScript('OnClick', function() InventoryLayoutOptions:UseNaturalCustomPreset() end)

	local reverseCustom = createButton(customPanel, 'Reverse preset', 100)
	reverseCustom:SetPoint('LEFT', naturalCustom, 'RIGHT', 6, 0)
	reverseCustom:SetScript('OnClick', function() InventoryLayoutOptions:UseReverseCustomPreset() end)

	local clearCustom = createButton(customPanel, 'Reset custom', 90)
	clearCustom:SetPoint('LEFT', reverseCustom, 'RIGHT', 6, 0)
	clearCustom:SetScript('OnClick', function()
		InventoryLayoutOptions:GetSettings():ClearCustomItemSlotOrder()
		InventoryLayoutOptions:GetSettings():SetItemLayoutMode('natural')
		InventoryLayoutOptions.selectedIndex = 1
		InventoryLayoutOptions:UpdateWidgets()
	end)

	local selectedLabel = customPanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
	selectedLabel:SetPoint('TOPLEFT', customPanel, 'TOPLEFT', 12, -116)
	selectedLabel:SetText('Move selected slot')

	local toTop = createButton(customPanel, 'Top', 50)
	toTop:SetPoint('TOPLEFT', customPanel, 'TOPLEFT', 12, -134)
	toTop:SetScript('OnClick', function() InventoryLayoutOptions:MoveSelected('top') end)
	local up = createButton(customPanel, 'Up', 50)
	up:SetPoint('LEFT', toTop, 'RIGHT', 6, 0)
	up:SetScript('OnClick', function() InventoryLayoutOptions:MoveSelected('up') end)
	local down = createButton(customPanel, 'Down', 58)
	down:SetPoint('LEFT', up, 'RIGHT', 6, 0)
	down:SetScript('OnClick', function() InventoryLayoutOptions:MoveSelected('down') end)
	local toBottom = createButton(customPanel, 'Bottom', 70)
	toBottom:SetPoint('LEFT', down, 'RIGHT', 6, 0)
	toBottom:SetScript('OnClick', function() InventoryLayoutOptions:MoveSelected('bottom') end)
	self.moveButtons = {toTop, up, down, toBottom}

	local positionLabel = customPanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
	positionLabel:SetPoint('TOPLEFT', customPanel, 'TOPLEFT', 12, -166)
	positionLabel:SetText('Move selected directly to visual position')

	local positionBox = CreateFrame('EditBox', self:GetName() .. 'PositionBox', customPanel, 'InputBoxTemplate')
	positionBox:SetWidth(48)
	positionBox:SetHeight(20)
	positionBox:SetPoint('TOPLEFT', customPanel, 'TOPLEFT', 230, -161)
	positionBox:SetAutoFocus(false)
	positionBox:SetNumeric(true)
	positionBox:SetMaxLetters(3)
	self.positionBox = positionBox

	local positionGo = createButton(customPanel, 'Move', 52)
	positionGo:SetPoint('LEFT', positionBox, 'RIGHT', 6, 0)
	positionGo:SetScript('OnClick', function()
		local target = tonumber(InventoryLayoutOptions.positionBox:GetText())
		if target then
			InventoryLayoutOptions:MoveSelected(target)
			InventoryLayoutOptions.positionBox:SetText('')
		end
	end)
	positionBox:SetScript('OnEnterPressed', function(self)
		local target = tonumber(self:GetText())
		self:ClearFocus()
		if target then
			InventoryLayoutOptions:MoveSelected(target)
			self:SetText('')
		end
	end)
	self.positionGo = positionGo

	local listTitle = customPanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
	listTitle:SetPoint('TOPLEFT', customPanel, 'TOPLEFT', 12, -200)
	listTitle:SetText('Visual position  ->  physical WoW slot')
	self.listTitle = listTitle
	self.rows = {}
end

function InventoryLayoutOptions:UpdateModeHelp()
	local mode = self:GetSettings():GetItemLayoutMode()
	if mode == 'bagreverse' then
		self.modeHelp:SetText('Reverse bag order reproduces Bagnon\'s historical reverse-slot option: bag groups are shown in reverse order, while slots inside each bag keep their normal order. Existing old profiles migrate here automatically.')
	elseif mode == 'reverse' then
		self.modeHelp:SetText('Reverse all visual slots maps the complete physical slot sequence backwards. This is the new full virtual reversal; it can make familiar items appear in very different visual positions. Bag-break rows are ignored in this mode.')
	elseif mode == 'custom' then
		self.modeHelp:SetText('Custom uses the saved visual-position map below. Physical bag IDs and slot IDs stay untouched, so clicks, tooltips, Organizer, and Blizzard storage still target the real slot. Bag-break rows are ignored in this mode.')
	else
		self.modeHelp:SetText('Natural preserves Bagnon/Blizzard physical slot order. On a fresh/normal fill sequence, the slots WoW fills first are presented at the visual top/left.')
	end
end

function InventoryLayoutOptions:ClearRows()
	for _, row in ipairs(self.rows or {}) do
		row:Hide()
		row:SetParent(nil)
	end
	self.rows = {}
end

function InventoryLayoutOptions:UpdateRows()
	if not self.customPanel then return end
	self:ClearRows()

	local order = self:GetMergedCustomOrder()
	local count = #order
	self.selectedIndex = math.max(1, math.min(self.selectedIndex or 1, math.max(1, count)))

	if count == 0 then
		local row = CreateFrame('Frame', nil, self.customPanel)
		row:SetHeight(42)
		row:SetPoint('TOPLEFT', self.customPanel, 'TOPLEFT', 12, -222)
		row:SetPoint('TOPRIGHT', self.customPanel, 'TOPRIGHT', -12, -222)
		local text = row:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
		text:SetAllPoints(row)
		text:SetJustifyH('LEFT')
		text:SetJustifyV('TOP')
		text:SetNonSpaceWrap(true)
		text:SetText(self:GetFrameID() == 'bank' and 'No bank slots are currently available to map. Open the bank once so Bagnon can read/cache the physical bank containers.' or 'No physical inventory slots are currently available.')
		table.insert(self.rows, row)
	else
		for index, key in ipairs(order) do
			local row = CreateFrame('Button', nil, self.customPanel)
			row:SetHeight(ROW_HEIGHT)
			row:SetPoint('TOPLEFT', self.customPanel, 'TOPLEFT', 12, -222 - ((index - 1) * ROW_HEIGHT))
			row:SetPoint('TOPRIGHT', self.customPanel, 'TOPRIGHT', -12, -222 - ((index - 1) * ROW_HEIGHT))

			local bg = row:CreateTexture(nil, 'BACKGROUND')
			bg:SetAllPoints(row)
			if index % 2 == 0 then
				bg:SetTexture(1, 1, 1, 0.035)
			else
				bg:SetTexture(0, 0, 0, 0.08)
			end

			local highlight = row:CreateTexture(nil, 'HIGHLIGHT')
			highlight:SetTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]])
			highlight:SetBlendMode('ADD')
			highlight:SetAllPoints(row)

			local selected = row:CreateTexture(nil, 'ARTWORK')
			selected:SetTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]])
			selected:SetBlendMode('ADD')
			selected:SetAllPoints(row)
			if index == self.selectedIndex then selected:Show() else selected:Hide() end

			local number = row:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
			number:SetPoint('LEFT', row, 'LEFT', 6, 0)
			number:SetWidth(38)
			number:SetJustifyH('RIGHT')
			number:SetFormattedText('#%d', index)

			local arrow = row:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
			arrow:SetPoint('LEFT', number, 'RIGHT', 8, 0)
			arrow:SetText('->')

			local label = row:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
			label:SetPoint('LEFT', arrow, 'RIGHT', 8, 0)
			label:SetPoint('RIGHT', row, 'RIGHT', -6, 0)
			label:SetJustifyH('LEFT')
			label:SetText(getSlotLabel(key))

			row:SetScript('OnClick', function()
				InventoryLayoutOptions.selectedIndex = index
				InventoryLayoutOptions:UpdateRows()
			end)
			table.insert(self.rows, row)
		end
	end

	local panelHeight = 242 + math.max(1, count) * ROW_HEIGHT
	self.customPanel:SetHeight(panelHeight)
	self.content:SetHeight(72 + 10 + 180 + 10 + panelHeight + 12)

	for _, button in ipairs(self.moveButtons or {}) do
		if count > 0 then button:Enable() else button:Disable() end
	end
	if self.positionGo then
		if count > 0 then self.positionGo:Enable() else self.positionGo:Disable() end
	end
end

function InventoryLayoutOptions:UpdateWidgets()
	if not self:IsVisible() then return end
	if self.frameSelector then self.frameSelector:Refresh() end
	if self.modeDropdown then self.modeDropdown:Refresh() end
	self:UpdateModeHelp()
	self:UpdateRows()
end

InventoryLayoutOptions:Load()
