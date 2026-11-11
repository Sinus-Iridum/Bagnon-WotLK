--[[
	brokerDisplay.lua
		A compact LibDataBroker display slot used in Bagnon's footer.
		The old < / > cycler has been removed; broker selection is managed
		from the Currency options page.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local BrokerDisplay = Bagnon.Classy:New('Button')
BrokerDisplay:Hide()
Bagnon.BrokerDisplay = BrokerDisplay

local ICON_SIZE = 18
local TEXT_PAD = 3
local SLOT_PAD = 6

--[[ Constructor ]]--

function BrokerDisplay:New(id, frameID, parent)
	local obj = self:Bind(CreateFrame('Button', nil, parent))
	obj:RegisterForClicks('anyUp')
	obj:SetID(id)

	obj.icon = obj:AddIcon()
	obj.icon:SetPoint('LEFT', obj, 'LEFT', 0, 0)

	obj.text = obj:AddText()
	obj.text:SetPoint('LEFT', obj.icon, 'RIGHT', TEXT_PAD, 0)

	obj:SetScript('OnShow', obj.OnShow)
	obj:SetScript('OnHide', obj.OnHide)
	obj:SetScript('OnEnter', obj.OnEnter)
	obj:SetScript('OnLeave', obj.OnLeave)
	obj:SetScript('OnClick', obj.OnClick)

	obj:SetFrameID(frameID)
	obj:SetHeight(18)
	obj:UpdateEverything()
	return obj
end

function BrokerDisplay:AddIcon()
	local texture = self:CreateTexture(nil, 'OVERLAY')
	texture:SetWidth(ICON_SIZE)
	texture:SetHeight(ICON_SIZE)
	return texture
end

function BrokerDisplay:AddText()
	local text = self:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	text:SetJustifyH('LEFT')
	text:SetJustifyV('MIDDLE')
	return text
end

--[[ Messages ]]--

function BrokerDisplay:LibDataBroker_DataObjectCreated(msg, name, dataobj)
	if self:GetObjectName() == name then
		self:UpdateDisplay()
	end
end

function BrokerDisplay:LibDataBroker_AttributeChanged(msg, name, attr, value, dataobj)
	if self:GetObjectName() == name then
		if attr == 'icon' then
			self:UpdateIcon()
		elseif attr == 'text' or attr == 'label' then
			self:UpdateText()
		end
	end
end

function BrokerDisplay:DATABROKER_OBJECT_UPDATE(msg, frameID, slotIndex)
	if self:GetFrameID() == frameID and self:GetID() == slotIndex then
		self:UpdateDisplay()
		if GameTooltip:IsOwned(self) then
			self:OnEnter()
		end
	end
end

--[[ Frame Events ]]--

function BrokerDisplay:OnEnter()
	local dbo = self:GetObject()
	if not dbo then return end

	if dbo.OnEnter then
		dbo.OnEnter(self)
	elseif dbo.OnTooltipShow then
		GameTooltip:SetOwner(self, 'ANCHOR_TOPRIGHT')
		GameTooltip:ClearLines()
		dbo.OnTooltipShow(GameTooltip)
		GameTooltip:Show()
	else
		GameTooltip:SetOwner(self, 'ANCHOR_TOPRIGHT')
		GameTooltip:ClearLines()
		GameTooltip:SetText(self:GetObjectName() or '')
		GameTooltip:Show()
	end
end

function BrokerDisplay:OnLeave()
	local dbo = self:GetObject()
	if dbo and dbo.OnLeave then
		dbo.OnLeave(self)
	elseif GameTooltip:IsOwned(self) then
		GameTooltip:Hide()
	end
end

function BrokerDisplay:OnClick(...)
	local dbo = self:GetObject()
	if dbo and dbo.OnClick then
		dbo.OnClick(self, ...)
	end
end

function BrokerDisplay:OnShow()
	self:UpdateEverything()
end

function BrokerDisplay:OnHide()
	self:UpdateEvents()
end

--[[ Update Methods ]]--

function BrokerDisplay:UpdateEverything()
	self:UpdateEvents()
	self:UpdateDisplay()
end

function BrokerDisplay:UpdateEvents()
	local LDB = LibStub:GetLibrary('LibDataBroker-1.1', true)
	if LDB then
		LDB.UnregisterAllCallbacks(self)
		if self:IsVisible() then
			LDB.RegisterCallback(self, 'LibDataBroker_DataObjectCreated')
			LDB.RegisterCallback(self, 'LibDataBroker_AttributeChanged')
		end
	end

	self:UnregisterAllMessages()
	if self:IsVisible() then
		self:RegisterMessage('DATABROKER_OBJECT_UPDATE')
	end
end

function BrokerDisplay:UpdateDisplay()
	self:UpdateIcon()
	self:UpdateText()
	self:Layout()
end

function BrokerDisplay:UpdateText()
	local obj = self:GetObject()
	local objectName = self:GetObjectName()
	local text = ''
	if obj then
		text = obj.text or obj.label or objectName or ''
	elseif objectName and objectName ~= '' then
		-- Keep a configured-but-not-yet-loaded broker visible by name.
		text = objectName
	end
	self.text:SetText(text)
end

function BrokerDisplay:UpdateIcon()
	local obj = self:GetObject()
	local icon = obj and obj.icon
	if icon then
		self.icon:SetTexture(icon)
		self.icon:Show()
	else
		self.icon:Hide()
	end
end

function BrokerDisplay:Layout()
	local width = 0
	self.text:ClearAllPoints()
	if self.icon:IsShown() then
		width = width + ICON_SIZE
		self.text:SetPoint('LEFT', self.icon, 'RIGHT', TEXT_PAD, 0)
	else
		self.text:SetPoint('LEFT', self, 'LEFT', 0, 0)
	end

	local textWidth = self.text:GetStringWidth() or 0
	if textWidth > 0 then
		if width > 0 then width = width + TEXT_PAD end
		width = width + textWidth
	end
	self:SetWidth(math.max(width + SLOT_PAD, 10))
end

--[[ Display Object ]]--

function BrokerDisplay:SetObject(objectName)
	self:GetSettings():SetBrokerDisplayObjectAt(self:GetID(), objectName)
end

function BrokerDisplay:GetObject()
	local LDB = LibStub:GetLibrary('LibDataBroker-1.1', true)
	if LDB then
		return LDB:GetDataObjectByName(self:GetObjectName())
	end
	return nil
end

function BrokerDisplay:GetObjectName()
	return self:GetSettings():GetBrokerDisplayObjectAt(self:GetID())
end

--[[ Properties ]]--

function BrokerDisplay:SetFrameID(frameID)
	if self:GetFrameID() ~= frameID then
		self.frameID = frameID
		self:UpdateEverything()
	end
end

function BrokerDisplay:GetFrameID()
	return self.frameID
end

function BrokerDisplay:GetSettings()
	return Bagnon.FrameSettings:Get(self:GetFrameID())
end
