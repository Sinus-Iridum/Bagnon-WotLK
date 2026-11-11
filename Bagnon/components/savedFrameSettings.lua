--[[
	savedFrameSettings.lua
		Persistent frame settings
--]]

local SavedFrameSettings = {}
local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
Bagnon.SavedFrameSettings = SavedFrameSettings


--[[---------------------------------------------------------------------------
	Local Functions of Justice
--]]---------------------------------------------------------------------------

local function removeDefaults(tbl, defaults)
	for k, v in pairs(defaults) do
		if type(tbl[k]) == 'table' and type(v) == 'table' then
			removeDefaults(tbl[k], v)

			if next(tbl[k]) == nil then
				tbl[k] = nil
			end
		elseif tbl[k] == v then
			tbl[k] = nil
		end
	end
end

local function copyDefaults(tbl, defaults)
	for k, v in pairs(defaults) do
		if type(v) == 'table' then
			tbl[k] = copyDefaults(tbl[k] or {}, v)
		elseif tbl[k] == nil then
			tbl[k] = v
		end
	end
	return tbl
end


--[[---------------------------------------------------------------------------
	Constructorish
--]]---------------------------------------------------------------------------

SavedFrameSettings.mt = {
	__index = SavedFrameSettings
}

SavedFrameSettings.objects = setmetatable({}, {__index = function(tbl, id)
	local obj = setmetatable({frameID = id}, SavedFrameSettings.mt)
	tbl[id] = obj
	return obj
end})

function SavedFrameSettings:Get(id)
	return self.objects[id]
end


--[[---------------------------------------------------------------------------
	Events
--]]---------------------------------------------------------------------------

--create an event handler
do
	local f = CreateFrame('Frame')
	f:SetScript('OnEvent', function(self, event, ...)
		local action = SavedFrameSettings[event]
		if action then
			action(SavedFrameSettings, event, ...)
		end
	end)

	f:RegisterEvent('PLAYER_LOGOUT')
end

--remove any settings that are set to defaults upon logout
function SavedFrameSettings:PLAYER_LOGOUT()
	self:ClearDefaults()
end


--[[---------------------------------------------------------------------------
	Accessor Methods
--]]---------------------------------------------------------------------------

--get settings for all frames
--only one instance of this for everything (hence the lack of self use)
function SavedFrameSettings:GetGlobalDB()
	local db = Bagnon.Profiles:GetActiveFrameSettings()
	if not self.versionChecked then
		self.versionChecked = true
		if db.version ~= self:GetAddOnVersion() then
			self:UpgradeDB(db)
		end
	end
	return db
end

--get frame specific settings
function SavedFrameSettings:GetDB()
	local profileName = Bagnon.Profiles:GetActiveProfileName()
	if not self.frameDB or self.profileName ~= profileName then
		self.profileName = profileName
		self.frameDB = self:GetGlobalDB().frames[self:GetFrameID()]

		if not self.frameDB then
			self.frameDB = {}
			self:GetGlobalDB().frames[self:GetFrameID()] = self.frameDB
		end

		copyDefaults(self.frameDB, self:GetDefaultSettings())
	end
	return self.frameDB
end

function SavedFrameSettings:GetFrameID()
	return self.frameID
end


--[[---------------------------------------------------------------------------
	Upgrade Methods
--]]---------------------------------------------------------------------------

function SavedFrameSettings:UpgradeDB(db)
	db = db or Bagnon.Profiles:GetActiveFrameSettings()
	local major, minor, bugfix = tostring(db.version or ''):match('(%w+)%.(%w+)%.(%w+)')
	
	--hidden bags upgrade
	for frameID, settings in pairs(db.frames) do
		local hiddenBags = settings.hiddenBags
		if hiddenBags then
			for k, v in pairs(hiddenBags) do
				if tonumber(k) and tonumber(v) then
					hiddenBags[v] = true
					hiddenBags[k] = nil
				end
			end
		end
	end

	db.version = self:GetAddOnVersion()
end

function SavedFrameSettings:IsDBOutOfDate()
	return self:GetDBVersion() ~= self:GetAddOnVersion()
end

function SavedFrameSettings:GetDBVersion()
	return self:GetGlobalDB().version
end

function SavedFrameSettings:GetAddOnVersion()
	return GetAddOnMetadata('Bagnon', 'Version')
end

