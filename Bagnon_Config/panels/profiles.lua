--[[
	profiles.lua
		Account-wide Bagnon configuration profiles.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon-Config')

local ProfilesOptions = Bagnon.OptionsPanel:New(
	'BagnonOptions_Profiles',
	'Bagnon',
	L.ProfileSettings,
	L.ProfileSettingsTitle
)
ProfilesOptions:Hide()
Bagnon.ProfilesOptions = ProfilesOptions

local function printError(message)
	if message then Bagnon:Print(message) end
end

local function activateProfile(name)
	local ok, err = Bagnon.Profiles:SetActiveProfile(name)
	if not ok then
		printError(err)
		return false
	end
	if Bagnon.ProfilesOptions then Bagnon.ProfilesOptions:UpdateWidgets() end
	return true
end

local function createButton(parent, text, width)
	local button = CreateFrame('Button', nil, parent, 'UIPanelButtonTemplate')
	button:SetWidth(width or 100)
	button:SetHeight(22)
	button:SetText(text)
	return button
end

local function createSection(parent, y, height, title)
	local frame = CreateFrame('Frame', nil, parent)
	frame:SetBackdrop{
		bgFile = [[Interface\ChatFrame\ChatFrameBackground]],
		edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 12,
		tile = true, tileSize = 16,
		insets = {left = 3, right = 3, top = 3, bottom = 3}
	}
	frame:SetBackdropColor(0, 0, 0, 0.42)
	frame:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.75)
	frame:SetPoint('TOPLEFT', parent, 'TOPLEFT', 4, y)
	frame:SetPoint('TOPRIGHT', parent, 'TOPRIGHT', -4, y)
	frame:SetHeight(height)

	local label = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
	label:SetPoint('TOPLEFT', frame, 'TOPLEFT', 12, -12)
	label:SetText(title)
	frame.title = label
	return frame
end

local function createNamePopup(id, text, onAccept)
	if StaticPopupDialogs[id] then return end
	StaticPopupDialogs[id] = {
		text = text,
		button1 = ACCEPT,
		button2 = CANCEL,
		hasEditBox = 1,
		maxLetters = 48,
		timeout = 0,
		whileDead = 1,
		hideOnEscape = 1,
		preferredIndex = 3,
		OnShow = function(self)
			self.editBox:SetText('')
			self.editBox:SetFocus()
		end,
		OnAccept = function(self) onAccept(self.editBox:GetText()) end,
		EditBoxOnEnterPressed = function(self)
			local parent = self:GetParent()
			onAccept(self:GetText())
			parent:Hide()
		end,
		EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	}
end

local function createConfirmPopup(id, text, onAccept)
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

function ProfilesOptions:Load()
	self:SetScript('OnShow', self.OnShow)
	self:AddWidgets()
end

function ProfilesOptions:OnShow()
	self:UpdateWidgets()
end

function ProfilesOptions:AddWidgets()
	local scroll = CreateFrame('ScrollFrame', self:GetName() .. 'Scroll', self, 'UIPanelScrollFrameTemplate')
	scroll:SetPoint('TOPLEFT', self, 'TOPLEFT', 4, -62)
	scroll:SetPoint('BOTTOMRIGHT', self, 'BOTTOMRIGHT', -28, 12)
	self.scroll = scroll

	local content = CreateFrame('Frame', self:GetName() .. 'Content', scroll)
	content:SetWidth(382)
	content:SetHeight(540)
	scroll:SetScrollChild(content)
	self.content = content

	local intro = content:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	intro:SetPoint('TOPLEFT', content, 'TOPLEFT', 10, -4)
	intro:SetWidth(356)
	intro:SetJustifyH('LEFT')
	intro:SetJustifyV('TOP')
	intro:SetNonSpaceWrap(true)
	intro:SetText('Each character chooses one account-wide configuration profile. Profile switching applies live; Bagnon Forever item data is separate and is never copied or reset here.')

	local activePanel = createSection(content, -48, 118, L.ActiveProfile)
	self.activePanel = activePanel

	local dropdown = Bagnon.OptionsDropdown:New('ProfileSelector', content, 230)
	dropdown:SetPoint('TOPLEFT', activePanel, 'TOPLEFT', -2, -42)
	dropdown.Initialize = function(self)
		for _, name in ipairs(Bagnon.Profiles:GetProfileNames()) do self:AddItem(name, name) end
	end
	dropdown.SetSavedValue = function(self, value)
		if value ~= Bagnon.Profiles:GetActiveProfileName() then activateProfile(value) end
	end
	dropdown.GetSavedValue = function() return Bagnon.Profiles:GetActiveProfileName() end
	self.profileDropdown = dropdown

	local activeHint = activePanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	activeHint:SetPoint('TOPLEFT', activePanel, 'TOPLEFT', 14, -88)
	activeHint:SetPoint('RIGHT', activePanel, 'RIGHT', -14, 0)
	activeHint:SetJustifyH('LEFT')
	activeHint:SetText('The selected profile is used immediately by this character.')

	local actionsPanel = createSection(content, -178, 170, 'Profile actions')
	self.actionsPanel = actionsPanel

	local newButton = createButton(actionsPanel, L.NewProfile, 110)
	newButton:SetPoint('TOPLEFT', actionsPanel, 'TOPLEFT', 18, -42)
	newButton:SetScript('OnClick', function() StaticPopup_Show('BAGNON_NEW_PROFILE') end)
	self.newButton = newButton

	local copyButton = createButton(actionsPanel, L.CopyProfile, 110)
	copyButton:SetPoint('LEFT', newButton, 'RIGHT', 22, 0)
	copyButton:SetScript('OnClick', function() StaticPopup_Show('BAGNON_COPY_PROFILE') end)
	self.copyButton = copyButton

	local deleteButton = createButton(actionsPanel, L.DeleteProfile, 110)
	deleteButton:SetPoint('TOPLEFT', newButton, 'BOTTOMLEFT', 0, -18)
	deleteButton:SetScript('OnClick', function()
		if Bagnon.Profiles:GetActiveProfileName() == Bagnon.Profiles:GetDefaultProfileName() then
			printError(L.DefaultProfileCannotDelete)
			return
		end
		StaticPopup_Show('BAGNON_DELETE_PROFILE', Bagnon.Profiles:GetActiveProfileName())
	end)
	self.deleteButton = deleteButton

	local resetButton = createButton(actionsPanel, L.ResetProfile, 110)
	resetButton:SetPoint('LEFT', deleteButton, 'RIGHT', 22, 0)
	resetButton:SetScript('OnClick', function()
		StaticPopup_Show('BAGNON_RESET_PROFILE', Bagnon.Profiles:GetActiveProfileName())
	end)
	self.resetButton = resetButton

	local actionHelp = actionsPanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	actionHelp:SetPoint('TOPLEFT', actionsPanel, 'TOPLEFT', 14, -112)
	actionHelp:SetPoint('RIGHT', actionsPanel, 'RIGHT', -14, 0)
	actionHelp:SetJustifyH('LEFT')
	actionHelp:SetJustifyV('TOP')
	actionHelp:SetNonSpaceWrap(true)
	actionHelp:SetText('New starts clean. Copy duplicates the active profile. Delete removes the active profile. Reset restores only configuration defaults.')

	local assignmentPanel = createSection(content, -360, 150, 'Usage and assignment')
	self.assignmentPanel = assignmentPanel

	local info = assignmentPanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	info:SetPoint('TOPLEFT', assignmentPanel, 'TOPLEFT', 14, -38)
	info:SetPoint('RIGHT', assignmentPanel, 'RIGHT', -14, 0)
	info:SetJustifyH('LEFT')
	info:SetJustifyV('TOP')
	info:SetNonSpaceWrap(true)
	info:SetText(L.ProfileHelp)
	self.info = info

	local currentBG = CreateFrame('Frame', nil, assignmentPanel)
	currentBG:SetBackdrop{
		bgFile = [[Interface\ChatFrame\ChatFrameBackground]],
		edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 10,
		tile = true, tileSize = 16,
		insets = {left = 3, right = 3, top = 3, bottom = 3}
	}
	currentBG:SetBackdropColor(0, 0, 0, 0.34)
	currentBG:SetBackdropBorderColor(0.45, 0.45, 0.45, 0.55)
	currentBG:SetPoint('BOTTOMLEFT', assignmentPanel, 'BOTTOMLEFT', 12, 12)
	currentBG:SetPoint('BOTTOMRIGHT', assignmentPanel, 'BOTTOMRIGHT', -12, 12)
	currentBG:SetHeight(30)
	self.currentBG = currentBG

	local character = currentBG:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
	character:SetPoint('LEFT', currentBG, 'LEFT', 8, 0)
	character:SetPoint('RIGHT', currentBG, 'RIGHT', -8, 0)
	character:SetJustifyH('LEFT')
	character:SetWordWrap(false)
	self.characterText = character

	createNamePopup('BAGNON_NEW_PROFILE', L.EnterNewProfileName, function(name)
		local ok, result = Bagnon.Profiles:CreateProfile(name)
		if not ok then printError(result) return end
		activateProfile(result)
	end)

	createNamePopup('BAGNON_COPY_PROFILE', L.EnterCopiedProfileName, function(name)
		local current = Bagnon.Profiles:GetActiveProfileName()
		local ok, result = Bagnon.Profiles:CreateProfile(name, current)
		if not ok then printError(result) return end
		activateProfile(result)
	end)

	createConfirmPopup('BAGNON_DELETE_PROFILE', L.ConfirmDeleteProfile, function()
		local current = Bagnon.Profiles:GetActiveProfileName()
		local ok, err = Bagnon.Profiles:DeleteProfile(current)
		if not ok then printError(err) return end
		ProfilesOptions:UpdateWidgets()
	end)

	createConfirmPopup('BAGNON_RESET_PROFILE', L.ConfirmResetProfile, function()
		local current = Bagnon.Profiles:GetActiveProfileName()
		local ok, err = Bagnon.Profiles:ResetProfile(current)
		if not ok then printError(err) return end
		ProfilesOptions:UpdateWidgets()
	end)
end

function ProfilesOptions:UpdateWidgets()
	if not self:IsVisible() then return end
	self.profileDropdown:Refresh()

	local player = UnitName('player') or UNKNOWN
	local realm = GetRealmName and GetRealmName() or ''
	if realm ~= '' then
		self.characterText:SetFormattedText(L.CharacterProfile, player .. ' - ' .. realm, Bagnon.Profiles:GetActiveProfileName())
	else
		self.characterText:SetFormattedText(L.CharacterProfile, player, Bagnon.Profiles:GetActiveProfileName())
	end

	if Bagnon.Profiles:GetActiveProfileName() == Bagnon.Profiles:GetDefaultProfileName() then
		self.deleteButton:Disable()
	else
		self.deleteButton:Enable()
	end
end

ProfilesOptions:Load()
