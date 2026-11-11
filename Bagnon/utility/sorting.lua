--[[
	sorting.lua
		Client side bag sorting algorithm
--]]

--local Search = LibStub('ItemSearch-1.3')
local Sort = Bagnon:NewModule('Sorting')
Bagnon.Sorting = Sort
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon')
local TimerFrame

Sort.Modes = {
  type = {
    {key = 'class'}, {key = 'subclass'}, {key = 'quality'},
    {key = 'level'}, {key = 'name', ascending = true},
    {key = 'id', ascending = true}, {key = 'count'},
  },
  name = {
    {key = 'name', ascending = true}, {key = 'quality'},
    {key = 'level'}, {key = 'id', ascending = true}, {key = 'count'},
  },
  level = {
    {key = 'level'}, {key = 'quality'}, {key = 'class'},
    {key = 'subclass'}, {key = 'name', ascending = true},
    {key = 'id', ascending = true},
  },
  quality = {
    {key = 'quality'}, {key = 'level'}, {key = 'class'},
    {key = 'subclass'}, {key = 'name', ascending = true},
    {key = 'id', ascending = true},
  },
  id = {
    {key = 'id', ascending = true}, {key = 'name', ascending = true},
    {key = 'count'},
  },
}


Sort.init = false

-- Organizer slot locks are character-specific, not profile settings.  A lock
-- belongs to a physical bag/slot on this character and must not leak into a
-- different character merely because they share a configuration profile.
function Sort:GetCharacterLocks()
  if not Bagnon.Profiles or not Bagnon.Profiles.GetCharacterDB then
    return {}
  end

  local character = Bagnon.Profiles:GetCharacterDB()
  character.organizerLocks = type(character.organizerLocks) == 'table' and character.organizerLocks or {}
  return character.organizerLocks
end

function Sort:IsSlotLocked(frameID, bag, slot)
  if not frameID or type(bag) ~= 'number' or type(slot) ~= 'number' then
    return false
  end

  local locks = self:GetCharacterLocks()
  local frameLocks = locks[frameID]
  local bagLocks = frameLocks and frameLocks[bag]
  return bagLocks and bagLocks[slot] == true or false
end

function Sort:SetSlotLocked(frameID, bag, slot, locked)
  if not frameID or type(bag) ~= 'number' or type(slot) ~= 'number' then
    return false
  end

  locked = locked and true or false
  local current = self:IsSlotLocked(frameID, bag, slot)
  if current == locked then
    return current
  end

  local locks = self:GetCharacterLocks()
  if locked then
    locks[frameID] = locks[frameID] or {}
    locks[frameID][bag] = locks[frameID][bag] or {}
    locks[frameID][bag][slot] = true
  else
    local frameLocks = locks[frameID]
    local bagLocks = frameLocks and frameLocks[bag]
    if bagLocks then
      bagLocks[slot] = nil
      if not next(bagLocks) then frameLocks[bag] = nil end
      if not next(frameLocks) then locks[frameID] = nil end
    end
  end

  if Bagnon.Callbacks then
    Bagnon.Callbacks:SendMessage('ITEM_SLOT_LOCK_STATE_UPDATE', frameID, bag, slot, locked)
  end
  return locked
end

function Sort:ToggleSlotLock(frameID, bag, slot)
  if not self:IsLockMode(frameID) then
    return false
  end

  local locked = self:SetSlotLocked(frameID, bag, slot, not self:IsSlotLocked(frameID, bag, slot))
  local message = locked and L.SlotProtected or L.SlotUnprotected
  if UIErrorsFrame and UIErrorsFrame.AddMessage then
    UIErrorsFrame:AddMessage(message, 1, 0.82, 0.1, 1)
  elseif DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage(message)
  end
  return locked
end

function Sort:IsLockMode(frameID)
  return self.lockModeFrameID ~= nil and (not frameID or self.lockModeFrameID == frameID)
end

function Sort:StartLockMode(frameID)
  if type(frameID) ~= 'string' then
    return false
  end

  local frame = Bagnon.GetFrame and Bagnon:GetFrame(frameID)
  local itemFrame = frame and frame.GetItemFrame and frame:GetItemFrame()
  if not itemFrame or itemFrame:IsCached() then
    return false
  end

  if InCombatLockdown and InCombatLockdown() then
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
      UIErrorsFrame:AddMessage(L.LockModeCombat, 1, 0.35, 0.35, 1)
    end
    return false
  end

  if self.lockModeFrameID == frameID then
    return true
  end

  if self.lockModeFrameID then
    self:StopLockMode()
  end

  -- Do not let a previously scheduled Organizer pass continue while the
  -- player is selecting protected slots.
  if TimerFrame and TimerFrame:IsShown() then
    self:Stop()
  end

  self.lockModeFrameID = frameID
  if Bagnon.Callbacks then
    Bagnon.Callbacks:SendMessage('ITEM_LOCK_MODE_UPDATE', frameID, true)
  end

  if UIErrorsFrame and UIErrorsFrame.AddMessage then
    UIErrorsFrame:AddMessage(L.LockModeStarted, 1, 0.82, 0.1, 1)
  elseif DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage(L.LockModeStarted)
  end
  return true