function SavedFrameSettings:ClearDefaults()
	local db = self:GetGlobalDB()

	for frameID, settings in pairs(db.frames) do
		removeDefaults(settings, self:GetDefaultSettings(frameID))
		
		if next(settings) == nil then
			db.frames[frameID] = nil
		end
	end
end


--[[---------------------------------------------------------------------------
	Update Methods
--]]---------------------------------------------------------------------------

--[[ Frame Color ]]--

--background
function SavedFrameSettings:SetColor(r, g, b, a)
	local color = self:GetDB().frameColor
	color[1] = r
	color[2] = g
	color[3] = b
	color[4] = a
end

function SavedFrameSettings:GetColor()
	local r, g, b, a = unpack(self:GetDB().frameColor)
	return r, g, b, a
end

--border
function SavedFrameSettings:SetBorderColor(r, g, b, a)
	local color = self:GetDB().frameBorderColor
	color[1] = r
	color[2] = g
	color[3] = b
	color[4] = a
end

function SavedFrameSettings:GetBorderColor()
	local r, g, b, a = unpack(self:GetDB().frameBorderColor)
	return r, g, b, a
end


--[[ Frame Position ]]--

function SavedFrameSettings:SetPosition(point, x, y)
	local db = self:GetDB()
	db.point = point
	db.x = x
	db.y = y
end

function SavedFrameSettings:GetPosition()
	local db = self:GetDB()
	return db.point, db.x, db.y
end


--[[ Frame Scale ]]--

function SavedFrameSettings:SetScale(scale)
	self:GetDB().scale = scale
end

function SavedFrameSettings:GetScale()
	return self:GetDB().scale
end


--[[ Frame Opacity ]]--

function SavedFrameSettings:SetOpacity(opacity)
	self:GetDB().opacity = opacity
end

function SavedFrameSettings:GetOpacity()
	return self:GetDB().opacity
end


--[[ Frame Layer]]--

function SavedFrameSettings:SetLayer(layer)
	self:GetDB().frameLayer = layer
end

function SavedFrameSettings:GetLayer()
	return self:GetDB().frameLayer
end


--[[ Frame Components ]]--

-- The separate bag-strip visibility is a profile setting, not a transient
-- FrameSettings object field. Persist it so the user's choice survives logout.
function SavedFrameSettings:SetBagFrameShown(enable)
	self:GetDB().showBagFrame = enable and true or false
end

function SavedFrameSettings:IsBagFrameShown()
	return self:GetDB().showBagFrame and true or false
end

function SavedFrameSettings:SetHasBagFrame(enable)
	self:GetDB().hasBagFrame = enable or false
end

function SavedFrameSettings:HasBagFrame()
	return self:GetDB().hasBagFrame
end

function SavedFrameSettings:SetHasMoneyFrame(enable)
	self:GetDB().hasMoneyFrame = enable or false
end

function SavedFrameSettings:HasMoneyFrame()
	return self:GetDB().hasMoneyFrame
end

function SavedFrameSettings:SetHasDBOFrame(enable)
	self:GetDB().hasDBOFrame = enable or false
end

function SavedFrameSettings:HasDBOFrame()
	return self:GetDB().hasDBOFrame
end

function SavedFrameSettings:SetHasSearchToggle(enable)
	self:GetDB().hasSearchToggle = enable or false
end

function SavedFrameSettings:HasSearchToggle()
	return self:GetDB().hasSearchToggle
end

function SavedFrameSettings:SetHasSortButton(enable)
	self:GetDB().hasSortButton = enable or false
end

function SavedFrameSettings:HasSortButton()
	return self:GetDB().hasSortButton
end

function SavedFrameSettings:SetHasOptionsToggle(enable)
	self:GetDB().hasOptionsToggle = enable or false
end

function SavedFrameSettings:HasOptionsToggle()
	return self:GetDB().hasOptionsToggle
end


--[[ Frame Bags ]]--

--show a bag
function SavedFrameSettings:ShowBag(bag)
	self:GetDB().hiddenBags[bag] = false
end

--hide a bag
function SavedFrameSettings:HideBag(bag)
	self:GetDB().hiddenBags[bag] = true
end

function SavedFrameSettings:IsBagShown(bag)
	return not self:GetDB().hiddenBags[bag]
end

--get all available bags
function SavedFrameSettings:GetBags()
	return self:GetDB().availableBags
end

