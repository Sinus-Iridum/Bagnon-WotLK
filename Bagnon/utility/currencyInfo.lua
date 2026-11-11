--[[
	currencyInfo.lua
		Wrath-era currency discovery helpers used by the Bagnon footer and options.
		Item-based currencies use their real item IDs for counts/icons; Honor/Arena
		follow Blizzard's 3.3.5 Token UI behavior.
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local CurrencyInfo = {}
Bagnon.CurrencyInfo = CurrencyInfo

local FALLBACK_ICON = [[Interface\Icons\INV_Misc_Coin_02]]
local ARENA_ICON = [[Interface\PVPFrame\PVP-ArenaPoints-Icon]]

local function getHonorIcon()
	local faction = UnitFactionGroup and UnitFactionGroup('player')
	if faction == 'Alliance' or faction == 'Horde' then
		return [[Interface\TargetingFrame\UI-PVP-]] .. faction
	end
	return FALLBACK_ICON
end

local function makeKey(name, itemID, extraCurrencyType)
	itemID = tonumber(itemID)
	extraCurrencyType = tonumber(extraCurrencyType) or 0
	if extraCurrencyType == 1 then
		return 'arena'
	elseif extraCurrencyType == 2 then
		return 'honor'
	elseif itemID and itemID > 0 then
		return 'item:' .. itemID
	end
	return 'name:' .. tostring(name or '')
end

local function getFunctionNumber(func)
	if type(func) ~= 'function' then
		return nil
	end

	-- pcall captures the function's first return value into `value` and discards
	-- any additional returns here. This is important on 3.3.5 because passing
	-- GetHonorCurrency()/GetArenaCurrency() directly to tonumber() can forward a
	-- second API return as tonumber's optional base argument.
	local ok, value = pcall(func)
	if ok then
		return tonumber(value)
	end
	return nil
end

local function getSpecialCount(extraCurrencyType, fallback)
	if extraCurrencyType == 1 and GetArenaCurrency then
		return getFunctionNumber(GetArenaCurrency) or tonumber(fallback) or 0
	elseif extraCurrencyType == 2 and GetHonorCurrency then
		return getFunctionNumber(GetHonorCurrency) or tonumber(fallback) or 0
	end
	return tonumber(fallback) or 0
end

local function resolveItemCurrency(itemID, fallbackIcon, fallbackCount)
	itemID = tonumber(itemID)
	if not itemID or itemID <= 0 then
		return fallbackIcon, tonumber(fallbackCount) or 0
	end

	local icon = GetItemIcon and GetItemIcon(itemID) or nil
	local count = GetItemCount and GetItemCount(itemID) or nil
	return icon or fallbackIcon, tonumber(count) or tonumber(fallbackCount) or 0
end

function CurrencyInfo:GetList()
	local results = {}
	if not GetCurrencyListSize or not GetCurrencyListInfo then
		return results
	end

	for index = 1, (GetCurrencyListSize() or 0) do
		-- Exact 3.3.5 Blizzard signature:
		-- name, isHeader, isExpanded, isUnused, isWatched, count,
		-- extraCurrencyType, icon, itemID = GetCurrencyListInfo(index)
		local name, isHeader, isExpanded, isUnused, isWatched, count, extraCurrencyType, icon, itemID = GetCurrencyListInfo(index)
		if name and not isHeader then
			extraCurrencyType = tonumber(extraCurrencyType) or 0
			itemID = tonumber(itemID)

			local resolvedIcon = icon
			local resolvedCount = tonumber(count) or 0
			local texLeft, texRight, texTop, texBottom = 0, 1, 0, 1

			if extraCurrencyType == 1 then
				resolvedIcon = ARENA_ICON
				resolvedCount = getSpecialCount(1, count)
			elseif extraCurrencyType == 2 then
				resolvedIcon = getHonorIcon()
				resolvedCount = getSpecialCount(2, count)
				-- Blizzard crops the faction PvP atlas for the Honor token icon.
				texLeft, texRight, texTop, texBottom = 0.03125, 0.59375, 0.03125, 0.59375
			else
				resolvedIcon, resolvedCount = resolveItemCurrency(itemID, icon, count)
			end

			if not resolvedIcon or resolvedIcon == '' or resolvedIcon == 0 then
				resolvedIcon = FALLBACK_ICON
			end

			table.insert(results, {
				index = index,
				key = makeKey(name, itemID, extraCurrencyType),
				name = name,
				isUnused = isUnused,
				isWatched = isWatched,
				count = resolvedCount,
				extraCurrencyType = extraCurrencyType,
				icon = resolvedIcon,
				itemID = itemID,
				texLeft = texLeft,
				texRight = texRight,
				texTop = texTop,
				texBottom = texBottom,
			})
		end
	end

	table.sort(results, function(a, b)
		return string.lower(a.name or '') < string.lower(b.name or '')
	end)
	return results
end

function CurrencyInfo:GetByKey(key)
	if not key or key == '' then return nil end
	for _, info in ipairs(self:GetList()) do
		if info.key == key then
			return info
		end
	end
	return nil
end

function CurrencyInfo:GetFallbackIcon()
	return FALLBACK_ICON
end
