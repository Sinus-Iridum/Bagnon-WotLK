--[[
	profileSettings.lua
		Handles non specific frame settings
--]]

local Settings = {}
local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
Bagnon.Settings = Settings


--[[---------------------------------------------------------------------------
	Accessor Methods
--]]---------------------------------------------------------------------------


function Settings:GetDB()
	return Bagnon.SavedSettings:GetDB()
end


--[[---------------------------------------------------------------------------
	Message Passing
--]]---------------------------------------------------------------------------

function Settings:SendMessage(msg, ...)
	Bagnon.Callbacks:SendMessage(msg, ...)
end


--[[---------------------------------------------------------------------------
	Settings...Setting
--]]---------------------------------------------------------------------------

--highlight items by quality
function Settings:SetHighlightItemsByQuality(enable)
	if self:HighlightingItemsByQuality() ~= enable then
		self:GetDB().highlightItemsByQuality = enable
		self:SendMessage('ITEM_HIGHLIGHT_QUALITY_UPDATE', enable)
	end
end

function Settings:HighlightingItemsByQuality()
	return self:GetDB().highlightItemsByQuality
end

--highlight quest items
function Settings:SetHighlightQuestItems(enable)
	if self:HighlightingQuestItems() ~= enable then
		self:GetDB().highlightQuestItems = enable
		self:SendMessage('ITEM_HIGHLIGHT_QUEST_UPDATE', enable)
	end
end

function Settings:HighlightingQuestItems()
	return self:GetDB().highlightQuestItems
end

--highlight opacity
function Settings:SetHighlightOpacity(value)
	local value = math.max(math.min(value, 1), 0)
	if self:GetHighlightOpacity() ~= value then
		self:GetDB().highlightOpacity = value
		self:SendMessage('ITEM_HIGHLIGHT_OPACITY_UPDATE', value)
	end
end

function Settings:GetHighlightOpacity()
	return self:GetDB().highlightOpacity
end


--show empty item slots
function Settings:SetShowEmptyItemSlotTexture(enable)
	if self:ShowingEmptyItemSlotTextures() ~= enable then
		self:GetDB().showEmptyItemSlotTexture = enable
		self:SendMessage('SHOW_EMPTY_ITEM_SLOT_TEXTURE_UPDATE', enable)
	end
end

function Settings:ShowingEmptyItemSlotTextures()
	return self:GetDB().showEmptyItemSlotTexture
end


--lock frame positions
function Settings:SetLockFramePositions(enable)
	if self:AreFramePositionsLocked() ~= enable then
		self:GetDB().lockFramePositions = enable
		self:SendMessage('LOCK_FRAME_POSITIONS_UPDATE', enable)
	end
end

function Settings:AreFramePositionsLocked()
	return self:GetDB().lockFramePositions
end


--item slot coloring
function Settings:SetColorBagSlots(enable)
	if self:ColoringBagSlots() ~= enable then
		self:GetDB().colorBagSlots = enable
		self:SendMessage('ITEM_SLOT_COLOR_ENABLED_UPDATE', enable)
	end
end

function Settings:ColoringBagSlots()
	return self:GetDB().colorBagSlots
end

function Settings:SetItemSlotColor(type, r, g, b)
	local oR, oG, oB = self:GetItemSlotColor(type)
	if not(oR == r and oG == g and oB == b) then
		local slotColor = self:GetDB().slotColors[type]

		slotColor[1] = r
		slotColor[2] = g
		slotColor[3] = b

		self:SendMessage('ITEM_SLOT_COLOR_UPDATE', type, self:GetItemSlotColor(type))
	end
end

function Settings:GetItemSlotColor(type)
	local slotColor = self:GetDB().slotColors[type]
	return unpack(slotColor)
end

--enable frames
-- Older Bagnon staged these changes until logout, which made harmless options
-- look like they required a UI reload. The bag hooks already consult this
-- setting dynamically, so apply changes immediately.
function Settings:SetEnableFrame(frameID, enable)
	local enable = enable and true or false
	if self:IsFrameEnabled(frameID) ~= enable then
		self:GetDB().enabledFrames[frameID] = enable

		if not enable and Bagnon.FrameSettings then
			Bagnon.FrameSettings:Get(frameID):Hide(true)
		end

		self:SendMessage('ENABLE_FRAME_UPDATE', frameID, enable)
	end
end

