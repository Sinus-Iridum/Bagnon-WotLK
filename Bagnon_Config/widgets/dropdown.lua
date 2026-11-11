--[[
	dropdown.lua
		A Bagnon dropdown control with a bounded, scrollable selection menu.
		The stock WotLK dropdown menu can extend beyond the screen when a
		LibDataBroker provider list is large. This keeps the familiar control
		but uses a compact popup with one-line rows and a real scroll area.
--]]

local OptionsDropdown = Bagnon.Classy:New('Frame')
Bagnon.OptionsDropdown = OptionsDropdown

local MENU_NAME = 'BagnonOptionsDropdownMenu'
local ROW_HEIGHT = 20
local MAX_VISIBLE_ROWS = 10
local MAX_MENU_WIDTH = 440

local menu
local overlay
local scrollFrame
local contentFrame
local measureText

local function clamp(value, minimum, maximum)
	if value < minimum then return minimum end
	if value > maximum then return maximum end
	return value
end

local function ensureMenu()
	if menu then return end

	overlay = CreateFrame('Button', nil, UIParent)
	overlay:SetAllPoints(UIParent)
	overlay:SetFrameStrata('DIALOG')
	overlay:EnableMouse(true)
	overlay:SetScript('OnClick', function()
		if menu then menu:Hide() end
	end)
	overlay:Hide()

	menu = CreateFrame('Frame', MENU_NAME, UIParent)
	menu:SetFrameStrata('TOOLTIP')
	menu:SetToplevel(true)
	menu:EnableMouse(true)
	menu:EnableMouseWheel(true)
	menu:SetBackdrop{
		bgFile = [[Interface\ChatFrame\ChatFrameBackground]],
		edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 12,
		tile = true,
		tileSize = 16,
		insets = {left = 3, right = 3, top = 3, bottom = 3}
	}
	menu:SetBackdropColor(0.015, 0.015, 0.015, 0.97)
	menu:SetBackdropBorderColor(0.72, 0.72, 0.72, 0.95)
	menu:Hide()

	scrollFrame = CreateFrame('ScrollFrame', MENU_NAME .. 'Scroll', menu, 'UIPanelScrollFrameTemplate')
	scrollFrame:SetPoint('TOPLEFT', menu, 'TOPLEFT', 7, -7)
	scrollFrame:SetPoint('BOTTOMRIGHT', menu, 'BOTTOMRIGHT', -27, 7)
	scrollFrame:EnableMouseWheel(true)

	contentFrame = CreateFrame('Frame', MENU_NAME .. 'Content', scrollFrame)
	contentFrame:SetWidth(200)
	contentFrame:SetHeight(1)
	scrollFrame:SetScrollChild(contentFrame)

	measureText = UIParent:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')

	local scrollBar = _G[MENU_NAME .. 'ScrollScrollBar']
	if scrollBar then
		scrollBar:SetScript('OnValueChanged', function(self, value)
			scrollFrame:SetVerticalScroll(value)
		end)
	end

	local function scrollBy(delta)
		local maximum = math.max(0, contentFrame:GetHeight() - scrollFrame:GetHeight())
		local current = scrollFrame:GetVerticalScroll() or 0
		local value = clamp(current - delta * ROW_HEIGHT * 3, 0, maximum)
		scrollFrame:SetVerticalScroll(value)
		if scrollBar then scrollBar:SetValue(value) end
	end

	scrollFrame:SetScript('OnMouseWheel', function(self, delta)
		scrollBy(delta)
	end)
	menu:SetScript('OnMouseWheel', function(self, delta)
		scrollBy(delta)
	end)
	menu:SetScript('OnHide', function()
		overlay:Hide()
		menu.owner = nil
	end)

	if UISpecialFrames then
		table.insert(UISpecialFrames, MENU_NAME)
	end
end

local function clearRows()
	if not contentFrame then return end
	if contentFrame.rows then
		for _, row in ipairs(contentFrame.rows) do
			row:Hide()
			row:SetParent(nil)
		end
	end
	contentFrame.rows = {}
end

local function getMenuWidth(dropdown)
	local maxTextWidth = 0
	for _, item in ipairs(dropdown.items or {}) do
		measureText:SetText(tostring(item.text or ''))
		maxTextWidth = math.max(maxTextWidth, measureText:GetStringWidth() or 0)
	end

	local screenWidth = UIParent:GetWidth() or 800
	local desired = math.max((dropdown.width or 180) + 34, maxTextWidth + 42, 210)
	return math.min(desired, MAX_MENU_WIDTH, math.max(180, screenWidth - 20))
end

local function positionMenu(dropdown, width, height)
	local screenWidth = UIParent:GetWidth() or 800
	local screenHeight = UIParent:GetHeight() or 600
	local left = dropdown:GetLeft() or 10
	left = clamp(left + 12, 10, math.max(10, screenWidth - width - 10))

	local top = dropdown:GetTop() or (screenHeight / 2)
	local bottom = dropdown:GetBottom() or (top - 24)
	local availableAbove = math.max(0, screenHeight - top - 10)
	local availableBelow = math.max(0, bottom - 10)
	local showAbove = availableAbove > availableBelow
	local available = showAbove and availableAbove or availableBelow

	if available < height then
		local otherAvailable = showAbove and availableBelow or availableAbove
		if otherAvailable > available then
			showAbove = not showAbove
			available = otherAvailable
		end
	end

	height = math.min(height, math.max(ROW_HEIGHT + 14, available), screenHeight - 20)
	local y
	if showAbove then
		y = math.min(screenHeight - height - 10, top + 3)
	else
		y = math.max(10, bottom - height - 3)
	end

	menu:ClearAllPoints()
	menu:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', left, y)
	menu:SetSize(width, height)
