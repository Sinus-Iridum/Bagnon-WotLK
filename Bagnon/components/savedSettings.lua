--[[
	savedSettings.lua
		Persistent non-frame settings for the active Bagnon profile.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local L = LibStub('AceLocale-3.0'):GetLocale('Bagnon')
local SavedSettings = {}
Bagnon.SavedSettings = SavedSettings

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

function SavedSettings:GetDB()
	local db = Bagnon.Profiles:GetActiveSettings()
	if db.version and db.version ~= self:GetAddOnVersion() then
		self:UpgradeDB(db)
	else
		db.version = db.version or self:GetAddOnVersion()
	end
	copyDefaults(db, self:GetDefaultSettings())
	return db
end

function SavedSettings:GetDefaultSettings()
	self.defaults = self.defaults or {
		highlightItemsByQuality = true,
		highlightQuestItems = true,
		showEmptyItemSlotTexture = true,
		lockFramePositions = false,
		lockMenuButtonOrder = false,
		organizerModifier = 'ALT',
		colorBagSlots = true,
		showOwnershipTooltips = true,

		enableBlizzardBagPassThrough = false,

		enabledFrames = {
			inventory = true,
			bank = true,
			keys = true,
			guildbank = true,
		},

		autoDisplayEvents = {
			inventory = {
				ah = false,
				bank = true,
				vendor = true,
				mail = true,
				guildbank = true,
				trade = false,
				craft = false,
				player = false
			},
		},

		slotColors = {
			ammo = {0.7, 0.7, 1},
			trade = {0.5, 1, 0.5},
			shard = {0.9, 0.7, 1},
			keyring = {1, 0.8, 0},
		},

		highlightOpacity = 0.5,
	}
	return self.defaults
end

function SavedSettings:UpgradeDB(db)
	db = db or Bagnon.Profiles:GetActiveSettings()
	local major, minor, bugfix = tostring(db.version or ''):match('(%w+)%.(%w+)%.(%w+)')
	minor, bugfix = tonumber(minor), tonumber(bugfix)

	if minor and bugfix and minor <= 6 and bugfix <= 2 then
		local autoDisplayEvents = db.autoDisplayEvents
		if autoDisplayEvents then
			for i = 1, #autoDisplayEvents do
				autoDisplayEvents[i] = nil
			end
		end
	end

	db.version = self:GetAddOnVersion()
end

function SavedSettings:IsDBOutOfDate()
	return self:GetDBVersion() ~= self:GetAddOnVersion()
end

function SavedSettings:GetDBVersion()
	return Bagnon.Profiles:GetActiveSettings().version
end

function SavedSettings:GetAddOnVersion()
	return GetAddOnMetadata('Bagnon', 'Version')
end

do
	local f = CreateFrame('Frame')
	f:SetScript('OnEvent', function(self, event, ...)
		local action = SavedSettings[event]
		if action then
			action(SavedSettings, event, ...)
		end
	end)
	f:RegisterEvent('PLAYER_LOGOUT')
end

function SavedSettings:PLAYER_LOGOUT()
	self:ClearDefaults()
end

function SavedSettings:ClearDefaults()
	local db = Bagnon.Profiles:GetActiveSettings()
	removeDefaults(db, self:GetDefaultSettings())
end

function SavedSettings:SetShowFrameAtEvent(frameID, event, enable)
	local db = self:GetDB()
	db.autoDisplayEvents[frameID] = db.autoDisplayEvents[frameID] or {}
	db.autoDisplayEvents[frameID][event] = enable and true or false
end

function SavedSettings:IsFrameShownAtEvent(frameID, event)
	local db = self:GetDB()
	return db.autoDisplayEvents[frameID] and db.autoDisplayEvents[frameID][event]
end
