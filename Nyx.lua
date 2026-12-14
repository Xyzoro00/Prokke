--[[
    NYX V14 + BLADE V9 + KEY SYSTEM
    LUA PROTECT KEY TIMER
    DELTA EXECUTOR
    MOBILE + PC
]]

local CoreGui = game:GetService("CoreGui")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local HttpService = game:GetService("HttpService")

-- ═══════════════════════════════════════════════════════════
-- KEY SYSTEM CONFIG
-- ═══════════════════════════════════════════════════════════
local KEY_URL = "YOUR_RAW_URL_HERE" -- REPLACE WITH YOUR PASTEBIN/GITHUB RAW LINK
local SCRIPT_NAME = "Nyx_Blade_V9_Key"

local function getSavedKey()
    if isfile and readfile and isfolder then
        if not isfolder("NyxScripts") then makefolder("NyxScripts") end
        if isfile("NyxScripts/" .. SCRIPT_NAME .. ".txt") then
            return readfile("NyxScripts/" .. SCRIPT_NAME .. ".txt")
        end
    end
    return nil
end

local function saveKey(key)
    if isfile and writefile and isfolder then
        if not isfolder("NyxScripts") then makefolder("NyxScripts") end
        writefile("NyxScripts/" .. SCRIPT_NAME .. ".txt", key)
    end
end

-- ═══════════════════════════════════════════════════════════
-- UI LIBRARY
-- ═══════════════════════════════════════════════════════════
local C = {
    BG = Color3.fromRGB(13, 14, 16),
    ROW = Color3.fromRGB(22, 23, 26),
    BORDER = Color3.fromRGB(42, 43, 47),
    WHITE = Color3.fromRGB(235, 236, 239),
    GREY = Color3.fromRGB(135, 137, 143),
    ON = Color3.fromRGB(225, 226, 230),
    BLUE = Color3.fromRGB(0, 100, 255),
    RED = Color3.fromRGB(255, 85, 85),
    GREEN = Color3.fromRGB(0, 255, 80)
}

local Italic = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)

local GUI = Instance.new("ScreenGui")
GUI.Name = "NyxKeySystem"
GUI.ResetOnSpawn = false
GUI.DisplayOrder = 1000
GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
GUI.Parent = CoreGui

-- ═══════════════════════════════════════════════════════════
-- MAIN LOGIC (Runs after key check)
-- ═══════════════════════════════════════════════════════════