function Settings:IsFrameEnabled(frameID)
	return self:GetDB().enabledFrames[frameID] and true or false
end

function Settings:WillFrameBeEnabled(frameID)
	return self:IsFrameEnabled(frameID)
end

function Settings:AreAllFramesEnabled()
	-- Only these three frames reuse Blizzard bag buttons. Optional modules such
	-- as Guild Bank must not affect that decision.
	for _, frameID in ipairs({'inventory', 'bank', 'keys'}) do
		if not self:IsFrameEnabled(frameID) then
			return false
		end
	end
	return true
end


--automatic frame display
function Settings:SetShowFrameAtEvent(frameID, event, enable)
	local enable = enable and true or false
	if self:IsFrameShownAtEvent(frameID, event) ~= enable then
		Bagnon.SavedSettings:SetShowFrameAtEvent(frameID, event, enable)
		self:SendMessage('FRAME_DISPLAY_EVENT_UPDATE', frameID, event, self:IsFrameShownAtEvent(frameID, event))
	end
end

function Settings:IsFrameShownAtEvent(frameID, event)
	return Bagnon.SavedSettings:IsFrameShownAtEvent(frameID, event)
end


--blizzard bag passthrough
function Settings:SetEnableBlizzardBagPassThrough(enable)
	local enable = enable and true or false
	if self:IsBlizzardBagPassThroughEnabled() ~= enable then
		self:GetDB().enableBlizzardBagPassThrough = enable
		self:SendMessage('BLIZZARD_BAG_PASSTHROUGH_UPDATE', enable)
	end
end

function Settings:IsBlizzardBagPassThroughEnabled()
	return self:GetDB().enableBlizzardBagPassThrough and true or false
end

function Settings:WillBlizzardBagPassThroughBeEnabled()
	return self:IsBlizzardBagPassThroughEnabled()
end

-- ownership tooltips supplied by Bagnon_Tooltips
function Settings:SetOwnershipTooltipsEnabled(enable)
	local enable = enable and true or false
	if self:OwnershipTooltipsEnabled() ~= enable then
		self:GetDB().showOwnershipTooltips = enable
		self:SendMessage('OWNERSHIP_TOOLTIPS_UPDATE', enable)
	end
end

function Settings:OwnershipTooltipsEnabled()
	return self:GetDB().showOwnershipTooltips ~= false
end

-- top-left action button ordering
function Settings:SetMenuButtonOrderLocked(enable)
	local enable = enable and true or false
	if self:AreMenuButtonOrdersLocked() ~= enable then
		self:GetDB().lockMenuButtonOrder = enable
		self:SendMessage('MENU_BUTTON_LOCK_UPDATE', enable)
	end
end

function Settings:AreMenuButtonOrdersLocked()
	return self:GetDB().lockMenuButtonOrder and true or false
end

-- organizer activation safeguard
local VALID_ORGANIZER_MODIFIERS = {
	NONE = true, ALT = true, CTRL = true, SHIFT = true,
	ALTCTRL = true, ALTSHIFT = true, CTRLSHIFT = true, ALTCTRLSHIFT = true,
}

function Settings:SetOrganizerModifier(modifier)
	modifier = tostring(modifier or 'ALT'):upper()
	if not VALID_ORGANIZER_MODIFIERS[modifier] then modifier = 'ALT' end
	if self:GetOrganizerModifier() ~= modifier then
		self:GetDB().organizerModifier = modifier
		self:SendMessage('ORGANIZER_MODIFIER_UPDATE', modifier)
	end
end

function Settings:GetOrganizerModifier()
	local modifier = tostring(self:GetDB().organizerModifier or 'ALT'):upper()
	if VALID_ORGANIZER_MODIFIERS[modifier] then return modifier end
	return 'ALT'
end

--item searching
function Settings:SetTextSearch(search)
	local lastSearch = self:GetTextSearch()
	if lastSearch ~= search then
		self.textSearch = search
		self:SetLastTextSearch(lastSearch)
		self:SendMessage('TEXT_SEARCH_UPDATE', self:GetTextSearch())
	end
end

function Settings:GetTextSearch()
	return self.textSearch or ''
end

function Settings:SetLastTextSearch(search)
	if search and search ~= '' then
		self.lastTextSearch = search
	end
end

function Settings:GetLastTextSearch()
	return self.lastTextSearch or ''
end