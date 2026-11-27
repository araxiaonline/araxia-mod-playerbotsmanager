--[[
  Araxia Playerbots Manager — story 3.1 prototype

  UnitPopup: Playerbot → Character
  Opens stock Blizzard Inspect for the selected party/raid player unit.
]]

local ADDON_NAME = ...
local MENU_KEY = "ARAXIAPB_MENU"
local CHARACTER_KEY = "ARAXIAPB_CHARACTER"

local TARGET_MENUS = {
    "PARTY",
    "PLAYER",
    "RAID",
    "RAID_PLAYER",
}

local function MenuAlreadyHas(menu, key)
    for _, entry in ipairs(menu) do
        if entry == key then
            return true
        end
    end
    return false
end

local function InsertBeforeCancel(menu, key)
    if MenuAlreadyHas(menu, key) then
        return
    end
    for i, entry in ipairs(menu) do
        if entry == "CANCEL" then
            table.insert(menu, i, key)
            return
        end
    end
    table.insert(menu, key)
end

local function EnsurePopupEntries()
    UnitPopupButtons[CHARACTER_KEY] = {
        text = "Character",
        dist = 0,
    }
    UnitPopupButtons[MENU_KEY] = {
        text = "Playerbot",
        dist = 0,
        nested = 1,
    }
    UnitPopupMenus[MENU_KEY] = { CHARACTER_KEY }

    for _, which in ipairs(TARGET_MENUS) do
        local menu = UnitPopupMenus[which]
        if menu then
            InsertBeforeCancel(menu, MENU_KEY)
        end
    end
end

local function HideConflictingPanels()
    -- Inspect and Character share the left UIPanel slot; leaving Character open
    -- stacks paperdoll tabs / chrome and lets unit frames bleed through.
    CloseMenus()
    if CharacterFrame and CharacterFrame:IsShown() then
        HideUIPanel(CharacterFrame)
    end
    if DressUpFrame and DressUpFrame:IsShown() then
        HideUIPanel(DressUpFrame)
    end
end

local function ShowInspectFront()
    if not InspectFrame then
        return
    end
    -- Pull above party/unit frames that sit in the same screen corner.
    if InspectFrame.SetFrameStrata then
        InspectFrame:SetFrameStrata("HIGH")
    end
    if InspectFrame.Raise then
        InspectFrame:Raise()
    end
end

local function OpenBotCharacterSheet(unit)
    if not unit or not UnitExists(unit) then
        return
    end
    if not UnitIsPlayer(unit) then
        UIErrorsFrame:AddMessage("Playerbot Character: unit is not a player.", 1.0, 0.1, 0.1)
        return
    end
    if UnitIsUnit(unit, "player") then
        -- Self sheet stays on CharacterFrame; this menu is for other units.
        if InspectFrame and InspectFrame:IsShown() then
            HideUIPanel(InspectFrame)
        end
        ToggleCharacter("PaperDollFrame")
        return
    end
    if not CanInspect(unit) then
        UIErrorsFrame:AddMessage("Playerbot Character: cannot inspect (range/faction?).", 1.0, 0.1, 0.1)
        return
    end

    if not IsAddOnLoaded("Blizzard_InspectUI") then
        local loaded, reason = LoadAddOn("Blizzard_InspectUI")
        if not loaded then
            UIErrorsFrame:AddMessage("Playerbot Character: failed to load Inspect UI (" .. tostring(reason) .. ").", 1.0, 0.1, 0.1)
            return
        end
    end

    HideConflictingPanels()
    -- Stock path used by the default Inspect UnitPopup button.
    InspectUnit(unit)
    ShowInspectFront()
end

local function OnUnitPopupClick(self)
    local button = self.value
    if button ~= CHARACTER_KEY then
        return
    end

    local dropdown = UIDROPDOWNMENU_INIT_MENU
    local unit = dropdown and dropdown.unit
    if not unit or unit == "" then
        unit = "target"
    end
    OpenBotCharacterSheet(unit)
end

local function OnEvent(self, event, name)
    if event == "ADDON_LOADED" and name == ADDON_NAME then
        EnsurePopupEntries()
        hooksecurefunc("UnitPopup_OnClick", OnUnitPopupClick)
        self:UnregisterEvent("ADDON_LOADED")
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", OnEvent)
