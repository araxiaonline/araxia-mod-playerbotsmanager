--[[
  Araxia Playerbots Manager — stories 3.1 + 3.2

  UnitPopup: Playerbot → Character (Inspect)
             Playerbot → Follow / Stay / Attack / Grind / Flee (whisper)
]]

local ADDON_NAME = ...
local MENU_KEY = "ARAXIAPB_MENU"
local CHARACTER_KEY = "ARAXIAPB_CHARACTER"

local CHAT_BUTTONS = {
    { key = "ARAXIAPB_FOLLOW", text = "Follow", command = "follow" },
    { key = "ARAXIAPB_STAY",   text = "Stay",   command = "stay" },
    { key = "ARAXIAPB_ATTACK", text = "Attack", command = "attack" },
    { key = "ARAXIAPB_GRIND",  text = "Grind",  command = "grind" },
    { key = "ARAXIAPB_FLEE",   text = "Flee",   command = "flee" },
}

local TARGET_MENUS = {
    "PARTY",
    "PLAYER",
    "RAID",
    "RAID_PLAYER",
}

local chatCommandByKey = {}
for _, entry in ipairs(CHAT_BUTTONS) do
    chatCommandByKey[entry.key] = entry.command
end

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
    for _, entry in ipairs(CHAT_BUTTONS) do
        UnitPopupButtons[entry.key] = {
            text = entry.text,
            dist = 0,
        }
    end
    UnitPopupButtons[MENU_KEY] = {
        text = "Playerbot",
        dist = 0,
        nested = 1,
    }
    UnitPopupMenus[MENU_KEY] = { CHARACTER_KEY }
    for _, entry in ipairs(CHAT_BUTTONS) do
        table.insert(UnitPopupMenus[MENU_KEY], entry.key)
    end

    for _, which in ipairs(TARGET_MENUS) do
        local menu = UnitPopupMenus[which]
        if menu then
            InsertBeforeCancel(menu, MENU_KEY)
        end
    end
end

local function HideConflictingPanels()
    -- Inspect and Character share the left UIPanel slot. Leaving Character open
    -- stacks paperdoll slots / chrome under Inspect (floating icons + tab bleed).
    CloseMenus()

    if CharacterFrame then
        if CharacterFrame:IsShown() then
            HideUIPanel(CharacterFrame)
        end
        -- UIPanel can leave it marked shown after an area conflict; force it.
        if CharacterFrame.IsShown and CharacterFrame:IsShown() then
            CharacterFrame:Hide()
        end
    end

    if PaperDollFrame and PaperDollFrame:IsShown() then
        PaperDollFrame:Hide()
    end

    if DressUpFrame and DressUpFrame:IsShown() then
        HideUIPanel(DressUpFrame)
    end
end

local function ShowInspectFront()
    if not InspectFrame then
        return
    end
    -- Above PlayerFrame / party frames that sit in the same screen corner.
    -- DIALOG beats MEDIUM unit frames; SetToplevel keeps Raise sticky across layout.
    if InspectFrame.SetFrameStrata then
        InspectFrame:SetFrameStrata("DIALOG")
    end
    if InspectFrame.SetToplevel then
        InspectFrame:SetToplevel(true)
    end
    if InspectFrame.SetFrameLevel then
        InspectFrame:SetFrameLevel(100)
    end
    if InspectFrame.Raise then
        InspectFrame:Raise()
    end
end

local function ReinforceInspectExclusive()
    if not InspectFrame or not InspectFrame:IsShown() then
        return
    end
    HideConflictingPanels()
    ShowInspectFront()
end

local inspectHooksAttached = false

local function AttachInspectHooks()
    if inspectHooksAttached or not InspectFrame then
        return
    end
    inspectHooksAttached = true

    InspectFrame:HookScript("OnShow", function()
        ReinforceInspectExclusive()
    end)

    -- ShowUIPanel / layout runs after InspectUnit returns and can re-order strata.
    if type(UpdateUIPanelPositions) == "function" then
        hooksecurefunc("UpdateUIPanelPositions", ReinforceInspectExclusive)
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

    AttachInspectHooks()
    HideConflictingPanels()
    -- Stock path used by the default Inspect UnitPopup button.
    InspectUnit(unit)
    ReinforceInspectExclusive()
end

local function WhisperBotCommand(unit, command)
    if not unit or not UnitExists(unit) then
        return
    end
    if not UnitIsPlayer(unit) then
        UIErrorsFrame:AddMessage("Playerbot: unit is not a player.", 1.0, 0.1, 0.1)
        return
    end
    if UnitIsUnit(unit, "player") then
        UIErrorsFrame:AddMessage("Playerbot: cannot whisper yourself.", 1.0, 0.1, 0.1)
        return
    end

    local name = UnitName(unit)
    if not name or name == "" then
        UIErrorsFrame:AddMessage("Playerbot: unit has no name.", 1.0, 0.1, 0.1)
        return
    end

    SendChatMessage(command, "WHISPER", nil, name)
end

local function ResolvePopupUnit()
    local dropdown = UIDROPDOWNMENU_INIT_MENU
    local unit = dropdown and dropdown.unit
    if not unit or unit == "" then
        unit = "target"
    end
    return unit
end

local function OnUnitPopupClick(self)
    local button = self.value
    if button == CHARACTER_KEY then
        OpenBotCharacterSheet(ResolvePopupUnit())
        return
    end

    local command = chatCommandByKey[button]
    if command then
        WhisperBotCommand(ResolvePopupUnit(), command)
    end
end

local function OnEvent(self, event, name)
    if event == "ADDON_LOADED" and name == ADDON_NAME then
        EnsurePopupEntries()
        hooksecurefunc("UnitPopup_OnClick", OnUnitPopupClick)
        if IsAddOnLoaded("Blizzard_InspectUI") then
            AttachInspectHooks()
        end
        self:UnregisterEvent("ADDON_LOADED")
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", OnEvent)