-- A separate order for the small bag-button strip. The actual container IDs,
-- item-grid order, and sorting order continue to use availableBags unchanged.
function SavedFrameSettings:SetBagFrameOrder(order)
	local db = self:GetDB()
	local available = db.availableBags or {}
	local allowed, seen, result = {}, {}, {}
	for _, bag in ipairs(available) do allowed[bag] = true end

	for _, bag in ipairs(order or {}) do
		if allowed[bag] and not seen[bag] then
			table.insert(result, bag)
			seen[bag] = true
		end
	end
	for _, bag in ipairs(available) do
		if not seen[bag] then
			table.insert(result, bag)
			seen[bag] = true
		end
	end
	db.bagFrameOrder = result
end

function SavedFrameSettings:GetBagFrameOrder()
	local db = self:GetDB()
	local available = db.availableBags or {}
	local saved = db.bagFrameOrder
	if type(saved) ~= 'table' then
		return available
	end

	local allowed, seen, result = {}, {}, {}
	for _, bag in ipairs(available) do allowed[bag] = true end
	for _, bag in ipairs(saved) do
		if allowed[bag] and not seen[bag] then
			table.insert(result, bag)
			seen[bag] = true
		end
	end
	for _, bag in ipairs(available) do
		if not seen[bag] then
			table.insert(result, bag)
			seen[bag] = true
		end
	end
	return result
end

--get all hidden bags
function SavedFrameSettings:GetHiddenBags()
	return self:GetDB().hiddenBags
end


--[[ Item Frame Layout ]]--

--columns
function SavedFrameSettings:SetItemFrameColumns(columns)
	self:GetDB().itemFrameColumns = columns
end

function SavedFrameSettings:GetItemFrameColumns()
	return self:GetDB().itemFrameColumns
end

--spacing
function SavedFrameSettings:SetItemFrameSpacing(spacing)
	self:GetDB().itemFrameSpacing = spacing
end

function SavedFrameSettings:GetItemFrameSpacing()
	return self:GetDB().itemFrameSpacing
end

--bag break layout
function SavedFrameSettings:SetBagBreak(enable)
	self:GetDB().bagBreak = enable
end

function SavedFrameSettings:IsBagBreakEnabled()
	return self:GetDB().bagBreak
end


--[[ Item Frame Slot Ordering ]]--

-- Legacy compatibility.  Older Bagnon profiles only knew a boolean reverse
-- bag-sequence option.  The virtual inventory layout supersedes it, but the
-- field remains readable so existing profiles migrate naturally the first
-- time the new setting is queried.
function SavedFrameSettings:SetReverseSlotOrder(enable)
	self:GetDB().reverseSlotOrder = enable and true or false
end

function SavedFrameSettings:IsSlotOrderReversed()
	return self:GetItemLayoutMode() == 'bagreverse'
end

local VALID_ITEM_LAYOUT_MODES = {
	natural = true,
	bagreverse = true, -- historical behavior: reverse bag groups, keep slots inside each bag natural
	reverse = true,    -- full virtual reversal: reverse every physical slot
	custom = true,
}

function SavedFrameSettings:SetItemLayoutMode(mode)
	mode = tostring(mode or 'natural'):lower()
	if not VALID_ITEM_LAYOUT_MODES[mode] then
		mode = 'natural'
	end
	local db = self:GetDB()
	db.itemLayoutMode = mode
	-- Once the explicit mode exists, retire the ambiguous legacy flag so there
	-- is only one source of truth.
	db.reverseSlotOrder = false
end

function SavedFrameSettings:GetItemLayoutMode()
	local db = self:GetDB()
	local mode = db.itemLayoutMode
	if VALID_ITEM_LAYOUT_MODES[mode] then
		return mode
	end
	if db.reverseSlotOrder then
		-- Preserve the exact pre-v1.05 behavior for legacy profiles. The old
		-- checkbox reversed bag groups only; it never reversed every slot.
		return 'bagreverse'
	end
	return 'natural'
end

function SavedFrameSettings:SetCustomItemSlotOrder(order)
	local db = self:GetDB()
	db.customItemSlotOrder = {}
	local seen = {}
	for _, key in ipairs(order or {}) do
		key = tostring(key or '')
		if key ~= '' and not seen[key] then
			table.insert(db.customItemSlotOrder, key)
			seen[key] = true
		end
	end
end

