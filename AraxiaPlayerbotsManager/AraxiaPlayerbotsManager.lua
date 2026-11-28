--[[
  Araxia Playerbots Manager — stories 3.1 + 3.2 + 4.4 + 4.5 + 4.6

  UnitPopup: Playerbot → Character (Inspect)
             Playerbot → Bags (RPC paperdoll + backpack; click equip or drag move)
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
-- Bags panel (stories 4.4 + 4.5) — icons / tooltips / worn paperdoll
-- Requires client module AraxiaRequest. Visuals are provisional.
---------------------------------------------------------------------------

local bagsFrame
local bagsScrollChild
local bagsBotName
local bagsPendingId
local bagsLastPayload
local SLOT_SIZE = 36
local GRID_COLS = 5

-- Forward locals used by item-button click handlers created earlier in file order.
local RequestBotBags
local RequestBotItemAction
local RequestBotItemMove
local bagsDrag
local UpdateBagsModeChrome
local RefreshBagsBotModel
local BACKPACK_SLOT_START = 23
local BACKPACK_SLOT_END = 38

local function GetBagsDB()
    if type(AraxiaPlayerbotsManagerDB) ~= "table" then
        AraxiaPlayerbotsManagerDB = {}
    end
    return AraxiaPlayerbotsManagerDB
end

-- Default: click equip/unequip. Drag mode is better for picking ring/trinket slots.
local function IsDragMoveEnabled()
    return GetBagsDB().dragMove == true
end

local function SetDragMoveEnabled(enabled)
    GetBagsDB().dragMove = enabled and true or false
    bagsDrag = nil
    if ResetCursor then
        ResetCursor()
    end
    if UpdateBagsModeChrome then
        UpdateBagsModeChrome()
    end
end

-- Client cannot mark playerbots; use party/raid players except self (same as UnitPopup).
local function ListAvailableBots()
    local bots = {}
    local seen = {}
    local function consider(unit)
        if not unit or not UnitExists(unit) or not UnitIsPlayer(unit) then
            return
        end
        if UnitIsUnit(unit, "player") then
            return
        end
        local name = UnitName(unit)
        if not name or seen[name] then
            return
        end
        seen[name] = true
        table.insert(bots, { name = name, unit = unit })
    end
    for i = 1, 4 do
        consider("party" .. i)
    end
    local nRaid = GetNumRaidMembers and GetNumRaidMembers() or 0
    for i = 1, nRaid do
        consider("raid" .. i)
    end
    table.sort(bots, function(a, b)
        return a.name < b.name
    end)
    return bots
end

local function FindUnitTokenByName(name)
    if not name then
        return nil
    end
    if UnitName("target") == name and UnitIsPlayer("target") then
        return "target"
    end
    for i = 1, 4 do
        local u = "party" .. i
        if UnitName(u) == name then
            return u
        end
    end
    local nRaid = GetNumRaidMembers and GetNumRaidMembers() or 0
    for i = 1, nRaid do
        local u = "raid" .. i
        if UnitName(u) == name then
            return u
        end
    end
    return nil
end

-- Equipment slot id -> relative paperdoll anchor (left/right columns).
-- Matches stock CharacterFrame rough layout (provisional).
local PAPERDOLL_SLOTS = {
    { slot = 0,  label = "Head",     side = "left",  row = 0 },
    { slot = 1,  label = "Neck",     side = "left",  row = 1 },
    { slot = 2,  label = "Shoulder", side = "left",  row = 2 },
    { slot = 14, label = "Back",     side = "left",  row = 3 },
    { slot = 4,  label = "Chest",    side = "left",  row = 4 },
    { slot = 3,  label = "Shirt",    side = "left",  row = 5 },
    { slot = 18, label = "Tabard",   side = "left",  row = 6 },
    { slot = 8,  label = "Wrist",    side = "left",  row = 7 },
    { slot = 9,  label = "Hands",    side = "right", row = 0 },
    { slot = 5,  label = "Waist",    side = "right", row = 1 },
    { slot = 6,  label = "Legs",     side = "right", row = 2 },
    { slot = 7,  label = "Feet",     side = "right", row = 3 },
    { slot = 10, label = "Finger",   side = "right", row = 4 },
    { slot = 11, label = "Finger",   side = "right", row = 5 },
    { slot = 12, label = "Trinket",  side = "right", row = 6 },
    { slot = 13, label = "Trinket",  side = "right", row = 7 },
    { slot = 15, label = "Main",     side = "bottom", col = 0 },
    { slot = 16, label = "Off",      side = "bottom", col = 1 },
    { slot = 17, label = "Ranged",   side = "bottom", col = 2 },
}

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
    return items
end

local function ShowItemTooltip(owner, itemId)
    if not itemId then
        return
    end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("item:" .. itemId)
    GameTooltip:Show()
end

local function ClearSlotButton(btn)
    btn.item = nil
    btn.icon:SetTexture("Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag")
    if btn.count then
        btn.count:SetText("")
    end
    btn:SetAlpha(0.55)
end

local function FillSlotButton(btn, item)
    btn.item = item
    if not item then
        ClearSlotButton(btn)
        return
    end
    local texture = GetItemIcon(item.id)
    if not texture then
        local _, _, _, _, _, _, _, _, _, tex = GetItemInfo(item.id)
        texture = tex
    end
    btn.icon:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark")
    if btn.count then
        if item.n and item.n > 1 then
            btn.count:SetText(tostring(item.n))
        else
            btn.count:SetText("")
        end
    end
    btn:SetAlpha(1)
end

local function ClearBagsDrag()
    bagsDrag = nil
    if ResetCursor then
        ResetCursor()
    end
end

local function DropOntoButton(dest)
    if not bagsDrag or not bagsBotName or not dest or dest.slotBag == nil or dest.slotSlot == nil then
        return false
    end
    if bagsDrag.b == dest.slotBag and bagsDrag.s == dest.slotSlot then
        ClearBagsDrag()
        return true
    end
    RequestBotItemMove(bagsBotName, bagsDrag.b, bagsDrag.s, dest.slotBag, dest.slotSlot)
    ClearBagsDrag()
    return true
end

local function MakeItemButton(parent, name)
    local btn = CreateFrame("Button", name, parent)
    btn:SetWidth(SLOT_SIZE)
    btn:SetHeight(SLOT_SIZE)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp")
    btn:RegisterForDrag("LeftButton")

    local border = btn:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    border:SetTexCoord(0.2, 0.8, 0.2, 0.8)

    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 2, -2)
    btn.icon:SetPoint("BOTTOMRIGHT", -2, 2)

    btn.count = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    btn.count:SetPoint("BOTTOMRIGHT", -2, 2)

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    hl:SetBlendMode("ADD")

    btn:SetScript("OnEnter", function(self)
        if self.item then
            ShowItemTooltip(self, self.item.id)
        elseif self.emptyTip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.emptyTip)
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    btn:SetScript("OnDragStart", function(self)
        if not IsDragMoveEnabled() or not self.item then
            return
        end
        bagsDrag = { b = self.item.b, s = self.item.s, id = self.item.id }
        local tex = GetItemIcon(self.item.id)
        if SetCursor and tex then
            SetCursor(tex)
        end
        self:LockHighlight()
    end)
    btn:SetScript("OnDragStop", function(self)
        self:UnlockHighlight()
    end)
    btn:SetScript("OnReceiveDrag", function(self)
        if IsDragMoveEnabled() then
            DropOntoButton(self)
        end
    end)
    btn:SetScript("OnMouseUp", function(self)
        if IsDragMoveEnabled() and bagsDrag then
            DropOntoButton(self)
        end
    end)
    btn:SetScript("OnClick", function(self)
        if IsDragMoveEnabled() then
            if bagsDrag then
                DropOntoButton(self)
            end
            return
        end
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

    ClearSlotButton(btn)
    return btn
end

local function EnsureBagsRpcListener()
    if AraxiaPbBagsListener then
        return
    end
    local f = CreateFrame("Frame")
    f:RegisterEvent("ARAXIA_RPC_RESPONSE")
    f:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    f:SetScript("OnEvent", function(_, event, a1, a2, a3)
        if event == "GET_ITEM_INFO_RECEIVED" then
            if bagsFrame and bagsFrame:IsShown() and bagsLastPayload then
                bagsFrame:RefreshFromPayload(bagsLastPayload)
            end
            return
        end
        local requestId, ok, payload = a1, a2, a3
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

RequestBotBags = function(name)
    if type(AraxiaRequest) ~= "function" then
        UIErrorsFrame:AddMessage("Playerbot Bags: AraxiaRequest missing (load araxia_rpc module).", 1, 0.1, 0.1)
        return
    end
    EnsureBagsRpcListener()
    bagsPendingId = AraxiaRequest("bot.bags.list", '{"name":"' .. name .. '"}')
end

RequestBotItemAction = function(method, name, bag, slot)
    if type(AraxiaRequest) ~= "function" then
        return
    end
    EnsureBagsRpcListener()
    local payload = string.format('{"name":"%s","b":%d,"s":%d}', name, bag, slot)
    bagsPendingId = AraxiaRequest(method, payload)
end

RequestBotItemMove = function(name, sb, ss, db, ds)
    if type(AraxiaRequest) ~= "function" then
        return
    end
    EnsureBagsRpcListener()
    local payload = string.format(
        '{"name":"%s","sb":%d,"ss":%d,"db":%d,"ds":%d}',
        name, sb, ss, db, ds
    )
    bagsPendingId = AraxiaRequest("bot.item.move", payload)
end

local function EnsureBagsFrame()
    if bagsFrame then
        return bagsFrame
    end

    local f = CreateFrame("Frame", "AraxiaPlayerbotsBagsFrame", UIParent)
    f:SetWidth(540)
    f:SetHeight(420)
    f:SetPoint("CENTER", 0, 40)
    f:SetFrameStrata("DIALOG")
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
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText("Bags")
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

    -- Bot picker: party/raid players except self (client has no is-bot flag).
    local dropdown = CreateFrame("Frame", "AraxiaPbBotDropdown", f, "UIDropDownMenuTemplate")
    dropdown:SetPoint("LEFT", title, "RIGHT", -8, -2)
    UIDropDownMenu_SetWidth(dropdown, 140)
    f.botDropdown = dropdown

    local function SelectBot(name)
        if not name or name == "" then
            return
        end
        bagsBotName = name
        UIDropDownMenu_SetText(dropdown, name)
        RefreshBagsBotModel()
        RequestBotBags(name)
    end

    UIDropDownMenu_Initialize(dropdown, function()
        local bots = ListAvailableBots()
        if bagsBotName then
            local listed = false
            for _, bot in ipairs(bots) do
                if bot.name == bagsBotName then
                    listed = true
                    break
                end
            end
            if not listed then
                table.insert(bots, 1, { name = bagsBotName })
            end
        end
        if #bots == 0 then
            local info = UIDropDownMenu_CreateInfo()
            info.text = "(no party bots)"
            info.disabled = true
            info.notCheckable = true
            UIDropDownMenu_AddButton(info)
            return
        end
        for _, bot in ipairs(bots) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = bot.name
            info.checked = (bot.name == bagsBotName)
            info.func = function()
                SelectBot(bot.name)
            end
            UIDropDownMenu_AddButton(info)
        end
    end)

    local dragCheck = CreateFrame("CheckButton", "AraxiaPbDragMoveCheck", f, "UICheckButtonTemplate")
    dragCheck:SetWidth(24)
    dragCheck:SetHeight(24)
    dragCheck:SetPoint("TOPLEFT", 14, -36)
    dragCheck:SetChecked(IsDragMoveEnabled())
    local dragLabel = _G[dragCheck:GetName() .. "Text"]
    if dragLabel then
        dragLabel:SetText("Drag to move")
    end
    dragCheck:SetScript("OnClick", function(self)
        SetDragMoveEnabled(self:GetChecked())
    end)
    dragCheck:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Drag to move")
        GameTooltip:AddLine("Off: click worn to unequip, click bag to auto-equip.", 1, 1, 1, true)
        GameTooltip:AddLine("On: drag between slots (pick ring/trinket). Click does nothing.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    dragCheck:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    f.dragCheck = dragCheck

    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", dragCheck, "RIGHT", 88, 0)
    f.hint = hint

    UpdateBagsModeChrome = function()
        if not bagsFrame then
            return
        end
        if bagsFrame.dragCheck then
            bagsFrame.dragCheck:SetChecked(IsDragMoveEnabled())
        end
        if bagsFrame.hint then
            if IsDragMoveEnabled() then
                bagsFrame.hint:SetText("Drag items between worn / backpack slots")
            else
                bagsFrame.hint:SetText("Click worn to unequip · click bag to auto-equip")
            end
        end
    end
    UpdateBagsModeChrome()

    -- Left: paperdoll worn slots + 3D model
    local doll = CreateFrame("Frame", nil, f)
    doll:SetPoint("TOPLEFT", 18, -58)
    doll:SetWidth(210)
    doll:SetHeight(340)
    f.doll = doll

    local leftCol = CreateFrame("Frame", nil, doll)
    leftCol:SetPoint("TOPLEFT", 0, 0)
    leftCol:SetWidth(SLOT_SIZE)
    leftCol:SetHeight(8 * (SLOT_SIZE + 4))

    local rightCol = CreateFrame("Frame", nil, doll)
    rightCol:SetPoint("TOPRIGHT", 0, 0)
    rightCol:SetWidth(SLOT_SIZE)
    rightCol:SetHeight(8 * (SLOT_SIZE + 4))

    local bottomRow = CreateFrame("Frame", nil, doll)
    bottomRow:SetPoint("BOTTOM", 0, 8)
    bottomRow:SetWidth(3 * (SLOT_SIZE + 4))
    bottomRow:SetHeight(SLOT_SIZE)

    local model = CreateFrame("PlayerModel", "AraxiaPbBagsModel", doll)
    model:SetWidth(120)
    model:SetHeight(230)
    model:SetPoint("CENTER", doll, "CENTER", 0, 18)
    model:EnableMouse(false)
    f.model = model

    RefreshBagsBotModel = function()
        if not bagsFrame or not bagsFrame.model then
            return
        end
        local unit = FindUnitTokenByName(bagsBotName)
        if unit then
            bagsFrame.model:SetUnit(unit)
            -- Pull back so torso/legs show between the slot columns.
            if bagsFrame.model.SetPosition then
                bagsFrame.model:SetPosition(0, 0, -0.45)
            end
            if bagsFrame.model.SetFacing then
                bagsFrame.model:SetFacing(0.35)
            end
        else
            bagsFrame.model:ClearModel()
        end
    end

    f.worn = {}
    for _, def in ipairs(PAPERDOLL_SLOTS) do
        local btn = MakeItemButton(doll, "AraxiaPbWorn" .. def.slot)
        btn.emptyTip = def.label
        btn.slotBag = 255
        btn.slotSlot = def.slot
        if def.side == "left" then
            btn:SetPoint("TOPLEFT", leftCol, "TOPLEFT", 0, -def.row * (SLOT_SIZE + 4))
        elseif def.side == "right" then
            btn:SetPoint("TOPLEFT", rightCol, "TOPLEFT", 0, -def.row * (SLOT_SIZE + 4))
        else
            btn:SetPoint("LEFT", bottomRow, "LEFT", def.col * (SLOT_SIZE + 4), 0)
        end
        f.worn[def.slot] = btn
    end

    -- Right: backpack (fixed 16) + other bag items
    local gridLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    gridLabel:SetPoint("TOPLEFT", 240, -58)
    gridLabel:SetText("Backpack / Bags")

    local scroll = CreateFrame("ScrollFrame", "AraxiaPlayerbotsBagsScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 240, -76)
    scroll:SetPoint("BOTTOMRIGHT", -36, 16)

    local child = CreateFrame("Frame", nil, scroll)
    child:SetWidth(GRID_COLS * (SLOT_SIZE + 4))
    child:SetHeight(200)
    scroll:SetScrollChild(child)
    bagsScrollChild = child

    -- Fixed backpack slots 23-38, then overflow buttons for bag 19-22 items.
    f.backpack = {}
    local bpCount = BACKPACK_SLOT_END - BACKPACK_SLOT_START + 1
    for i = 1, bpCount do
        local slot = BACKPACK_SLOT_START + i - 1
        local btn = MakeItemButton(child, "AraxiaPbBackpack" .. slot)
        btn.slotBag = 255
        btn.slotSlot = slot
        btn.emptyTip = "Backpack " .. (i)
        local col = (i - 1) % GRID_COLS
        local row = math.floor((i - 1) / GRID_COLS)
        btn:SetPoint("TOPLEFT", col * (SLOT_SIZE + 4), -row * (SLOT_SIZE + 4))
        f.backpack[slot] = btn
    end

    f.extraBagButtons = {}
    for i = 1, 64 do
        local btn = MakeItemButton(child, "AraxiaPbExtraBag" .. i)
        btn:Hide()
        f.extraBagButtons[i] = btn
    end

    function f:RefreshFromPayload(payload)
        bagsLastPayload = payload
        ClearBagsDrag()
        local items = ParseBagItems(payload)
        local nameMatch = payload and string.match(payload, '"name":"([^"]+)"')
        if nameMatch then
            bagsBotName = nameMatch
            if self.botDropdown then
                UIDropDownMenu_SetText(self.botDropdown, nameMatch)
            end
            RefreshBagsBotModel()
        end

        local wornMap = {}
        local backpackMap = {}
        local extraList = {}
        for _, it in ipairs(items) do
            GetItemInfo(it.id)
            if IsWornSlot(it.b, it.s) then
                wornMap[it.s] = it
            elseif it.b == 255 and it.s >= BACKPACK_SLOT_START and it.s <= BACKPACK_SLOT_END then
                backpackMap[it.s] = it
            else
                table.insert(extraList, it)
            end
        end

        for slot, btn in pairs(self.worn) do
            FillSlotButton(btn, wornMap[slot])
            btn.slotBag = 255
            btn.slotSlot = slot
        end

        for slot, btn in pairs(self.backpack) do
            FillSlotButton(btn, backpackMap[slot])
            btn.slotBag = 255
            btn.slotSlot = slot
            btn:Show()
        end

        table.sort(extraList, function(a, b)
            if a.b == b.b then
                return a.s < b.s
            end
            return a.b < b.b
        end)

        local bpRows = math.ceil(bpCount / GRID_COLS)
        local extraStartRow = bpRows
        for i, btn in ipairs(self.extraBagButtons) do
            local it = extraList[i]
            if it then
                local col = (i - 1) % GRID_COLS
                local row = extraStartRow + math.floor((i - 1) / GRID_COLS)
                btn:ClearAllPoints()
                btn:SetPoint("TOPLEFT", col * (SLOT_SIZE + 4), -row * (SLOT_SIZE + 4))
                FillSlotButton(btn, it)
                btn.slotBag = it.b
                btn.slotSlot = it.s
                btn:Show()
            else
                btn.item = nil
                btn:Hide()
            end
        end

        local extraRows = math.max(0, math.ceil(#extraList / GRID_COLS))
        bagsScrollChild:SetHeight((bpRows + extraRows) * (SLOT_SIZE + 4))
    end

    bagsFrame = f
    return f
end

OpenBotBagsPanel = function(unit)
    -- Prefer AraxiaUI Bot Manager (story 5.3) when present.
    if AraxiaUI and type(AraxiaUI.OpenBotManager) == "function" then
        AraxiaUI.OpenBotManager(unit)
        return
    end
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
    if f.botDropdown then
        UIDropDownMenu_SetText(f.botDropdown, name)
    end
    UpdateBagsModeChrome()
    RefreshBagsBotModel()
    f:Show()
    f:Raise()
    RequestBotBags(name)
end
-- MCP / macro helper: /run AraxiaOpenBotBagsPanel("party1")
-- When AraxiaUI is loaded it also assigns this global to its manager.
AraxiaOpenBotBagsPanel = OpenBotBagsPanel

local function OnEvent(self, event, name)
    if event == "ADDON_LOADED" and name == ADDON_NAME then
        GetBagsDB()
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
