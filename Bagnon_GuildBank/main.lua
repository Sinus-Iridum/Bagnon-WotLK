--[[
	main.lua
		The bagnon driver thingy
--]]

local Bagnon = LibStub('AceAddon-3.0'):GetAddon('Bagnon')
local GuildBank = Bagnon:NewModule('GuildBank', 'AceEvent-3.0')

function GuildBank:OnEnable()
	Bagnon.GuildFrame:New('guildbank')

	self:RegisterEvent('GUILDBANKFRAME_OPENED')
	self:RegisterEvent('GUILDBANKFRAME_CLOSED')
end

function GuildBank:GUILDBANKFRAME_OPENED()
	if Bagnon:IsFrameEnabled('guildbank') then
		Bagnon.FrameSettings:Get('guildbank'):Show()
		QueryGuildBankTab(GetCurrentGuildBankTab())
	else
		Bagnon.FrameSettings:Get('guildbank'):Hide(true)
		Bagnon:LoadBlizzardGuildBankUI()
		if _G.GuildBankFrame_OnEvent and _G.GuildBankFrame then
			_G.GuildBankFrame_OnEvent(_G.GuildBankFrame, 'GUILDBANKFRAME_OPENED')
		end
	end
end

function GuildBank:GUILDBANKFRAME_CLOSED()
	Bagnon.FrameSettings:Get('guildbank'):Hide(true)
	if not Bagnon:IsFrameEnabled('guildbank') and _G.GuildBankFrame_OnEvent and _G.GuildBankFrame then
		_G.GuildBankFrame_OnEvent(_G.GuildBankFrame, 'GUILDBANKFRAME_CLOSED')
	end
end
