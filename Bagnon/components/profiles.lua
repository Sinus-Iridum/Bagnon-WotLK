--[[
	profiles.lua
		Account-wide configuration profiles with a per-character active profile.
		Legacy BagnonGlobalSettings/BagnonFrameSettings are imported automatically.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local Profiles = {}
Bagnon.Profiles = Profiles

local PROFILE_SCHEMA = 1
local DEFAULT_PROFILE = 'Default'

local function addonVersion()
	return GetAddOnMetadata('Bagnon', 'Version') or '2.13.3'
end

local function deepCopy(value, seen)
	if type(value) ~= 'table' then
		return value
	end

	seen = seen or {}
	if seen[value] then
		return seen[value]
	end

	local copy = {}
	seen[value] = copy
	for k, v in pairs(value) do
		copy[deepCopy(k, seen)] = deepCopy(v, seen)
	end
	return copy
end

local function deepEqual(a, b, seen)
	if a == b then
		return true
	end
	if type(a) ~= type(b) then
		return false
	end
	if type(a) ~= 'table' then
		return false
	end

	seen = seen or {}
	seen[a] = seen[a] or {}
	if seen[a][b] then
		return true
	end
	seen[a][b] = true

	for k, v in pairs(a) do
		if not deepEqual(v, b[k], seen) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end

local function trim(name)
	if type(name) ~= 'string' then
		return ''
	end
	return (name:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function hasLegacyFrames(db)
	return type(db) == 'table' and type(db.frames) == 'table' and next(db.frames) ~= nil
end

function Profiles:NewProfile(settings, frameSettings)
	local profile = {
		settings = type(settings) == 'table' and deepCopy(settings) or {},
		frameSettings = type(frameSettings) == 'table' and deepCopy(frameSettings) or {},
	}

	profile.settings.version = profile.settings.version or addonVersion()
	profile.frameSettings.version = profile.frameSettings.version or addonVersion()
	profile.frameSettings.frames = profile.frameSettings.frames or {}
	return profile
end

function Profiles:MakeUniqueName(base)
	local root = self:GetRoot()
	if not root.profiles[base] then
		return base
	end

	local i = 2
	while root.profiles[base .. ' ' .. i] do
		i = i + 1
	end
	return base .. ' ' .. i
end

function Profiles:GetLegacyProfileName()
	local player = UnitName('player') or 'Character'
	local realm = GetRealmName and GetRealmName() or nil
	if realm and realm ~= '' then
		return self:MakeUniqueName('Legacy - ' .. player .. ' (' .. realm .. ')')
	end
	return self:MakeUniqueName('Legacy - ' .. player)
end

function Profiles:Initialize()
	if self.initialized then
		return
	end
	self.initialized = true

	local legacySettings = _G.BagnonGlobalSettings
	local legacyFrames = _G.BagnonFrameSettings
	local root = _G.BagnonProfiles
	local character = _G.BagnonCharacterSettings

	if type(root) ~= 'table' or root.schema ~= PROFILE_SCHEMA or type(root.profiles) ~= 'table' then
		root = {
			schema = PROFILE_SCHEMA,
			profiles = {},
		}
		root.profiles[DEFAULT_PROFILE] = self:NewProfile(legacySettings, legacyFrames)
		_G.BagnonProfiles = root

		character = type(character) == 'table' and character or {}
		character.profile = DEFAULT_PROFILE
		character.migrationVersion = PROFILE_SCHEMA
		_G.BagnonCharacterSettings = character
	else
		if not root.profiles[DEFAULT_PROFILE] then
			root.profiles[DEFAULT_PROFILE] = self:NewProfile()
		end

		character = type(character) == 'table' and character or {}
		local selected = character.profile
		if type(selected) ~= 'string' or not root.profiles[selected] then
			selected = DEFAULT_PROFILE
		end

		-- Every old character had its own BagnonFrameSettings.  Preserve a
		-- different legacy layout as a dedicated account-wide profile instead
		-- of allowing it to overwrite the already-migrated Default profile.
		if (character.migrationVersion or 0) < PROFILE_SCHEMA and hasLegacyFrames(legacyFrames) then
			local selectedProfile = root.profiles[selected] or root.profiles[DEFAULT_PROFILE]
			if not deepEqual(legacyFrames, selectedProfile.frameSettings or {}) then
				local name = self:GetLegacyProfileName()
				local profile = self:NewProfile(selectedProfile.settings, legacyFrames)
				root.profiles[name] = profile
				selected = name
			end
		end

		character.profile = selected
		character.migrationVersion = PROFILE_SCHEMA
		_G.BagnonCharacterSettings = character
	end

	-- These variables remain declared in the TOC only as migration hooks for
	-- characters that have not logged in since profiles were introduced.
	-- Once imported, nil keeps them from being serialized again.
	_G.BagnonGlobalSettings = nil
	_G.BagnonFrameSettings = nil
end

function Profiles:GetRoot()
	self:Initialize()
	return _G.BagnonProfiles
end

function Profiles:GetCharacterDB()
	self:Initialize()
	return _G.BagnonCharacterSettings
end

function Profiles:GetDefaultProfileName()
	return DEFAULT_PROFILE
end

function Profiles:GetActiveProfileName()
	local root = self:GetRoot()
	local character = self:GetCharacterDB()
	local name = character.profile
	if not root.profiles[name] then
		name = DEFAULT_PROFILE
		character.profile = name
	end
	return name
end

function Profiles:GetProfile(name)
	return self:GetRoot().profiles[name]
end

function Profiles:GetActiveProfile()
	return self:GetProfile(self:GetActiveProfileName())
end

function Profiles:GetActiveSettings()
	local profile = self:GetActiveProfile()
	profile.settings = profile.settings or {version = addonVersion()}
	profile.settings.version = profile.settings.version or addonVersion()
	return profile.settings
end

function Profiles:GetActiveFrameSettings()
	local profile = self:GetActiveProfile()
	profile.frameSettings = profile.frameSettings or {version = addonVersion(), frames = {}}
	profile.frameSettings.version = profile.frameSettings.version or addonVersion()
	profile.frameSettings.frames = profile.frameSettings.frames or {}
	return profile.frameSettings
end

function Profiles:GetProfileNames()
	local names = {}
	for name in pairs(self:GetRoot().profiles) do
		table.insert(names, name)
	end
	table.sort(names, function(a, b)
		if a == b then return false end
		if a == DEFAULT_PROFILE then return true end
		if b == DEFAULT_PROFILE then return false end
		return string.lower(a) < string.lower(b)
	end)
	return names
end


function Profiles:ApplyActiveProfile()
	-- Clear profile-sensitive caches, then rebuild any live Bagnon frames in
	-- place. This avoids the old forced ReloadUI() profile switch.
	if Bagnon.Settings then
		Bagnon.Settings.framesToEnable = nil
		Bagnon.Settings.enableBlizzardBagPassThrough = nil
	end

	if Bagnon.FrameSettings and Bagnon.FrameSettings.objects then
		for _, settings in pairs(Bagnon.FrameSettings.objects) do
			settings.db = nil
		end
	end

	if Bagnon.SavedFrameSettings and Bagnon.SavedFrameSettings.objects then
		for _, settings in pairs(Bagnon.SavedFrameSettings.objects) do
			settings.frameDB = nil
			settings.profileName = nil
			settings.versionChecked = nil
		end
	end

	for _, frame in pairs(Bagnon.frames or {}) do
		local frameID = frame:GetFrameID()
		if Bagnon.Settings and Bagnon.Settings:IsFrameEnabled(frameID) then
			frame:Rescale()
			frame:UpdateEverything()
		else
			if Bagnon.FrameSettings then
				Bagnon.FrameSettings:Get(frameID):Hide(true)
			end
			frame:Hide()
		end
	end

	-- Frame rebuilding handles geometry, but item buttons subscribe to the
	-- normal settings messages for visual state. Re-broadcast the active
	-- profile's global settings so a live profile switch also updates borders,
	-- empty-slot textures, bag colours and related controls immediately.
	if Bagnon.Callbacks and Bagnon.Settings then
		local settings = Bagnon.Settings
		Bagnon.Callbacks:SendMessage('ITEM_HIGHLIGHT_QUALITY_UPDATE', settings:HighlightingItemsByQuality())
		Bagnon.Callbacks:SendMessage('ITEM_HIGHLIGHT_QUEST_UPDATE', settings:HighlightingQuestItems())
		Bagnon.Callbacks:SendMessage('ITEM_HIGHLIGHT_OPACITY_UPDATE', settings:GetHighlightOpacity())
		Bagnon.Callbacks:SendMessage('SHOW_EMPTY_ITEM_SLOT_TEXTURE_UPDATE', settings:ShowingEmptyItemSlotTextures())
		Bagnon.Callbacks:SendMessage('ITEM_SLOT_COLOR_ENABLED_UPDATE', settings:ColoringBagSlots())
		for _, slotType in ipairs({'ammo', 'trade', 'shard', 'keyring'}) do
			Bagnon.Callbacks:SendMessage('ITEM_SLOT_COLOR_UPDATE', slotType, settings:GetItemSlotColor(slotType))
		end
		Bagnon.Callbacks:SendMessage('LOCK_FRAME_POSITIONS_UPDATE', settings:AreFramePositionsLocked())
		Bagnon.Callbacks:SendMessage('BLIZZARD_BAG_PASSTHROUGH_UPDATE', settings:IsBlizzardBagPassThroughEnabled())
		Bagnon.Callbacks:SendMessage('MENU_BUTTON_LOCK_UPDATE', settings:AreMenuButtonOrdersLocked())
		Bagnon.Callbacks:SendMessage('ORGANIZER_MODIFIER_UPDATE', settings:GetOrganizerModifier())
		Bagnon.Callbacks:SendMessage('OWNERSHIP_TOOLTIPS_UPDATE', settings:OwnershipTooltipsEnabled())
		for _, frameID in ipairs({'inventory', 'bank', 'keys', 'guildbank'}) do
			Bagnon.Callbacks:SendMessage('ENABLE_FRAME_UPDATE', frameID, settings:IsFrameEnabled(frameID))
		end
		Bagnon.Callbacks:SendMessage('PROFILE_CHANGED', self:GetActiveProfileName())
	end
end

function Profiles:SetActiveProfile(name)
	if not self:GetProfile(name) then
		return false, 'Profile does not exist.'
	end
	self:GetCharacterDB().profile = name
	self:ApplyActiveProfile()
	return true
end

function Profiles:CreateProfile(name, sourceName)
	name = trim(name)
	if name == '' then
		return false, 'Enter a profile name.'
	end
	if self:GetProfile(name) then
		return false, 'A profile with that name already exists.'
	end

	local source = sourceName and self:GetProfile(sourceName)
	if source then
		self:GetRoot().profiles[name] = deepCopy(source)
	else
		self:GetRoot().profiles[name] = self:NewProfile()
	end
	return true, name
end

function Profiles:DeleteProfile(name)
	if name == DEFAULT_PROFILE then
		return false, 'The Default profile cannot be deleted.'
	end
	if not self:GetProfile(name) then
		return false, 'Profile does not exist.'
	end

	local wasActive = self:GetActiveProfileName() == name
	self:GetRoot().profiles[name] = nil
	if wasActive then
		self:GetCharacterDB().profile = DEFAULT_PROFILE
		self:ApplyActiveProfile()
	end
	return true
end

function Profiles:ResetProfile(name)
	if not self:GetProfile(name) then
		return false, 'Profile does not exist.'
	end
	self:GetRoot().profiles[name] = self:NewProfile()
	if self:GetActiveProfileName() == name then
		self:ApplyActiveProfile()
	end
	return true
end