local function LoadMainScript()
    -- CLEANUP
    pcall(function()
        local old = CoreGui:FindFirstChild("BladeV9")
        if old then old:Destroy() end
        local oldV14 = CoreGui:FindFirstChild("BladeV14")
        if oldV14 then oldV14:Destroy() end
    end)

    if getgenv().RIVALS_FLY_LOCK then
        pcall(function()
            RunService:UnbindFromRenderStep("RIVALS_FLY_LOCK")
            local p = getgenv().RIVALS_FLY_LOCK
            p.dead = true
            for _, c in pairs(p) do
                if type(c) == "userdata" and c.Disconnect then pcall(function() c:Disconnect() end) end
            end
            for _, d in pairs(p.drawings or {}) do
                pcall(function() d:Remove() end)
            end
        end)
    end
    if getgenv().RIVALS_ESP and getgenv().RIVALS_ESP.destroy then
        pcall(getgenv().RIVALS_ESP.destroy)
    end

    local ME = { dead = false, drawings = {} }
    getgenv().RIVALS_FLY_LOCK = ME

    local Config = {
        AimEnabled       = false,
        FlyEnabled       = false,
        FlyNoVisEnabled  = false,
        SpawnRadius      = 100,
        VisibleOnly      = true,
        FOV              = 160,
        AcquireRange     = 600,
        FlyHeight        = 2.5,
        FlySpeed         = 0.25,
        HoverTolerance   = 0.35,
        StickyReleaseDeg = 90,
        HeadAimOffset    = 0.0,
        HitboxNameHints  = {"Head", "Head_2", "Hitbox_Head", "HeadHitbox"},
        EspEnabled       = false,
        HpBgColor        = Color3.fromRGB(0, 0, 0),
        HpFgColor        = Color3.fromRGB(0, 255, 80),
        HpWidth          = 4,
        HpGap            = 4,
        BoxColor         = Color3.fromRGB(255, 255, 255),
        NameColor        = Color3.fromRGB(255, 255, 255),
        MaxDist          = 0,
    }

    local cam = workspace.CurrentCamera
    local fovCircle
    local currentTarget, currentPlr
    local currentTargetNoVis, currentPlrNoVis
    local spawnPositions = {}

    local FILTER_EXCLUDE = Enum.RaycastFilterType.Exclude
    if not FILTER_EXCLUDE then FILTER_EXCLUDE = Enum.RaycastFilterType.Blacklist end
    local rayParams = RaycastParams.new()
    rayParams.FilterType = FILTER_EXCLUDE
    rayParams.IgnoreWater = true

    if Drawing then
        fovCircle = Drawing.new("Circle")
        fovCircle.Thickness, fovCircle.NumSides, fovCircle.Radius = 1.5, 64, Config.FOV / 2
        fovCircle.Filled, fovCircle.Transparency, fovCircle.Visible = false, 0.6, true
        fovCircle.Color = Color3.fromRGB(255, 50, 50)
        ME.circle = fovCircle
    end

    local ESP = { dead = false, objects = {}, connections = {}, entries = {} }
    getgenv().RIVALS_ESP = ESP

    local function createEspEntry(plr)
        if ESP.entries[plr] then return end
        local ok, err = pcall(function()
            local box = Drawing.new("Square")
            box.Filled, box.Thickness, box.Visible = false, 1, false
            box.Color = Config.BoxColor
            box.Size, box.Position = Vector2.new(10, 10), Vector2.new(0, 0)
            local hpBg = Drawing.new("Square")
            hpBg.Filled, hpBg.Color, hpBg.Visible, hpBg.Thickness = true, Config.HpBgColor, false, 0
            hpBg.Size, hpBg.Position = Vector2.new(10, 10), Vector2.new(0, 0)
            local hpFg = Drawing.new("Square")
            hpFg.Filled, hpFg.Color, hpFg.Visible, hpFg.Thickness = true, Config.HpFgColor, false, 0
            hpFg.Size, hpFg.Position = Vector2.new(10, 10), Vector2.new(0, 0)
            local name = Drawing.new("Text")
            name.Center, name.Outline, name.Visible = true, true, false
            name.Color, name.Size = Config.NameColor, 14
            name.Font = Drawing.Fonts.Plex
            name.Text = ""
            name.Position = Vector2.new(0, 0)
            ESP.entries[plr] = { box = box, hpBg = hpBg, hpFg = hpFg, name = name }
            table.insert(ESP.objects, box); table.insert(ESP.objects, hpBg); table.insert(ESP.objects, hpFg); table.insert(ESP.objects, name)
        end)
    end

    local function destroyEspEntry(plr)
        local e = ESP.entries[plr]
        if not e then return end
        for _, obj in pairs(e) do pcall(function() obj:Remove() end) end
        ESP.entries[plr] = nil
    end

    for _, plr in ipairs(Players:GetPlayers()) do if plr ~= LP then createEspEntry(plr) end end
    table.insert(ESP.connections, Players.PlayerAdded:Connect(function(plr) if plr ~= LP then createEspEntry(plr) end end))
    table.insert(ESP.connections, Players.PlayerRemoving:Connect(function(plr) destroyEspEntry(plr) end))

    local function fetchCam()
        local ok, c = pcall(function() return workspace.CurrentCamera end)
        if ok and c then cam = c end
    end

    local function recordSpawn(plr, char)
        local hrp = char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 3)
        if hrp and not spawnPositions[plr] then spawnPositions[plr] = hrp.Position end
    end

    local function trackPlayer(plr)
        if plr.Character then recordSpawn(plr, plr.Character) end
        plr.CharacterAdded:Connect(function(char) spawnPositions[plr] = nil; recordSpawn(plr, char) end)
    end
    for _, p in ipairs(Players:GetPlayers()) do trackPlayer(p) end
    Players.PlayerAdded:Connect(trackPlayer)

    local cachedNearby = {}
    local lastCheckTime = 0
    local CHECK_INTERVAL = 1

    local function fastSpawnCheck()
        if tick() - lastCheckTime < CHECK_INTERVAL then return end
        lastCheckTime = tick()
        cachedNearby = {}
        local mySpawn = spawnPositions[LP]
        if not mySpawn then return end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local theirSpawn = spawnPositions[plr]
                if theirSpawn and (mySpawn - theirSpawn).Magnitude <= Config.SpawnRadius then
                    cachedNearby[plr] = true
                end
            end
        end
    end

    local function isEnemy(plr)
        if plr == LP then return false end
        if cachedNearby[plr] then return false end
        return true
    end

    ME.charConn = LP.CharacterAdded:Connect(function(char)
        task.wait(0.5)
        currentTarget, currentPlr = nil, nil
        currentTargetNoVis, currentPlrNoVis = nil, nil
        fetchCam(); recordSpawn(LP, char)
    end)
    ME.joinConn = Players.PlayerRemoving:Connect(function(p)
        spawnPositions[p] = nil; cachedNearby[p] = nil
        if currentPlr == p then currentTarget, currentPlr = nil, nil end
        if currentPlrNoVis == p then currentTargetNoVis, currentPlrNoVis = nil, nil end
    end)
    if LP.Character then recordSpawn(LP, LP.Character) end

    local function isVisible(part)
        if not Config.VisibleOnly then return true end
        local char = part.Parent
        if not char then return false end
        local origin = cam.CFrame.Position
        rayParams.FilterDescendantsInstances = {LP.Character, cam}
        local sz = part.Size
        local samples = {
            part.Position, part.Position + Vector3.new(0,  sz.Y * 0.4, 0),
            part.Position + Vector3.new(0, -sz.Y * 0.4, 0), part.Position + Vector3.new( sz.X * 0.3, 0, 0),
            part.Position + Vector3.new(-sz.X * 0.3, 0, 0), part.Position + Vector3.new(0, 0,  sz.Z * 0.3),
            part.Position + Vector3.new(0, 0, -sz.Z * 0.3),
        }
        for _, p in ipairs(samples) do
            local r = workspace:Raycast(origin, p - origin, rayParams)
            if not r or r.Instance:IsDescendantOf(char) or (r.Instance.Transparency >= 0.9 and not r.Instance.CanCollide) then return true end
        end
        return false
    end

    local function resolveHead(char)
        for _, n in ipairs(Config.HitboxNameHints) do
            local p = char:FindFirstChild(n)
            if p and p:IsA("BasePart") then return p end
        end
        local head = char:FindFirstChild("Head") or char:FindFirstChild("Head_2")
        if head and head:IsA("BasePart") then return head end
        return char:FindFirstChild("HumanoidRootPart")
    end

    local function baseValid(head, plr)
        if not head or not head.Parent then return false end
        local hum = head.Parent:FindFirstChildOfClass("Humanoid")
        if not (hum and hum.Health > 0) then return false end
        if not plr or not isEnemy(plr) then return false end
        return true
    end

    local function isValidTarget(h, p) return baseValid(h, p) and isVisible(h) end
    local function isValidTargetNoVis(h, p) return baseValid(h, p) end

    local function stickyGood(target, plrRef, validator)
        local head = resolveHead(target.Parent)
        if not head then return false end
        if not validator(head, plrRef) then return false end
        local toT = (head.Position - cam.CFrame.Position).Unit
        local angle = math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(toT), -1, 1)))
        return angle <= Config.StickyReleaseDeg, head
    end

    local function acquireWith(validator)
        local center = cam.ViewportSize * 0.5
        local radius = Config.FOV / 2
        local best, bestPlr, bestScore = nil, nil, math.huge
        for _, plr in ipairs(Players:GetPlayers()) do
            if isEnemy(plr) and plr.Character then
                local char = plr.Character
                local head = resolveHead(char)
                if head and validator(head, plr) then
                    local sp, on = cam:WorldToViewportPoint(head.Position)
                    if on and sp.Z > 0 then
                        local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                        if d < radius and d < bestScore then best, bestPlr, bestScore = head, plr, d end
                    end
                end
            end
        end
        if not best then
            for _, plr in ipairs(Players:GetPlayers()) do
                if isEnemy(plr) and plr.Character then
                    local char = plr.Character
                    local head = resolveHead(char)
                    if head and validator(head, plr) then
                        local dist = (head.Position - cam.CFrame.Position).Magnitude
                        if dist <= Config.AcquireRange and dist < bestScore then best, bestPlr, bestScore = head, plr, dist end
                    end
                end
            end
        end
        return best, bestPlr
    end

    local function computeFlyPos(head) return Vector3.new(head.Position.X, head.Position.Y + Config.FlyHeight, head.Position.Z) end

    local function aimCameraAt(head)
        local aimPos = head.Position + Vector3.new(0, head.Size.Y * 0.5, 0) + Vector3.new(0, Config.HeadAimOffset, 0)
        local camPos = cam.CFrame.Position
        local dir = (aimPos - camPos)
        if dir.Magnitude < 0.01 then return end
        dir = dir.Unit
        local right = dir:Cross(Vector3.new(0, 1, 0))
        if right.Magnitude < 0.01 then right = Vector3.new(1, 0, 0) end
        right = right.Unit
        local up = right:Cross(dir).Unit
        cam.CFrame = CFrame.fromMatrix(camPos, right, up, -dir)
    end

    local function flyStep(hrp, head)
        local flyTo = computeFlyPos(head)
        local delta = flyTo - hrp.Position
        local dist  = delta.Magnitude
        if dist > Config.HoverTolerance then
            local alpha = math.clamp(Config.FlySpeed, 0, 1)
            if dist < Config.HoverTolerance * 4 then alpha = alpha * (dist / (Config.HoverTolerance * 4)) end
            hrp.CFrame = CFrame.lookAt(hrp.Position + delta * alpha, head.Position)
        end
    end

    local function getBox(char)
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local head = char:FindFirstChild("Head")
        if not hrp or not head then return nil end
        local topScreen, on1 = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
        local botScreen, on2 = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
        if on1 and on2 then
            local height = botScreen.Y - topScreen.Y
            local width = height * 0.5
            return Vector2.new(topScreen.X - width / 2, topScreen.Y), Vector2.new(width, height)
        end
        return nil
    end

    local function render()
        if ME.dead then return end
        if fovCircle then
            fovCircle.Position = cam.ViewportSize * 0.5
            fovCircle.Radius = Config.FOV / 2
            fovCircle.Visible = Config.AimEnabled
        end
        
        if Config.AimEnabled or Config.FlyEnabled or Config.FlyNoVisEnabled then
            fastSpawnCheck() 
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                if Config.AimEnabled then
                    if currentTarget and currentPlr then
                        local ok, head = stickyGood(currentTarget, currentPlr, isValidTarget)
                        if not ok then currentTarget, currentPlr = nil, nil else currentTarget = head end
                    end
                    if not currentTarget then currentTarget, currentPlr = acquireWith(isValidTarget) end
                    if currentTarget then
                        if cam.CameraType == Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
                        aimCameraAt(currentTarget)
                    end
                end
                if Config.FlyEnabled and currentTarget then flyStep(hrp, currentTarget) end
                if Config.FlyNoVisEnabled and not Config.FlyEnabled then
                    if currentTargetNoVis and currentPlrNoVis then
                        local ok, head = stickyGood(currentTargetNoVis, currentPlrNoVis, isValidTargetNoVis)
                        if not ok then currentTargetNoVis, currentPlrNoVis = nil, nil else currentTargetNoVis = head end
                    end
                    if not currentTargetNoVis then currentTargetNoVis, currentPlrNoVis = acquireWith(isValidTargetNoVis) end
                    if currentTargetNoVis then flyStep(hrp, currentTargetNoVis) end
                end
            end
        end

        if not Config.EspEnabled then
            for _, e in pairs(ESP.entries) do
                e.box.Visible = false; e.hpBg.Visible = false; e.hpFg.Visible = false; e.name.Visible = false
            end
            return
        end

        fastSpawnCheck()
        for plr, e in pairs(ESP.entries) do
            local char = plr.Character
            local hum  = char and char:FindFirstChildOfClass("Humanoid")
            local hrp  = char and char:FindFirstChild("HumanoidRootPart")
            if not (char and hum and hum.Health > 0 and hrp and isEnemy(plr)) then
                e.box.Visible = false; e.hpBg.Visible = false; e.hpFg.Visible = false; e.name.Visible = false
                continue
            end
            if Config.MaxDist > 0 and (cam.CFrame.Position - hrp.Position).Magnitude > Config.MaxDist then
                e.box.Visible = false; e.hpBg.Visible = false; e.hpFg.Visible = false; e.name.Visible = false
                continue
            end
            local pos, size = getBox(char)
            if not pos or not size then
                e.box.Visible = false; e.hpBg.Visible = false; e.hpFg.Visible = false; e.name.Visible = false
                continue
            end
            local hpFrac = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
            pcall(function()
                e.box.Size = size; e.box.Position = pos; e.box.Visible = true
                local barX = pos.X - Config.HpGap - Config.HpWidth
                local barH = size.Y
                e.hpBg.Size = Vector2.new(Config.HpWidth, barH); e.hpBg.Position = Vector2.new(barX, pos.Y); e.hpBg.Visible = true
                local fgH = barH * hpFrac
                e.hpFg.Size = Vector2.new(Config.HpWidth, fgH); e.hpFg.Position = Vector2.new(barX, pos.Y + (barH - fgH))
                e.hpFg.Color = Color3.fromRGB(math.floor(255 * (1 - hpFrac)), math.floor(255 * hpFrac), 40); e.hpFg.Visible = true
                e.name.Text = plr.Name; e.name.Position = Vector2.new(pos.X + size.X / 2, pos.Y - 18); e.name.Visible = true
            end)
        end
    end

    RunService:UnbindFromRenderStep("RIVALS_FLY_LOCK")
    RunService:BindToRenderStep("RIVALS_FLY_LOCK", Enum.RenderPriority.Character.Value + 1, render)
    fetchCam()

    -- ═══════════════════════════════════════════════════════════
    -- MAIN UI (BLADE V9 TIMER + NYX FEATURES)
    -- ═══════════════════════════════════════════════════════════

    local MainGUI = Instance.new("ScreenGui")
    MainGUI.Name = "BladeV9"
    MainGUI.ResetOnSpawn = false
    MainGUI.DisplayOrder = 999
    MainGUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    MainGUI.Parent = CoreGui

    local Main = Instance.new("Frame")
    Main.Name = "Main"
    Main.Size = UDim2.fromOffset(230, 260)
    Main.Position = UDim2.new(0.5, -115, 0.5, -130)
    Main.BackgroundColor3 = C.BG
    Main.BorderSizePixel = 0
    Main.Parent = MainGUI
    Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 9)

    local Border = Instance.new("UIStroke")
    Border.Color = C.BORDER
    Border.Thickness = 1
    Border.Parent = Main

    local Header = Instance.new("Frame")
    Header.Size = UDim2.new(1, 0, 0, 42)
    Header.BackgroundTransparency = 1
    Header.Parent = Main

    local DragHandle = Instance.new("TextButton")
    DragHandle.Size = UDim2.new(1, -38, 1, 0)
    DragHandle.BackgroundTransparency = 1
    DragHandle.Text = ""
    DragHandle.AutoButtonColor = false
    DragHandle.ZIndex = 2
    DragHandle.Parent = Header

    local Logo = Instance.new("TextLabel")
    Logo.Position = UDim2.fromOffset(14, 0)
    Logo.Size = UDim2.new(1, -55, 1, 0)
    Logo.BackgroundTransparency = 1
    Logo.Text = "blade"
    Logo.TextColor3 = C.WHITE
    Logo.FontFace = Italic
    Logo.TextSize = 22
    Logo.TextXAlignment = Enum.TextXAlignment.Left
    Logo.ZIndex = 3
    Logo.Parent = Header

    local Divider = Instance.new("Frame")
    Divider.Position = UDim2.new(0, 0, 1, -1)
    Divider.Size = UDim2.new(1, 0, 0, 1)
    Divider.BackgroundColor3 = C.BORDER
    Divider.BorderSizePixel = 0
    Divider.Parent = Header

    local Min = Instance.new("TextButton")
    Min.Size = UDim2.fromOffset(24, 24)
    Min.Position = UDim2.new(1, -33, 0, 9)
    Min.BackgroundColor3 = C.ROW
    Min.Text = "−"
    Min.TextColor3 = C.GREY
    Min.TextSize = 17
    Min.FontFace = Italic
    Min.ZIndex = 5
    Min.Parent = Header
    Instance.new("UICorner", Min).CornerRadius = UDim.new(1, 0)

    local KeyTitle = Instance.new("TextLabel")
    KeyTitle.Position = UDim2.fromOffset(10, 46)
    KeyTitle.Size = UDim2.new(1, -20, 0, 13)
    KeyTitle.BackgroundTransparency = 1
    KeyTitle.Text = "KEY EXPIRES IN"
    KeyTitle.TextColor3 = C.BLUE
    KeyTitle.TextSize = 10
    KeyTitle.FontFace = Italic
    KeyTitle.TextXAlignment = Enum.TextXAlignment.Center
    KeyTitle.Parent = Main

    local KeyTimer = Instance.new("TextLabel")
    KeyTimer.Position = UDim2.fromOffset(5, 59)
    KeyTimer.Size = UDim2.new(1, -10, 0, 25)
    KeyTimer.BackgroundTransparency = 1
    KeyTimer.Text = "--d --:--:--"
    KeyTimer.TextColor3 = C.WHITE
    KeyTimer.TextSize = 19
    KeyTimer.FontFace = Italic
    KeyTimer.TextXAlignment = Enum.TextXAlignment.Center
    KeyTimer.Parent = Main

    local KeyStatus = Instance.new("TextLabel")
    KeyStatus.Position = UDim2.fromOffset(5, 83)
    KeyStatus.Size = UDim2.new(1, -10, 0, 12)
    KeyStatus.BackgroundTransparency = 1
    KeyStatus.TextSize = 9
    KeyStatus.FontFace = Italic
    KeyStatus.TextColor3 = C.GREY
    KeyStatus.TextXAlignment = Enum.TextXAlignment.Center
    KeyStatus.Parent = Main

    local function FormatTime(seconds)
        seconds = math.max(0, math.floor(seconds))
        local days = math.floor(seconds / 86400)
        local hours = math.floor((seconds % 86400) / 3600)
        local minutes = math.floor((seconds % 3600) / 60)
        local secs = seconds % 60
        return string.format("%02dd %02d:%02d:%02d", days, hours, minutes, secs)
    end

    local KAvail, KValid, KLife, KTime = pcall(function()
        return LuaProtect.Key
    end)
    
    if KAvail and KValid then
        local info = KTime
        if info.Lifetime then
            KeyTitle.Text = "KEY STATUS"
            KeyTimer.Text = "LIFETIME"
            KeyStatus.Text = "YOUR KEY IS ACTIVE"
            KeyStatus.TextColor3 = C.BLUE
        else
            local endTime = os.time() + (tonumber(info.TimeLeft) or 0)
            task.spawn(function()
                while MainGUI.Parent and KeyTimer.Parent do
                    local remaining = math.max(0, endTime - os.time())
                    if remaining <= 0 then
                        KeyTimer.Text = "00d 00:00:00"
                        KeyStatus.Text = "KEY EXPIRED"
                        KeyStatus.TextColor3 = C.RED
                        break
                    end
                    KeyTimer.Text = FormatTime(remaining)
                    KeyStatus.Text = "YOUR KEY IS ACTIVE"
                    KeyStatus.TextColor3 = C.BLUE
                    task.wait(1)
                end
            end)
        end
    else
        -- Fallback if executor doesn't have LuaProtect native support
        KeyTitle.Text = "KEY STATUS"
        KeyTimer.Text = "ACTIVE"
        KeyStatus.Text = "VERIFIED"
        KeyStatus.TextColor3 = C.BLUE
    end

    local TabBar = Instance.new("Frame")
    TabBar.Position = UDim2.fromOffset(9, 101)
    TabBar.Size = UDim2.new(1, -18, 0, 25)
    TabBar.BackgroundTransparency = 1
    TabBar.Parent = Main

    local function CreateTab(name, position)
        local Button = Instance.new("TextButton")
        Button.Size = UDim2.new(0.5, -3, 1, 0)
        Button.Position = position
        Button.BackgroundColor3 = C.ROW
        Button.Text = name
        Button.TextColor3 = C.GREY
        Button.TextSize = 11
        Button.FontFace = Italic
        Button.AutoButtonColor = false
        Button.Parent = TabBar
        Instance.new("UICorner", Button).CornerRadius = UDim.new(0, 5)
        local Underline = Instance.new("Frame")
        Underline.Size = UDim2.new(0.55, 0, 0, 2)
        Underline.Position = UDim2.new(0.225, 0, 1, -2)
        Underline.BackgroundColor3 = C.WHITE
        Underline.BorderSizePixel = 0
        Underline.Visible = false
        Underline.Parent = Button
        return Button, Underline
    end

    local CombatTab, CombatLine = CreateTab("COMBAT", UDim2.fromOffset(0, 0))
    local VisualTab, VisualLine = CreateTab("VISUAL", UDim2.new(0.5, 3, 0, 0))

    local Content = Instance.new("Frame")
    Content.Position = UDim2.fromOffset(0, 132)
    Content.Size = UDim2.new(1, 0, 1, -132)
    Content.BackgroundTransparency = 1
    Content.Parent = Main

    local CombatPage = Instance.new("Frame")
    CombatPage.Size = UDim2.fromScale(1, 1)
    CombatPage.BackgroundTransparency = 1
    CombatPage.Parent = Content

    local VisualPage = Instance.new("Frame")
    VisualPage.Size = UDim2.fromScale(1, 1)
    VisualPage.BackgroundTransparency = 1
    VisualPage.Visible = false
    VisualPage.Parent = Content

    local States = {
        Combat = { Aimlock = Config.AimEnabled, Fly = Config.FlyEnabled, FlyNoVis = Config.FlyNoVisEnabled },
        Visual = { Esp = Config.EspEnabled }
    }

    local function CreateOption(parent, section, name, description, y, onChange)
        local Row = Instance.new("Frame")
        Row.Position = UDim2.fromOffset(9, y)
        Row.Size = UDim2.new(1, -18, 0, 39)
        Row.BackgroundColor3 = C.ROW
        Row.BorderSizePixel = 0
        Row.Parent = parent
        Instance.new("UICorner", Row).CornerRadius = UDim.new(0, 6)

        local Label = Instance.new("TextLabel")
        Label.Position = UDim2.fromOffset(12, 3)
        Label.Size = UDim2.new(1, -65, 0, 19)
        Label.BackgroundTransparency = 1
        Label.Text = name
        Label.TextColor3 = C.WHITE
        Label.TextSize = 13
        Label.FontFace = Italic
        Label.TextXAlignment = Enum.TextXAlignment.Left
        Label.Parent = Row

        local Description = Instance.new("TextLabel")
        Description.Position = UDim2.fromOffset(12, 20)
        Description.Size = UDim2.new(1, -65, 0, 13)
        Description.BackgroundTransparency = 1
        Description.Text = description
        Description.TextColor3 = C.GREY
        Description.TextSize = 9
        Description.FontFace = Italic
        Description.TextXAlignment = Enum.TextXAlignment.Left
        Description.Parent = Row

        local Button = Instance.new("TextButton")
        Button.Position = UDim2.new(1, -42, 0.5, -9)
        Button.Size = UDim2.fromOffset(32, 18)
        Button.BackgroundColor3 = States[section][name] and C.ON or C.BORDER
        Button.Text = ""
        Button.AutoButtonColor = false
        Button.Parent = Row
        Instance.new("UICorner", Button).CornerRadius = UDim.new(1, 0)

        local Dot = Instance.new("Frame")
        Dot.Size = UDim2.fromOffset(12, 12)
        Dot.Position = States[section][name] and UDim2.new(1, -15, 0, 3) or UDim2.fromOffset(3, 3)
        Dot.BackgroundColor3 = States[section][name] and C.BG or C.GREY
        Dot.BorderSizePixel = 0
        Dot.Parent = Button
        Instance.new("UICorner", Dot).CornerRadius = UDim.new(1, 0)

        Button.Activated:Connect(function()
            States[section][name] = not States[section][name]
            local enabled = States[section][name]
            TweenService:Create(Button, TweenInfo.new(0.18), { BackgroundColor3 = enabled and C.ON or C.BORDER }):Play()
            TweenService:Create(Dot, TweenInfo.new(0.18), {
                Position = enabled and UDim2.new(1, -15, 0, 3) or UDim2.fromOffset(3, 3),
                BackgroundColor3 = enabled and C.BG or C.GREY
            }):Play()
            if onChange then onChange(enabled) end
        end)
    end

    CreateOption(CombatPage, "Combat", "Aimlock", "locked to enemy head", 0, function(v) Config.AimEnabled = v end)
    CreateOption(CombatPage, "Combat", "Fly", "fly only if visible", 44, function(v) Config.FlyEnabled = v end)
    CreateOption(CombatPage, "Combat", "FlyNoVis", "fly even if not visible", 88, function(v) Config.FlyNoVisEnabled = v end)
    CreateOption(VisualPage, "Visual", "Esp", "enemy box, hp, name", 0, function(v) Config.EspEnabled = v end)

    local function SelectTab(tab)
        local combatSelected = tab == "Combat"
        CombatPage.Visible = combatSelected
        VisualPage.Visible = not combatSelected
        CombatTab.BackgroundColor3 = combatSelected and C.ROW or C.BG
        VisualTab.BackgroundColor3 = combatSelected and C.BG or C.ROW
        CombatTab.TextColor3 = combatSelected and C.WHITE or C.GREY
        VisualTab.TextColor3 = combatSelected and C.GREY or C.WHITE
        CombatLine.Visible = combatSelected
        VisualLine.Visible = not combatSelected
    end

    CombatTab.Activated:Connect(function() SelectTab("Combat") end)
    VisualTab.Activated:Connect(function() SelectTab("Visual") end)
    SelectTab("Combat")

    local Circle = Instance.new("TextButton")
    Circle.Name = "BladeIcon"
    Circle.Size = UDim2.fromOffset(36, 36)
    Circle.Position = UDim2.new(0.5, -18, 0.5, -18)
    Circle.BackgroundColor3 = C.BLUE
    Circle.Text = ""
    Circle.Visible = false
    Circle.AutoButtonColor = false
    Circle.Parent = MainGUI
    Instance.new("UICorner", Circle).CornerRadius = UDim.new(1, 0)

    local CircleBorder = Instance.new("UIStroke")
    CircleBorder.Color = Color3.fromRGB(0, 85, 230)
    CircleBorder.Thickness = 1
    CircleBorder.Parent = Circle

    local Emblem = Instance.new("Frame")
    Emblem.Name = "RobloxLogo"
    Emblem.AnchorPoint = Vector2.new(0.5, 0.5)
    Emblem.Position = UDim2.fromScale(0.5, 0.5)
    Emblem.Size = UDim2.fromOffset(21, 21)
    Emblem.Rotation = 12
    Emblem.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    Emblem.BorderSizePixel = 0
    Emblem.ZIndex = 3
    Emblem.Parent = Circle

    local Cutout = Instance.new("Frame")
    Cutout.Name = "LogoCutout"
    Cutout.AnchorPoint = Vector2.new(0.5, 0.5)
    Cutout.Position = UDim2.fromScale(0.5, 0.5)
    Cutout.Size = UDim2.fromOffset(7, 7)
    Cutout.BackgroundColor3 = C.BLUE
    Cutout.BorderSizePixel = 0
    Cutout.ZIndex = 4
    Cutout.Parent = Emblem

    local function MakeDraggable(object, onTap)
        local dragging, moved, activeInput, startPosition, startPoint = false, false, nil, nil, nil
        object.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true; moved = false; activeInput = input; startPoint = input.Position; startPosition = object.Position
            end
        end)
        UIS.InputChanged:Connect(function(input)
            if not dragging then return end
            local validInput = input == activeInput or input.UserInputType == Enum.UserInputType.MouseMovement
            if not validInput then return end
            local delta = input.Position - startPoint
            if delta.Magnitude > 5 then moved = true end
            object.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end)
        UIS.InputEnded:Connect(function(input)
            local ending = input == activeInput or input.UserInputType == Enum.UserInputType.MouseButton1
            if dragging and ending then
                dragging = false; activeInput = nil
                if not moved and onTap then onTap() end
            end
        end)
    end

    MakeDraggable(DragHandle)
    MakeDraggable(Circle, function()
        if Circle.Visible then
            Main.Position = Circle.Position
            Circle.Visible = false
            Main.Visible = true
        end
    end)
    Min.Activated:Connect(function()
        Circle.Position = Main.Position
        Main.Visible = false
        Circle.Visible = true
    end)

    GUI:Destroy() -- Removes the key system UI once unlocked
    print("BLADE V9 + NYX V14 COMBINED LOADED")
