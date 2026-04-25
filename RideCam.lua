-- RideCam
-- Adjusts camera height when mounted on registered mounts
-- Requires UnitXP SP3
-- Usage: mount up and type /ridecam add to register current mount

-- Hardcoded textures (always active, cannot be removed via command)
local HARDCODED_TEXTURES = {
    ["Interface\\Icons\\Ability_Mount_JungleTiger"] = true,
    -- Add more fixed textures here:
    -- ["Interface\\Icons\\TextureName"] = true,
}

-- Default vertical displacement value (negative = lower camera)
local DEFAULT_CAMERA_OFFSET = -1

local isCameraAdjusted = false
local previousOffset = 0

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[RideCam]|r " .. msg)
end

local function GetCurrentOffset()
    local ok, val = pcall(UnitXP, "cameraVerticalDisplacement", "get")
    if ok and type(val) == "number" then return val end
    return 0
end

local function GetCameraOffset()
    if RideCamDB and RideCamDB.cameraOffset then
        return RideCamDB.cameraOffset
    end
    return DEFAULT_CAMERA_OFFSET
end

local function IsRegisteredTexture(texture)
    if HARDCODED_TEXTURES[texture] then return true end
    if RideCamDB and RideCamDB.mounts and RideCamDB.mounts[texture] then return true end
    return false
end

local function CheckMountBuffs()
    local foundMount = false
    for i = 1, 32 do
        local texture = UnitBuff("player", i)
        if texture == nil then break end
        if IsRegisteredTexture(texture) then
            foundMount = true
            break
        end
    end

    if foundMount and not isCameraAdjusted then
        previousOffset = GetCurrentOffset()
        pcall(UnitXP, "cameraVerticalDisplacement", "set", GetCameraOffset())
        isCameraAdjusted = true
    elseif not foundMount and isCameraAdjusted then
        pcall(UnitXP, "cameraVerticalDisplacement", "set", previousOffset)
        isCameraAdjusted = false
    end
end

SLASH_RIDECAM1 = "/ridecam"
SlashCmdList["RIDECAM"] = function(msg)
    msg = string.lower(msg or "")

    if msg == "add" or string.find(msg, "^add %d+$") then
        local index = 1
        local _, _, num = string.find(msg, "^add (%d+)$")
        if num then index = tonumber(num) end
        local texture = UnitBuff("player", index)
        if not texture then
            Print("No buff found at index " .. index .. ". Are you mounted?")
            return
        end
        if HARDCODED_TEXTURES[texture] then
            Print("This mount is already in the hardcoded list.")
            return
        end
        if RideCamDB.mounts[texture] then
            Print("Mount already registered.")
        else
            RideCamDB.mounts[texture] = true
            Print("Mount registered! (" .. texture .. ")")
        end

    elseif msg == "remove" or string.find(msg, "^remove %d+$") then
        local index = 1
        local _, _, num = string.find(msg, "^remove (%d+)$")
        if num then index = tonumber(num) end
        local texture = UnitBuff("player", index)
        if not texture then
            Print("No buff found at index " .. index .. ". Are you mounted?")
            return
        end
        if HARDCODED_TEXTURES[texture] then
            Print("This mount is in the hardcoded list and cannot be removed via command.")
            return
        end
        if RideCamDB.mounts[texture] then
            RideCamDB.mounts[texture] = nil
            Print("Mount removed.")
        else
            Print("Mount was not registered.")
        end

    elseif string.find(msg, "^offset") then
        local _, _, val = string.find(msg, "^offset%s+(%-?%d+%.?%d*)$")
        if not val then
            Print("Current offset: " .. GetCameraOffset())
            Print("Usage: /ridecam offset -1.5")
            return
        end
        local num = tonumber(val)
        if not num then
            Print("Invalid value. Example: /ridecam offset -1.5")
            return
        end
        if num < -1 or num > 4 then
            Print("Value out of range. Must be between -1 and 4.")
            return
        end
        RideCamDB.cameraOffset = num
        Print("Camera offset set to " .. num .. ".")
        -- If currently adjusted, apply new value immediately
        if isCameraAdjusted then
            pcall(UnitXP, "cameraVerticalDisplacement", "set", num)
        end

    elseif msg == "list" then
        Print("Hardcoded mounts:")
        for texture, _ in pairs(HARDCODED_TEXTURES) do
            DEFAULT_CHAT_FRAME:AddMessage("  - " .. texture)
        end
        Print("Registered via command:")
        local count = 0
        for texture, _ in pairs(RideCamDB.mounts) do
            DEFAULT_CHAT_FRAME:AddMessage("  - " .. texture)
            count = count + 1
        end
        if count == 0 then DEFAULT_CHAT_FRAME:AddMessage("  (none)") end

    else
        Print("Commands:")
        Print("  /ridecam add [N]       - register buff at index N (default: 1)")
        Print("  /ridecam remove [N]    - remove buff at index N (default: 1)")
        Print("  /ridecam offset <val>  - set camera offset (e.g. -1.5)")
        Print("  /ridecam list          - list all registered mounts")
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("UNIT_AURA")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:SetScript("OnEvent", function()
    if event == "PLAYER_LOGIN" then
        if not RideCamDB then RideCamDB = { mounts = {}, cameraOffset = DEFAULT_CAMERA_OFFSET } end
        if not RideCamDB.mounts then RideCamDB.mounts = {} end
        if not RideCamDB.cameraOffset then RideCamDB.cameraOffset = DEFAULT_CAMERA_OFFSET end
        Print("Loaded. Type /ridecam for help.")
    elseif event == "UNIT_AURA" and arg1 == "player" then
        CheckMountBuffs()
    elseif event == "PLAYER_ENTERING_WORLD" then
        CheckMountBuffs()
    end
end)
