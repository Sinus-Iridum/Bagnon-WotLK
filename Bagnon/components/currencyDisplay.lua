--[[
	currencyDisplay.lua
		Compact currency counters for Bagnon's footer.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local CurrencyDisplay = Bagnon.Classy:New('Button')
CurrencyDisplay:Hide()
Bagnon.CurrencyDisplay = CurrencyDisplay

local ICON_SIZE = 18
local TEXT_PAD = 3
local SLOT_PAD = 6

local function setCurrencyTexture(texture, info)
	local icon = info and info.icon
	if not icon or icon == '' or icon == 0 then
		icon = Bagnon.CurrencyInfo:GetFallbackIcon()
	end

	texture:SetTexture(icon)
	texture:SetTexCoord(
		(info and info.texLeft) or 0,
		(info and info.texRight) or 1,
		(info and info.texTop) or 0,
		(info and info.texBottom) or 1
	)
	return icon
end

function CurrencyDisplay:New(id, frameID, parent)
	local obj = self:Bind(CreateFrame('Button', nil, parent))
	obj:SetID(id)
	obj:SetHeight(18)

	obj.icon = obj:CreateTexture(nil, 'OVERLAY')
	obj.icon:SetWidth(ICON_SIZE)
	obj.icon:SetHeight(ICON_SIZE)
	obj.icon:SetPoint('LEFT', obj, 'LEFT', 0, 0)

	obj.text = obj:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	obj.text:SetPoint('LEFT', obj.icon, 'RIGHT', TEXT_PAD, 0)
	obj.text:SetJustifyH('LEFT')
	obj.text:SetJustifyV('MIDDLE')

	obj:SetScript('OnShow', obj.OnShow)
	obj:SetScript('OnHide', obj.OnHide)
	obj:SetScript('OnEvent', obj.OnEvent)
	obj:SetScript('OnEnter', obj.OnEnter)
	obj:SetScript('OnLeave', obj.OnLeave)
	obj:SetFrameID(frameID)
	obj:UpdateEverything()
	return obj
end

function CurrencyDisplay:OnShow()
	self:UpdateEverything()
end

function CurrencyDisplay:OnHide()
	self:UnregisterEvent('CURRENCY_DISPLAY_UPDATE')
	self:UnregisterEvent('BAG_UPDATE')
	self:UnregisterEvent('HONOR_CURRENCY_UPDATE')
	self:UnregisterAllMessages()
end

function CurrencyDisplay:OnEvent(event)
	if event == 'CURRENCY_DISPLAY_UPDATE' or event == 'BAG_UPDATE' or event == 'HONOR_CURRENCY_UPDATE' then
		self:UpdateDisplay()
	end
end

function CurrencyDisplay:CURRENCY_SLOT_UPDATE(msg, frameID, slotIndex)
	if self:GetFrameID() == frameID and self:GetID() == slotIndex then
		self:UpdateDisplay()
	end
end

function CurrencyDisplay:PROFILE_CHANGED()
	self:UpdateEverything()
end

function CurrencyDisplay:UpdateEverything()
	self:UnregisterAllMessages()
	self:RegisterMessage('CURRENCY_SLOT_UPDATE')
	self:RegisterMessage('PROFILE_CHANGED')
	if self:IsVisible() then
		self:RegisterEvent('CURRENCY_DISPLAY_UPDATE')
		self:RegisterEvent('BAG_UPDATE')
		self:RegisterEvent('HONOR_CURRENCY_UPDATE')
	else
		self:UnregisterEvent('CURRENCY_DISPLAY_UPDATE')
		self:UnregisterEvent('BAG_UPDATE')
		self:UnregisterEvent('HONOR_CURRENCY_UPDATE')
	end
	self:UpdateDisplay()
end

function CurrencyDisplay:GetCurrencyInfo()
	return Bagnon.CurrencyInfo:GetByKey(self:GetSettings():GetCurrencyDisplayAt(self:GetID()))
end

function CurrencyDisplay:UpdateDisplay()
	local info = self:GetCurrencyInfo()
	if not info then
		self.text:SetText('')
		self.icon:SetTexture(Bagnon.CurrencyInfo:GetFallbackIcon())
		self:SetWidth(10)
		return
	end

	setCurrencyTexture(self.icon, info)
	self.text:SetText(tostring(info.count or 0))
	local textWidth = self.text:GetStringWidth() or 0
	self:SetWidth(math.max(ICON_SIZE + TEXT_PAD + textWidth + SLOT_PAD, 34))

	if GameTooltip:IsOwned(self) then
		self:OnEnter()
	end
end

function CurrencyDisplay:OnEnter()
	local info = self:GetCurrencyInfo()
	if not info then return end
	GameTooltip:SetOwner(self, 'ANCHOR_TOPRIGHT')
	GameTooltip:ClearLines()
	GameTooltip:SetText(info.name or '')
	GameTooltip:AddLine('Count: ' .. tostring(info.count or 0), 1, 1, 1)
	if info.maximum and info.maximum > 0 then
		GameTooltip:AddLine('Maximum: ' .. tostring(info.maximum), 0.8, 0.8, 0.8)
	end
	if info.hasWeeklyLimit then
		GameTooltip:AddLine('Earned this week: ' .. tostring(info.currentWeeklyAmount or 0), 0.8, 0.8, 0.8)
	end
	GameTooltip:Show()
end

function CurrencyDisplay:OnLeave()
	if GameTooltip:IsOwned(self) then
		GameTooltip:Hide()
	end
end

function CurrencyDisplay:SetFrameID(frameID)
	if self.frameID ~= frameID then
		self.frameID = frameID
		self:UpdateEverything()
	end
end

function CurrencyDisplay:GetFrameID()
	return self.frameID
end

function CurrencyDisplay:GetSettings()
	return Bagnon.FrameSettings:Get(self:GetFrameID())
end