end

-- ═══════════════════════════════════════════════════════════
-- KEY SYSTEM UI & VALIDATION
-- ═══════════════════════════════════════════════════════════

local KeyUI = Instance.new("Frame")
KeyUI.Size = UDim2.fromOffset(280, 180)
KeyUI.Position = UDim2.new(0.5, -140, 0.5, -90)
KeyUI.BackgroundColor3 = C.BG
KeyUI.BorderSizePixel = 0
KeyUI.Parent = GUI
Instance.new("UICorner", KeyUI).CornerRadius = UDim.new(0, 9)

local KeyUIStroke = Instance.new("UIStroke")
KeyUIStroke.Color = C.BORDER
KeyUIStroke.Thickness = 1
KeyUIStroke.Parent = KeyUI

local KeyLogo = Instance.new("TextLabel")
KeyLogo.Size = UDim2.new(1, 0, 0, 40)
KeyLogo.BackgroundTransparency = 1
KeyLogo.Text = "NYX KEY SYSTEM"
KeyLogo.TextColor3 = C.WHITE
KeyLogo.TextSize = 20
KeyLogo.FontFace = Italic
KeyLogo.Parent = KeyUI

local KeyDiv = Instance.new("Frame")
KeyDiv.Position = UDim2.new(0, 0, 0, 40)
KeyDiv.Size = UDim2.new(1, 0, 0, 1)
KeyDiv.BackgroundColor3 = C.BORDER
KeyDiv.BorderSizePixel = 0
KeyDiv.Parent = KeyUI

