--[[
  Araxia Playerbots Manager — stories 3.1 + 3.2 + 4.4

  UnitPopup: Playerbot → Character (Inspect)
             Playerbot → Bags (RPC list / equip / unequip)
             Playerbot → Follow / Stay / Attack / Grind / Flee (whisper)
]]

local ADDON_NAME = ...
local MENU_KEY = "ARAXIAPB_MENU"
local CHARACTER_KEY = "ARAXIAPB_CHARACTER"
local BAGS_KEY = "ARAXIAPB_BAGS"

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
    UnitPopupButtons[BAGS_KEY] = {
        text = "Bags",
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
    UnitPopupMenus[MENU_KEY] = { CHARACTER_KEY, BAGS_KEY }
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

-- Forward declare; defined with the Bags panel below.
local OpenBotBagsPanel

local function OnUnitPopupClick(self)
    local button = self.value
    if button == CHARACTER_KEY then
        OpenBotCharacterSheet(ResolvePopupUnit())
        return
    end
    if button == BAGS_KEY then
        OpenBotBagsPanel(ResolvePopupUnit())
        return
    end

    local command = chatCommandByKey[button]
    if command then
        WhisperBotCommand(ResolvePopupUnit(), command)
    end
end

---------------------------------------------------------------------------
-- Bags panel (story 4.4) — requires client module AraxiaRequest
---------------------------------------------------------------------------

local bagsFrame
local bagsScrollChild
local bagsBotName
local bagsPendingId
local ROW_HEIGHT = 18
local VISIBLE_ROWS = 16

local function IsWornSlot(bag, slot)
    return bag == 255 and slot >= 0 and slot <= 18
end

local function ParseBagItems(payload)
    local items = {}
    if not payload then
        return items
    end
    for b, s, id, n in string.gmatch(payload, '"b":(%d+),"s":(%d+),"id":(%d+),"n":(%d+)') do
        table.insert(items, {
            b = tonumber(b),
            s = tonumber(s),
            id = tonumber(id),
            n = tonumber(n) or 1,
        })
    end
    table.sort(items, function(a, b)
        if a.b == b.b then
            return a.s < b.s
        end
        -- Worn first
        if a.b == 255 and b.b ~= 255 then
            return true
        end
        if b.b == 255 and a.b ~= 255 then
            return false
        end
        return a.b < b.b
    end)
    return items
end

local function EnsureBagsRpcListener()
    if AraxiaPbBagsListener then
        return
    end
    local f = CreateFrame("Frame")
    f:RegisterEvent("ARAXIA_RPC_RESPONSE")
    f:SetScript("OnEvent", function(_, _, requestId, ok, payload)
        if bagsPendingId and tonumber(requestId) == tonumber(bagsPendingId) then
            bagsPendingId = nil
            if not ok then
                UIErrorsFrame:AddMessage("Playerbot Bags: " .. tostring(payload or "error"), 1, 0.1, 0.1)
                return
            end
            if bagsFrame and bagsFrame.RefreshFromPayload then
                bagsFrame:RefreshFromPayload(payload)
            end
        end
    end)
    AraxiaPbBagsListener = f
end

local function RequestBotBags(name)
    if type(AraxiaRequest) ~= "function" then
        UIErrorsFrame:AddMessage("Playerbot Bags: AraxiaRequest missing (load araxia_rpc module).", 1, 0.1, 0.1)
        return
    end
    EnsureBagsRpcListener()
    bagsPendingId = AraxiaRequest("bot.bags.list", '{"name":"' .. name .. '"}')
end

local function RequestBotItemAction(method, name, bag, slot)
    if type(AraxiaRequest) ~= "function" then
        return
    end
    EnsureBagsRpcListener()
    local payload = string.format('{"name":"%s","b":%d,"s":%d}', name, bag, slot)
    bagsPendingId = AraxiaRequest(method, payload)
end

local function EnsureBagsFrame()
    if bagsFrame then
        return bagsFrame
    end

    local f = CreateFrame("Frame", "AraxiaPlayerbotsBagsFrame", UIParent)
    f:SetWidth(320)
    f:SetHeight(360)
    f:SetPoint("CENTER", 0, 40)
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 32,
        insets = { left = 8, right = 8, top = 8, bottom = 8 },
    })
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    tinsert(UISpecialFrames, "AraxiaPlayerbotsBagsFrame")

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -14)
    title:SetText("Playerbot Bags")
    f.title = title

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)

    local refresh = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    refresh:SetWidth(70)
    refresh:SetHeight(22)
    refresh:SetPoint("TOPRIGHT", close, "TOPLEFT", -4, -6)
    refresh:SetText("Refresh")
    refresh:SetScript("OnClick", function()
        if bagsBotName then
            RequestBotBags(bagsBotName)
        end
    end)

    local scroll = CreateFrame("ScrollFrame", "AraxiaPlayerbotsBagsScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, -40)
    scroll:SetPoint("BOTTOMRIGHT", -36, 16)

    local child = CreateFrame("Frame", nil, scroll)
    child:SetWidth(260)
    child:SetHeight(VISIBLE_ROWS * ROW_HEIGHT)
    scroll:SetScrollChild(child)
    bagsScrollChild = child

    f.rows = {}
    for i = 1, 40 do
        local row = CreateFrame("Button", nil, child)
        row:SetHeight(ROW_HEIGHT)
        row:SetWidth(250)
        row:SetPoint("TOPLEFT", 0, -((i - 1) * ROW_HEIGHT))
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", 2, 0)
        row.label:SetJustifyH("LEFT")
        row.label:SetWidth(246)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row:SetScript("OnClick", function(self)
            if not bagsBotName or not self.item then
                return
            end
            local it = self.item
            if IsWornSlot(it.b, it.s) then
                RequestBotItemAction("bot.item.unequip", bagsBotName, it.b, it.s)
            else
                RequestBotItemAction("bot.item.equip", bagsBotName, it.b, it.s)
            end
        end)
        row:Hide()
        f.rows[i] = row
    end

    function f:RefreshFromPayload(payload)
        local items = ParseBagItems(payload)
        local nameMatch = payload and string.match(payload, '"name":"([^"]+)"')
        if nameMatch then
            bagsBotName = nameMatch
            self.title:SetText("Bags: " .. nameMatch)
        end
        bagsScrollChild:SetHeight(math.max(VISIBLE_ROWS, #items) * ROW_HEIGHT)
        for i, row in ipairs(self.rows) do
            local it = items[i]
            if it then
                local itemName, _, quality = GetItemInfo(it.id)
                if not itemName then
                    itemName = "item:" .. it.id
                end
                local prefix = IsWornSlot(it.b, it.s) and "|cff00ff00[E]|r " or ""
                local count = (it.n and it.n > 1) and (" x" .. it.n) or ""
                row.label:SetText(prefix .. itemName .. count)
                if quality then
                    local r, g, b = GetItemQualityColor(quality)
                    row.label:SetTextColor(r, g, b)
                else
                    row.label:SetTextColor(1, 1, 1)
                end
                row.item = it
                row:Show()
            else
                row.item = nil
                row:Hide()
            end
        end
    end

    bagsFrame = f
    return f
end

OpenBotBagsPanel = function(unit)
    if not unit or not UnitExists(unit) or not UnitIsPlayer(unit) then
        UIErrorsFrame:AddMessage("Playerbot Bags: need a player unit.", 1, 0.1, 0.1)
        return
    end
    if UnitIsUnit(unit, "player") then
        UIErrorsFrame:AddMessage("Playerbot Bags: use your own bags for yourself.", 1, 0.1, 0.1)
        return
    end
    local name = UnitName(unit)
    if not name then
        return
    end
    bagsBotName = name
    local f = EnsureBagsFrame()
    f.title:SetText("Bags: " .. name .. " …")
    f:Show()
    f:Raise()
    RequestBotBags(name)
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