function SavedFrameSettings:GetCustomItemSlotOrder()
	local source = self:GetDB().customItemSlotOrder
	local result = {}
	if type(source) == 'table' then
		for _, key in ipairs(source) do
			table.insert(result, tostring(key))
		end
	end
	return result
end

function SavedFrameSettings:ClearCustomItemSlotOrder()
	self:GetDB().customItemSlotOrder = nil
end


--[[ Organize / Menu Button Preferences ]]--

function SavedFrameSettings:SetSortMode(mode)
	self:GetDB().sortMode = mode
end

function SavedFrameSettings:GetSortMode()
	return self:GetDB().sortMode or 'type'
end

function SavedFrameSettings:SetMenuButtonOrder(order)
	local db = self:GetDB()
	db.menuButtonOrder = {}
	for i, key in ipairs(order or {}) do
		db.menuButtonOrder[i] = key
	end
end

function SavedFrameSettings:GetMenuButtonOrder()
	return self:GetDB().menuButtonOrder
end


--[[ LibDataBroker Display Slots ]]--

local MAX_BROKER_SLOTS = 20

function SavedFrameSettings:SetBrokerDisplayObjectAt(index, objectName)
	index = tonumber(index)
	if not index or index < 1 or index > MAX_BROKER_SLOTS then return end
	local db = self:GetDB()
	db.dataBrokerObjects = db.dataBrokerObjects or {}
	if objectName == '' then objectName = nil end
	db.dataBrokerObjects[index] = objectName

	-- Keep the legacy field synchronized with slot 1 for older profile data
	-- and any external code that still reads it.
	if index == 1 then
		db.dataBrokerObject = objectName
	end
end

function SavedFrameSettings:GetBrokerDisplayObjectAt(index)
	index = tonumber(index)
	if not index or index < 1 or index > MAX_BROKER_SLOTS then return nil end
	local db = self:GetDB()
	if type(db.dataBrokerObjects) == 'table' and db.dataBrokerObjects[index] then
		return db.dataBrokerObjects[index]
	end
	if index == 1 then
		return db.dataBrokerObject
	end
end

function SavedFrameSettings:SetBrokerDisplayObject(objectName)
	self:SetBrokerDisplayObjectAt(1, objectName)
end

function SavedFrameSettings:GetBrokerDisplayObject()
	return self:GetBrokerDisplayObjectAt(1)
end

function SavedFrameSettings:GetMaxBrokerSlots()
	return MAX_BROKER_SLOTS
end


--[[ Currency Display Slots ]]--

local MAX_CURRENCY_SLOTS = 20

function SavedFrameSettings:SetCurrencyDisplayAt(index, currencyKey)
	index = tonumber(index)
	if not index or index < 1 or index > MAX_CURRENCY_SLOTS then return end
	local db = self:GetDB()
	db.currencyDisplays = db.currencyDisplays or {}
	if currencyKey == '' then currencyKey = nil end
	db.currencyDisplays[index] = currencyKey
end

function SavedFrameSettings:GetCurrencyDisplayAt(index)
	index = tonumber(index)
	if not index or index < 1 or index > MAX_CURRENCY_SLOTS then return nil end
	local db = self:GetDB()
	return type(db.currencyDisplays) == 'table' and db.currencyDisplays[index] or nil
end

function SavedFrameSettings:GetMaxCurrencySlots()
	return MAX_CURRENCY_SLOTS
end


--[[---------------------------------------------------------------------------
	Frame Defaults
--]]---------------------------------------------------------------------------

--generic
function SavedFrameSettings:GetDefaultSettings(frameID)
	local frameID = frameID or self:GetFrameID()

	if frameID == 'keys' then
		return self:GetDefaultKeyRingSettings()
	elseif frameID == 'bank' then
		return self:GetDefaultBankSettings()
	elseif frameID == 'guildbank' then
		return self:GetDefaultGuildBankSettings()
	end

	return self:GetDefaultInventorySettings()
end

