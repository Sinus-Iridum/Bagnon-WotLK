--[[
	forever.lua
		Bagnon Forever database management integrated into Bagnon's options.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon-Config')

if not BagnonDB or not BagnonDB.GetAllCharacters then
	return
end

local ForeverOptions = Bagnon.OptionsPanel:New(
	'BagnonOptions_Forever',
	'Bagnon',
	L.ItemDatabase,
	L.ItemDatabaseTitle
)
ForeverOptions:Hide()
Bagnon.ForeverOptions = ForeverOptions

local ROW_HEIGHT = 25
local NUM_ROWS = 6

local function createButton(parent, text, width)
	local button = CreateFrame('Button', nil, parent, 'UIPanelButtonTemplate')
	button:SetWidth(width or 120)
	button:SetHeight(22)
	button:SetText(text)
	return button
end

local function createBackdrop(parent, alpha)
	local frame = CreateFrame('Frame', nil, parent)
	frame:SetBackdrop{
		bgFile = [[Interface\ChatFrame\ChatFrameBackground]],
		edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 12,
		tile = true, tileSize = 16,
		insets = {left = 3, right = 3, top = 3, bottom = 3}
	}
	frame:SetBackdropColor(0, 0, 0, alpha or 0.42)
	frame:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.75)
	return frame
end

local function createConfirm(id, text, onAccept)
	if StaticPopupDialogs[id] then return end
	StaticPopupDialogs[id] = {
		text = text,
		button1 = YES,
		button2 = NO,
		timeout = 0,
		whileDead = 1,
		hideOnEscape = 1,
		preferredIndex = 3,
		OnAccept = onAccept,
	}
end

local function resetViewedCharacters()
	for _, frame in pairs(Bagnon.frames or {}) do
		Bagnon.FrameSettings:Get(frame:GetFrameID()):SetPlayerFilter(UnitName('player'))
	end
end

function ForeverOptions:Load()
	self:SetScript('OnShow', self.OnShow)
	self:AddWidgets()
end

function ForeverOptions:OnShow()
	self:RefreshList()
end