local KeyInput = Instance.new("TextBox")
KeyInput.Size = UDim2.new(1, -40, 0, 35)
KeyInput.Position = UDim2.new(0, 20, 0, 55)
KeyInput.BackgroundColor3 = C.ROW
KeyInput.TextColor3 = C.WHITE
KeyInput.PlaceholderText = "Paste your key here..."
KeyInput.PlaceholderColor3 = C.GREY
KeyInput.TextSize = 13
KeyInput.FontFace = Italic
KeyInput.Text = ""
KeyInput.Parent = KeyUI
Instance.new("UICorner", KeyInput).CornerRadius = UDim.new(0, 5)
local KeyInputStroke = Instance.new("UIStroke")
KeyInputStroke.Color = C.BORDER
KeyInputStroke.Parent = KeyInput

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -40, 0, 20)
StatusLabel.Position = UDim2.new(0, 20, 0, 95)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Enter key to unlock"
StatusLabel.TextColor3 = C.GREY
StatusLabel.TextSize = 10
StatusLabel.FontFace = Italic
StatusLabel.Parent = KeyUI

local LinkBtn = Instance.new("TextButton")
LinkBtn.Size = UDim2.new(1, -40, 0, 20)
LinkBtn.Position = UDim2.new(0, 20, 0, 115)
LinkBtn.BackgroundTransparency = 1
LinkBtn.Text = "Get Key Here"
LinkBtn.TextColor3 = C.BLUE
LinkBtn.TextSize = 10
LinkBtn.FontFace = Italic
LinkBtn.Parent = KeyUI
LinkBtn.Activated:Connect(function()
    if setclipboard then setclipboard("https://your-key-link.com") end
    StatusLabel.Text = "URL Copied to clipboard!"
    StatusLabel.TextColor3 = C.WHITE
end)