--inventory
function SavedFrameSettings:GetDefaultInventorySettings()
	local defaults = SavedFrameSettings.invDefaults or {
		--bag settings
		availableBags = {BACKPACK_CONTAINER, 1, 2, 3, 4, KEYRING_CONTAINER},
		bagFrameOrder = {BACKPACK_CONTAINER, 1, 2, 3, 4, KEYRING_CONTAINER},
	
		hiddenBags = {			
			[BACKPACK_CONTAINER] = false,
			[1] = false,
			[2] = false,
			[3] = false,
			[4] = false,
			[KEYRING_CONTAINER] = true,
		},

		--frame
		frameColor = {0, 0, 0, 0.5},
		frameBorderColor = {1, 1, 1, 1},
		scale = 1,
		opacity = 1,
		point = 'BOTTOMRIGHT',
		x = 0,
		y = 150,
		frameLayer = 'HIGH',

		--itemFrame
		itemFrameColumns = 8,
		itemFrameSpacing = 2,
		bagBreak = false,

		--optional components
		hasMoneyFrame = true,
		hasBagFrame = true,
		showBagFrame = false,
		hasDBOFrame = true,
		hasSearchToggle = true,
		hasOptionsToggle = true,
		hasKeyringToggle = true,
		hasSortButton = true,
		sortMode = 'type',
		menuButtonOrder = {'player', 'bags', 'organize', 'search'},

		--dbo display object
		dataBrokerObject = 'BagnonLauncher',
		dataBrokerObjects = {'BagnonLauncher'},
		currencyDisplays = {},
		
		--slot ordering
		reverseSlotOrder = false,
	}

	SavedFrameSettings.invDefaults = defaults
	return defaults
end

--bank
function SavedFrameSettings:GetDefaultBankSettings()
	local defaults = SavedFrameSettings.bankDefaults or {
		--bag settings
		availableBags = {BANK_CONTAINER, 5, 6, 7, 8, 9, 10, 11},
		bagFrameOrder = {BANK_CONTAINER, 5, 6, 7, 8, 9, 10, 11},
		hiddenBags = {
			[BANK_CONTAINER] = false,
			[5] = false,
			[6] = false,
			[7] = false,
			[8] = false,
			[9] = false,
			[10] = false,
			[11] = false
		},

		--frame
		frameColor = {0, 0, 0, 0.5},
		frameBorderColor = {1, 1, 0, 1},
		scale = 1,
		opacity = 1,
		point = 'BOTTOMLEFT',
		x = 0,
		y = 150,
		frameLayer = 'HIGH',

		--itemFrame
		itemFrameColumns = 10,
		itemFrameSpacing = 2,
		bagBreak = false,

		--optional components
		hasMoneyFrame = true,
		hasBagFrame = true,
		showBagFrame = false,
		hasDBOFrame = true,
		hasSearchToggle = true,
		hasOptionsToggle = true,
		hasKeyringToggle = false,
		hasSortButton = true,
		sortMode = 'type',
		menuButtonOrder = {'player', 'bags', 'organize', 'search'},

		--dbo display object
		dataBrokerObject = 'BagnonLauncher',
		dataBrokerObjects = {'BagnonLauncher'},
		currencyDisplays = {},
		
		--slot ordering
		reverseSlotOrder = false,
	}
	SavedFrameSettings.bankDefaults = defaults
	return defaults
end

--keys
function SavedFrameSettings:GetDefaultKeyRingSettings()
	local defaults = SavedFrameSettings.keyDefaults or {
		--bag settings
		availableBags = {KEYRING_CONTAINER},
		hiddenBags = {
			[KEYRING_CONTAINER] = false
		},

		--frame,
		frameColor = {0, 0, 0, 0.5},
		frameBorderColor = {0, 1, 1, 1},
		scale = 1,
		opacity = 1,
		point = 'BOTTOMRIGHT',
		x = -350,
		y = 150,
		frameLayer = 'HIGH',

		--itemFrame
		itemFrameColumns = 4,
		itemFrameSpacing = 2,
		bagBreak = false,

		--optional components
		hasMoneyFrame = false,
		hasBagFrame = false,
		hasDBOFrame = false,
		hasSearchToggle = false,
		hasOptionsToggle = true,
		hasKeyringToggle = false,
		hasSortButton = false,
		sortMode = 'type',
		menuButtonOrder = {'player', 'bags', 'organize', 'search'},

		--dbo display object
		dataBrokerObject = 'BagnonLauncher',
		dataBrokerObjects = {'BagnonLauncher'},
		currencyDisplays = {},
		
		--slot ordering
		reverseSlotOrder = false,
	}
	SavedFrameSettings.keyDefaults = defaults
	return defaults
end

function SavedFrameSettings:GetDefaultGuildBankSettings()
	return self:GetDefaultInventorySettings()
end