function ForeverOptions:AddWidgets()
	local description = self:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	description:SetPoint('TOPLEFT', self, 'TOPLEFT', 18, -58)
	description:SetPoint('RIGHT', self, 'RIGHT', -34, 0)
	description:SetJustifyH('LEFT')
	description:SetText(L.ItemDatabaseTitle)
	self.description = description

	local y = -82
	local _, _, _, tooltipsEnabled = GetAddOnInfo('Bagnon_Tooltips')
	if tooltipsEnabled then
		local tooltipToggle = Bagnon.OptionsCheckButton:New(L.EnableOwnershipTooltips, self)
		tooltipToggle:SetPoint('TOPLEFT', self, 'TOPLEFT', 14, y)
		tooltipToggle.OnEnableSetting = function(self, enable)
			Bagnon.Settings:SetOwnershipTooltipsEnabled(enable)
		end
		tooltipToggle.IsSettingEnabled = function(self)
			return Bagnon.Settings:OwnershipTooltipsEnabled()
		end
		self.tooltipToggle = tooltipToggle
		y = y - 34
	end

	local label = self:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
	label:SetPoint('TOPLEFT', self, 'TOPLEFT', 18, y)
	label:SetText(L.ForeverCharacters)
	self.label = label

	-- The list is deliberately self-contained: background, rows and scrollbar
	-- all live inside the same bounded rectangle so nothing can leak into the
	-- center/right side of the Interface Options panel.
	local listBG = createBackdrop(self, 0.44)
	listBG:SetPoint('TOPLEFT', label, 'BOTTOMLEFT', -4, -8)
	listBG:SetPoint('RIGHT', self, 'RIGHT', -26, 0)
	listBG:SetHeight(NUM_ROWS * ROW_HEIGHT + 18)
	self.listBG = listBG

	local innerBG = createBackdrop(listBG, 0.48)
	innerBG:SetPoint('TOPLEFT', listBG, 'TOPLEFT', 8, -8)
	innerBG:SetPoint('BOTTOMRIGHT', listBG, 'BOTTOMRIGHT', -28, 8)
	innerBG:SetBackdropBorderColor(0.32, 0.32, 0.32, 0.7)
	self.innerBG = innerBG

	local scroll = CreateFrame('ScrollFrame', 'BagnonForeverCharacterScroll', listBG, 'FauxScrollFrameTemplate')
	scroll:SetPoint('TOPLEFT', innerBG, 'TOPLEFT', 2, -2)
	scroll:SetPoint('BOTTOMRIGHT', innerBG, 'BOTTOMRIGHT', -2, 2)
	self.scroll = scroll

	local scrollBar = _G[scroll:GetName() .. 'ScrollBar']
	if scrollBar then
		scrollBar:ClearAllPoints()
		scrollBar:SetPoint('TOPRIGHT', listBG, 'TOPRIGHT', -8, -18)
		scrollBar:SetPoint('BOTTOMRIGHT', listBG, 'BOTTOMRIGHT', -8, 18)
		self.scrollBar = scrollBar
	end

	self.rows = {}
	for i = 1, NUM_ROWS do
		local row = CreateFrame('Frame', nil, innerBG)
		row:SetHeight(ROW_HEIGHT)
		row:SetPoint('TOPLEFT', innerBG, 'TOPLEFT', 4, -4 - (i - 1) * ROW_HEIGHT)
		row:SetPoint('RIGHT', innerBG, 'RIGHT', -4, 0)

		local stripe = row:CreateTexture(nil, 'BACKGROUND')
		stripe:SetAllPoints(row)
		if (i % 2) == 1 then
			stripe:SetTexture(1, 1, 1, 0.045)
		else
			stripe:SetTexture(0, 0, 0, 0)
		end
		row.stripe = stripe

		local text = row:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
		text:SetPoint('LEFT', row, 'LEFT', 8, 0)
		text:SetPoint('RIGHT', row, 'RIGHT', -94, 0)
		text:SetJustifyH('LEFT')
		text:SetWordWrap(false)
		text:SetTextColor(0.95, 0.95, 0.95)
		row.text = text

		local button = createButton(row, L.DeleteProfile, 76)
		button:SetPoint('RIGHT', row, 'RIGHT', -3, 0)
		button:SetScript('OnClick', function(self)
			local data = self:GetParent().data
			if data and not data.current then
				ForeverOptions.pendingDelete = data
				StaticPopup_Show('BAGNON_FOREVER_DELETE_CHARACTER', data.player, data.realm)
			end
		end)
		row.button = button
		self.rows[i] = row
	end

	scroll:SetScript('OnVerticalScroll', function(self, offset)
		FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, function()
			ForeverOptions:RefreshList()
		end)
	end)

	local actions = createBackdrop(self, 0.34)
	actions:SetPoint('TOPLEFT', listBG, 'BOTTOMLEFT', 0, -10)
	actions:SetPoint('TOPRIGHT', listBG, 'BOTTOMRIGHT', 0, -10)
	actions:SetHeight(48)
	self.actions = actions

	local purge = createButton(actions, L.PurgeBagData, 174)
	purge:SetPoint('LEFT', actions, 'LEFT', 10, 0)
	purge:SetScript('OnClick', function() StaticPopup_Show('BAGNON_FOREVER_PURGE_BAGS') end)
	self.purgeButton = purge

	local deleteAll = createButton(actions, L.DeleteAllForeverCharacters, 174)
	deleteAll:SetPoint('RIGHT', actions, 'RIGHT', -10, 0)
	deleteAll:SetScript('OnClick', function() StaticPopup_Show('BAGNON_FOREVER_DELETE_ALL') end)
	self.deleteAllButton = deleteAll

	local noteBG = createBackdrop(self, 0.32)
	noteBG:SetPoint('TOPLEFT', actions, 'BOTTOMLEFT', 0, -8)
	noteBG:SetPoint('TOPRIGHT', actions, 'BOTTOMRIGHT', 0, -8)
	noteBG:SetHeight(48)
	self.noteBG = noteBG

	local note = noteBG:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	note:SetPoint('TOPLEFT', noteBG, 'TOPLEFT', 10, -10)
	note:SetPoint('RIGHT', noteBG, 'RIGHT', -10, 0)
	note:SetJustifyH('LEFT')
	note:SetJustifyV('TOP')
	note:SetNonSpaceWrap(true)
	note:SetText(L.ForeverCurrentCharacterNote)
	self.note = note

	createConfirm('BAGNON_FOREVER_DELETE_CHARACTER', L.ConfirmDeleteForeverCharacter, function()
		local data = ForeverOptions.pendingDelete
		ForeverOptions.pendingDelete = nil
		if data then
			local ok, err = BagnonDB:RemovePlayer(data.player, data.realm)
			if not ok and err then Bagnon:Print(err) end
			resetViewedCharacters()
			ForeverOptions:RefreshList()
		end
	end)

	createConfirm('BAGNON_FOREVER_PURGE_BAGS', L.ConfirmPurgeBagData, function()
		BagnonDB:PurgeAllBagData()
		resetViewedCharacters()
		ForeverOptions:RefreshList()
	end)

	createConfirm('BAGNON_FOREVER_DELETE_ALL', L.ConfirmDeleteAllForeverCharacters, function()
		BagnonDB:RemoveAllCharacters()
		resetViewedCharacters()
		ForeverOptions:RefreshList()
	end)
end

function ForeverOptions:RefreshList()
	if not self.rows then return end
	local characters = BagnonDB:GetAllCharacters()
	FauxScrollFrame_Update(self.scroll, #characters, NUM_ROWS, ROW_HEIGHT)
	local offset = FauxScrollFrame_GetOffset(self.scroll)

	for i, row in ipairs(self.rows) do
		local data = characters[offset + i]
		row.data = data
		if data then
			local text = data.player .. ' - ' .. data.realm
			if data.current then
				row.text:SetText(text .. ' |cff66ff66' .. L.CurrentCharacter .. '|r')
				row.text:SetTextColor(0.85, 1, 0.85)
				row.button:Disable()
			else
				row.text:SetText(text)
				row.text:SetTextColor(0.95, 0.95, 0.95)
				row.button:Enable()
			end
			row:Show()
		else
			row:Hide()
		end
	end
end

ForeverOptions:Load()
