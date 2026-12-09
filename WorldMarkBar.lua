local ADDON_NAME = ...
local ASSET_PATH = "Interface/AddOns/" .. ADDON_NAME .. "/"
WorldMarkBarDB = WorldMarkBarDB or {}

local function ApplyDefaults(db, def)
    if type(db) ~= "table" then db = {} end
    for k, v in pairs(def) do
        if type(v) == "table" then
            db[k] = ApplyDefaults(db[k], v)
        elseif db[k] == nil then
            db[k] = v
        end
    end
    return db
end

local defaults = {
    point = "CENTER",
    relativePoint = "CENTER",
    x = 0,
    y = -150,
    size = 28,
    padding = 6,
    framePadding = 6,
    locked = false,
    shown = true,
    showClearButton = true,
    showReadyCheck = true,
    showPull = true,
    pullSeconds = 15,
    mode = "F",
    orientation = "horizontal",
    minimap = { hide = false },
}

local BUTTONS = {1,2,3,4,5,6,7,8}
local PULL_DURATIONS = {5, 10, 15, 30}

local ICON_TEXTURE = "Interface/TargetingFrame/UI-RaidTargetingIcons"
local ICON_COORDS = {
    [1]={0.00,0.25,0.00,0.25},
    [2]={0.25,0.50,0.00,0.25},
    [3]={0.50,0.75,0.00,0.25},
    [4]={0.75,1.00,0.00,0.25},
    [5]={0.00,0.25,0.25,0.50},
    [6]={0.25,0.50,0.25,0.50},
    [7]={0.50,0.75,0.25,0.50},
    [8]={0.75,1.00,0.25,0.50},
}

local FLAG_ICON_REMAP = {
    [1] = 6,
    [2] = 4,
    [3] = 3,
    [4] = 7,
    [5] = 1,
    [6] = 2,
    [7] = 5,
    [8] = 8
}

local function ApplyIcon(tex, iconId)
    local c = ICON_COORDS[iconId]
    tex:SetTexture(ICON_TEXTURE)
    tex:SetTexCoord(c[1], c[2], c[3], c[4])
end

local frame = CreateFrame("Frame", "WorldMarkBarFrame", UIParent, "BackdropTemplate")
frame:SetFrameStrata("MEDIUM")
frame:SetClampedToScreen(true)
frame:SetBackdrop({ bgFile = "Interface/Tooltips/UI-Tooltip-Background", edgeFile = nil, tile = true, tileSize = 16 })
frame:SetBackdropColor(0.133, 0.133, 0.133, 1)
frame:SetMovable(true)
frame:RegisterForDrag("LeftButton")

local dragHandle = CreateFrame("Button", "WorldMarkBarDragHandle", frame, "BackdropTemplate")
dragHandle:SetBackdrop({ bgFile = "Interface/Tooltips/UI-Tooltip-Background" })
dragHandle:SetBackdropColor(0.110, 0.110, 0.110, 1)
dragHandle:EnableMouse(true)
dragHandle:RegisterForDrag("LeftButton")

local handleIcon = dragHandle:CreateTexture(nil, "ARTWORK")
handleIcon:SetPoint("TOPLEFT", dragHandle, "TOPLEFT", 4, -4)
handleIcon:SetPoint("BOTTOMRIGHT", dragHandle, "BOTTOMRIGHT", -4, 4)
handleIcon:SetTexture(ASSET_PATH .. "media/drag")
dragHandle.icon = handleIcon

local function SavePosition()
    local p, _, rp, x, y = frame:GetPoint()
    WorldMarkBarDB.point, WorldMarkBarDB.relativePoint = p, rp
    WorldMarkBarDB.x, WorldMarkBarDB.y = x, y
end

local function StartMove()
    if WorldMarkBarDB.locked or InCombatLockdown() then return end
    frame:StartMoving()
end

local function StopMove()
    frame:StopMovingOrSizing()
    SavePosition()
end

dragHandle:SetScript("OnDragStart", StartMove)
dragHandle:SetScript("OnDragStop", StopMove)
dragHandle:SetScript("OnMouseDown", function(_, btn) if btn == "LeftButton" then StartMove() end end)
dragHandle:SetScript("OnMouseUp", function(_, btn) if btn == "LeftButton" then StopMove() end end)

local buttons = {}
local orientationButton
local switchButton = nil
local clearButton = nil
local readyCheckButton = nil
local pullButton = nil