local SubmitBtn = Instance.new("TextButton")
SubmitBtn.Size = UDim2.new(1, -40, 0, 35)
SubmitBtn.Position = UDim2.new(0, 20, 0, 140)
SubmitBtn.BackgroundColor3 = C.WHITE
SubmitBtn.TextColor3 = C.BG
SubmitBtn.Text = "CHECK KEY"
SubmitBtn.TextSize = 13
SubmitBtn.FontFace = Italic
SubmitBtn.Parent = KeyUI
Instance.new("UICorner", SubmitBtn).CornerRadius = UDim.new(0, 5)

local function ValidateKey()
    local entered = KeyInput.Text:gsub("%s+", "")
    if entered == "" then
        StatusLabel.Text = "Please enter a key."
        StatusLabel.TextColor3 = C.RED
        return
    end

    StatusLabel.Text = "Checking..."
    StatusLabel.TextColor3 = C.WHITE

    -- 1. Check if LuaProtect handles it natively (some executors)
    local nativeSuccess = pcall(function()
        if LuaProtect and LuaProtect.Validate then
            return LuaProtect.Validate(entered)
        end
        return false
    end)
    
    if nativeSuccess then
        StatusLabel.Text = "Key Verified!"
        StatusLabel.TextColor3 = C.GREEN
        saveKey(entered)
        task.wait(0.5)
        LoadMainScript()
        return
    end

    -- 2. Check against web URL
    task.spawn(function()
        local success, response = pcall(function()
            return HttpService:GetAsync(KEY_URL)
        end)

        if not success or not response then
            StatusLabel.Text = "Failed to connect to server."
            StatusLabel.TextColor3 = C.RED
            return
        end

        local isValid = false
        for line in response:gmatch("[^\r\n]+") do
            local savedKey, savedTime = line:match("([^:]+):%s*(.*)")
            if savedKey and savedKey:gsub("%s+", "") == entered then
                isValid = true
                break
            end
        end

        if isValid then
            StatusLabel.Text = "Key Verified!"
            StatusLabel.TextColor3 = C.GREEN
            saveKey(entered)
            task.wait(0.5)
            LoadMainScript()
        else
            StatusLabel.Text = "Invalid Key."
            StatusLabel.TextColor3 = C.RED
            KeyInputStroke.Color = C.RED
            task.wait(1)
            KeyInputStroke.Color = C.BORDER
        end
    end)
end

SubmitBtn.Activated:Connect(ValidateKey)

-- Auto-check saved key on load
task.spawn(function()
    local saved = getSavedKey()
    if saved then
        KeyInput.Text = saved
        ValidateKey()
    end
end)

-- Allow pressing Enter to submit
KeyInput.FocusLost:Connect(function(enterPressed)
    if enterPressed then ValidateKey() end
end)
