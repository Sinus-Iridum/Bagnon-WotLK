--[[
	General.lua
		General Bagnon settings
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon-Config')

--a hack panel, this is designed to force open to the general options panel when clicked
local BagnonOptions = Bagnon.OptionsPanel:New('Bagnon', nil, 'Bagnon')
BagnonOptions:SetScript('OnShow', function(self)
	InterfaceOptionsFrame_OpenToCategory(Bagnon.GeneralOptions)
	self:Hide()
end)

local GeneralOptions = Bagnon.OptionsPanel:New('BagnonOptions_General', 'Bagnon', L.GeneralSettings, L.GeneralSettingsTitle)
Bagnon.GeneralOptions = GeneralOptions

local SPACING = 6


--[[
	Startup
--]]

function GeneralOptions:Load()
	self:AddWidgets()
	self:UpdateMessages()
end

--[[
	Frame Events
--]]

function GeneralOptions:OnShow()
	self:UpdateMessages()
end

function GeneralOptions:OnHide()
	self:UpdateMessages()
end


--[[
	Messages
--]]

function GeneralOptions:UpdateMessages()
	if not self:IsVisible() then
		self:UnregisterAllMessages()
		return
	end

	self:RegisterMessage('SHOW_EMPTY_ITEM_SLOT_TEXTURE_UPDATE')
	self:RegisterMessage('LOCK_FRAME_POSITIONS_UPDATE')
	self:RegisterMessage('ENABLE_FRAME_UPDATE')
	self:RegisterMessage('BLIZZARD_BAG_PASSTHROUGH_UPDATE')
	self:RegisterMessage('MENU_BUTTON_LOCK_UPDATE')
	self:RegisterMessage('ORGANIZER_MODIFIER_UPDATE')
end

function GeneralOptions:SHOW_EMPTY_ITEM_SLOT_TEXTURE_UPDATE(msg, enable)
	self:GetEmptyItemSlotTextureCheckbox():UpdateChecked()
end

function GeneralOptions:LOCK_FRAME_POSITIONS_UPDATE(msg, enable)
	self:GetLockFramePositionsCheckbox():UpdateChecked()
end

function GeneralOptions:ENABLE_FRAME_UPDATE(msg, frameID, enable)
	local button = self:GetEnableFrameCheckbox(frameID)
	if button then
		button:UpdateChecked()
	end
end

function GeneralOptions:BLIZZARD_BAG_PASSTHROUGH_UPDATE(msg, enable)
	self:GetBlizzardBagPassThroughCheckbox():UpdateChecked()
end

function GeneralOptions:MENU_BUTTON_LOCK_UPDATE(msg, enable)
	self:GetMenuButtonOrderLockCheckbox():UpdateChecked()
end

function GeneralOptions:ORGANIZER_MODIFIER_UPDATE(msg, modifier)
	if self.organizerModifierDropdown then
		self.organizerModifierDropdown:Refresh()
	end
end



--[[
	Widgets
--]]

function GeneralOptions:AddWidgets()
	local enableInventory = self:CreateEnableFrameCheckbox('inventory')
	enableInventory:SetPoint('TOPLEFT', self, 'TOPLEFT', 14, -72)
	
	local enableBank = self:CreateEnableFrameCheckbox('bank')
	enableBank:SetPoint('TOPLEFT', enableInventory, 'BOTTOMLEFT', 0, -SPACING)
	
	local enableKeyring = self:CreateEnableFrameCheckbox('keys')
	enableKeyring:SetPoint('TOPLEFT', enableBank, 'BOTTOMLEFT', 0, -SPACING)

	local previous = enableKeyring
	local _, _, _, guildBankEnabled = GetAddOnInfo('Bagnon_GuildBank')
	if guildBankEnabled then
		local enableGuildBank = self:CreateEnableFrameCheckbox('guildbank')
		enableGuildBank:SetPoint('TOPLEFT', previous, 'BOTTOMLEFT', 0, -SPACING)
		previous = enableGuildBank
	end
	
	local lockFramePositions = self:CreateLockFramePositionsCheckbox()
	lockFramePositions:SetPoint('TOPLEFT', previous, 'BOTTOMLEFT', 0, -SPACING)
	
	local lockButtonOrder = self:CreateMenuButtonOrderLockCheckbox()
	lockButtonOrder:SetPoint('TOPLEFT', lockFramePositions, 'BOTTOMLEFT', 0, -SPACING)

	local organizerModifier = self:CreateOrganizerModifierDropdown()
	organizerModifier:SetPoint('TOPLEFT', lockButtonOrder, 'BOTTOMLEFT', -16, -20)

	local showEmptyItemSlotTextures = self:CreateEmptyItemSlotTextureCheckbox()
	showEmptyItemSlotTextures:SetPoint('TOPLEFT', organizerModifier, 'BOTTOMLEFT', 16, -12)
	
	local enableBlizzardBagPassThrough = self:CreateBlizzardBagPassThroughCheckbox()
	enableBlizzardBagPassThrough:SetPoint('TOPLEFT', showEmptyItemSlotTextures, 'BOTTOMLEFT', 0, -SPACING)
end

function GeneralOptions:UpdateWidgets()
	if not self:IsVisible() then
		return
	end

	self:GetEnableFrameCheckbox('inventory'):UpdateChecked()
	self:GetEnableFrameCheckbox('bank'):UpdateChecked()
	self:GetEnableFrameCheckbox('keys'):UpdateChecked()
	if self:GetEnableFrameCheckbox('guildbank') then
		self:GetEnableFrameCheckbox('guildbank'):UpdateChecked()
	end

	self:GetEmptyItemSlotTextureCheckbox():UpdateChecked()
	self:GetBlizzardBagPassThroughCheckbox():UpdateChecked()
	self:GetMenuButtonOrderLockCheckbox():UpdateChecked()
	if self.organizerModifierDropdown then
		self.organizerModifierDropdown:Refresh()
	end
end


--[[ Checkboxes ]]--

function GeneralOptions:CreateEnableFrameCheckbox(frameID)
	local button = Bagnon.OptionsCheckButton:New(L['EnableFrame_' .. frameID], self)
	button.frameID = frameID

	button.OnEnableSetting = function(self, enable)
		Bagnon.Settings:SetEnableFrame(self.frameID, enable)
	end

	button.IsSettingEnabled = function(self)
		return Bagnon.Settings:WillFrameBeEnabled(self.frameID)
	end

	self['enableFrame_' .. frameID .. '_Checkbox'] = button
	return button
end

function GeneralOptions:GetEnableFrameCheckbox(frameID)
	return self['enableFrame_' .. frameID .. '_Checkbox']
end

--show empty item slot textures
function GeneralOptions:CreateEmptyItemSlotTextureCheckbox()
	local button = Bagnon.OptionsCheckButton:New(L.ShowEmptyItemSlotBackground, self)

	button.OnEnableSetting = function(self, enable)
		Bagnon.Settings:SetShowEmptyItemSlotTexture(enable)
	end

	button.IsSettingEnabled = function(self)
		return Bagnon.Settings:ShowingEmptyItemSlotTextures()
	end

	self.showEmptyItemsTextureCheckbox = button
	return button
end

function GeneralOptions:GetEmptyItemSlotTextureCheckbox()
	return self.showEmptyItemsTextureCheckbox
end


--lock frame positions
function GeneralOptions:CreateLockFramePositionsCheckbox()
	local button = Bagnon.OptionsCheckButton:New(L.LockFramePositions, self)

	button.OnEnableSetting = function(self, enable)
		Bagnon.Settings:SetLockFramePositions(enable)
	end

	button.IsSettingEnabled = function(self)
		return Bagnon.Settings:AreFramePositionsLocked()
	end

	self.lockFramePositionsCheckbox = button
	return button
end

function GeneralOptions:GetLockFramePositionsCheckbox()
	return self.lockFramePositionsCheckbox
end


--menu button order lock
function GeneralOptions:CreateMenuButtonOrderLockCheckbox()
	local button = Bagnon.OptionsCheckButton:New(L.LockMenuButtonOrder, self)

	button.OnEnableSetting = function(self, enable)
		Bagnon.Settings:SetMenuButtonOrderLocked(enable)
	end

	button.IsSettingEnabled = function(self)
		return Bagnon.Settings:AreMenuButtonOrdersLocked()
	end

	self.menuButtonOrderLockCheckbox = button
	return button
end

function GeneralOptions:GetMenuButtonOrderLockCheckbox()
	return self.menuButtonOrderLockCheckbox
end


-- organizer activation modifier
function GeneralOptions:CreateOrganizerModifierDropdown()
	local dropdown = Bagnon.OptionsDropdown:New(L.OrganizerModifier, self, 180)
	dropdown.Initialize = function(self)
		self:AddItem(L.ModifierNone, 'NONE')
		self:AddItem(L.ModifierAlt, 'ALT')
		self:AddItem(L.ModifierCtrl, 'CTRL')
		self:AddItem(L.ModifierShift, 'SHIFT')
		self:AddItem(L.ModifierAltCtrl, 'ALTCTRL')
		self:AddItem(L.ModifierAltShift, 'ALTSHIFT')
		self:AddItem(L.ModifierCtrlShift, 'CTRLSHIFT')
		self:AddItem(L.ModifierAll, 'ALTCTRLSHIFT')
	end
	dropdown.SetSavedValue = function(self, value)
		Bagnon.Settings:SetOrganizerModifier(value)
	end
	dropdown.GetSavedValue = function(self)
		return Bagnon.Settings:GetOrganizerModifier()
	end
	self.organizerModifierDropdown = dropdown
	return dropdown
end


--blizzard bag passthrough
function GeneralOptions:CreateBlizzardBagPassThroughCheckbox()
	local button = Bagnon.OptionsCheckButton:New(L.EnableBlizzardBagPassThrough, self)

	button.OnEnableSetting = function(self, enable)
		Bagnon.Settings:SetEnableBlizzardBagPassThrough(enable)
	end

	button.IsSettingEnabled = function(self)
		return Bagnon.Settings:WillBlizzardBagPassThroughBeEnabled()
	end

	self.blizzardBagPassThroughCheckbox = button
	return button
end

function GeneralOptions:GetBlizzardBagPassThroughCheckbox()
	return self.blizzardBagPassThroughCheckbox
end 


--[[ Load the thing ]]--

GeneralOptions:Load()