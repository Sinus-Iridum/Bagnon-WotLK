--[[
	about.lua
		Fork/original metadata and companion-module status.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon-Config')

local AboutOptions = Bagnon.OptionsPanel:New(
	'BagnonOptions_About',
	'Bagnon',
	L.About,
	L.AboutTitle
)
AboutOptions:Hide()
Bagnon.AboutOptions = AboutOptions

local function metadata(field, fallback)
	return GetAddOnMetadata('Bagnon', field) or fallback or UNKNOWN
end

local function moduleStatus(name)
	local _, _, _, enabled, loadable = GetAddOnInfo(name)
	if IsAddOnLoaded(name) then
		return L.ModuleLoaded, 0.4, 1.0, 0.4
	elseif enabled and loadable ~= false then
		return L.ModuleEnabled, 1.0, 0.9, 0.4
	end
	return L.ModuleDisabled, 0.7, 0.7, 0.7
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
	return frame
end

local function addValueLine(parent, y, labelText, valueText)
	local label = parent:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
	label:SetPoint('TOPLEFT', parent, 'TOPLEFT', 14, y)
	label:SetWidth(142)
	label:SetJustifyH('LEFT')
	label:SetText(labelText)

	local value = parent:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	value:SetPoint('TOPLEFT', parent, 'TOPLEFT', 158, y)
	value:SetWidth(202)
	value:SetJustifyH('LEFT')
	value:SetWordWrap(false)
	value:SetText(valueText)
	return label, value
end

function AboutOptions:Load()
	local scroll = CreateFrame('ScrollFrame', self:GetName() .. 'Scroll', self, 'UIPanelScrollFrameTemplate')
	scroll:SetPoint('TOPLEFT', self, 'TOPLEFT', 4, -62)
	scroll:SetPoint('BOTTOMRIGHT', self, 'BOTTOMRIGHT', -28, 12)
	self.scroll = scroll

	local content = CreateFrame('Frame', self:GetName() .. 'Content', scroll)
	content:SetWidth(382)
	content:SetHeight(470)
	scroll:SetScrollChild(content)
	self.content = content

	local intro = content:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	intro:SetPoint('TOPLEFT', content, 'TOPLEFT', 10, -4)
	intro:SetWidth(356)
	intro:SetJustifyH('LEFT')
	intro:SetNonSpaceWrap(true)
	intro:SetText('Version information, addon provenance, and companion-module status for this Bagnon fork.')

	local infoPanel = createSection(content, -42, 142, 'Version information')
	self.infoPanel = infoPanel
	local y = -38
	self.lines = {}
	self.lines[1] = {addValueLine(infoPanel, y, 'Original author', metadata('X-Original-Author', metadata('Author')))}
	y = y - 19
	self.lines[2] = {addValueLine(infoPanel, y, 'Original version', metadata('X-Original-Version', metadata('Version')))}
	y = y - 19
	self.lines[3] = {addValueLine(infoPanel, y, 'Fork version', metadata('X-Fork-Version', 'Unversioned fork'))}
	y = y - 19
	self.lines[4] = {addValueLine(infoPanel, y, 'Fork maintainer', metadata('X-Maintainer', 'Sinus_Iridum'))}
	y = y - 19
	self.lines[5] = {addValueLine(infoPanel, y, 'WoW interface', metadata('Interface', '30300'))}

	local modulesPanel = createSection(content, -196, 124, L.CompanionModules)
	self.modulesPanel = modulesPanel
	local moduleNames = {
		{'Bagnon Forever', 'Bagnon_Forever'},
		{'Bagnon Guild Bank', 'Bagnon_GuildBank'},
		{'Bagnon Tooltips', 'Bagnon_Tooltips'},
		{'Bagnon Config', 'Bagnon_Config'},
	}
	y = -38
	self.moduleLines = {}
	for i, data in ipairs(moduleNames) do
		local statusText, r, g, b = moduleStatus(data[2])
		local key, value = addValueLine(modulesPanel, y, data[1], statusText)
		value:SetTextColor(r, g, b)
		self.moduleLines[i] = {key, value}
		y = y - 19
	end

	local notePanel = createSection(content, -332, 110, 'Compatibility note')
	self.notePanel = notePanel
	local note = notePanel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	note:SetPoint('TOPLEFT', notePanel, 'TOPLEFT', 14, -40)
	note:SetPoint('RIGHT', notePanel, 'RIGHT', -14, 0)
	note:SetJustifyH('LEFT')
	note:SetJustifyV('TOP')
	note:SetNonSpaceWrap(true)
	note:SetText(L.AboutCompatibilityNote)
	self.note = note
end

AboutOptions:Load()
