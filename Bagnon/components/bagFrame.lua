--[[
	bagFrame.lua
		A container object for bags
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon')
local BagFrame = Bagnon.Classy:New('Frame')
Bagnon.BagFrame = BagFrame


--[[ Constructor ]]--

function BagFrame:New(frameID, parent)
	local f = self:Bind(CreateFrame('Frame', nil, parent))
	f:Hide()

	f:SetScript('OnShow', f.OnShow)
	f:SetScript('OnHide', f.OnHide)

	-- Set the ID before creating child bag buttons, but do not call
	-- SetFrameID yet: that method updates visibility and can show this
	-- frame. OnShow -> Layout must not run until self.bags exists.
	f.frameID = frameID
	f:CreateBagSlots()
	f:UpdateEvents()

	-- The owning Bagnon frame must store this object before it is shown.
	-- Showing it here fires OnShow -> BAG_FRAME_UPDATE_SHOWN -> Layout while
	-- Frame:CreateBagFrame() has not assigned self.bagFrame yet.
	return f
end

function BagFrame:CreateBagSlots()
	-- Publish the table before constructing child buttons. Their setup can
	-- trigger callbacks, and Layout must always see a valid collection.
	self.bags = {}

	for i, slotID in self:GetBagSlots() do
		self.bags[i] = Bagnon.Bag:New(slotID, self:GetFrameID(), self)
	end
end


--[[ Messages ]]--

function BagFrame:BAG_FRAME_SHOW(msg, frameID)
	if frameID == self:GetFrameID() then
		self:UpdateShown()
	end
end

function BagFrame:BAG_FRAME_HIDE(msg, frameID)
	if frameID == self:GetFrameID() then
		self:UpdateShown()
	end
end

function BagFrame:BAG_VISUAL_ORDER_UPDATE(msg, frameID)
	if frameID == self:GetFrameID() then
		self:UpdateBagOrder()
	end
end


--[[ Frame Events ]]--

function BagFrame:OnShow()
	self:Layout()
	self:SendMessage('BAG_FRAME_UPDATE_SHOWN', self:GetFrameID())
end

function BagFrame:OnHide()
	self:SendMessage('BAG_FRAME_UPDATE_SHOWN', self:GetFrameID())
end


--[[ Update Methods ]]--

function BagFrame:UpdateShown()
	if self:IsBagFrameShown() then
		if not self:IsShown() then
			UIFrameFadeIn(self, 0.1)
		end
	else
		self:Hide()
	end
end

function BagFrame:UpdateEvents()
	self:UnregisterAllMessages()

	self:RegisterMessage('BAG_FRAME_SHOW')
	self:RegisterMessage('BAG_FRAME_HIDE')
	self:RegisterMessage('BAG_VISUAL_ORDER_UPDATE')
end

function BagFrame:UpdateBagOrder()
	local bySlot = {}
	local previousOrder = {}
	for _, bag in ipairs(self.bags or {}) do
		bySlot[bag:GetID()] = bag
		table.insert(previousOrder, bag)
	end

	local ordered = {}
	for _, slotID in self:GetBagSlots() do
		local bag = bySlot[slotID]
		if bag then
			table.insert(ordered, bag)
			bySlot[slotID] = nil
		end
	end
	-- Keep any unexpected/legacy slots in their previous relative order.
	for _, bag in ipairs(previousOrder) do
		if bySlot[bag:GetID()] then
			table.insert(ordered, bag)
			bySlot[bag:GetID()] = nil
		end
	end
	self.bags = ordered

	if self:IsVisible() then
		self:Layout()
		self:SendMessage('BAG_FRAME_UPDATE_LAYOUT', self:GetFrameID())
	end
end

function BagFrame:Layout()
	if not self:IsVisible() then return end

	local bags = self.bags or {}
	local bagCount = #bags
	if bagCount == 0 then
		-- Empty/custom bag orders are valid; do not index a missing first bag.
		self:SetWidth(0)
		self:SetHeight(0)
		return
	end

	local width = 0
	local height = 0
	local spacing = self:GetSpacing()
	local padding = self:GetPadding()

	width = bags[1]:GetWidth() * bagCount + spacing * (bagCount - 1) + padding * 2
	height = bags[1]:GetHeight() + padding * 2

	local prev
	for i, bag in self:GetBags() do
		bag:ClearAllPoints()
		if prev then
			bag:SetPoint('LEFT', prev, 'RIGHT', spacing, 0)
		else
			bag:SetPoint('LEFT', padding, 0)
		end
		bag:Show()
		prev = bag
	end

	self:SetWidth(width)
	self:SetHeight(height)
end


--[[ Properties ]]--

function BagFrame:SetFrameID(frameID)
	if self:GetFrameID() ~= frameID then
		self.frameID = frameID
		self:UpdateShown()
	end
end

function BagFrame:GetFrameID()
	return self.frameID
end

function BagFrame:GetBags()
	return ipairs(self.bags or {})
end


--[[ Frame Settings ]]--

function BagFrame:GetSettings()
	return Bagnon.FrameSettings:Get(self:GetFrameID())
end

function BagFrame:IsBagFrameShown()
	return self:GetSettings():IsBagFrameShown()
end

function BagFrame:GetSpacing()
	return 4
end

function BagFrame:GetPadding()
	return 0
end

function BagFrame:GetBagSlots()
	return ipairs(self:GetSettings():GetBagFrameOrder())
end