local function CreateBarButton(name, secure)
    local b = CreateFrame("Button", name, frame, secure and "SecureActionButtonTemplate" or nil)
    if secure then
        -- SecureActionButtonTemplate selects one phase using ActionButtonUseKeyDown.
        b:RegisterForClicks("AnyDown", "AnyUp")
    else
        b:RegisterForClicks("LeftButtonUp")
    end

    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(b)
    bg:SetColorTexture(0.110, 0.110, 0.110, 1)
    b.bg = bg

    b:SetScript("OnEnter", function(self)
        if self.tooltipText then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(self.tooltipText)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return b
end

local function CanStartGroupCheck()
    if not IsInGroup() then
        print("WMB: Join a group first.")
        return false
    end
    if not UnitIsGroupLeader("player") and not UnitIsGroupAssistant("player") then
        print("WMB: This action requires the group leader or a raid assistant.")
        return false
    end
    return true
end

local function UpdatePullTooltip(button)
    button.tooltipText = ("Left click: Pull in %d seconds\nRight click: Choose duration"):format(WorldMarkBarDB.pullSeconds)
end

local function OnPullClick(button, mouseButton)
    if mouseButton == "RightButton" then
        GameTooltip:Hide()
        MenuUtil.CreateContextMenu(button, function(_, menu)
            menu:CreateTitle("Pull duration")
            for _, seconds in ipairs(PULL_DURATIONS) do
                menu:CreateRadio(("%d seconds"):format(seconds), function(duration)
                    return WorldMarkBarDB.pullSeconds == duration
                end, function(duration)
                    WorldMarkBarDB.pullSeconds = duration
                    UpdatePullTooltip(button)
                end, seconds)
            end
        end)
    elseif CanStartGroupCheck() and not C_PartyInfo.DoCountdown(WorldMarkBarDB.pullSeconds) then
        print("WMB: The game could not start the group countdown.")
    end
end

local function GetMode()
    return (WorldMarkBarDB.mode == "M") and "M" or "F"
end

local function UpdateSwitchVisual()
    if not switchButton then return end
    local mode = GetMode()

    if switchButton.modeIcon then
        if mode == "F" then
            switchButton.modeIcon:SetTexture(ASSET_PATH .. "media/mode_flags")
            switchButton.tooltipText = "Modo: Flags\nClick: Swap to Marks"
        else
            switchButton.modeIcon:SetTexture(ASSET_PATH .. "media/mode_marks")
            switchButton.tooltipText = "Modo: Marks\nClick: Swap to Flags"
        end
    end
end

local function UpdateIconsForMode()
    local mode = GetMode()
    for i, id in ipairs(BUTTONS) do
        local b = buttons[i]
        if b and b.icon then
            if mode == "F" then
                ApplyIcon(b.icon, FLAG_ICON_REMAP[id] or id)
            else
                ApplyIcon(b.icon, id)
            end
        end
    end
end

local function ApplyModeToButtons()
    if InCombatLockdown() then return end

    local mode = GetMode()
    UpdateSwitchVisual()
    UpdateIconsForMode()

    for i, id in ipairs(BUTTONS) do
        local b = buttons[i]
        if b then
            b:SetAttribute("*type1", mode == "F" and "worldmarker" or "raidtarget")
            b:SetAttribute("*type2", mode == "F" and "worldmarker" or nil)
            b:SetAttribute("marker", id)
            b:SetAttribute("*action1", mode == "F" and "set" or "toggle")
            b:SetAttribute("*action2", mode == "F" and "clear" or nil)
            if mode == "F" then
                b.tooltipText = "Left click: Select a flag, then click the ground\nRight click: Remove this flag"
            else
                b.tooltipText = ("M: put mark on target %d"):format(id)
            end
        end
    end

    if clearButton then
        local flags = mode == "F"
        clearButton:SetAttribute("*type1", not flags and "raidtarget" or nil)
        clearButton:SetAttribute("*type2", flags and "worldmarker" or "raidtarget")
        clearButton:SetAttribute("*action1", "clear")
        -- With no marker ID on the right click, worldmarker clear removes all flags.
        clearButton:SetAttribute("*action2", flags and "clear" or "clear-all")
        if mode == "F" then
            clearButton.tooltipText = "Left click: Remove the first active flag (outside combat)\nRight click: Remove all flags"
        else
            clearButton.tooltipText = "Left click: Remove the mark from your target\nRight click: Remove all target marks"
        end
    end
end

local function ToggleMode()
    if InCombatLockdown() then
        print("WMB: Can't swap on combat mode.")
        return
    end
    if GetMode() == "F" then WorldMarkBarDB.mode = "M" else WorldMarkBarDB.mode = "F" end
    ApplyModeToButtons()
end

local function Layout(orientation)
    if InCombatLockdown() then
        if orientation then print("WMB: Change the bar orientation after combat.") end
        return
    end
    WorldMarkBarDB.orientation = orientation or WorldMarkBarDB.orientation

    local count = 3 + #BUTTONS
    if WorldMarkBarDB.showClearButton then count = count + 1 end
    if WorldMarkBarDB.showReadyCheck then count = count + 1 end
    if WorldMarkBarDB.showPull then count = count + 1 end

    local size, pad, fp = WorldMarkBarDB.size, WorldMarkBarDB.padding, WorldMarkBarDB.framePadding
    local vertical = WorldMarkBarDB.orientation == "vertical"
    local length = fp * 2 + count * size + (count - 1) * pad
    local thickness = fp * 2 + size

    frame:SetSize(vertical and thickness or length, vertical and length or thickness)
    frame:ClearAllPoints()
    frame:SetPoint(WorldMarkBarDB.point, UIParent, WorldMarkBarDB.relativePoint, WorldMarkBarDB.x, WorldMarkBarDB.y)

    dragHandle:SetSize(size, size)
    dragHandle:ClearAllPoints()
    if vertical then
        dragHandle:SetPoint("TOP", frame, "TOP", 0, -fp)
    else
        dragHandle:SetPoint("LEFT", frame, "LEFT", fp, 0)
    end

    local prev = dragHandle
    local function StackButton(button)
        button:SetSize(size, size)
        button:ClearAllPoints()
        if vertical then
            button:SetPoint("TOP", prev, "BOTTOM", 0, -pad)
        else
            button:SetPoint("LEFT", prev, "RIGHT", pad, 0)
        end
        button:Show()
        prev = button
    end

    if not orientationButton then
        orientationButton = CreateBarButton("WorldMarkBarOrientationButton")
        local label = orientationButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        label:SetPoint("CENTER")
        orientationButton.label = label
        orientationButton:SetScript("OnClick", function()
            local nextOrientation = WorldMarkBarDB.orientation == "vertical" and "horizontal" or "vertical"
            Layout(nextOrientation)
            GameTooltip:Hide()
        end)
    end
    orientationButton.label:SetText(vertical and "V" or "H")
    orientationButton.tooltipText = vertical and "Switch to horizontal layout" or "Switch to vertical layout"
    StackButton(orientationButton)

    if not switchButton then
        switchButton = CreateBarButton("WorldMarkBarSwitchButton")

        local icon = switchButton:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", switchButton, "TOPLEFT", 4, -4)
        icon:SetPoint("BOTTOMRIGHT", switchButton, "BOTTOMRIGHT", -4, 4)
        switchButton.modeIcon = icon

        switchButton:SetScript("OnClick", ToggleMode)
    end

    StackButton(switchButton)

    for i = 1, #BUTTONS do
        local b = buttons[i]
        if not b then
            b = CreateBarButton("WorldMarkBarButton"..i, true)
            buttons[i] = b

            local icon = b:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -4)
            icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -4, 4)
            b.icon = icon
        end

        StackButton(b)
    end

    if WorldMarkBarDB.showClearButton then
        if not clearButton then
            clearButton = CreateBarButton("WorldMarkBarClearButton", true)
            clearButton:SetScript("PreClick", function(self, mouseButton)
                if mouseButton ~= "LeftButton" or GetMode() ~= "F" or InCombatLockdown() then return end
                for _, id in ipairs(BUTTONS) do
                    local active = IsRaidMarkerActive(id)
                    if not issecretvalue(active) and active then
                        self:SetAttribute("*marker1", id)
                        self:SetAttribute("*type1", "worldmarker")
                        break
                    end
                end
            end)
            clearButton:SetScript("PostClick", function(self, mouseButton)
                if mouseButton ~= "LeftButton" or GetMode() ~= "F" or InCombatLockdown() then return end
                self:SetAttribute("*type1", nil)
                self:SetAttribute("*marker1", nil)
            end)
            local fs = clearButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            fs:SetPoint("CENTER")
            fs:SetText("X")
        end
        StackButton(clearButton)
    elseif clearButton then
        clearButton:Hide()
    end

    if WorldMarkBarDB.showReadyCheck then
        if not readyCheckButton then
            readyCheckButton = CreateBarButton("WorldMarkBarReadyCheckButton")
            readyCheckButton.tooltipText = "Ready Check"
            readyCheckButton:SetScript("OnClick", function()
                if CanStartGroupCheck() then C_PartyInfo.DoReadyCheck() end
            end)
            local tex = readyCheckButton:CreateTexture(nil, "ARTWORK")
            tex:SetPoint("TOPLEFT", readyCheckButton, "TOPLEFT", 4, -4)
            tex:SetPoint("BOTTOMRIGHT", readyCheckButton, "BOTTOMRIGHT", -4, 4)
            tex:SetTexture(ASSET_PATH .. "media/readycheck_marks")
        end
        StackButton(readyCheckButton)
    elseif readyCheckButton then
        readyCheckButton:Hide()
    end

    if WorldMarkBarDB.showPull then
        if not pullButton then
            pullButton = CreateBarButton("WorldMarkBarPullButton")
            pullButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            UpdatePullTooltip(pullButton)
            pullButton:SetScript("OnClick", OnPullClick)
            local tex = pullButton:CreateTexture(nil, "ARTWORK")
            tex:SetPoint("TOPLEFT", pullButton, "TOPLEFT", 4, -4)
            tex:SetPoint("BOTTOMRIGHT", pullButton, "BOTTOMRIGHT", -4, 4)
            tex:SetTexture(ASSET_PATH .. "media/clock_marks")
        end
        StackButton(pullButton)
    elseif pullButton then
        pullButton:Hide()
    end

    ApplyModeToButtons()