end

function Sort:StopLockMode(frameID, quiet)
  local activeFrame = self.lockModeFrameID
  if not activeFrame or (frameID and frameID ~= activeFrame) then
    return false
  end

  self.lockModeFrameID = nil
  if Bagnon.Callbacks then
    Bagnon.Callbacks:SendMessage('ITEM_LOCK_MODE_UPDATE', activeFrame, false)
  end

  if not quiet then
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
      UIErrorsFrame:AddMessage(L.LockModeStopped, 0.6, 1, 0.6, 1)
    elseif DEFAULT_CHAT_FRAME then
      DEFAULT_CHAT_FRAME:AddMessage(L.LockModeStopped)
    end
  end
  return true
end

function Sort:ToggleLockMode(frameID)
  if self:IsLockMode(frameID) then
    return self:StopLockMode(frameID)
  end
  return self:StartLockMode(frameID)
end

-- Bagnon's sorter only needs a tiny delayed callback between moves.  Keep
-- that scheduler private instead of embedding AceTimer-3.0, because LibStub
-- libraries are global and a newer embedded AceTimer can replace the copy
-- used by unrelated legacy addons.
TimerFrame = CreateFrame('Frame')
TimerFrame:Hide()
TimerFrame.elapsed = 0
TimerFrame.delay = 0

TimerFrame:SetScript('OnUpdate', function(self, elapsed)
  self.elapsed = self.elapsed + elapsed
  if self.elapsed >= self.delay then
    self:Hide()
    self.elapsed = 0
    Sort:Run()
  end
end)

-- Use a plain event frame rather than AceEvent on the Sorting module; the
-- legacy addon does not embed AceEvent into its modules.
local CombatFrame = CreateFrame('Frame')
CombatFrame:RegisterEvent('PLAYER_REGEN_DISABLED')
CombatFrame:SetScript('OnEvent', function()
  if Sort.lockModeFrameID then
    Sort:StopLockMode(nil, true)
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
      UIErrorsFrame:AddMessage(L.LockModeCombatEnded, 1, 0.35, 0.35, 1)
    end
  end
end)

function Sort:ScheduleRun(delay)
  TimerFrame.delay = delay or 0.05
  TimerFrame.elapsed = 0
  TimerFrame:Show()
end

function Sort:CancelScheduledRun()
  TimerFrame:Hide()
  TimerFrame.elapsed = 0
end

function Sort:Init()
  Sort.init = true
  Sort.Classes = {}
  for i, itemClass in ipairs({GetAuctionItemClasses()}) do
    local subClasses = {}
    for j, subClass in ipairs({GetAuctionItemSubClasses(i)}) do
      subClasses[subClass] = j
    end
    Sort.Classes[itemClass] = {index = i, subClasses = subClasses}
  end
end


--[[ Process ]]--

function Sort:Start(itemFrame, mode)
  if not self:CanRun() or not itemFrame then
    return
  end

  local frameID = itemFrame:GetFrameID()
  if self:IsLockMode(frameID) then
    return false
  elseif self.lockModeFrameID then
    self:StopLockMode()
  end

  if not self.init then
    self:Init()
  end

  self.itemFrame = itemFrame
  self.mode = self.Modes[mode] and mode or 'type'
  self.rules = self.Modes[self.mode]
  --self:SendMessage('SORTING_STATUS', itemFrame)
  self:Run()
end

function Sort:Run()
  if self:CanRun() then
    ClearCursor()
    self:Iterate()
  else
    self:Stop()
  end
end

