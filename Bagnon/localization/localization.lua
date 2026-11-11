--[[
	Bagnon Localization Information: English Language
		This file must be present to have partial translations
--]]

local L = LibStub('AceLocale-3.0'):NewLocale('Bagnon', 'enUS', true)

--keybinding text
L.ToggleBags = 'Toggle Inventory'
L.ToggleBank = 'Toggle Bank'
L.ToggleKeys = 'Toggle Keyring'


--system messages
L.NewUser = 'New user detected, default settings loaded'
L.Updated = 'Updated to v%s'
L.UpdatedIncompatible = 'Updating from an incompatible version, defaults loaded'


--slash commands
L.Commands = 'Commands:'
L.CmdShowInventory = 'Toggles the inventory frame'
L.CmdShowBank = 'Toggles the bank frame'
L.CmdShowKeyring = 'Toggles the keyring'
L.CmdShowVersion = 'Prints the current verison'


--frame text
L.TitleBags = '%s\'s Inventory'
L.TitleBank = '%s\'s Bank'
L.TitleKeys = '%s\'s Keys'


--tooltips
L.TipBank = 'Bank'
L.TipChangePlayer = 'Click to view another character\'s items.'
L.TipCleanItems = 'Click to organize items.' -- legacy key
L.TipOrganizeItems = 'Organize the items in this frame.\nRight-Click to choose a sort mode or lock slots.'
L.SortByType = 'By Item Type'
L.SortByName = 'By Name (A-Z)'
L.SortByItemLevel = 'By Item Level'
L.SortByQuality = 'By Quality'
L.SortByItemID = 'By Item ID'
L.SortModeType = 'By Item Type'
L.CurrentSortMode = 'Current: %s'
L.OrganizerActivation = 'Activation: %s + Left-Click'
L.OrganizerActivationNone = 'Activation: Left-Click'
L.OrganizerHoldModifier = 'Hold %s and click the Organize button.'
L.LockItemSlots = 'Lock Item Slots'
L.FinishLocking = 'Finish Locking'
L.LockModeStarted = 'Slot locking mode: click slots to protect them from Organizer. Right-click Organize and choose Finish Locking when done.'
L.LockModeStopped = 'Slot locking mode finished.'
L.LockModeCombat = 'Slot locking mode cannot be activated during combat.'
L.LockModeCombatEnded = 'Slot locking mode ended because combat started.'
L.LockModeButtonHint = 'Slot locking mode is active. Left-click this button to finish.'
L.LockSlotHint = 'Click to protect this slot from Organizer.'
L.UnlockSlotHint = 'Click to remove Organizer protection from this slot.'
L.SlotProtected = 'Slot protected from Organizer.'
L.SlotUnprotected = 'Slot no longer protected from Organizer.'
L.TipGoldOnRealm = '%s Totals'
L.TipHideBag = 'Click to hide this bag.'
L.TipHideBags = 'Click to hide the bag frame.'
L.TipHideSearch = 'Click to hide the search frame.'
L.TipPurchaseBag = 'Click to purchase this bank slot.'
L.TipShowBag = 'Click to show this bag.'
L.TipShowBags = 'Click to show the bag frame.'
L.TipShowMenu = 'Right-Click to configure this frame.'
L.TipShowSearch = 'Click to show the search frame.'
L.TipShowSearch = 'Click to search.'
L.TipShowFrameConfig = 'Click to configure this frame.'
L.TipReorderButton = 'Shift-drag to reorder top action buttons.'
L.TipDoubleClickSearch = 'Alt-Drag to move.\nRight-Click to configure.\nDouble-Click to search.'
L.Total = 'Total'

--databroker plugin tooltips
L.TipShowBank = '<Shift Left Click> to toggle your bank.'
L.TipShowInventory = '<Left Click> to toggle your inventory.'
L.TipShowKeyring = '<Alt Left Click> to toggle your keyring.'
L.TipShowOptions = '<Right Click> to open the options menu.'