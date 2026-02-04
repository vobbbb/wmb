local ADDON_NAME = ...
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
    mode = "F",
    minimap = { hide = false },
}

local BUTTONS = {1,2,3,4,5,6,7,8}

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

local function BuildFlagPlaceMacro(id) return string.format("/wm %d", id) end
local function BuildFlagClearAllMacro() return "/cwm 0" end
local function BuildMarkSetMacro(id) return string.format("/tm [@target,exists] %d", id) end
local function BuildMarkClearMacro() return "/tm [@target,exists] 0" end
local function BuildReadyCheckMacro() return "/readycheck" end
local function BuildPullMacro() return "/pull 15" end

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
handleIcon:SetTexture("Interface/AddOns/WorldMarkBar/media/drag")
dragHandle.icon = handleIcon

local function SavePosition()
    local p, _, rp, x, y = frame:GetPoint()
    WorldMarkBarDB.point, WorldMarkBarDB.relativePoint = p, rp
    WorldMarkBarDB.x, WorldMarkBarDB.y = x, y
end

local function StartMove()
    if WorldMarkBarDB.locked then return end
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
local switchButton = nil
local clearButton = nil
local readyCheckButton = nil
local pullButton = nil

local function CreateSecureButton(name)
    local b = CreateFrame("Button", name, frame, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp")
    b:SetAttribute("type", "macro")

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

local function GetMode()
    return (WorldMarkBarDB.mode == "M") and "M" or "F"
end

local function UpdateSwitchVisual()
    if not switchButton then return end
    local mode = GetMode()

    if switchButton.modeIcon then
        if mode == "F" then
            switchButton.modeIcon:SetTexture("Interface/AddOns/WorldMarkBar/media/mode_flags")
            switchButton.tooltipText = "Modo: Flags\nClick: Swap to Marks"
        else
            switchButton.modeIcon:SetTexture("Interface/AddOns/WorldMarkBar/media/mode_marks")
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
    local mode = GetMode()
    UpdateSwitchVisual()
    UpdateIconsForMode()

    if InCombatLockdown() then return end

    for i, id in ipairs(BUTTONS) do
        local b = buttons[i]
        if b then
            if mode == "F" then
                b:SetAttribute("macrotext", BuildFlagPlaceMacro(id))
                b.tooltipText = ("F: Put flag on floor %d"):format(id)
            else
                b:SetAttribute("macrotext", BuildMarkSetMacro(id))
                b.tooltipText = ("M: put mark on target %d"):format(id)
            end
        end
    end

    if clearButton then
        if mode == "F" then
            clearButton:SetAttribute("macrotext", BuildFlagClearAllMacro())
            clearButton.tooltipText = "F: Remove all flags"
            clearButton.clearText:SetText("X")
        else
            clearButton:SetAttribute("macrotext", BuildMarkClearMacro())
            clearButton.tooltipText = "M: Remove mark from target"
            clearButton.clearText:SetText("X")
        end
    end

    if readyCheckButton then
        readyCheckButton:SetAttribute("macrotext", BuildReadyCheckMacro())
        readyCheckButton.tooltipText = "Ready Check"
    end

    if pullButton then
        pullButton:SetAttribute("macrotext", BuildPullMacro())
        pullButton.tooltipText = "Pull 15s"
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

local function Layout()
    local count = 1 + 1 + #BUTTONS 
    if WorldMarkBarDB.showClearButton then count = count + 1 end
    if WorldMarkBarDB.showReadyCheck then count = count + 1 end
    if WorldMarkBarDB.showPull then count = count + 1 end

    local size, pad, fp = WorldMarkBarDB.size, WorldMarkBarDB.padding, WorldMarkBarDB.framePadding

    frame:SetSize(fp*2 + (count * size) + ((count - 1) * pad), fp*2 + size)
    frame:ClearAllPoints()
    frame:SetPoint(WorldMarkBarDB.point, UIParent, WorldMarkBarDB.relativePoint, WorldMarkBarDB.x, WorldMarkBarDB.y)

    dragHandle:SetSize(size, size)
    dragHandle:ClearAllPoints()
    dragHandle:SetPoint("LEFT", frame, "LEFT", fp, 0)

    local prev = dragHandle

    if WorldMarkBarDB.showReadyCheck then
        if not readyCheckButton then
            readyCheckButton = CreateSecureButton("WorldMarkBarReadyCheckButton")
            local tex = readyCheckButton:CreateTexture(nil, "ARTWORK")
            tex:SetPoint("TOPLEFT", readyCheckButton, "TOPLEFT", 4, -4)
            tex:SetPoint("BOTTOMRIGHT", readyCheckButton, "BOTTOMRIGHT", -4, 4)
            tex:SetTexture("Interface/AddOns/WorldMarkBar/media/readycheck_marks")
        end
        readyCheckButton:SetSize(size, size)
        readyCheckButton:ClearAllPoints()
        readyCheckButton:SetPoint("LEFT", prev, "RIGHT", pad, 0)
        readyCheckButton:Show()
        prev = readyCheckButton
    elseif readyCheckButton then
        readyCheckButton:Hide()
    end

    if WorldMarkBarDB.showPull then
        if not pullButton then
            pullButton = CreateSecureButton("WorldMarkBarPullButton")
            local tex = pullButton:CreateTexture(nil, "ARTWORK")
            tex:SetPoint("TOPLEFT", pullButton, "TOPLEFT", 4, -4)
            tex:SetPoint("BOTTOMRIGHT", pullButton, "BOTTOMRIGHT", -4, 4)
            tex:SetTexture("Interface/AddOns/WorldMarkBar/media/clock_marks")
        end
        pullButton:SetSize(size, size)
        pullButton:ClearAllPoints()
        pullButton:SetPoint("LEFT", prev, "RIGHT", pad, 0)
        pullButton:Show()
        prev = pullButton
    elseif pullButton then
        pullButton:Hide()
    end

    if not switchButton then
        switchButton = CreateSecureButton("WorldMarkBarSwitchButton")

        local icon = switchButton:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", switchButton, "TOPLEFT", 4, -4)
        icon:SetPoint("BOTTOMRIGHT", switchButton, "BOTTOMRIGHT", -4, 4)
        switchButton.modeIcon = icon

        switchButton:SetScript("OnClick", ToggleMode)
    end

    switchButton:SetSize(size, size)
    switchButton:ClearAllPoints()
    switchButton:SetPoint("LEFT", prev, "RIGHT", pad, 0)
    prev = switchButton

    for i, id in ipairs(BUTTONS) do
        local b = buttons[i]
        if not b then
            b = CreateSecureButton("WorldMarkBarButton"..i)
            buttons[i] = b

            local icon = b:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -4)
            icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -4, 4)
            b.icon = icon
        end

        b:SetSize(size, size)
        b:ClearAllPoints()
        b:SetPoint("LEFT", prev, "RIGHT", pad, 0)
        b:Show()
        prev = b
    end

    if WorldMarkBarDB.showClearButton then
        if not clearButton then
            clearButton = CreateSecureButton("WorldMarkBarClearButton")
            local fs = clearButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            fs:SetPoint("CENTER")
            fs:SetText("X")
            clearButton.clearText = fs
        end
        clearButton:SetSize(size, size)
        clearButton:ClearAllPoints()
        clearButton:SetPoint("LEFT", prev, "RIGHT", pad, 0)
        clearButton:Show()
    elseif clearButton then
        clearButton:Hide()
    end

    ApplyModeToButtons()
    if WorldMarkBarDB.shown then frame:Show() else frame:Hide() end
end

local function SetupMinimapIcon()
    if not LibStub then return end
    local LDB = LibStub:GetLibrary("LibDataBroker-1.1", true)
    local DBIcon = LibStub:GetLibrary("LibDBIcon-1.0", true)
    if not LDB or not DBIcon then return end

    local broker = LDB:NewDataObject("WorldMarkBar", {
        type = "launcher",
        text = "WMB",
        icon = "Interface/AddOns/WorldMarkBar/WorldMarkBar",

        OnClick = function(_, button)
            if button == "LeftButton" then
                WorldMarkBarDB.shown = not WorldMarkBarDB.shown
                if WorldMarkBarDB.shown then frame:Show() else frame:Hide() end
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
        frame:Hide()
    elseif msg == "show" then
        WorldMarkBarDB.shown = true
        frame:Show()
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
        Layout()
        SetupMinimapIcon()
    elseif event == "PLAYER_REGEN_ENABLED" then
        ApplyModeToButtons()
    end
end)