end

local function ApplyVisibility()
    if InCombatLockdown() then return end
    frame:SetShown(WorldMarkBarDB.shown)
end

local function SetupMinimapIcon()
    if not LibStub then return end
    local LDB = LibStub:GetLibrary("LibDataBroker-1.1", true)
    local DBIcon = LibStub:GetLibrary("LibDBIcon-1.0", true)
    if not LDB or not DBIcon then return end

    local broker = LDB:NewDataObject("WorldMarkBar", {
        type = "launcher",
        text = "WMB",
        icon = ASSET_PATH .. "WorldMarkBar.tga",

        OnClick = function(_, button)
            if button == "LeftButton" then
                WorldMarkBarDB.shown = not WorldMarkBarDB.shown
                ApplyVisibility()
            elseif button == "RightButton" then
                WorldMarkBarDB.locked = not WorldMarkBarDB.locked
                print("WMB:", WorldMarkBarDB.locked and "Locked" or "Unlocked")
            end
        end,

        OnTooltipShow = function(tt)
            tt:AddLine("WorldMarkBar")
            tt:AddLine("Left Click: Show/Hide", 0.9, 0.9, 0.9)
            tt:AddLine("Right Click: Lock/Unlock", 0.9, 0.9, 0.9)
        end,
    })

    DBIcon:Register("WorldMarkBar", broker, WorldMarkBarDB.minimap)
