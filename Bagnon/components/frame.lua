--[[
	frame.lua
		A Bagnon frame widget
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon')
local Frame = Bagnon.Classy:New('Frame')
Frame:Hide()
Bagnon.Frame = Frame


--[[
	Constructor
--]]

function Frame:New(frameID)
	local f = self:Bind(CreateFrame('Frame', 'BagnonFrame' .. frameID, UIParent))
	f:Hide()
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)

	f:SetBackdrop{
	  bgFile = [[Interface\ChatFrame\ChatFrameBackground]],
	  edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	  edgeSize = 16,
	  tile = true, tileSize = 16,
	  insets = {left = 4, right = 4, top = 4, bottom = 4}
	}

	f:SetScript('OnShow', f.OnShow)
	f:SetScript('OnHide', f.OnHide)
	f.frameID = frameID
	f:Rescale()
	f:UpdateEverything()

	table.insert(UISpecialFrames, f:GetName())

	return f
end


--[[
	Frame Messages
--]]

function Frame:UpdateEvents()
	self:UnregisterAllMessages()

	self:RegisterMessage('FRAME_SHOW')

	if self:IsVisible() then
		self:RegisterMessage('FRAME_HIDE')
		self:RegisterMessage('FRAME_LAYER_UPDATE')
		self:RegisterMessage('FRAME_MOVE_START')
		self:RegisterMessage('FRAME_MOVE_STOP')
		self:RegisterMessage('FRAME_POSITION_UPDATE')
		self:RegisterMessage('FRAME_OPACITY_UPDATE')
		self:RegisterMessage('FRAME_COLOR_UPDATE')
		self:RegisterMessage('FRAME_BORDER_COLOR_UPDATE')
		self:RegisterMessage('FRAME_SCALE_UPDATE')
		self:RegisterMessage('BAG_FRAME_UPDATE_SHOWN')
		self:RegisterMessage('BAG_FRAME_UPDATE_LAYOUT')
		self:RegisterMessage('ITEM_FRAME_SIZE_CHANGE')

		self:RegisterMessage('BAG_FRAME_ENABLE_UPDATE')
		self:RegisterMessage('MONEY_FRAME_ENABLE_UPDATE')
		self:RegisterMessage('DATABROKER_FRAME_ENABLE_UPDATE')
		self:RegisterMessage('DATABROKER_OBJECT_UPDATE')
		self:RegisterMessage('CURRENCY_SLOT_UPDATE')
		self:RegisterMessage('SEARCH_TOGGLE_ENABLE_UPDATE')
		self:RegisterMessage('SORT_BUTTON_ENABLE_UPDATE')
		self:RegisterMessage('OPTIONS_TOGGLE_ENABLE_UPDATE')
		self:RegisterMessage('MENU_BUTTON_ORDER_UPDATE')
	end
end

function Frame:FRAME_SHOW(msg, frameID)
	if self:GetFrameID() == frameID then
		self:Show()
	end
end

function Frame:FRAME_HIDE(msg, frameID)
	if self:GetFrameID() == frameID then
		self:Hide()
	end
end

function Frame:FRAME_MOVE_START(msg, frameID)
	if self:GetFrameID() == frameID then
		self:StartMoving()
	end
end

function Frame:FRAME_MOVE_STOP(msg, frameID)
	if self:GetFrameID() == frameID then
		self:StopMovingOrSizing()
		self:SavePosition()
	end
end

function Frame:FRAME_POSITION_UPDATE(msg, frameID)
	if self:GetFrameID() == frameID then
		self:UpdatePosition()
	end
end

function Frame:FRAME_SCALE_UPDATE(msg, frameID, scale)
	if self:GetFrameID() == frameID then
		self:UpdateScale()
	end
end

function Frame:FRAME_OPACITY_UPDATE(msg, frameID, opacity)
	if self:GetFrameID() == frameID then
		self:UpdateOpacity()
	end
end

function Frame:FRAME_COLOR_UPDATE(msg, frameID, r, g, b, a)
	if self:GetFrameID() == frameID then
		self:UpdateBackdrop()
	end
end

function Frame:FRAME_BORDER_COLOR_UPDATE(msg, frameID, r, g, b, a)
	if self:GetFrameID() == frameID then
		self:UpdateBackdropBorder()
	end
end

function Frame:BAG_FRAME_UPDATE_SHOWN(msg, frameID)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:BAG_FRAME_UPDATE_LAYOUT(msg, frameID)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:ITEM_FRAME_SIZE_CHANGE(msg, frameID)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:FRAME_LAYER_UPDATE(msg, frameID, layer)
	if self:GetFrameID() == frameID then
		self:SetFrameLayer(layer)
	end
end

function Frame:BAG_FRAME_ENABLE_UPDATE(msg, frameID, enable)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:MONEY_FRAME_ENABLE_UPDATE(msg, frameID, enable)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:DATABROKER_FRAME_ENABLE_UPDATE(msg, frameID, enable)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:DATABROKER_OBJECT_UPDATE(msg, frameID, slotIndex, objectName)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:CURRENCY_SLOT_UPDATE(msg, frameID, slotIndex, currencyKey)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:SEARCH_TOGGLE_ENABLE_UPDATE(msg, frameID, enable)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:SORT_BUTTON_ENABLE_UPDATE(msg, frameID, enable)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:OPTIONS_TOGGLE_ENABLE_UPDATE(msg, frameID, enable)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end

function Frame:MENU_BUTTON_ORDER_UPDATE(msg, frameID)
	if self:GetFrameID() == frameID then
		self:Layout()
	end
end


--[[
	Frame Events
--]]

function Frame:OnShow()
	PlaySound('igBackPackOpen')

	self:UpdateEvents()
	self:UpdateLook()
end

function Frame:OnHide()
	PlaySound('igBackPackClose')

	if Bagnon.Sorting and Bagnon.Sorting:IsLockMode(self:GetFrameID()) then
		Bagnon.Sorting:StopLockMode(self:GetFrameID())
	end

	if self:IsBankFrame() then
		self:CloseBankFrame()
	end

	self:UpdateEvents()

	--fix issue where a frame is hidden, but not via bagnon controlled methods (ie, close on escape)
	if self:IsFrameShown() then
		self:HideFrame()
	end
end

function Frame:CloseBankFrame()
	if Bagnon.PlayerInfo:AtBank() then
		CloseBankFrame()
	end
end

function Frame:IsBankFrame()
	return self:GetFrameID() == 'bank'
end


--[[
	Update Methods
--]]

function Frame:UpdateEverything()
	self:UpdateEvents()
	self:UpdateLook()
end

function Frame:UpdateLook()
	if not self:IsVisible() then
		return
	end

	self:UpdatePosition()
	self:UpdateScale()
	self:UpdateOpacity()
	self:UpdateBackdrop()
	self:UpdateBackdropBorder()
	self:UpdateShown()
	self:UpdateFrameLayer()
	self:Layout()
end


--[[
	Frame Scale
--]]

--alter the frame's cale, but maintain the same relative position of the frame
function Frame:UpdateScale()
	local oldScale = self:GetScale()
	local newScale = self:GetFrameScale()

	if oldScale ~= newScale then
		local point, x, y = self:GetFramePosition()
		local ratio = newScale / oldScale

		self:SetScale(newScale)
		self:GetSettings():SetPosition(point, x/ratio, y/ratio)
	end
end

function Frame:GetFrameScale()
	return self:GetSettings():GetScale()
end

--rescale frame without altering position, needed when loading settins
function Frame:Rescale()
	self:SetScale(self:GetFrameScale())
end


--[[
	Frame Opacity
--]]

function Frame:UpdateOpacity()
	self:SetAlpha(self:GetFrameOpacity())
end

function Frame:GetFrameOpacity()
	return self:GetSettings():GetOpacity()
end


--[[
	Frame Position
--]]

--position
function Frame:SavePosition()
	local point, x, y = self:GetRelativePosition()
	if point then
		self:GetSettings():SetPosition(point, x, y)
	end
end

--get a frame's position relative to its parent
function Frame:GetRelativePosition()
	local parent = self:GetParent()
	local w, h = parent:GetWidth(), parent:GetHeight()
	local x, y = self:GetCenter()
	local s = self:GetScale()
	if not (x and y) then return end

	w = w/s h = h/s

	local dx, dy
	local hHalf = (x > w/2) and 'RIGHT' or 'LEFT'
	if hHalf == 'RIGHT' then
		dx = self:GetRight() - w
	else
		dx = self:GetLeft()
	end

	local vHalf = (y > h/2) and 'TOP' or 'BOTTOM'
	if vHalf == 'TOP' then
		dy = self:GetTop() - h
	else
		dy = self:GetBottom()
	end

	return vHalf..hHalf, dx, dy
end

function Frame:UpdatePosition()
	self:ClearAllPoints()
	self:SetPoint(self:GetFramePosition())
end

function Frame:GetFramePosition()
	return self:GetSettings():GetPosition()
end


--[[
	Frame Color
--]]

--background
function Frame:UpdateBackdrop()
	self:SetBackdropColor(self:GetFrameBackdropColor())
end

function Frame:GetFrameBackdropColor()
	return self:GetSettings():GetColor()
end

--border
function Frame:UpdateBackdropBorder()
	self:SetBackdropBorderColor(self:GetFrameBackdropBorderColor())
end

function Frame:GetFrameBackdropBorderColor()
	return self:GetSettings():GetBorderColor()
end


--[[
	Frame Visibility
--]]

function Frame:UpdateShown()
	if self:IsFrameShown() then
		self:Show()
	else
		self:Hide()
	end
end

function Frame:IsFrameShown()
	return self:GetSettings():IsShown()
end

function Frame:HideFrame()
	self:GetSettings():Hide()
end


--[[
	Frame Layer/Strata
--]]

function Frame:UpdateFrameLayer()
	self:SetFrameLayer(self:GetFrameLayer())
end

function Frame:SetFrameLayer(layer)
	local strata, topLevel = nil, false

	if layer == 'TOPLEVEL' then
		strata = 'HIGH'
		topLevel = true
	elseif layer == 'MEDIUMLOW' then
		strata = 'LOW'
		topLevel = true
	elseif layer == 'MEDIUMHIGH' then
		strata = 'MEDIUM'
		topLevel = true
	else
		strata = layer
		topLevel = false
	end

	self:SetFrameStrata(strata)
	self:SetToplevel(topLevel)
end

function Frame:GetFrameLayer()
	return self:GetSettings():GetLayer()
end


--[[
	Layout Methods
--]]

--place components & update size
local function LayoutComponents(self)
	local padW = 16
	local padH = 16
	local width, height = 0, 0

	--place menu butons, this determines our base width
	local w, h = self:PlaceMenuButtons()
	width = width + w

	local w, h = self:PlaceCloseButton()
	width = width + w

	local w, h = self:PlaceOptionsToggle()
	width = width + w + 24 --append spacing between close button and this
	height = height + 20

	local w, h = self:PlaceTitleFrame()
	width = width + w

	local w, h = self:PlaceSearchFrame()

	--place the middle frames
	local w, h = self:PlaceBagFrame()
	width = math.max(w, width)
	height = height + h

	local w, h = self:PlaceItemFrame()
	width = math.max(w, width)
	height = height + h

	--place the bottom menu frames
	local w, h = self:PlaceMoneyFrame()
	width = math.max(w, width)
	height = height + h

	-- Currency counters and LibDataBroker objects share the same footer row.
	-- They intentionally do not force the bag frame wider; users can choose
	-- how much footer content makes sense for each frame size.
	local currencyW, currencyH = self:PlaceCurrencyDisplayFrame()
	local brokerW, brokerH = self:PlaceBrokerDisplayFrame()
	if not self:HasMoneyFrame() then
		height = height + math.max(currencyH, brokerH)
	end

	--adjust size
	self:SetWidth(math.max(width, 156) + padW)
	self:SetHeight(height + padH)
	self:SavePosition()
end

function Frame:Layout()
	if not self:IsVisible() then
		return
	end

	-- Showing a child frame can synchronously send a layout notification back
	-- to this frame. Ignore recursive calls and perform at most one follow-up
	-- pass after all lazily-created children have been registered.
	if self._bagnonLayoutInProgress then
		self._bagnonLayoutPending = true
		return
	end

	self._bagnonLayoutInProgress = true
	local passes = 0
	repeat
		self._bagnonLayoutPending = nil
		local ok, err = pcall(LayoutComponents, self)
		if not ok then
			self._bagnonLayoutInProgress = nil
			self._bagnonLayoutPending = nil
			error(err, 0)
		end
		passes = passes + 1
	until not self._bagnonLayoutPending or passes >= 2

	self._bagnonLayoutInProgress = nil
	self._bagnonLayoutPending = nil
end

--[[ Menu Button Placement ]]--

function Frame:PrepareMenuButton(button, key)
	button.bagnonMenuKey = key
	if button.bagnonMenuDragReady then
		return
	end

	button.bagnonMenuDragReady = true

	-- The organizer is deliberately not a drag source. A tiny accidental
	-- mouse movement while clicking it used to turn the most destructive
	-- action button into an icon-reordering trap. It can still be moved
	-- indirectly by Shift-dragging another action button around it.
	if key == 'organize' then
		return
	end

	button:RegisterForDrag('LeftButton')
	button:HookScript('OnEnter', function(button)
		if not Bagnon.Settings:AreMenuButtonOrdersLocked() and GameTooltip:IsOwned(button) then
			GameTooltip:AddLine(L.TipReorderButton, 0.8, 0.8, 0.8)
			GameTooltip:Show()
		end
	end)
	button:SetScript('OnDragStart', function(button)
		local frame = button:GetParent()
		if Bagnon.Settings:AreMenuButtonOrdersLocked() or not IsShiftKeyDown() then
			return
		end
		frame.draggedMenuButton = button
		button:SetAlpha(0.5)
	end)
	button:SetScript('OnDragStop', function(button)
		local frame = button:GetParent()
		frame:FinishMenuButtonDrag(button)
	end)
end

function Frame:FinishMenuButtonDrag(button)
	local source = self.draggedMenuButton
	self.draggedMenuButton = nil
	if source then
		source:SetAlpha(1)
	end
	if not source or source ~= button then
		return
	end

	local buttons = self:GetMenuButtons()
	if #buttons < 2 then
		return
	end

	local cursorX = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale() or 1
	cursorX = cursorX / scale

	local sourceIndex, targetIndex, closestDistance
	for i, candidate in ipairs(buttons) do
		if candidate == source then
			sourceIndex = i
		end
		local center = candidate:GetCenter()
		if center then
			local distance = math.abs(cursorX - center)
			if not closestDistance or distance < closestDistance then
				closestDistance = distance
				targetIndex = i
			end
		end
	end

	if not sourceIndex or not targetIndex or sourceIndex == targetIndex then
		return
	end

	local visibleOrder = {}
	for _, candidate in ipairs(buttons) do
		table.insert(visibleOrder, candidate.bagnonMenuKey)
	end
	local moved = table.remove(visibleOrder, sourceIndex)
	table.insert(visibleOrder, targetIndex, moved)

	-- Preserve keys for temporarily hidden components so their order is not
	-- forgotten when a button is disabled and later re-enabled.
	local seen = {}
	for _, key in ipairs(visibleOrder) do seen[key] = true end
	for _, key in ipairs(self:GetSettings():GetMenuButtonOrder() or {}) do
		if not seen[key] then
			table.insert(visibleOrder, key)
			seen[key] = true
		end
	end

	self:GetSettings():SetMenuButtonOrder(visibleOrder)
end

function Frame:PlaceMenuButtons()
	local menuButtons = self.menuButtons or {}
	self.menuButtons = menuButtons

	for i, button in pairs(menuButtons) do
		button:Hide()
		menuButtons[i] = nil
	end

	local available = {}
	if self:HasPlayerSelector() then
		available.player = self:GetPlayerSelector() or self:CreatePlayerSelector()
	end
	if self:HasBagFrame() and self:HasBagToggle() then
		available.bags = self:GetBagToggle() or self:CreateBagToggle()
	end
	if self:HasSortButton() then
		available.organize = self.sortButton or self:CreateSortButton()
	end
	if self:HasSearchToggle() then
		available.search = self:GetSearchToggle() or self:CreateSearchToggle()
	end

	local used = {}
	local order = self:GetSettings():GetMenuButtonOrder() or {'player', 'bags', 'organize', 'search'}
	for _, key in ipairs(order) do
		local button = available[key]
		if button and not used[key] then
			self:PrepareMenuButton(button, key)
			table.insert(menuButtons, button)
			used[key] = true
		end
	end
	for _, key in ipairs({'player', 'bags', 'organize', 'search'}) do
		local button = available[key]
		if button and not used[key] then
			self:PrepareMenuButton(button, key)
			table.insert(menuButtons, button)
			used[key] = true
		end
	end

	local width = 0
	for i, button in ipairs(menuButtons) do
		button:ClearAllPoints()
		if i == 1 then
			button:SetPoint('TOPLEFT', self, 'TOPLEFT', 8, -8)
		else
			button:SetPoint('TOPLEFT', menuButtons[i-1], 'TOPRIGHT', 4, 0)
			width = width + 4
		end
		width = width + button:GetWidth()
		button:Show()
	end

	if #menuButtons > 0 then
		return width, menuButtons[1]:GetHeight()
	end
	return 0, 0
end

function Frame:GetMenuButtons()
	if not self.menuButtons then
		self:PlaceMenuButtons()
	end
	return self.menuButtons
end


--[[
	Frame Components
--]]


--[[ close button ]]--

local function CloseButton_OnClick(self)
	self:GetParent():GetSettings():Hide(true) --force hide the frame
end

function Frame:CreateCloseButton()
	local b = CreateFrame('Button', self:GetName() .. 'CloseButton', self, 'UIPanelCloseButton')
	b:SetScript('OnClick', CloseButton_OnClick)
	self.closeButton = b
	return b
end

function Frame:GetCloseButton()
	return self.closeButton
end

function Frame:PlaceCloseButton()
	local b = self:GetCloseButton() or self:CreateCloseButton()
	b:ClearAllPoints()
	b:SetPoint('TOPRIGHT', -2, -2)
	b:Show()

	return 20, 20 --make the same size as the other menu buttons
end


--[[ search frame ]]--

function Frame:CreateSearchFrame()
	local f = Bagnon.SearchFrame:New(self:GetFrameID(), self)
	self.searchFrame = f
	return f
end

function Frame:GetSearchFrame()
	return self.searchFrame
end

function Frame:PlaceSearchFrame()
	local menuButtons = self:GetMenuButtons()
	local frame = self:GetSearchFrame() or self:CreateSearchFrame()
	frame:ClearAllPoints()

	if #menuButtons > 0 then
		frame:SetPoint('LEFT', menuButtons[#menuButtons], 'RIGHT', 2, 0)
	else
		frame:SetPoint('TOPLEFT', self, 'TOPLEFT', 8, -8)
	end

	if self:HasOptionsToggle() then
		frame:SetPoint('RIGHT', self:GetOptionsToggle(), 'LEFT', -2, 0)
	else
		frame:SetPoint('RIGHT', self:GetCloseButton(), 'LEFT', -2, 0)
	end

	frame:SetHeight(28)

	return frame:GetWidth(), frame:GetHeight()
end


--[[ search toggle ]]--

function Frame:CreateSearchToggle()
	local toggle =  Bagnon.SearchToggle:New(self:GetFrameID(), self)
	self.searchToggle = toggle
	return toggle
end

function Frame:GetSearchToggle()
	return self.searchToggle
end

function Frame:HasSearchToggle()
	return self:GetSettings():HasSearchToggle()
end


--[[ bag frame ]]--

function Frame:CreateBagFrame()
	local f = Bagnon.BagFrame:New(self:GetFrameID(), self)
	self.bagFrame = f
	return f
end

function Frame:GetBagFrame()
	return self.bagFrame
end

function Frame:HasBagFrame()
	return self:GetSettings():HasBagFrame()
end

function Frame:IsBagFrameShown()
	return self:GetSettings():IsBagFrameShown()
end

function Frame:PlaceBagFrame()
	if self:HasBagFrame() then
		--the bag frame has to be created here to respond to events
		local frame = self:GetBagFrame() or self:CreateBagFrame()
		if self:IsBagFrameShown() then
			frame:ClearAllPoints()

			local menuButtons = self:GetMenuButtons()
			if #menuButtons > 0 then
				frame:SetPoint('TOPLEFT', menuButtons[1], 'BOTTOMLEFT', 0, -4)
			else
				frame:SetPoint('TOPLEFT', self:GetTitleFrame(), 'BOTTOMLEFT', 0, -4)
			end

			frame:Show()

			return frame:GetWidth(), frame:GetHeight() + 4
		else
			frame:Hide()
			return 0, 0
		end
	end

	local frame = self:GetBagFrame()
	if frame then
		frame:Hide()
	end
	return 0, 0
end

--[[ sort button ]]--

function Frame:CreateSortButton()
	self.sortButton = Bagnon.SortButton:New(self:GetFrameID(), self)
	return self.sortButton
end

function Frame:GetSortButton()
	return self.sortButton
end

function Frame:HasSortButton()
	return self:GetSettings():HasSortButton()
end


--[[ bag toggle ]]--

function Frame:CreateBagToggle()
	local toggle = Bagnon.BagToggle:New(self:GetFrameID(), self)
	self.bagToggle = toggle
	return toggle
end

function Frame:GetBagToggle()
	return self.bagToggle
end

--this exists purely so that it can be overridden by guildBank
function Frame:HasBagToggle()
	return true
end


--[[ title frame ]]--

function Frame:CreateTitleFrame()
	local f = Bagnon.TitleFrame:New(self:GetFrameID(), self)
	self.titleFrame = f
	return f
end

function Frame:GetTitleFrame()
	return self.titleFrame
end

function Frame:PlaceTitleFrame()
	local menuButtons = self:GetMenuButtons()
	local frame = self:GetTitleFrame() or self:CreateTitleFrame()
	local w, h = 0, 0

	frame:ClearAllPoints()
	if #menuButtons > 0 then
		frame:SetPoint('LEFT', menuButtons[#menuButtons], 'RIGHT', 4, 0)
		w = frame:GetTextWidth() / 2 + 4
		h = 20
	else
		frame:SetPoint('TOPLEFT', self, 'TOPLEFT', 8, -8)
		w = frame:GetTextWidth() + 8
		h = 20
	end

	if self:HasOptionsToggle() then
		frame:SetPoint('RIGHT', self:GetOptionsToggle(), 'LEFT', -4, 0)
	else
		frame:SetPoint('RIGHT', self:GetCloseButton(), 'LEFT', -4, 0)
	end
	frame:SetHeight(20)

	return w, h
end


--[[ item frame ]]--

function Frame:CreateItemFrame()
	local f = Bagnon.ItemFrame:New(self:GetFrameID(), self)
	self.itemFrame = f
	return f
end

function Frame:GetItemFrame()
	return self.itemFrame
end

function Frame:PlaceItemFrame()
	local frame = self:GetItemFrame() or self:CreateItemFrame()
	frame:ClearAllPoints()

	if self:HasBagFrame() and self:IsBagFrameShown() then
		frame:SetPoint('TOPLEFT', self:GetBagFrame(), 'BOTTOMLEFT', 0, -4)
	else
		local menuButtons = self:GetMenuButtons()
		if #menuButtons > 0 then
			frame:SetPoint('TOPLEFT', menuButtons[1], 'BOTTOMLEFT', 0, -4)
		else
			frame:SetPoint('TOPLEFT', self:GetTitleFrame(), 'BOTTOMLEFT', 0, -4)
		end
	end

	frame:Show()
	return frame:GetWidth() - 2, frame:GetHeight()
end


--[[ player selector ]]--

function Frame:GetPlayerSelector()
	return self.playerSelector
end

function Frame:CreatePlayerSelector()
	local f = Bagnon.PlayerSelector:New(self:GetFrameID(), self)
	self.playerSelector = f
	return f
end

function Frame:HasPlayerSelector()
	return BagnonDB and true or false
end


--[[ money frame ]]--

function Frame:GetMoneyFrame()
	return self.moneyFrame
end

function Frame:CreateMoneyFrame()
	local f = Bagnon.MoneyFrame:New(self:GetFrameID(), self)
	self.moneyFrame = f
	return f
end

function Frame:HasMoneyFrame()
	return self:GetSettings():HasMoneyFrame()
end

function Frame:PlaceMoneyFrame()
	if self:HasMoneyFrame() then
		local frame = self:GetMoneyFrame() or self:CreateMoneyFrame()
		frame:ClearAllPoints()
		frame:SetPoint('BOTTOMRIGHT', self, 'BOTTOMRIGHT', 0, 10)
		frame:Show()
		return frame:GetWidth(), 24
	end

	local frame = self:GetMoneyFrame()
	if frame then
		frame:Hide()
	end
	return 0, 0
end



--[[ currency displays ]]--

local MAX_CURRENCY_SLOTS = 20

function Frame:GetCurrencyDisplay(index)
	return self.currencyDisplays and self.currencyDisplays[index]
end

function Frame:CreateCurrencyDisplay(index)
	self.currencyDisplays = self.currencyDisplays or {}
	local f = Bagnon.CurrencyDisplay:New(index, self:GetFrameID(), self)
	self.currencyDisplays[index] = f
	return f
end

function Frame:PlaceCurrencyDisplayFrame()
	self.currencyDisplays = self.currencyDisplays or {}
	self.footerLastDisplay = nil
	self.footerWidth = 0

	if not self:HasBrokerDisplay() then
		for _, display in pairs(self.currencyDisplays) do display:Hide() end
		return 0, 0
	end

	local previous
	local totalWidth = 0
	local visibleCount = 0
	for index = 1, MAX_CURRENCY_SLOTS do
		local currencyKey = self:GetSettings():GetCurrencyDisplayAt(index)
		local display = self:GetCurrencyDisplay(index)

		if currencyKey and currencyKey ~= '' then
			display = display or self:CreateCurrencyDisplay(index)
			display:ClearAllPoints()
			if previous then
				display:SetPoint('BOTTOMLEFT', previous, 'BOTTOMRIGHT', 8, 0)
				totalWidth = totalWidth + 8
			else
				display:SetPoint('BOTTOMLEFT', self, 'BOTTOMLEFT', 8, 10)
			end
			display:Show()
			display:UpdateEverything()
			totalWidth = totalWidth + display:GetWidth()
			visibleCount = visibleCount + 1
			previous = display
		elseif display then
			display:Hide()
		end
	end

	self.footerLastDisplay = previous
	self.footerWidth = totalWidth
	if visibleCount > 0 then
		return totalWidth, 24
	end
	return 0, 0
end


--[[ libdatabroker displays ]]--

local MAX_BROKER_SLOTS = 20

function Frame:GetBrokerDisplay(index)
	return self.brokerDisplays and self.brokerDisplays[index]
end

function Frame:CreateBrokerDisplay(index)
	self.brokerDisplays = self.brokerDisplays or {}
	local f = Bagnon.BrokerDisplay:New(index, self:GetFrameID(), self)
	self.brokerDisplays[index] = f
	return f
end

function Frame:HasBrokerDisplay()
	return self:GetSettings():HasDBOFrame()
end

function Frame:PlaceBrokerDisplayFrame()
	self.brokerDisplays = self.brokerDisplays or {}

	if not self:HasBrokerDisplay() then
		for _, display in pairs(self.brokerDisplays) do display:Hide() end
		return 0, 0
	end

	local previous = self.footerLastDisplay
	local totalWidth = self.footerWidth or 0
	local visibleCount = 0
	for index = 1, MAX_BROKER_SLOTS do
		local objectName = self:GetSettings():GetBrokerDisplayObjectAt(index)
		local display = self:GetBrokerDisplay(index)

		if objectName and objectName ~= '' then
			display = display or self:CreateBrokerDisplay(index)
			display:ClearAllPoints()
			if previous then
				display:SetPoint('BOTTOMLEFT', previous, 'BOTTOMRIGHT', 8, 0)
				totalWidth = totalWidth + 8
			else
				display:SetPoint('BOTTOMLEFT', self, 'BOTTOMLEFT', 8, 10)
			end
			display:Show()
			display:UpdateEverything()
			totalWidth = totalWidth + display:GetWidth()
			visibleCount = visibleCount + 1
			previous = display
		elseif display then
			display:Hide()
		end
	end

	if visibleCount > 0 then
		return totalWidth, 24
	end
	return 0, 0
end


--[[ options toggle ]]--

function Frame:GetOptionsToggle()
	return self.optionsToggle
end

function Frame:CreateOptionsToggle()
	local f = Bagnon.OptionsToggle:New(self:GetFrameID(), self)
	self.optionsToggle = f
	return f
end

function Frame:PlaceOptionsToggle()
	if self:HasOptionsToggle() then
		local toggle = self:GetOptionsToggle() or self:CreateOptionsToggle()
		toggle:ClearAllPoints()
		toggle:SetPoint('TOPRIGHT', self, 'TOPRIGHT', -32, -8)
		toggle:Show()

		return toggle:GetWidth(), toggle:GetHeight()
	end

	local toggle = self:GetOptionsToggle()
	if toggle then
		toggle:Hide()
	end
	return 0, 0
end

function Frame:HasOptionsToggle()
	local name, title, notes, enabled = GetAddOnInfo('Bagnon_Config')
	return enabled and self:GetSettings():HasOptionsToggle()
end


--[[
	Frame Settings Access
--]]

function Frame:GetFrameID()
	return self.frameID
end

function Frame:GetSettings()
	return Bagnon.FrameSettings:Get(self:GetFrameID())
end

--[[ Shared ]]--

function Frame:SortItems(mode)
	Bagnon.Sorting:Start(self:GetItemFrame(), mode or self:GetSettings():GetSortMode())
end