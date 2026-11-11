--[[
	bagOrder.lua
		Controls the visual order of the bag buttons in Bagnon's separate bag strip.
		This order is deliberately independent from the real container order used
		by the item grid, sorting, loot placement, and WoW's bag APIs.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon-Config')

local BagOrderOptions = Bagnon.OptionsPanel:New(
	'BagnonOptions_BagOrder',
	'Bagnon',
	'Bag Icon Order',
	'Reorder only the small bag icons shown by Bagnon. Item-slot layout is configured separately.'
)
BagOrderOptions:Hide()
Bagnon.BagOrderOptions = BagOrderOptions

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
	button:SetWidth(width or 44)
	button:SetHeight(20)
	button:SetText(text)
	return button
end

local function getBagLabel(slot)
	if slot == BACKPACK_CONTAINER then
		return BACKPACK_TOOLTIP or 'Backpack'
	elseif slot == KEYRING_CONTAINER then
		return KEYRING or 'Keyring'
	elseif slot == BANK_CONTAINER then
		return BANK or 'Bank'
	elseif slot >= 1 and slot <= NUM_BAG_SLOTS then
		return format('Bag %d', slot)
	elseif slot > NUM_BAG_SLOTS and slot <= (NUM_BAG_SLOTS + NUM_BANKBAGSLOTS) then
		return format('Bank Bag %d', slot - NUM_BAG_SLOTS)
	end
	return format('Bag Slot %d', slot)
end

local function getAvailableOrder(settings)
	local order = {}
	for _, slot in settings:GetBagSlots() do
		table.insert(order, slot)
	end
	return order
end

function BagOrderOptions:Load()
	self.frameID = 'inventory'
	self:SetScript('OnShow', self.OnShow)
	self:AddWidgets()
end

function BagOrderOptions:OnShow()
	self:UpdateWidgets()
end

function BagOrderOptions:GetFrameID()
	return self.frameID or 'inventory'
end

function BagOrderOptions:SetFrameID(frameID)
	if frameID ~= 'inventory' and frameID ~= 'bank' then
		frameID = 'inventory'
	end
	self.frameID = frameID
	self:UpdateWidgets()
end

function BagOrderOptions:GetSettings()
	return Bagnon.FrameSettings:Get(self:GetFrameID())
end

function BagOrderOptions:AddWidgets()
	local scroll = CreateFrame('ScrollFrame', self:GetName() .. 'Scroll', self, 'UIPanelScrollFrameTemplate')
	scroll:SetPoint('TOPLEFT', self, 'TOPLEFT', 4, -62)
	scroll:SetPoint('BOTTOMRIGHT', self, 'BOTTOMRIGHT', -28, 12)
	self.scroll = scroll

	local content = CreateFrame('Frame', self:GetName() .. 'Content', scroll)
	content:SetWidth(382)
	content:SetHeight(390)
	scroll:SetScrollChild(content)
	self.content = content

	local selectorPanel = createBackdrop(content, self:GetName() .. 'SelectorPanel')
	selectorPanel:SetPoint('TOPLEFT', content, 'TOPLEFT', 4, -4)
	selectorPanel:SetPoint('TOPRIGHT', content, 'TOPRIGHT', -4, -4)
	selectorPanel:SetHeight(68)

	local frameLabel = selectorPanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
	frameLabel:SetPoint('TOPLEFT', selectorPanel, 'TOPLEFT', 12, -12)
	frameLabel:SetText(L.Frame or 'Frame')

	local selector = Bagnon.OptionsDropdown:New('BagOrderFrame', selectorPanel, 180)
	selector.titleText:Hide()
	selector:SetPoint('TOPLEFT', selectorPanel, 'TOPLEFT', -2, -30)
	selector.Initialize = function(dropdown)
		dropdown:AddItem(L.Inventory or 'Inventory', 'inventory')
		dropdown:AddItem(L.Bank or 'Bank', 'bank')
	end
	selector.SetSavedValue = function(dropdown, value)
		BagOrderOptions:SetFrameID(value)
	end
	selector.GetSavedValue = function()
		return BagOrderOptions:GetFrameID()
	end
	self.frameSelector = selector

	local selectorHint = selectorPanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	selectorHint:SetPoint('TOPLEFT', selectorPanel, 'TOPLEFT', 202, -18)
	selectorHint:SetPoint('RIGHT', selectorPanel, 'RIGHT', -12, 0)
	selectorHint:SetJustifyH('LEFT')
	selectorHint:SetJustifyV('TOP')
	selectorHint:SetNonSpaceWrap(true)
	selectorHint:SetText('Choose the Inventory or Bank bag strip to customize.')

	local orderPanel = createBackdrop(content, self:GetName() .. 'OrderPanel')
	orderPanel:SetPoint('TOPLEFT', selectorPanel, 'BOTTOMLEFT', 0, -12)
	orderPanel:SetPoint('TOPRIGHT', selectorPanel, 'BOTTOMRIGHT', 0, -12)
	orderPanel:SetHeight(294)
	self.orderPanel = orderPanel

	local orderTitle = orderPanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
	orderTitle:SetPoint('TOPLEFT', orderPanel, 'TOPLEFT', 12, -12)
	orderTitle:SetText('Bag icon order')

	local reset = createButton(orderPanel, 'Reset to game order', 132)
	reset:SetPoint('TOPRIGHT', orderPanel, 'TOPRIGHT', -12, -9)
	reset:SetScript('OnClick', function()
		BagOrderOptions:GetSettings():SetBagFrameOrder(getAvailableOrder(BagOrderOptions:GetSettings()))
		BagOrderOptions:UpdateWidgets()
	end)
	self.resetButton = reset

	local help = orderPanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	help:SetPoint('TOPLEFT', orderPanel, 'TOPLEFT', 12, -38)
	help:SetPoint('RIGHT', orderPanel, 'RIGHT', -12, 0)
	help:SetHeight(30)
	help:SetJustifyH('LEFT')
	help:SetJustifyV('TOP')
	help:SetNonSpaceWrap(true)
	help:SetText('Use Up and Down to change only the small bag icons. The item grid and virtual slot layout are configured separately; real WoW bag slots never move.')
	self.helpText = help

	self.rows = {}
end

function BagOrderOptions:UpdateWidgets()
	if not self:IsVisible() then return end

	if self.frameSelector then
		self.frameSelector:Refresh()
	end

	for _, row in ipairs(self.rows or {}) do
		row:Hide()
		row:SetParent(nil)
	end
	self.rows = {}

	local settings = self:GetSettings()
	local order = settings:GetBagFrameOrder()
	local count = #order

	for index, slot in ipairs(order) do
		local row = CreateFrame('Frame', nil, self.orderPanel)
		row:SetHeight(25)
		row:SetPoint('TOPLEFT', self.orderPanel, 'TOPLEFT', 10, -68 - ((index - 1) * 26))
		row:SetPoint('TOPRIGHT', self.orderPanel, 'TOPRIGHT', -10, -68 - ((index - 1) * 26))

		local label = row:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
		label:SetPoint('LEFT', row, 'LEFT', 6, 0)
		label:SetPoint('RIGHT', row, 'RIGHT', -104, 0)
		label:SetJustifyH('LEFT')
		label:SetText(format('%d. %s', index, getBagLabel(slot)))

		local up = createButton(row, 'Up', 40)
		up:SetPoint('RIGHT', row, 'RIGHT', -52, 0)
		if index == 1 then
			up:Disable()
		else
			up:SetScript('OnClick', function()
				local nextOrder = settings:GetBagFrameOrder()
				local moved = table.remove(nextOrder, index)
				table.insert(nextOrder, index - 1, moved)
				settings:SetBagFrameOrder(nextOrder)
				BagOrderOptions:UpdateWidgets()
			end)
		end

		local down = createButton(row, 'Down', 48)
		down:SetPoint('RIGHT', row, 'RIGHT', 0, 0)
		if index == count then
			down:Disable()
		else
			down:SetScript('OnClick', function()
				local nextOrder = settings:GetBagFrameOrder()
				local moved = table.remove(nextOrder, index)
				table.insert(nextOrder, index + 1, moved)
				settings:SetBagFrameOrder(nextOrder)
				BagOrderOptions:UpdateWidgets()
			end)
		end

		table.insert(self.rows, row)
	end

	if count < 2 then
		self.resetButton:Disable()
	else
		self.resetButton:Enable()
	end
end

BagOrderOptions:Load()