end

SLASH_WORLDMARKBAR1 = "/wmb"
SLASH_WORLDMARKBAR2 = "/worldmarkbar"
SlashCmdList["WORLDMARKBAR"] = function(msg)
    msg = (msg or ""):lower()

    if msg == "lock" then
        WorldMarkBarDB.locked = true
        print("WMB: Locked")
    elseif msg == "unlock" then
        WorldMarkBarDB.locked = false
        print("WMB: Unlocked")
    elseif msg == "hide" then
        WorldMarkBarDB.shown = false
        ApplyVisibility()
    elseif msg == "show" then
        WorldMarkBarDB.shown = true
        ApplyVisibility()
    elseif msg == "horizontal" or msg == "vertical" then
        Layout(msg)
    elseif msg == "f" or msg == "flag" or msg == "flags" then
        if InCombatLockdown() then
            print("WMB: Can't swap on combat mode.")
            return
        end
        WorldMarkBarDB.mode = "F"
        ApplyModeToButtons()
    elseif msg == "m" or msg == "mark" or msg == "marks" then
        if InCombatLockdown() then
            print("WMB: Can't swap on combat mode.")
            return
        end
        WorldMarkBarDB.mode = "M"
        ApplyModeToButtons()
    elseif msg == "minimap" and LibStub then
        local DBIcon = LibStub:GetLibrary("LibDBIcon-1.0", true)
        if DBIcon then
            WorldMarkBarDB.minimap.hide = not WorldMarkBarDB.minimap.hide
            if WorldMarkBarDB.minimap.hide then
                DBIcon:Hide("WorldMarkBar")
            else
                DBIcon:Show("WorldMarkBar")
            end
        end
    else
        print("WorldMarkBar commands:")
        print("  /wmb show | hide")
        print("  /wmb lock | unlock")
        print("  /wmb f | m")
        print("  /wmb horizontal | vertical")
        print("  /wmb minimap")
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON_NAME then return end
        WorldMarkBarDB = ApplyDefaults(WorldMarkBarDB, defaults)
        local duration = tonumber(WorldMarkBarDB.pullSeconds)
        WorldMarkBarDB.pullSeconds = tContains(PULL_DURATIONS, duration) and duration or defaults.pullSeconds
        if not InCombatLockdown() then Layout() end
        ApplyVisibility()
        SetupMinimapIcon()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if not switchButton then Layout() end
        ApplyVisibility()
    end
end)