end

local function buildRows(dropdown)
	clearRows()

	local items = dropdown.items or {}
	local selected = dropdown:GetSavedValue()
	local contentWidth = math.max(150, menu:GetWidth() - 42)
	contentFrame:SetWidth(contentWidth)

	if #items == 0 then
		local empty = CreateFrame('Frame', nil, contentFrame)
		empty:SetHeight(ROW_HEIGHT)
		empty:SetPoint('TOPLEFT', contentFrame, 'TOPLEFT', 0, 0)
		empty:SetPoint('TOPRIGHT', contentFrame, 'TOPRIGHT', 0, 0)
		local label = empty:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
		label:SetPoint('LEFT', empty, 'LEFT', 8, 0)
		label:SetText('No options available')
		table.insert(contentFrame.rows, empty)
	end

	for index, item in ipairs(items) do
		local row = CreateFrame('Button', nil, contentFrame)
		row:SetHeight(ROW_HEIGHT)
		row:SetPoint('TOPLEFT', contentFrame, 'TOPLEFT', 0, -((index - 1) * ROW_HEIGHT))
		row:SetPoint('TOPRIGHT', contentFrame, 'TOPRIGHT', 0, -((index - 1) * ROW_HEIGHT))

		local highlight = row:CreateTexture(nil, 'HIGHLIGHT')
		highlight:SetTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]])
		highlight:SetBlendMode('ADD')
		highlight:SetAllPoints(row)

		local label = row:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
		label:SetPoint('LEFT', row, 'LEFT', 9, 0)
		label:SetPoint('RIGHT', row, 'RIGHT', -8, 0)
		label:SetJustifyH('LEFT')
		label:SetJustifyV('MIDDLE')
		label:SetNonSpaceWrap(false)
		label:SetWordWrap(false)
		if item.value == selected then
			label:SetText('|cffffd200> |r' .. tostring(item.text or ''))
		else
			label:SetText(tostring(item.text or ''))
		end

		row:SetScript('OnClick', function()
			dropdown:SetSavedValue(item.value)
			dropdown:Refresh()
			menu:Hide()
		end)
		table.insert(contentFrame.rows, row)
	end

	local totalHeight = math.max(ROW_HEIGHT, #items * ROW_HEIGHT)
	contentFrame:SetHeight(totalHeight)
	scrollFrame:SetVerticalScroll(0)

	local scrollBar = _G[MENU_NAME .. 'ScrollScrollBar']
	local maxScroll = math.max(0, totalHeight - scrollFrame:GetHeight())
	if scrollBar then
		scrollBar:SetMinMaxValues(0, maxScroll)
		scrollBar:SetValue(0)
		if maxScroll > 0 then
			scrollBar:Show()
		else
			scrollBar:Hide()
		end
	end
end

local function item_OnClick(self, dropdown)
	dropdown:SetSavedValue(self.value)
	dropdown:Refresh()
end

--[[ Constructor ]]--

function OptionsDropdown:New(name, parent, width)
	local f = self:Bind(CreateFrame('Frame', parent:GetName() .. name, parent, 'UIDropDownMenuTemplate'))
	f.width = width
	f.items = {}

	local text = f:CreateFontString(nil, 'BACKGROUND', 'GameFontNormalSmall')
	text:SetPoint('BOTTOMLEFT', f, 'TOPLEFT', 21, 0)
	text:SetText(name)
	f.titleText = text

	local button = _G[f:GetName() .. 'Button']
	if button then
		button:SetScript('OnClick', function()
			f:ToggleMenu()
		end)
	end

	f:SetScript('OnShow', f.OnShow)
	f:SetScript('OnHide', function(self)
		if menu and menu.owner == self then menu:Hide() end
	end)
	return f
end

--[[ Frame Events ]]--

function OptionsDropdown:OnShow()
	UIDropDownMenu_SetWidth(self, self.width)
	self:Refresh()
end

--[[ Update Methods ]]--

function OptionsDropdown:Refresh()
	self.items = {}
	if type(self.Initialize) == 'function' then
		UIDropDownMenu_Initialize(self, self.Initialize)
	end
	if type(self.GetSavedValue) == 'function' then
		UIDropDownMenu_SetSelectedValue(self, self:GetSavedValue())
	end
end

function OptionsDropdown:Initialize()
	assert(false, 'Hey you forgot to implement Initialize for ' .. self:GetName())
end

function OptionsDropdown:SetSavedValue(value)
	assert(false, 'Hey you forgot to implement SetSavedValue for ' .. self:GetName())
end

function OptionsDropdown:GetSavedValue()
	assert(false, 'Hey you forgot to implement GetSavedValue for ' .. self:GetName())
end

function OptionsDropdown:ToggleMenu()
	ensureMenu()
	if menu:IsShown() and menu.owner == self then
		menu:Hide()
		return
	end

	self:Refresh()
	menu.owner = self

	local itemCount = math.max(1, #(self.items or {}))
	local visibleRows = math.min(itemCount, MAX_VISIBLE_ROWS)
	local width = getMenuWidth(self)
	local height = visibleRows * ROW_HEIGHT + 14

	positionMenu(self, width, height)
	buildRows(self)
	overlay:Show()
	menu:Show()
end

--[[ Item Adding ]]--

function OptionsDropdown:AddItem(name, value)
	local itemValue = value or name
	self.items = self.items or {}
	table.insert(self.items, {text = name, value = itemValue})

	local info = UIDropDownMenu_CreateInfo()
	info.text = name
	info.value = itemValue
	info.arg1 = self
	info.func = item_OnClick
	info.checked = (self:GetSavedValue() == info.value)
	UIDropDownMenu_AddButton(info)
end