function Sort:Iterate()
  local spaces = self:GetSpaces()
  local families = self:GetFamilies(spaces)
  local updateRequired = false
  local stackable = function(item)
    return (item.count or 1) < (item.stack or 1)
  end

  for k, target in pairs(spaces) do
    local item = target.item
    if item.id and stackable(item) then
      for j = k+1, #spaces do
        local from = spaces[j]
        local other = from.item

        if item.id == other.id and stackable(other) then
          if self:Move(from, target) then
            updateRequired = true
          end
        end
      end
    end
  end

  local moveDistance = function(item, goal)
    return math.abs(item.space.index - goal.index)
  end

  for _, family in ipairs(families) do
    local order, spaces = self:GetOrder(spaces, family)
    local n = min(#order, #spaces)

    for index = 1, n do
      local goal = spaces[index]
      local item = order[index]
      item.sorted = true

      if item.space ~= goal then
        local distance = moveDistance(item, goal)

        for j = index, n do
          local other = order[j]
          if other.id == item.id and other.count == item.count then
            local d = moveDistance(other, spaces[j])
            if d > distance then
              item = other
              distance = d
            end
          end
        end

        if self:Move(item.space, goal) then
          updateRequired = true
        end
      end
    end
  end

  if updateRequired then
    self:ScheduleRun(0.05)
  else
    self:Stop()
  end

end

function Sort:Stop()
  self:CancelScheduledRun()
  self.itemFrame:SendMessage('SORTING_STATUS')
end


--[[ Data Structures ]]--

function Sort:GetSpaces()
  local spaces = {}
  local itemFrame = self.itemFrame
  local frameID = itemFrame:GetFrameID()
  for _, bag in itemFrame:GetVisibleBags() do
    local family = Bagnon.BagSlotInfo:GetBagType(itemFrame:GetPlayer(), bag)
		for slot = 1, itemFrame:GetBagSize(bag) do
      -- Protected slots are deliberately omitted: they can be neither a
      -- sorting source nor a destination for stack consolidation.
      if not self:IsSlotLocked(frameID, bag, slot) then
			  local itemSlot = itemFrame:GetItemSlot(bag, slot)
        local texture, count, locked, quality, readable, lootable, link = itemSlot:GetItemSlotInfo()
        -- A slot currently locked by the game is also left alone. This avoids
        -- fighting in-flight item transfers or temporary container locks.
        if not locked then
          local item = {}
          local space = {index = #spaces, bag = bag, slot = slot, family = family, item = item, locked = false}
          tinsert(spaces, space)
          item.space = space
          if link then
            local itemName, itemLink, itemRarity, itemLevel, itemMinLevel, itemType, itemSubType, itemStackCount = GetItemInfo(link)
            item.class = Sort.Classes[itemType] and Sort.Classes[itemType].index or 0
            item.subclass = Sort.Classes[itemType] and Sort.Classes[itemType].subClasses[itemSubType] or 0
            item.stack = itemStackCount
            item.count = count
            item.id = tonumber(link:match("item:(%d+)")) or 0
            item.locked = locked
            item.quality = quality
            item.icon = texture
            item.level = itemLevel
            item.name = itemName
          end
        end
      end
		end
	end
  --[[
  for _, bag in pairs(self.bags) do
    local link, count, texture = bag:GetBagInfo()
    for slot = 1, (container.count or 0) do
      local item = Bagnon.Bag:GetItemInfo(self.owner, bag, slot)
      tinsert(spaces, {index = #spaces, bag = bag, slot = slot, family = container.family, item = item})

      item.class = item.id and Search:IsQuestItem(item.id) and Enum.ItemClass.Questitem or item.class
      item.space = spaces[#spaces]

      --item.set = item.id and Search:BelongsToSet(item.id) and 0 or 1
    end
  end
  ]]

  return spaces
end

function Sort:GetFamilies(spaces)
  local set = {}
  for _, space in ipairs(spaces) do
    set[space.family] = true
  end

  local list = {}
  for family in pairs(set) do
    tinsert(list, family)
  end

  sort(list, function(a, b) return a > b end)
  return list
end

function Sort:GetOrder(spaces, family)
  local order, slots = {}, {}

  for _, space in ipairs(spaces) do
    local item = space.item
    if item.id and not item.sorted and self:FitsIn(item.id, family) then
      tinsert(order, space.item)
    end

    if space.family == family then
      tinsert(slots, space)
    end
  end

  sort(order, self.Rule)
  return order, slots
end

function Sort:CanRun()
  return not InCombatLockdown() and not UnitIsDead('player')
end

function Sort:FitsIn(id, family)
  if family == 9 then
    return GetItemFamily(id) == 256
  end

  return family == 0 or (bit.band(GetItemFamily(id), family) > 0 and select(9, GetItemInfo(id)) ~= 'INVTYPE_BAG')
end

function Sort.Rule(a, b)
  for _, rule in ipairs(Sort.rules or Sort.Modes.type) do
    local av, bv = a[rule.key], b[rule.key]
    if av == nil then av = type(bv) == 'string' and '' or 0 end
    if bv == nil then bv = type(av) == 'string' and '' or 0 end

    if type(av) == 'string' then av = string.lower(av) end
    if type(bv) == 'string' then bv = string.lower(bv) end

    if av ~= bv then
      if rule.ascending then
        return av < bv
      end
      return av > bv
    end
  end

  if a.space.family ~= b.space.family then
    return a.space.family > b.space.family
  end
  return a.space.index < b.space.index
end

function Sort:Move(from, to)
  local frameID = self.itemFrame and self.itemFrame:GetFrameID()
  if not frameID or from.locked or to.locked
    or self:IsSlotLocked(frameID, from.bag, from.slot)
    or self:IsSlotLocked(frameID, to.bag, to.slot)
    or (from.item and from.item.locked)
    or (to.item and to.item.locked)
    or (to.item.id and not self:FitsIn(to.item.id, from.family)) then
    return false
  end

  ClearCursor()
  PickupContainerItem(from.bag, from.slot)
  PickupContainerItem(to.bag, to.slot)
  ClearCursor()

  from.locked = true
  to.locked = true
  return true
end
