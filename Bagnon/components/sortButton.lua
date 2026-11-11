--[[
	sortButton.lua
		A style agnostic item sorting button
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale("Bagnon")
local SortButton = Bagnon.Classy:New('CheckButton')
Bagnon.SortButton = SortButton


local SIZE = 20
local NORMAL_TEXTURE_SIZE = 64 * (SIZE/36)

local SORT_MODES = {
	{key = 'type', label = L.SortByType},
	{key = 'name', label = L.SortByName},
	{key = 'level', label = L.SortByItemLevel},
	{key = 'quality', label = L.SortByQuality},
	{key = 'id', label = L.SortByItemID},
}

local sortMenu
local activeSortButton

local MODIFIER_LABELS = {
	NONE = '',
	ALT = 'Alt',
	CTRL = 'Ctrl',
	SHIFT = 'Shift',
	ALTCTRL = 'Alt + Ctrl',
	ALTSHIFT = 'Alt + Shift',
	CTRLSHIFT = 'Ctrl + Shift',
	ALTCTRLSHIFT = 'Alt + Ctrl + Shift',
}

local function ModifierSatisfied(modifier)
	modifier = modifier or 'ALT'
	if modifier == 'NONE' then return true end
	if string.find(modifier, 'ALT', 1, true) and not IsAltKeyDown() then return false end
	if string.find(modifier, 'CTRL', 1, true) and not IsControlKeyDown() then return false end
	if string.find(modifier, 'SHIFT', 1, true) and not IsShiftKeyDown() then return false end
	return true
end

local function ModifierLabel(modifier)
	return MODIFIER_LABELS[modifier or 'ALT'] or MODIFIER_LABELS.ALT
end

local function SortMenu_Initialize(self, level)
	if level ~= 1 or not activeSortButton then return end

	local button = activeSortButton
	local frame = button:GetParent()
	local frameID = button:GetFrameID()
	local sorting = Bagnon.Sorting
	local locking = sorting and sorting:IsLockMode(frameID)

	if not locking then
		for _, mode in ipairs(SORT_MODES) do
			local modeKey, modeLabel = mode.key, mode.label
			local info = UIDropDownMenu_CreateInfo()
			info.text = modeLabel
			info.checked = button:GetSortMode() == modeKey
			info.func = function()
				local currentButton = activeSortButton
				if currentButton then
					currentButton:SetSortMode(modeKey)
					currentButton:SetChecked(true)
					currentButton:RegisterMessage('SORTING_STATUS')
					currentButton:GetParent():SortItems(modeKey)
				end
			end
			UIDropDownMenu_AddButton(info, level)
		end
	end

	local itemFrame = frame and frame.GetItemFrame and frame:GetItemFrame()
	if sorting and (locking or (itemFrame and not itemFrame:IsCached())) then
		local info = UIDropDownMenu_CreateInfo()
		info.text = locking and L.FinishLocking or L.LockItemSlots
		info.notCheckable = true
		info.func = function()
			if sorting then sorting:ToggleLockMode(frameID) end
		end
		UIDropDownMenu_AddButton(info, level)
	end
end

local function GetSortMenu()
	if not sortMenu then
		sortMenu = CreateFrame('Frame', 'BagnonOrganizeMenu', UIParent, 'UIDropDownMenuTemplate')
		UIDropDownMenu_Initialize(sortMenu, SortMenu_Initialize, 'MENU')
	end
	return sortMenu
end

--[[ Construct ]]--

function SortButton:New(frameID, parent)
	local b = self:Bind(CreateFrame('CheckButton', nil, parent))
	b:SetWidth(SIZE)
	b:SetHeight(SIZE)
	b:RegisterForClicks('anyUp')

	local nt = b:CreateTexture()
	nt:SetTexture([[Interface\Buttons\UI-Quickslot2]])
	nt:SetWidth(NORMAL_TEXTURE_SIZE)
	nt:SetHeight(NORMAL_TEXTURE_SIZE)
	nt:SetPoint('CENTER', 0, -1)
	b:SetNormalTexture(nt)

	local pt = b:CreateTexture()
	pt:SetTexture([[Interface\Buttons\UI-Quickslot-Depress]])
	pt:SetAllPoints(b)
	b:SetPushedTexture(pt)

	local ht = b:CreateTexture()
	ht:SetTexture([[Interface\Buttons\ButtonHilight-Square]])
	ht:SetAllPoints(b)
	b:SetHighlightTexture(ht)

	local ct = b:CreateTexture()
	ct:SetTexture([[Interface\Buttons\CheckButtonHilight]])
	ct:SetAllPoints(b)
	ct:SetBlendMode('ADD')
	b:SetCheckedTexture(ct)

	local icon = b:CreateTexture()
	icon:SetAllPoints(b)
	icon:SetTexture([[Interface\AddOns\Bagnon\textures\Broom]])

	b:SetScript('OnClick', b.OnClick)
	b:SetScript('OnEnter', b.OnEnter)
	b:SetScript('OnLeave', b.OnLeave)

	b:SetFrameID(frameID)

	return b
end

function SortButton:OnClick(button)
	if button == 'RightButton' then
		activeSortButton = self
		ToggleDropDownMenu(1, nil, GetSortMenu(), self, 0, 0)
		return
	end

	-- A left-click on Organizer while configuring locks is an easy, safe way
	-- to leave that mode; it must never start a sorting pass.
	if Bagnon.Sorting and Bagnon.Sorting:IsLockMode() then
		Bagnon.Sorting:StopLockMode()
		return
	end

	local modifier = Bagnon.Settings:GetOrganizerModifier()
	if not ModifierSatisfied(modifier) then
		self:SetChecked(nil)
		local label = ModifierLabel(modifier)
		if UIErrorsFrame and UIErrorsFrame.AddMessage then
			UIErrorsFrame:AddMessage(format(L.OrganizerHoldModifier, label), 1, 0.35, 0.35, 1)
		end
		return
	end

	self:SetChecked(true)
	self:RegisterMessage('SORTING_STATUS')

	local frame = self:GetParent()
	frame:SortItems(self:GetSortMode())
end

function SortButton:OnEnter()
	if self:GetRight() > (GetScreenWidth() / 2) then
		GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
	else
		GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
	end
	local modeName = L.SortModeType
	for _, mode in ipairs(SORT_MODES) do
		if mode.key == self:GetSortMode() then
			modeName = mode.label
			break
		end
	end
	GameTooltip:SetText(L.TipOrganizeItems)
	GameTooltip:AddLine(format(L.CurrentSortMode, modeName), 1, 1, 1)
	if Bagnon.Sorting and Bagnon.Sorting:IsLockMode(self:GetFrameID()) then
		GameTooltip:AddLine(L.LockModeButtonHint, 1, 0.82, 0.1, true)
	end
	local modifier = Bagnon.Settings:GetOrganizerModifier()
	if modifier == 'NONE' then
		GameTooltip:AddLine(L.OrganizerActivationNone, 0.8, 0.8, 0.8)
	else
		GameTooltip:AddLine(format(L.OrganizerActivation, ModifierLabel(modifier)), 0.8, 0.8, 0.8)
	end
	GameTooltip:Show()
end

function SortButton:OnLeave()
	if GameTooltip:IsOwned(self) then
		GameTooltip:Hide()
	end
end

function SortButton:SORTING_STATUS()
	self:SetChecked(nil)
	self:UnregisterAllMessages()
end

function SortButton:SetSortMode(mode)
	self:GetParent():GetSettings():SetSortMode(mode)
end

function SortButton:GetSortMode()
	return self:GetParent():GetSettings():GetSortMode()
end

--[[ Properties ]]--

function SortButton:SetFrameID(frameID)
	if self:GetFrameID() ~= frameID then
		self.frameID = frameID
	end
end

function SortButton:GetFrameID()
	return self.frameID
end