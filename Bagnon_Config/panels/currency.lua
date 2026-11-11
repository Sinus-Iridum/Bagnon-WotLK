--[[
	currency.lua
		Configure additional currency counters and optional LibDataBroker footer buttons.

		WotLK 3.3.5 Interface Options has a narrow effective content viewport once
		the Blizzard scrollbar and dropdown template margins are included. Keep this
		page intentionally conservative: one slot per row, fixed safe widths, and a
		single vertical scroll direction. No responsive/two-column layout math.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon-Config')

local PANEL_NAME = 'Currencies & Brokers'
local PANEL_SUBTITLE = L.CurrencyTitle or 'Configure extra currencies and LibDataBroker footer buttons for each Bagnon frame'

local CurrencyOptions = Bagnon.OptionsPanel:New(
	'BagnonOptions_Currency',
	'Bagnon',
	PANEL_NAME,
	PANEL_SUBTITLE
)
CurrencyOptions:Hide()
Bagnon.CurrencyOptions = CurrencyOptions

local MAX_SLOTS = 20
local CONTENT_WIDTH = 390
local PANEL_INSET = 8
local ROW_START = 86
local ROW_GAP = 32
local SECTION_HEIGHT = ROW_START + (MAX_SLOTS * ROW_GAP) + 14
local LABEL_WIDTH = 72
local DROPDOWN_WIDTH = 210
local DROPDOWN_X = 90

local function createBackdrop(parent, name)
	local frame = CreateFrame('Frame', name, parent)
	frame:SetBackdrop{
		bgFile = [[Interface\ChatFrame\ChatFrameBackground]],
		edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 12,
		tile = true, tileSize = 16,
		insets = {left = 3, right = 3, top = 3, bottom = 3}
	}
	frame:SetBackdropColor(0, 0, 0, 0.42)
	frame:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.75)
	return frame
end

local function createButton(parent, text, width)
	local button = CreateFrame('Button', nil, parent, 'UIPanelButtonTemplate')
	button:SetWidth(width or 120)
	button:SetHeight(22)
	button:SetText(text)
	return button
end

local function createWrappedText(parent, template)
	local text = parent:CreateFontString(nil, 'ARTWORK', template or 'GameFontHighlightSmall')
	text:SetJustifyH('LEFT')
	text:SetJustifyV('TOP')
	text:SetWordWrap(true)
	text:SetNonSpaceWrap(true)
	return text
end

local function refreshDropdown(dropdown)
	if dropdown then dropdown:Refresh() end
end

function CurrencyOptions:Load()
	self.frameID = 'inventory'
	self:SetScript('OnShow', self.OnShow)
	self:AddWidgets()
end

function CurrencyOptions:OnShow()
	self:UpdateWidgets()
end

function CurrencyOptions:GetFrameID()
	return self.frameID or 'inventory'
end

function CurrencyOptions:SetFrameID(frameID)
	self.frameID = frameID
	self:UpdateWidgets()
end

function CurrencyOptions:GetSettings()
	return Bagnon.FrameSettings:Get(self:GetFrameID())
end

function CurrencyOptions:GetBrokerNames()
	local names = {}
	local LDB = LibStub:GetLibrary('LibDataBroker-1.1', true)
	if LDB then
		for name in LDB:DataObjectIterator() do
			table.insert(names, name)
		end
	end
	table.sort(names, function(a, b) return string.lower(a) < string.lower(b) end)
	return names
end

function CurrencyOptions:AddWidgets()
	local scroll = CreateFrame('ScrollFrame', self:GetName() .. 'Scroll', self, 'UIPanelScrollFrameTemplate')
	scroll:SetPoint('TOPLEFT', self, 'TOPLEFT', 8, -82)
	scroll:SetPoint('BOTTOMRIGHT', self, 'BOTTOMRIGHT', -30, 10)
	self.scroll = scroll

	local content = CreateFrame('Frame', self:GetName() .. 'Content', scroll)
	content:SetWidth(CONTENT_WIDTH)
	scroll:SetScrollChild(content)
	self.content = content

	-- Frame selector --------------------------------------------------------
	local selectorPanel = createBackdrop(content, self:GetName() .. 'SelectorPanel')
	selectorPanel:SetPoint('TOPLEFT', content, 'TOPLEFT', PANEL_INSET, -6)
	selectorPanel:SetWidth(CONTENT_WIDTH - (PANEL_INSET * 2))
	selectorPanel:SetHeight(118)
	self.selectorPanel = selectorPanel

	local frameLabel = selectorPanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
	frameLabel:SetPoint('TOPLEFT', selectorPanel, 'TOPLEFT', 12, -12)
	frameLabel:SetText(L.Frame)

	local selector = Bagnon.OptionsDropdown:New('CurrencyFrame', selectorPanel, 220)
	selector.titleText:Hide()
	selector:SetPoint('TOPLEFT', selectorPanel, 'TOPLEFT', -2, -31)
	selector.Initialize = function(dropdown)
		dropdown:AddItem(L.Inventory, 'inventory')
		dropdown:AddItem(L.Bank, 'bank')
		dropdown:AddItem(L.KeyRing, 'keys')
		local name, _, _, enabled, loadable = GetAddOnInfo('Bagnon_GuildBank')
		if name and enabled and loadable ~= false then
			dropdown:AddItem(L.GuildBank, 'guildbank')
		end
	end
	selector.SetSavedValue = function(dropdown, value)
		if value == 'guildbank' and not IsAddOnLoaded('Bagnon_GuildBank') then
			LoadAddOn('Bagnon_GuildBank')
		end
		CurrencyOptions:SetFrameID(value)
	end
	selector.GetSavedValue = function()
		return CurrencyOptions:GetFrameID()
	end
	self.frameSelector = selector

	local footerHint = createWrappedText(selectorPanel)
	footerHint:SetPoint('TOPLEFT', selectorPanel, 'TOPLEFT', 12, -72)
	footerHint:SetPoint('RIGHT', selectorPanel, 'RIGHT', -12, 0)
	footerHint:SetHeight(34)
	footerHint:SetText('Choose which Bagnon frame these currency counters and broker buttons belong to.')
	self.footerHint = footerHint

	-- Currency section -----------------------------------------------------
	local currencyPanel = createBackdrop(content, self:GetName() .. 'CurrencyPanel')
	currencyPanel:SetPoint('TOPLEFT', selectorPanel, 'BOTTOMLEFT', 0, -12)
	currencyPanel:SetWidth(CONTENT_WIDTH - (PANEL_INSET * 2))
	currencyPanel:SetHeight(SECTION_HEIGHT)
	self.currencyPanel = currencyPanel

	local currencyTitle = currencyPanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
	currencyTitle:SetPoint('TOPLEFT', currencyPanel, 'TOPLEFT', 12, -12)
	currencyTitle:SetText('Additional currencies')

	local clearCurrencies = createButton(currencyPanel, L.ClearCurrencies, 126)
	clearCurrencies:SetPoint('TOPRIGHT', currencyPanel, 'TOPRIGHT', -12, -10)
	clearCurrencies:SetScript('OnClick', function()
		for index = 1, MAX_SLOTS do
			CurrencyOptions:GetSettings():SetCurrencyDisplayAt(index, nil)
		end
		CurrencyOptions:UpdateWidgets()
	end)
	self.clearCurrencies = clearCurrencies

	local currencyHelp = createWrappedText(currencyPanel)
	currencyHelp:SetPoint('TOPLEFT', currencyPanel, 'TOPLEFT', 12, -42)
	currencyHelp:SetPoint('RIGHT', currencyPanel, 'RIGHT', -12, 0)
	currencyHelp:SetHeight(34)
	currencyHelp:SetText('Choose up to 20 currencies for this frame. Counts update automatically. Footer space still depends on the Bagnon frame width.')
	self.currencyHelp = currencyHelp

	self.currencySlots = {}
	self.currencyLabels = {}
	for index = 1, MAX_SLOTS do
		local y = ROW_START + ((index - 1) * ROW_GAP)

		local label = currencyPanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
		label:SetWidth(LABEL_WIDTH)
		label:SetJustifyH('LEFT')
		label:SetJustifyV('MIDDLE')
		label:SetPoint('TOPLEFT', currencyPanel, 'TOPLEFT', 14, -y - 8)
		label:SetText(format(L.CurrencySlot, index))
		self.currencyLabels[index] = label

		local dropdown = Bagnon.OptionsDropdown:New('Currency' .. index, currencyPanel, DROPDOWN_WIDTH)
		dropdown.titleText:Hide()
		dropdown:SetPoint('TOPLEFT', currencyPanel, 'TOPLEFT', DROPDOWN_X, -y)
		dropdown.slotIndex = index
		dropdown.Initialize = function(dropdown)
			dropdown:AddItem(L.None, '')
			local selected = dropdown:GetSavedValue()
			local selectedFound = selected == ''

			-- Currency APIs differ on some 3.3.5 private-server cores. Never allow
			-- one malformed result to break the Interface Options page.
			local ok, currencies = pcall(Bagnon.CurrencyInfo.GetList, Bagnon.CurrencyInfo)
			if not ok or type(currencies) ~= 'table' then
				currencies = {}
			end

			for _, info in ipairs(currencies) do
				if type(info) == 'table' and info.key ~= nil then
					local name = tostring(info.name or info.key)
					dropdown:AddItem(name .. ' (' .. tostring(info.count or 0) .. ')', info.key)
					if selected == info.key then selectedFound = true end
				end
			end
			if not selectedFound and selected ~= '' then
				dropdown:AddItem('Unavailable: ' .. tostring(selected), selected)
			end
		end
		dropdown.SetSavedValue = function(dropdown, value)
			CurrencyOptions:GetSettings():SetCurrencyDisplayAt(dropdown.slotIndex, value ~= '' and value or nil)
		end
		dropdown.GetSavedValue = function(dropdown)
			return CurrencyOptions:GetSettings():GetCurrencyDisplayAt(dropdown.slotIndex) or ''
		end
		self.currencySlots[index] = dropdown
	end

	-- Broker section -------------------------------------------------------
	local brokerPanel = createBackdrop(content, self:GetName() .. 'BrokerPanel')
	brokerPanel:SetPoint('TOPLEFT', currencyPanel, 'BOTTOMLEFT', 0, -14)
	brokerPanel:SetWidth(CONTENT_WIDTH - (PANEL_INSET * 2))
	brokerPanel:SetHeight(SECTION_HEIGHT)
	self.brokerPanel = brokerPanel

	local brokerTitle = brokerPanel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
	brokerTitle:SetPoint('TOPLEFT', brokerPanel, 'TOPLEFT', 12, -12)
	brokerTitle:SetText(L.BrokerButtons)

	local clearBrokers = createButton(brokerPanel, L.ClearAllBrokers, 110)
	clearBrokers:SetPoint('TOPRIGHT', brokerPanel, 'TOPRIGHT', -12, -10)
	clearBrokers:SetScript('OnClick', function()
		for index = 1, MAX_SLOTS do
			CurrencyOptions:GetSettings():SetBrokerDisplayObjectAt(index, nil)
		end
		CurrencyOptions:UpdateWidgets()
	end)
	self.clearBrokers = clearBrokers

	local brokerHelp = createWrappedText(brokerPanel)
	brokerHelp:SetPoint('TOPLEFT', brokerPanel, 'TOPLEFT', 12, -42)
	brokerHelp:SetPoint('RIGHT', brokerPanel, 'RIGHT', -12, 0)
	brokerHelp:SetHeight(34)
	brokerHelp:SetText(L.BrokerButtonsHelp)
	self.brokerHelp = brokerHelp

	self.brokerSlots = {}
	self.brokerLabels = {}
	for index = 1, MAX_SLOTS do
		local y = ROW_START + ((index - 1) * ROW_GAP)

		local label = brokerPanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
		label:SetWidth(LABEL_WIDTH)
		label:SetJustifyH('LEFT')
		label:SetJustifyV('MIDDLE')
		label:SetPoint('TOPLEFT', brokerPanel, 'TOPLEFT', 14, -y - 8)
		label:SetText(format(L.BrokerSlot, index))
		self.brokerLabels[index] = label

		local dropdown = Bagnon.OptionsDropdown:New('Broker' .. index, brokerPanel, DROPDOWN_WIDTH)
		dropdown.titleText:Hide()
		dropdown:SetPoint('TOPLEFT', brokerPanel, 'TOPLEFT', DROPDOWN_X, -y)
		dropdown.slotIndex = index
		dropdown.Initialize = function(dropdown)
			dropdown:AddItem(L.None, '')
			local selected = dropdown:GetSavedValue()
			local selectedFound = selected == ''
			for _, name in ipairs(CurrencyOptions:GetBrokerNames()) do
				dropdown:AddItem(name, name)
				if selected == name then selectedFound = true end
			end
			if not selectedFound and selected ~= '' then
				dropdown:AddItem('Unavailable: ' .. selected, selected)
			end
		end
		dropdown.SetSavedValue = function(dropdown, value)
			CurrencyOptions:GetSettings():SetBrokerDisplayObjectAt(dropdown.slotIndex, value ~= '' and value or nil)
		end
		dropdown.GetSavedValue = function(dropdown)
			return CurrencyOptions:GetSettings():GetBrokerDisplayObjectAt(dropdown.slotIndex) or ''
		end
		self.brokerSlots[index] = dropdown
	end

	local totalHeight = 6 + 118 + 12 + SECTION_HEIGHT + 14 + SECTION_HEIGHT + 12
	content:SetHeight(totalHeight)
end

function CurrencyOptions:UpdateWidgets()
	if not self:IsVisible() then return end
	refreshDropdown(self.frameSelector)
	for _, dropdown in ipairs(self.currencySlots or {}) do
		refreshDropdown(dropdown)
	end
	for _, dropdown in ipairs(self.brokerSlots or {}) do
		refreshDropdown(dropdown)
	end
end

-- Register the panel with Blizzard Interface Options.
CurrencyOptions:Load()
