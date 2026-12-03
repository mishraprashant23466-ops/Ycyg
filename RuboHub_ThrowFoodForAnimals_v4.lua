--[[
    RUBO HUB v4.0 | Throw Food For Animals
    Dashboard GUI (dark + lime theme) - Mobile & PC responsive
    All v3 features kept: AutoFarm, Upgrades, Animals, Player (Fly system + Mobile controls)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local StatsService = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

-- Clean up old instances on re-execution
if PlayerGui:FindFirstChild("RuboHub_TFFA_v3") then
    PlayerGui.RuboHub_TFFA_v3:Destroy()
end

-- ==========================================
-- CONFIGURATION & STATE (unchanged from v3)
-- ==========================================
local Rarities = {"All", "Common", "Rare", "Epic", "Legendary", "Mythic"}
local FlyStyles = {"Glide", "Super", "Swim", "Spin", "Wave", "Hover"}

local State = {
    -- AutoFarm
    AutoThrow = false,
    FastReveal = false,
    AutoTrain = false,
    AutoTrainingBonus = false,
    SmartTrainingCycles = false,
    AutoClaimFreeRewards = false,
    AutoClaimOffline = false,

    -- Upgrades
    AutoBuyFood = false,
    AutoEquipBestFood = false,
    AutoUpgradeStand = false,
    AutoUpgradePlot = false,
    AutoApproachStations = false,

    -- Animals
    AutoIndex = false,
    SmartIndexProgression = false,
    AutoEquipBestAnimals = false,
    AutoSellUnprotectedAnimals = false,
    AutoSellPets = false,
    AntiFullBackpack = false,
    RarityFilterIndex = 1,
    ProtectedPetFiltering = true,

    -- Player & Fly
    Fly = false,
    FlySpeed = 60,
    FlySmoothness = 12,
    FlyNoclip = true,
    FlyStyleIndex = 1,
    FlyKey = Enum.KeyCode.F,
    MobileFlyControls = true,

    -- Utility
    AntiAFK = true,
    SoundOn = true,
    SoundVolIndex = 2,
    TrainCyclePhase = "Train"
}

-- Dashboard theme (dark + lime green, like the reference)
local Theme = {
    Bg = Color3.fromRGB(16, 18, 20),
    Panel = Color3.fromRGB(22, 25, 27),
    Card = Color3.fromRGB(31, 35, 38),
    CardAlt = Color3.fromRGB(41, 46, 50),
    Stroke = Color3.fromRGB(44, 49, 53),
    Off = Color3.fromRGB(58, 64, 69),
    Lime = Color3.fromRGB(178, 242, 70),
    LimeDark = Color3.fromRGB(88, 160, 40),
    Green = Color3.fromRGB(52, 200, 96),
    Text = Color3.fromRGB(241, 244, 246),
    Sub = Color3.fromRGB(132, 140, 146),
    Black = Color3.fromRGB(12, 14, 15),
    Danger = Color3.fromRGB(255, 92, 104)
}

local Fonts = {
    Reg = Enum.Font.GothamMedium,
    Semi = Enum.Font.GothamSemibold,
    Bold = Enum.Font.GothamBold,
    Black = Enum.Font.GothamBlack
}

local Left, Center, Right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

-- Feature categories (used by the overview, donut chart and quick lists)
local Categories = {
    {name = "AutoFarm", letter = "F", color = Color3.fromRGB(214, 250, 150), items = {
        {"AutoThrow", "Auto Throw"},
        {"FastReveal", "Fast Reveal / Skip Animations"},
        {"AutoTrain", "Auto Train"},
        {"AutoTrainingBonus", "Auto Training Bonus"},
        {"SmartTrainingCycles", "Smart Training Cycles"},
        {"AutoClaimFreeRewards", "Auto Claim Free Rewards"},
        {"AutoClaimOffline", "Auto Claim Offline Earnings"},
    }},
    {name = "Upgrades", letter = "U", color = Color3.fromRGB(150, 225, 60), items = {
        {"AutoBuyFood", "Auto Buy Food"},
        {"AutoEquipBestFood", "Auto Equip Best Food"},
        {"AutoUpgradeStand", "Auto Upgrade Training Stand"},
        {"AutoUpgradePlot", "Auto Upgrade Plot"},
        {"AutoApproachStations", "Auto Approach Upgrade Stations"},
    }},
    {name = "Animals", letter = "A", color = Color3.fromRGB(76, 176, 56), items = {
        {"AutoIndex", "Auto Index"},
        {"SmartIndexProgression", "Smart Index Progression"},
        {"AutoEquipBestAnimals", "Auto Equip Best Animals"},
        {"AutoSellUnprotectedAnimals", "Auto Sell Unprotected Animals"},
        {"AutoSellPets", "Auto Sell Pets"},
        {"AntiFullBackpack", "Anti Full Backpack"},
    }},
    {name = "Player", letter = "P", color = Color3.fromRGB(46, 130, 60), items = {
        {"Fly", "Fly"},
    }},
}

local Labels = {
    ProtectedPetFiltering = "Protected Pet Filtering",
    FlyNoclip = "Fly Noclip",
    MobileFlyControls = "Mobile Fly Controls",
    AntiAFK = "Anti-AFK",
    SoundOn = "Sound Effects",
}
for _, cat in ipairs(Categories) do
    for _, it in ipairs(cat.items) do
        Labels[it[1]] = it[2]
    end
end

local KeyCat = {}
for ci, cat in ipairs(Categories) do
    for _, it in ipairs(cat.items) do
        KeyCat[it[1]] = ci
    end
end

-- ==========================================
-- UI HELPERS
-- ==========================================
local function New(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do
        inst[k] = v
    end
    if parent then inst.Parent = parent end
    return inst
end

local function Round(inst, r)
    return New("UICorner", {CornerRadius = UDim.new(0, r)}, inst)
end

local function Outline(inst, color, thickness, transparency)
    return New("UIStroke", {
        Color = color or Theme.Stroke,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    }, inst)
end

local function Padding(inst, l, t, r, b)
    return New("UIPadding", {
        PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t),
        PaddingRight = UDim.new(0, r or l), PaddingBottom = UDim.new(0, b or t)
    }, inst)
end

local function Box(parent, size, pos, color, radius, props)
    local f = New("Frame", {
        Size = size or UDim2.new(0, 10, 0, 10),
        Position = pos or UDim2.new(),
        BackgroundColor3 = color or Theme.Card,
        BorderSizePixel = 0
    }, parent)
    if radius and radius > 0 then Round(f, radius) end
    if props then
        for k, v in pairs(props) do f[k] = v end
    end
    return f
end

local function Clear(parent, size, pos)
    return Box(parent, size, pos, Theme.Bg, 0, {BackgroundTransparency = 1})
end

local function Text(parent, text, size, color, font, xAlign, props)
    local lbl = New("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        TextSize = size,
        TextColor3 = color or Theme.Text,
        Font = font or Fonts.Reg,
        TextXAlignment = xAlign or Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Size = UDim2.new(1, 0, 0, size + 6),
        BorderSizePixel = 0
    }, parent)
    if props then
        for k, v in pairs(props) do lbl[k] = v end
    end
    return lbl
end

local function Card(parent, size, pos)
    local c = Box(parent, size, pos, Theme.Card, 12)
    Outline(c, Theme.Stroke, 1, 0.3)
    return c
end

local function MakeScroll(parent, size, pos)
    local sf = New("ScrollingFrame", {
        Size = size or UDim2.new(1, 0, 1, 0),
        Position = pos or UDim2.new(),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Lime,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        ScrollingDirection = Enum.ScrollingDirection.Y
    }, parent)
    New("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, sf)
    return sf
end

-- ==========================================
-- LIFECYCLE / CONNECTIONS
-- ==========================================
local alive = true
local Conns = {}
local function Track(conn)
    table.insert(Conns, conn)
    return conn
end

-- forward declarations
local StartFly, StopFly
local RefreshStats
local Notify, LogActivity
local SelectPage
local Play

local function Cleanup()
    if not alive then return end
    alive = false
    for _, c in ipairs(Conns) do
        pcall(function() c:Disconnect() end)
    end
    if StopFly then pcall(StopFly) end
end

-- ==========================================
-- STATE BINDING (keeps every UI element in sync)
-- ==========================================
local Refreshers = {}
local function Reg(key, fn)
    Refreshers[key] = Refreshers[key] or {}
    table.insert(Refreshers[key], fn)
end

local function RunRefreshers(key)
    for _, fn in ipairs(Refreshers[key] or {}) do
        pcall(fn)
    end
end

local function SetState(key, value)
    if State[key] == value then return end
    State[key] = value
    if key == "Fly" then
        if value then StartFly() else StopFly() end
    end
    RunRefreshers(key)
    if Play then
        if key == "Fly" then
            Play("thump", value and 1.2 or 0.6)
            for i = 1, 5 do
                task.delay((i - 1) * 0.055, function()
                    Play("fly", value and (0.6 + i * 0.22) or (1.8 - i * 0.24))
                end)
            end
        else
            Play(value and "on" or "off", 1 + 0.1 * ((KeyCat[key] or 1) - 1))
        end
    end
    if Notify then
        Notify((Labels[key] or key) .. (value and " enabled" or " disabled"))
    end
    if RefreshStats then RefreshStats() end
end

-- for cycle / step controls that write State directly
local function Touch(key, activityText)
    RunRefreshers(key)
    if LogActivity and activityText then LogActivity(activityText) end
    if RefreshStats then RefreshStats() end
end

-- ==========================================
-- ROOT GUI + LOADING SCREEN
-- ==========================================
local ScreenGui = New("ScreenGui", {
    Name = "RuboHub_TFFA_v3",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, PlayerGui)
ScreenGui.Destroying:Connect(Cleanup)

-- ==========================================
-- SOUND SYSTEM (built-in Roblox sounds, pitch-shifted into many different effects)
-- Each entry = {sound id, pitch, volume}. Replace any id with your own rbxassetid://... if you want.
-- ==========================================
local SoundService = game:GetService("SoundService")
local PING = "rbxasset://sounds/electronicpingshort.wav"
local CLICK = "rbxasset://sounds/clickfast.wav"
local BUTTON = "rbxasset://sounds/button.wav"
local SWITCH = "rbxasset://sounds/switch.wav"
local SNAP = "rbxasset://sounds/snap.wav"
local BASS = "rbxasset://sounds/bass.wav"
local VICTORY = "rbxasset://sounds/victory.wav"

local SoundDefs = {
    on = {PING, 1.25, 0.55},
    off = {SWITCH, 0.8, 0.5},
    click = {CLICK, 1.0, 0.5},
    nav = {BUTTON, 1.1, 0.45},
    hover = {CLICK, 1.9, 0.1},
    open = {SNAP, 1.2, 0.6},
    close = {SNAP, 0.7, 0.6},
    notify = {PING, 1.7, 0.35},
    plus = {CLICK, 1.5, 0.5},
    minus = {CLICK, 0.8, 0.5},
    cycle = {BUTTON, 1.3, 0.5},
    fly = {PING, 1.0, 0.45},
    thump = {BASS, 1.2, 0.5},
    tick = {PING, 1.0, 0.16},
    graph = {CLICK, 1.2, 0.14},
    warn = {BASS, 0.9, 0.45},
    load = {VICTORY, 1.5, 0.35},
    type = {CLICK, 1.6, 0.18},
}
local VolNames = {"Low", "Medium", "High"}
local VolLevels = {0.4, 0.75, 1.2}
local lastPlay = {}

Play = function(name, pitch, vol)
    if not State.SoundOn then return end
    local def = SoundDefs[name]
    if not def then return end
    local now = os.clock()
    if lastPlay[name] and now - lastPlay[name] < 0.025 then return end
    lastPlay[name] = now
    pcall(function()
        local s = Instance.new("Sound")
        s.SoundId = def[1]
        s.PlaybackSpeed = math.clamp(def[2] * (pitch or 1), 0.2, 4)
        s.Volume = math.clamp(def[3] * (vol or 1) * VolLevels[State.SoundVolIndex], 0, 10)
        s.Parent = SoundService
        s:Play()
        task.delay(4, function() s:Destroy() end)
    end)
end

local function PlayGraphSweep()
    for i = 1, 6 do
        task.delay(i * 0.05, function() Play("graph", 0.7 + i * 0.16, 1) end)
    end
end

-- ==========================================
-- ANIMATION HELPERS
-- ==========================================
local PulseDots = {}
local FlyGradient, LiveLbl, ToggleStroke

local function GetFx(obj)
    local sc = obj:FindFirstChild("FxScale")
    if not sc then sc = New("UIScale", {Name = "FxScale", Scale = 1}, obj) end
    return sc
end

local function PressFx(btn)
    local sc = GetFx(btn)
    btn.MouseButton1Down:Connect(function()
        TweenService:Create(sc, TweenInfo.new(0.07), {Scale = 0.96}):Play()
    end)
    local function up()
        TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
    end
    btn.MouseButton1Up:Connect(up)
    btn.MouseLeave:Connect(up)
end

local function Hover(btn, base, over)
    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.12), {BackgroundColor3 = over}):Play()
        Play("hover")
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = base}):Play()
    end)
end

local SegColor = setmetatable({}, {__mode = "k"})
local function SetColor(seg, color, i)
    if SegColor[seg] == color then return end
    SegColor[seg] = color
    task.delay(((i or 1) % 48) * 0.006, function()
        if seg.Parent then
            TweenService:Create(seg, TweenInfo.new(0.25), {BackgroundColor3 = color}):Play()
        end
    end)
end

local Counters = setmetatable({}, {__mode = "k"})
local function CountTo(lbl, target, fmt)
    local c = Counters[lbl]
    if not c then
        local nv = New("NumberValue", {Value = target}, lbl)
        c = {nv = nv, target = target}
        nv.Changed:Connect(function(v) lbl.Text = fmt(math.floor(v + 0.5)) end)
        Counters[lbl] = c
        lbl.Text = fmt(target)
        return
    end
    if c.target == target then return end
    c.target = target
    TweenService:Create(c.nv, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Value = target}):Play()
end

do
    local Loader = Box(ScreenGui, UDim2.new(0, 300, 0, 130), UDim2.new(0.5, -150, 0.5, -65), Theme.Panel, 16)
    Outline(Loader, Theme.Stroke, 1.5, 0.1)
    local ls = New("UIScale", {Scale = 0.6}, Loader)
    TweenService:Create(ls, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
    Play("open", 0.9)
    for i = 1, 4 do
        task.delay(0.2 + i * 0.25, function() Play("on", 0.7 + i * 0.18, 0.8) end)
    end
    Text(Loader, "RUBO <font color='#B2F246'>HUB</font>", 26, Theme.Text, Fonts.Black, Center,
        {Position = UDim2.new(0, 0, 0, 18), Size = UDim2.new(1, 0, 0, 34), RichText = true})
    Text(Loader, "Throw Food For Animals  |  v4.0", 12, Theme.Sub, Fonts.Reg, Center,
        {Position = UDim2.new(0, 0, 0, 56), Size = UDim2.new(1, 0, 0, 20)})
    local BarBg = Box(Loader, UDim2.new(0.84, 0, 0, 8), UDim2.new(0.08, 0, 0, 96), Theme.Card, 4)
    local BarFill = Box(BarBg, UDim2.new(0, 0, 1, 0), nil, Theme.Lime, 4)
    TweenService:Create(BarFill, TweenInfo.new(1.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Size = UDim2.new(1, 0, 1, 0)
    }):Play()
    task.wait(1.2)
    Play("load", 1.5, 0.8)
    TweenService:Create(ls, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.01}):Play()
    task.wait(0.2)
    Loader:Destroy()
end

-- ==========================================
-- CORE GAME & MOVEMENT HELPERS (unchanged from v3)
-- ==========================================
local function FireRemotesByKeywords(keywords, ...)
    for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
        if obj:IsA("RemoteEvent") then
            local lowerName = obj.Name:lower()
            for _, kw in ipairs(keywords) do
                if lowerName:find(kw:lower()) then
                    pcall(function()
                        obj:FireServer(...)
                    end)
                    break
                end
            end
        elseif obj:IsA("RemoteFunction") then
            local lowerName = obj.Name:lower()
            for _, kw in ipairs(keywords) do
                if lowerName:find(kw:lower()) then
                    pcall(function()
                        obj:InvokeServer(...)
                    end)
                    break
                end
            end
        end
    end
end

local function SkipRevealAnimations()
    for _, gui in ipairs(PlayerGui:GetDescendants()) do
        if gui:IsA("GuiObject") then
            local n = gui.Name:lower()
            if n:find("reveal") or n:find("unbox") or n:find("hatch") or n:find("animation") or n:find("skip") then
                if gui:IsA("TextButton") or gui:IsA("ImageButton") then
                    pcall(function()
                        for _, conn in ipairs(getconnections and getconnections(gui.MouseButton1Click) or {}) do
                            conn:Fire()
                        end
                    end)
                end
            end
        end
    end
    FireRemotesByKeywords({"Skip", "FastReveal", "InstantReveal", "SkipAnimation"})
end

local function EquipBestFoodTool()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not char or not backpack then return end

    local bestTool = nil
    local bestScore = -1

    local function ScoreTool(tool)
        if not tool:IsA("Tool") then return -1 end
        local score = 1
        local n = tool.Name:lower()
        for idx, r in ipairs(Rarities) do
            if r ~= "All" and n:find(r:lower()) then
                score = idx * 10
            end
        end
        local numMatch = n:match("(%d+)")
        if numMatch then
            score = score + tonumber(numMatch)
        end
        return score
    end

    for _, item in ipairs(backpack:GetChildren()) do
        local s = ScoreTool(item)
        if s > bestScore then
            bestScore = s
            bestTool = item
        end
    end
    for _, item in ipairs(char:GetChildren()) do
        local s = ScoreTool(item)
        if s > bestScore then
            bestScore = s
            bestTool = item
        end
    end

    if bestTool and bestTool.Parent ~= char then
        bestTool.Parent = char
    end
end

local function MoveNearKeyword(keywords)
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end

    for _, obj in ipairs(workspace:GetDescendants()) do
        local lowerName = obj.Name:lower()
        for _, kw in ipairs(keywords) do
            if lowerName:find(kw:lower()) then
                local targetCF = nil
                if obj:IsA("BasePart") then
                    targetCF = obj.CFrame + Vector3.new(0, 2, 0)
                elseif obj:IsA("Model") then
                    local prim = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                    if prim then targetCF = prim.CFrame + Vector3.new(0, 2, 0) end
                end
                if targetCF and (root.Position - targetCF.Position).Magnitude > 6 then
                    hum:MoveTo(targetCF.Position)
                    return
                end
            end
        end
    end
end

local function MatchesRarityFilter(instanceName)
    local selectedRarity = Rarities[State.RarityFilterIndex]
    if selectedRarity == "All" then return true end
    return instanceName:lower():find(selectedRarity:lower()) ~= nil
end

local function IsProtectedItem(obj)
    if not State.ProtectedPetFiltering then return false end
    if obj:GetAttribute("Protected") or obj:GetAttribute("Favorite") or obj:GetAttribute("Favorited") or obj:GetAttribute("Locked") then
        return true
    end
    for _, child in ipairs(obj:GetDescendants()) do
        if child:IsA("BoolValue") then
            local cn = child.Name:lower()
            if (cn:find("protect") or cn:find("fav") or cn:find("lock")) and child.Value == true then
                return true
            end
        end
    end
    return false
end

-- ==========================================
-- FLY SYSTEM + 6 ANIMATION STYLES + MOBILE CONTROLS (unchanged logic)
-- ==========================================
local flyBodyVel = nil
local flyBodyGyro = nil
local flyAnimPhase = 0
local mobileFlyState = {Up = false, Down = false, Forward = false}

StopFly = function()
    if flyBodyVel then flyBodyVel:Destroy() flyBodyVel = nil end
    if flyBodyGyro then flyBodyGyro:Destroy() flyBodyGyro = nil end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
    end
end

StartFly = function()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end

    StopFly()
    hum.PlatformStand = true

    flyBodyVel = Instance.new("BodyVelocity")
    flyBodyVel.Name = "RuboFlyVel"
    flyBodyVel.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    flyBodyVel.Velocity = Vector3.zero
    flyBodyVel.Parent = root

    flyBodyGyro = Instance.new("BodyGyro")
    flyBodyGyro.Name = "RuboFlyGyro"
    flyBodyGyro.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
    flyBodyGyro.P = 12000
    flyBodyGyro.D = 400
    flyBodyGyro.CFrame = Camera.CFrame
    flyBodyGyro.Parent = root
end

local function SetFlyEnabled(enabled)
    SetState("Fly", enabled)
end

-- Mobile on-screen fly pad
local MobileFlyPad = Box(ScreenGui, UDim2.new(0, 150, 0, 100), UDim2.new(1, -166, 0.55, -50), Theme.Panel, 14,
    {Visible = false, Name = "MobileFlyPad"})
Outline(MobileFlyPad, Theme.Lime, 1.2, 0.4)

local function CreateFlyPadBtn(text, pos, keyName)
    local btn = New("TextButton", {
        Size = UDim2.new(0, 64, 0, 38), Position = pos, BackgroundColor3 = Theme.Card,
        Text = text, Font = Fonts.Bold, TextSize = 12, TextColor3 = Theme.Lime, AutoButtonColor = false
    }, MobileFlyPad)
    Round(btn, 9)
    Outline(btn, Theme.Stroke, 1, 0.2)

    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            mobileFlyState[keyName] = true
            btn.BackgroundColor3 = Theme.LimeDark
            Play("click", 1.3)
        end
    end)
    btn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            mobileFlyState[keyName] = false
            btn.BackgroundColor3 = Theme.Card
        end
    end)
end

CreateFlyPadBtn("FWD", UDim2.new(0, 8, 0, 8), "Forward")
CreateFlyPadBtn("UP", UDim2.new(0, 78, 0, 8), "Up")
CreateFlyPadBtn("DOWN", UDim2.new(0, 78, 0, 54), "Down")

-- ==========================================
-- RESPONSIVE LAYOUT (mobile + PC)
-- ==========================================
local vp = Camera.ViewportSize
local mode = (vp.X >= 900) and "wide" or ((vp.X >= 620) and "mid" or "small")
local sbW = (mode == "wide") and 168 or ((mode == "mid") and 150 or 48)
local rpW = (mode == "wide") and 208 or 0
local winW = (mode == "wide") and math.min(1000, vp.X - 24) or (vp.X - 12)
local winH = math.clamp(vp.Y - 20, 240, 610)
local centerW = winW - sbW - rpW - ((rpW > 0) and 2 or 1)
local split = centerW >= 560 -- two-column rows in the overview

local MainFrame = Box(ScreenGui, UDim2.new(0, winW, 0, winH), UDim2.new(0.5, 0, 0.5, 0), Theme.Bg, 18,
    {AnchorPoint = Vector2.new(0.5, 0.5), ClipsDescendants = true, Name = "MainFrame"})
Outline(MainFrame, Theme.Stroke, 1.5, 0.15)
local UIScaleObj = New("UIScale", {Scale = 1}, MainFrame)

local function FitScale()
    local v = Camera.ViewportSize
    return math.min(1, (v.X - 8) / winW, (v.Y - 8) / winH)
end
UIScaleObj.Scale = FitScale()
Track(Camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
    UIScaleObj.Scale = FitScale()
end))

local hubToken = 0
local function SetHubVisible(v)
    hubToken += 1
    local token = hubToken
    if v then
        Play("open")
        MainFrame.Visible = true
        local f = FitScale()
        UIScaleObj.Scale = f * 0.9
        TweenService:Create(UIScaleObj, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = f}):Play()
    else
        Play("close")
        TweenService:Create(UIScaleObj, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = FitScale() * 0.9}):Play()
        task.delay(0.14, function()
            if token == hubToken then MainFrame.Visible = false end
        end)
    end
end

-- Floating toggle button
local ToggleBtn = New("TextButton", {
    Name = "RuboToggle", Size = UDim2.new(0, 46, 0, 46), Position = UDim2.new(0, 12, 0.5, -23),
    BackgroundColor3 = Theme.Lime, Text = "R", Font = Fonts.Black, TextSize = 22,
    TextColor3 = Theme.Black, AutoButtonColor = true
}, ScreenGui)
Round(ToggleBtn, 23)
ToggleStroke = Outline(ToggleBtn, Theme.Lime, 2, 0.3)
PressFx(ToggleBtn)
ToggleBtn.MouseButton1Click:Connect(function()
    SetHubVisible(not MainFrame.Visible)
end)

-- Column frames
local Sidebar = Clear(MainFrame, UDim2.new(0, sbW, 1, 0))
Box(MainFrame, UDim2.new(0, 1, 1, 0), UDim2.new(0, sbW, 0, 0), Theme.Stroke)
local CenterCol = Clear(MainFrame, UDim2.new(0, centerW, 1, 0), UDim2.new(0, sbW + 1, 0, 0))
local RightPanel = nil
if rpW > 0 then
    Box(MainFrame, UDim2.new(0, 1, 1, 0), UDim2.new(1, -rpW - 1, 0, 0), Theme.Stroke)
    RightPanel = Clear(MainFrame, UDim2.new(0, rpW, 1, 0), UDim2.new(1, -rpW, 0, 0))
end

-- ==========================================
-- TOP BAR (drag handle, breadcrumb, window buttons)
-- ==========================================
local TopBar = Clear(CenterCol, UDim2.new(1, 0, 0, 44))
local BreadLbl = Text(TopBar, "", 13, Theme.Text, Fonts.Semi, Left,
    {Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -150, 1, 0), RichText = true, TextTruncate = Enum.TextTruncate.AtEnd})

local function TopBtn(text, xOff, color)
    local b = New("TextButton", {
        Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, xOff, 0.5, -15),
        BackgroundColor3 = Theme.Card, Text = text, Font = Fonts.Bold, TextSize = 14,
        TextColor3 = color, AutoButtonColor = true
    }, TopBar)
    Round(b, 15)
    Outline(b, Theme.Stroke, 1, 0.3)
    return b
end

local CloseBtn = TopBtn("X", -42, Theme.Danger)
local MinBtn = TopBtn("-", -78, Theme.Text)
local SfxBtn = TopBtn("♪", -114, Theme.Lime)
PressFx(CloseBtn)
PressFx(MinBtn)
PressFx(SfxBtn)
Hover(CloseBtn, Theme.Card, Color3.fromRGB(70, 34, 38))
Hover(MinBtn, Theme.Card, Theme.CardAlt)
Hover(SfxBtn, Theme.Card, Theme.CardAlt)
SfxBtn.MouseButton1Click:Connect(function()
    SetState("SoundOn", not State.SoundOn)
end)
Reg("SoundOn", function()
    SfxBtn.TextColor3 = State.SoundOn and Theme.Lime or Theme.Sub
end)
CloseBtn.MouseButton1Click:Connect(function()
    Play("close", 0.6)
    ScreenGui:Destroy()
end)
MinBtn.MouseButton1Click:Connect(function()
    SetHubVisible(false)
end)

do -- dragging (top bar only, so scrolling never moves the window)
    local dragging, dragStart, startPos = false, nil, nil
    TopBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = MainFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    Track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = (input.Position - dragStart) / UIScaleObj.Scale
            MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))
end

local PageHost = Clear(CenterCol, UDim2.new(1, 0, 1, -44), UDim2.new(0, 0, 0, 44))

-- ==========================================
-- PAGES
-- ==========================================
local Pages = {}
local function NewPage(name)
    local sf = MakeScroll(PageHost)
    sf.Name = name
    sf.Visible = false
    Padding(sf, 14, 4, 14, 14)
    Pages[name] = sf
    return sf
end

local function PageHeader(page, title, key)
    local hdr = Clear(page, UDim2.new(1, 0, 0, 46))
    Text(hdr, title, 22, Theme.Text, Fonts.Bold, Left, {Size = UDim2.new(1, 0, 0, 28)})
    local sub = Text(hdr, "", 12, Theme.Sub, Fonts.Reg, Left, {Position = UDim2.new(0, 0, 0, 28), Size = UDim2.new(1, 0, 0, 16)})
    return sub
end

-- ==========================================
-- CONTROL BUILDERS
-- ==========================================
local function MakeSwitch(parent, key)
    local track = Box(parent, UDim2.new(0, 42, 0, 22), UDim2.new(1, -54, 0.5, -11), Theme.Off, 11)
    local knob = Box(track, UDim2.new(0, 16, 0, 16), UDim2.new(0, 3, 0.5, -8), Theme.Sub, 8)
    local function refresh()
        local on = State[key]
        TweenService:Create(track, TweenInfo.new(0.15), {BackgroundColor3 = on and Theme.Lime or Theme.Off}):Play()
        TweenService:Create(knob, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
            BackgroundColor3 = on and Theme.Black or Theme.Sub
        }):Play()
    end
    Reg(key, refresh)
    local on = State[key]
    track.BackgroundColor3 = on and Theme.Lime or Theme.Off
    knob.Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    knob.BackgroundColor3 = on and Theme.Black or Theme.Sub
    return track
end

local function RowBase(page, clickable)
    local row
    if clickable then
        row = New("TextButton", {Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Theme.Card, Text = "", AutoButtonColor = false}, page)
    else
        row = New("Frame", {Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Theme.Card, BorderSizePixel = 0}, page)
    end
    Round(row, 10)
    Outline(row, Theme.Stroke, 1, 0.35)
    if clickable then
        Hover(row, Theme.Card, Theme.CardAlt)
        PressFx(row)
    end
    return row
end

local function AddToggle(page, label, key)
    local row = RowBase(page, true)
    Text(row, label, 13, Theme.Text, Fonts.Semi, Left,
        {Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -76, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd})
    MakeSwitch(row, key)
    local stroke = row:FindFirstChildOfClass("UIStroke")
    local dot = Box(row, UDim2.new(0, 6, 0, 6), UDim2.new(0, 5, 0.5, -3), Theme.Lime, 3, {Visible = State[key] and true or false})
    table.insert(PulseDots, dot)
    local function glow()
        local on = State[key]
        dot.Visible = on and true or false
        if stroke then
            TweenService:Create(stroke, TweenInfo.new(0.2), {Color = on and Theme.Lime or Theme.Stroke}):Play()
        end
    end
    Reg(key, glow)
    glow()
    row.MouseButton1Click:Connect(function()
        SetState(key, not State[key])
    end)
    return row
end

local function AddCycle(page, label, options, key, onChanged)
    local row = RowBase(page, true)
    Text(row, label, 13, Theme.Text, Fonts.Semi, Left,
        {Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -130, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd})
    local pill = Box(row, UDim2.new(0, 104, 0, 28), UDim2.new(1, -116, 0.5, -14), Theme.CardAlt, 14)
    Outline(pill, Theme.Lime, 1, 0.5)
    local val = Text(pill, "", 12, Theme.Lime, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 1, 0)})
    local function refresh() val.Text = tostring(options[State[key]]) end
    Reg(key, refresh)
    refresh()
    row.MouseButton1Click:Connect(function()
        State[key] = (State[key] % #options) + 1
        Play("cycle", 0.85 + State[key] * 0.08)
        Touch(key, label .. ": " .. tostring(options[State[key]]))
        if onChanged then onChanged(options[State[key]]) end
    end)
end

local function AddStep(page, label, key, step, minV, maxV)
    local row = RowBase(page, false)
    Text(row, label, 13, Theme.Text, Fonts.Semi, Left,
        {Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -160, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd})
    local function mk(txt, x, col)
        local b = New("TextButton", {
            Size = UDim2.new(0, 30, 0, 28), Position = UDim2.new(1, x, 0.5, -14), BackgroundColor3 = Theme.CardAlt,
            Text = txt, Font = Fonts.Black, TextSize = 16, TextColor3 = col, AutoButtonColor = true
        }, row)
        Round(b, 8)
        return b
    end
    local minus = mk("-", -128, Theme.Text)
    local plus = mk("+", -44, Theme.Lime)
    local val = Text(row, "", 13, Theme.Lime, Fonts.Bold, Center, {Position = UDim2.new(1, -96, 0, 0), Size = UDim2.new(0, 50, 1, 0)})
    local function refresh() val.Text = tostring(State[key]) end
    Reg(key, refresh)
    refresh()
    minus.MouseButton1Click:Connect(function()
        State[key] = math.max(minV, State[key] - step)
        Play("minus", 0.9 + (State[key] / maxV) * 0.5)
        Touch(key, label .. ": " .. tostring(State[key]))
    end)
    plus.MouseButton1Click:Connect(function()
        State[key] = math.min(maxV, State[key] + step)
        Play("plus", 0.9 + (State[key] / maxV) * 0.5)
        Touch(key, label .. ": " .. tostring(State[key]))
    end)
end

-- ==========================================
-- SIDEBAR (profile, search, navigation)
-- ==========================================
local footerH = (mode ~= "small" and winH >= 480) and 40 or 0
local SideScroll = New("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, -footerH), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    ScrollingDirection = Enum.ScrollingDirection.Y
}, Sidebar)
New("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Center}, SideScroll)
if mode == "small" then Padding(SideScroll, 5, 10, 5, 8) else Padding(SideScroll, 10, 12, 10, 8) end

-- profile
do
    local prof = Clear(SideScroll, UDim2.new(1, 0, 0, 34))
    local av = New("ImageLabel", {
        Size = UDim2.new(0, 28, 0, 28),
        Position = (mode == "small") and UDim2.new(0.5, -14, 0.5, -14) or UDim2.new(0, 0, 0.5, -14),
        BackgroundColor3 = Theme.CardAlt, BorderSizePixel = 0,
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=48&h=48"
    }, prof)
    Round(av, 14)
    if mode ~= "small" then
        Text(prof, LocalPlayer.DisplayName, 13, Theme.Text, Fonts.Bold, Left,
            {Position = UDim2.new(0, 38, 0, 0), Size = UDim2.new(1, -38, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd})
    end
end

-- search (filters the Quick Toggles list)
local FilterRows = {}
local SearchBox = nil
if mode ~= "small" then
    local sb = Box(SideScroll, UDim2.new(1, 0, 0, 32), nil, Theme.Card, 9)
    Outline(sb, Theme.Stroke, 1, 0.3)
    SearchBox = New("TextBox", {
        Size = UDim2.new(1, -64, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
        Text = "", PlaceholderText = "Search...", PlaceholderColor3 = Theme.Sub, TextColor3 = Theme.Text,
        Font = Fonts.Reg, TextSize = 12, TextXAlignment = Left, ClearTextOnFocus = false
    }, sb)
    local chip = Box(sb, UDim2.new(0, 42, 0, 20), UDim2.new(1, -48, 0.5, -10), Theme.CardAlt, 6)
    Text(chip, "Ctrl K", 10, Theme.Sub, Fonts.Semi, Center, {Size = UDim2.new(1, 0, 1, 0)})
end

local function SideSection(text)
    if mode == "small" then
        Box(SideScroll, UDim2.new(1, -8, 0, 1), nil, Theme.Stroke)
    else
        Text(SideScroll, text, 10, Theme.Sub, Fonts.Bold, Left, {Size = UDim2.new(1, 0, 0, 24)})
    end
end

local NavBtns = {}
local function AddNav(name, letter)
    local btn = New("TextButton", {
        Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.Lime, BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false
    }, SideScroll)
    Round(btn, 9)
    local icon = Box(btn, UDim2.new(0, 20, 0, 20),
        (mode == "small") and UDim2.new(0.5, -10, 0.5, -10) or UDim2.new(0, 9, 0.5, -10), Theme.Card, 6)
    local iconLbl = Text(icon, letter, 11, Theme.Sub, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 1, 0)})
    local lbl = nil
    if mode ~= "small" then
        lbl = Text(btn, name, 13, Theme.Sub, Fonts.Semi, Left, {Position = UDim2.new(0, 38, 0, 0), Size = UDim2.new(1, -44, 1, 0)})
    end
    NavBtns[name] = {btn = btn, icon = icon, iconLbl = iconLbl, lbl = lbl, on = false}
    PressFx(btn)
    btn.MouseEnter:Connect(function()
        if not NavBtns[name].on then
            TweenService:Create(btn, TweenInfo.new(0.12), {BackgroundTransparency = 0.88}):Play()
        end
        Play("hover")
    end)
    btn.MouseLeave:Connect(function()
        if not NavBtns[name].on then
            TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundTransparency = 1}):Play()
        end
    end)
    btn.MouseButton1Click:Connect(function()
        Play("nav", 0.95 + (#name % 5) * 0.07)
        SelectPage(name)
    end)
end

local function Breadcrumb(name)
    if mode == "small" then
        BreadLbl.Text = name
    else
        BreadLbl.Text = "<font color='#848C92'>Dashboards</font>   /   " .. name
    end
end

local currentPage = nil
SelectPage = function(name)
    for n, p in pairs(Pages) do
        local show = (n == name)
        if show and not p.Visible then
            p.Position = UDim2.new(0, 0, 0, 18)
            TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = UDim2.new()}):Play()
            local i = 0
            for _, c in ipairs(p:GetChildren()) do
                if c:IsA("GuiObject") then
                    i += 1
                    local sc = GetFx(c)
                    sc.Scale = 0.94
                    task.delay(math.min(i, 10) * 0.035, function()
                        TweenService:Create(sc, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
                    end)
                end
            end
        end
        p.Visible = show
    end
    if name ~= currentPage then
        currentPage = name
        if name == "Overview" then PlayGraphSweep() end
    end
    for n, e in pairs(NavBtns) do
        local on = (n == name)
        e.on = on
        TweenService:Create(e.btn, TweenInfo.new(0.2), {BackgroundTransparency = on and 0 or 1}):Play()
        e.icon.BackgroundColor3 = on and Theme.Black or Theme.Card
        e.iconLbl.TextColor3 = on and Theme.Lime or Theme.Sub
        if e.lbl then
            e.lbl.TextColor3 = on and Theme.Black or Theme.Sub
            e.lbl.Font = on and Fonts.Bold or Fonts.Semi
        end
    end
    Breadcrumb(name)
end

SideSection("DASHBOARDS")
AddNav("Overview", "O")
AddNav("AutoFarm", "F")
AddNav("Upgrades", "U")
AddNav("Animals", "A")
if mode ~= "wide" then AddNav("Activity", "N") end
SideSection("SETTINGS")
AddNav("Player", "P")
AddNav("Settings", "S")
AddNav("Help Center", "?")

if footerH > 0 then
    local foot = Clear(Sidebar, UDim2.new(1, 0, 0, footerH), UDim2.new(0, 0, 1, -footerH))
    Text(foot, "RUBO <font color='#B2F246'>HUB</font>  v4.0", 12, Theme.Text, Fonts.Black, Center,
        {Size = UDim2.new(1, 0, 1, 0), RichText = true})
end

-- ==========================================
-- LIVE STATS (shared by every overview widget)
-- ==========================================
local Updaters = {}
local Snap = {active = 0, total = 0, per = {}, fps = 60, ping = 0, session = "00:00"}
local fpsSmooth = 60
local startClock = os.clock()

local function CountActive()
    local active, total, per = 0, 0, {}
    for _, cat in ipairs(Categories) do
        local a = 0
        for _, it in ipairs(cat.items) do
            if State[it[1]] then a += 1 end
        end
        per[cat.name] = a
        active += a
        total += #cat.items
    end
    return active, total, per
end

RefreshStats = function()
    Snap.active, Snap.total, Snap.per = CountActive()
    for _, fn in ipairs(Updaters) do
        pcall(fn)
    end
end

local function AddUpdater(fn)
    table.insert(Updaters, fn)
end

-- ring made from small rotated segments (donut + gauge)
local function MakeRing(parent, diameter, thickness, n, startDeg, sweepDeg)
    local holder = Clear(parent, UDim2.new(0, diameter, 0, diameter))
    local segs = {}
    local c = diameter / 2
    local r = (diameter - thickness) / 2
    local segLen = (2 * math.pi * r * (sweepDeg / 360)) / n + 1.5
    for i = 1, n do
        local ang = startDeg + (i - 0.5) * sweepDeg / n
        local rad = math.rad(ang)
        segs[i] = Box(holder, UDim2.new(0, segLen, 0, thickness),
            UDim2.new(0, c + r * math.sin(rad), 0, c - r * math.cos(rad)), Theme.Off, 0,
            {AnchorPoint = Vector2.new(0.5, 0.5), Rotation = ang})
    end
    return holder, segs
end

-- ==========================================
-- OVERVIEW PAGE
-- ==========================================
local OV = NewPage("Overview")

do -- header
    local hdr = Clear(OV, UDim2.new(1, 0, 0, 34))
    Text(hdr, "Overview", 22, Theme.Text, Fonts.Bold, Left, {Size = UDim2.new(0.6, 0, 1, 0)})
    LiveLbl = Text(hdr, "● Live", 12, Theme.Lime, Fonts.Semi, Right, {Position = UDim2.new(0.6, 0, 0, 0), Size = UDim2.new(0.4, 0, 1, 0)})
end

do -- stat cards
    local cols = (centerW >= 560) and 4 or 2
    local cardH = (cols == 4) and 78 or 72
    local gridH = (cols == 4) and cardH or (cardH * 2 + 8)
    local grid = Clear(OV, UDim2.new(1, 0, 0, gridH))
    New("UIGridLayout", {
        CellSize = (cols == 4) and UDim2.new(0.25, -6, 0, cardH) or UDim2.new(0.5, -4, 0, cardH),
        CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder
    }, grid)

    local function StatCard(title)
        local c = Card(grid)
        Text(c, title, 12, Theme.Sub, Fonts.Reg, Left, {Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(1, -24, 0, 16)})
        local big = Text(c, "0", 22, Theme.Text, Fonts.Bold, Left, {Position = UDim2.new(0, 12, 0, 25), Size = UDim2.new(1, -24, 0, 28)})
        local sub = Text(c, "", 11, Theme.Green, Fonts.Reg, Left, {Position = UDim2.new(0, 12, 1, -24), Size = UDim2.new(1, -24, 0, 16)})
        return c, big, sub
    end

    local _, big1, sub1 = StatCard("Active Features")
    AddUpdater(function()
        CountTo(big1, Snap.active, tostring)
        sub1.Text = "▲ " .. math.floor(Snap.active / math.max(Snap.total, 1) * 100) .. "% of " .. Snap.total .. " features"
    end)

    local _, big2, sub2 = StatCard("Fly Speed")
    AddUpdater(function()
        CountTo(big2, State.FlySpeed, tostring)
        sub2.Text = "Smoothness: " .. State.FlySmoothness
    end)

    local c3, big3, sub3 = StatCard("Automation Load")
    big3.Size = UDim2.new(0.6, 0, 0, 28)
    sub3.TextColor3 = Theme.Sub
    local gauge, gsegs = MakeRing(c3, 46, 6, 26, -115, 230)
    gauge.Position = UDim2.new(1, -56, 1, -54)
    AddUpdater(function()
        local f = Snap.active / math.max(Snap.total, 1)
        CountTo(big3, math.floor(f * 100 + 0.5), function(v) return v .. "%" end)
        sub3.Text = "Goal: " .. Snap.total
        local filled = math.floor(f * #gsegs + 0.5)
        for i, s in ipairs(gsegs) do
            SetColor(s, (i <= filled) and Theme.Lime or Theme.Off, i)
        end
    end)

    local _, big4, sub4 = StatCard("Session Time")
    sub4.TextColor3 = Theme.Sub
    AddUpdater(function()
        big4.Text = Snap.session
        sub4.Text = "FPS " .. Snap.fps .. " | Ping " .. Snap.ping .. "ms"
    end)
end

-- feature overview card (donut + legend)
local function BuildSalesCard(parent, size, pos)
    local card = Card(parent, size, pos)
    Text(card, "Feature Overview", 14, Theme.Text, Fonts.Bold, Left, {Position = UDim2.new(0, 14, 0, 10), Size = UDim2.new(1, -50, 0, 20)})
    Text(card, "⋮", 16, Theme.Sub, Fonts.Bold, Right, {Position = UDim2.new(1, -30, 0, 10), Size = UDim2.new(0, 16, 0, 20)})

    local D = split and 120 or 104
    local ring, segs = MakeRing(card, D, 15, 48, 0, 360)
    ring.Position = UDim2.new(0, 14, 0, 46)
    local num = Text(ring, "0", 20, Theme.Text, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0.5, -20)})
    Text(ring, "Active", 11, Theme.Sub, Fonts.Reg, Center, {Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0.5, 3)})

    local region = Clear(card, UDim2.new(1, -(D + 44), 0, D + 10), UDim2.new(0, D + 30, 0, 46))
    local tb = Box(region, UDim2.new(1, 0, 0, 34), nil, Theme.CardAlt, 8)
    local tile = Box(tb, UDim2.new(0, 22, 0, 22), UDim2.new(0, 6, 0.5, -11), Theme.Black, 6)
    Text(tile, "#", 12, Theme.Lime, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 1, 0)})
    Text(tb, "Enabled", 10, Theme.Sub, Fonts.Reg, Left, {Position = UDim2.new(0, 36, 0, 3), Size = UDim2.new(1, -40, 0, 14)})
    local totalLbl = Text(tb, "0", 14, Theme.Text, Fonts.Bold, Left, {Position = UDim2.new(0, 36, 0, 15), Size = UDim2.new(1, -40, 0, 16)})

    local leg = Clear(region, UDim2.new(1, 0, 0, 76), UDim2.new(0, 0, 0, 42))
    New("UIGridLayout", {CellSize = UDim2.new(0.5, -2, 0, 34), CellPadding = UDim2.new(0, 4, 0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, leg)
    local counts = {}
    for _, cat in ipairs(Categories) do
        local e = Clear(leg)
        Box(e, UDim2.new(0, 8, 0, 8), UDim2.new(0, 0, 0, 5), cat.color, 4)
        Text(e, cat.name, 11, Theme.Text, Fonts.Semi, Left, {Position = UDim2.new(0, 13, 0, 0), Size = UDim2.new(1, -13, 0, 16)})
        counts[cat.name] = Text(e, "0/0", 11, Theme.Sub, Fonts.Reg, Left, {Position = UDim2.new(0, 13, 0, 16), Size = UDim2.new(1, -13, 0, 16)})
    end

    AddUpdater(function()
        CountTo(num, Snap.active, tostring)
        totalLbl.Text = Snap.active .. " / " .. Snap.total
        for _, cat in ipairs(Categories) do
            counts[cat.name].Text = Snap.per[cat.name] .. "/" .. #cat.items
        end
        local n = #segs
        if Snap.active == 0 then
            for i, s in ipairs(segs) do SetColor(s, Theme.Off, i) end
        else
            for i, s in ipairs(segs) do
                local frac = (i - 0.5) / n
                local acc, col = 0, Theme.Off
                for _, cat in ipairs(Categories) do
                    acc += Snap.per[cat.name] / Snap.active
                    if frac <= acc then col = cat.color break end
                end
                SetColor(s, col, i)
            end
        end
    end)
    return card
end

local function MiniCard(parent, size, pos, title, letter)
    local c = Card(parent, size, pos)
    local tile = Box(c, UDim2.new(0, 24, 0, 24), UDim2.new(0, 10, 0, 10), Theme.Black, 7)
    Text(tile, letter, 12, Theme.Lime, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 1, 0)})
    Text(c, title, 11, Theme.Sub, Fonts.Reg, Left, {Position = UDim2.new(0, 42, 0, 6), Size = UDim2.new(1, -48, 0, 16)})
    local val = Text(c, "", 17, Theme.Text, Fonts.Bold, Left, {Position = UDim2.new(0, 42, 0, 22), Size = UDim2.new(1, -48, 0, 22)})
    local sub = Text(c, "", 10, Theme.Green, Fonts.Reg, Left, {Position = UDim2.new(0, 12, 1, -18), Size = UDim2.new(1, -20, 0, 14)})
    return c, val, sub
end

local function BuildMiniCards(parent, size, pos)
    local holder = Clear(parent, size, pos)
    local _, v1, s1 = MiniCard(holder, UDim2.new(0.5, -4, 1, 0), UDim2.new(0, 0, 0, 0), "Fly Status", "F")
    local _, v2, s2 = MiniCard(holder, UDim2.new(0.5, -4, 1, 0), UDim2.new(0.5, 4, 0, 0), "Ping", "P")
    AddUpdater(function()
        v1.Text = State.Fly and "ON" or "OFF"
        v1.TextColor3 = State.Fly and Theme.Lime or Theme.Text
        s1.Text = "Style: " .. FlyStyles[State.FlyStyleIndex]
        v2.Text = Snap.ping .. " ms"
        s2.Text = "Phase: " .. State.TrainCyclePhase
    end)
    return holder
end

-- FPS area chart (bars + top line, looks like the reference profit graph)
local FpsHistory = {}
local CHART_N = 32
for i = 1, CHART_N do FpsHistory[i] = 60 end

local function BuildChartCard(parent, size, pos)
    local card = Card(parent, size, pos)
    Text(card, "Frame Rate", 13, Theme.Text, Fonts.Bold, Left, {Position = UDim2.new(0, 14, 0, 10), Size = UDim2.new(0.5, 0, 0, 18)})
    local cur = Text(card, "60 FPS", 13, Theme.Lime, Fonts.Bold, Right, {Position = UDim2.new(0.5, -14, 0, 10), Size = UDim2.new(0.5, 0, 0, 18)})
    local plot = Clear(card, UDim2.new(1, -28, 1, -50), UDim2.new(0, 14, 0, 36))
    plot.ClipsDescendants = true
    local bars = {}
    for i = 1, CHART_N do
        local b = Box(plot, UDim2.new(1 / CHART_N, -2, 0.3, 0), UDim2.new((i - 1) / CHART_N, 1, 1, 0), Theme.LimeDark, 2,
            {AnchorPoint = Vector2.new(0, 1), BackgroundTransparency = 0.45})
        Box(b, UDim2.new(1, 0, 0, 2), UDim2.new(), Theme.Lime, 1)
        bars[i] = b
    end
    AddUpdater(function()
        cur.Text = Snap.fps .. " FPS"
        for i, b in ipairs(bars) do
            local h = math.clamp((FpsHistory[i] or 0) / 100, 0.05, 1)
            TweenService:Create(b, TweenInfo.new(0.45, Enum.EasingStyle.Sine), {Size = UDim2.new(1 / CHART_N, -2, h, 0)}):Play()
        end
    end)
    return card
end

do -- row 2: overview + side cards
    if split then
        local row = Clear(OV, UDim2.new(1, 0, 0, 214))
        BuildSalesCard(row, UDim2.new(0.56, -5, 1, 0), UDim2.new(0, 0, 0, 0))
        local rc = Clear(row, UDim2.new(0.44, -5, 1, 0), UDim2.new(0.56, 5, 0, 0))
        BuildMiniCards(rc, UDim2.new(1, 0, 0, 64), UDim2.new(0, 0, 0, 0))
        BuildChartCard(rc, UDim2.new(1, 0, 0, 142), UDim2.new(0, 0, 0, 72))
    else
        BuildSalesCard(OV, UDim2.new(1, 0, 0, 206))
        BuildMiniCards(OV, UDim2.new(1, 0, 0, 64))
        BuildChartCard(OV, UDim2.new(1, 0, 0, 140))
    end
end

-- quick toggles table (click a row to toggle that feature)
local function BuildTableCard(parent, size, pos)
    local card = Card(parent, size, pos)
    Text(card, "Quick Toggles", 14, Theme.Text, Fonts.Bold, Left, {Position = UDim2.new(0, 14, 0, 10), Size = UDim2.new(1, -50, 0, 20)})
    Text(card, "⋮", 16, Theme.Sub, Fonts.Bold, Right, {Position = UDim2.new(1, -30, 0, 10), Size = UDim2.new(0, 16, 0, 20)})
    Text(card, "Name", 11, Theme.Sub, Fonts.Semi, Left, {Position = UDim2.new(0, 14, 0, 38), Size = UDim2.new(0.4, 0, 0, 16)})
    Text(card, "Category", 11, Theme.Sub, Fonts.Semi, Center, {Position = UDim2.new(0.5, 0, 0, 38), Size = UDim2.new(0.25, 0, 0, 16)})
    Text(card, "Status", 11, Theme.Sub, Fonts.Semi, Right, {Position = UDim2.new(0.75, 0, 0, 38), Size = UDim2.new(0.25, -14, 0, 16)})
    Box(card, UDim2.new(1, -28, 0, 1), UDim2.new(0, 14, 0, 58), Theme.Stroke)

    local list = New("ScrollingFrame", {
        Position = UDim2.new(0, 0, 0, 62), Size = UDim2.new(1, 0, 1, -66), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Lime, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y
    }, card)
    New("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, list)

    for _, cat in ipairs(Categories) do
        for _, it in ipairs(cat.items) do
            local key, label = it[1], it[2]
            local row = New("TextButton", {Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Theme.CardAlt, BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, list)
            Round(row, 8)
            row.MouseEnter:Connect(function()
                TweenService:Create(row, TweenInfo.new(0.12), {BackgroundTransparency = 0.55}):Play()
                Play("hover")
            end)
            row.MouseLeave:Connect(function()
                TweenService:Create(row, TweenInfo.new(0.15), {BackgroundTransparency = 1}):Play()
            end)
            local tile = Box(row, UDim2.new(0, 22, 0, 22), UDim2.new(0, 14, 0.5, -11), cat.color, 11)
            Text(tile, cat.letter, 11, Theme.Black, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 1, 0)})
            Text(row, label, 12, Theme.Text, Fonts.Semi, Left,
                {Position = UDim2.new(0, 44, 0, 0), Size = UDim2.new(0.5, -44, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd})
            Text(row, cat.name, 11, Theme.Sub, Fonts.Reg, Center, {Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.25, 0, 1, 0)})
            local status = Text(row, "OFF", 12, Theme.Sub, Fonts.Bold, Right, {Position = UDim2.new(0.75, 0, 0, 0), Size = UDim2.new(0.25, -14, 1, 0)})
            local function refresh()
                status.Text = State[key] and "ON" or "OFF"
                status.TextColor3 = State[key] and Theme.Lime or Theme.Sub
            end
            Reg(key, refresh)
            refresh()
            row.MouseButton1Click:Connect(function()
                SetState(key, not State[key])
            end)
            table.insert(FilterRows, {row = row, name = label:lower(), cat = cat.name:lower()})
        end
    end
    return card
end

-- fly card (like the "Premium Plan" card in the reference)
local function BuildFlyCard(parent, size, pos)
    local card = Box(parent, size, pos, Theme.Card, 12, {ClipsDescendants = true})
    Outline(card, Theme.Stroke, 1, 0.3)
    FlyGradient = New("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 26, 24)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 118, 50))
        }),
        Rotation = 60
    }, card)

    local badge = Box(card, UDim2.new(0, 92, 0, 24), UDim2.new(0, 14, 0, 12), Theme.Black, 12, {BackgroundTransparency = 0.2})
    Text(badge, "Fly Mode", 11, Theme.Lime, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 1, 0)})
    Text(card, "⋮", 16, Theme.Sub, Fonts.Bold, Right, {Position = UDim2.new(1, -30, 0, 12), Size = UDim2.new(0, 16, 0, 22)})

    local speed = Text(card, "60", 36, Theme.Text, Fonts.Bold, Left, {Position = UDim2.new(0, 14, 0, 42), Size = UDim2.new(0, 90, 0, 44)})
    local styleLbl = Text(card, "", 11, Theme.Text, Fonts.Reg, Left, {Position = UDim2.new(0, 104, 0, 48), Size = UDim2.new(1, -116, 0, 32), TextWrapped = true})
    Text(card, "Fly with 6 animation styles, noclip and on-screen mobile controls.", 11, Color3.fromRGB(200, 208, 204), Fonts.Reg, Left,
        {Position = UDim2.new(0, 14, 0, 92), Size = UDim2.new(1, -28, 0, 44), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top})

    local go = New("TextButton", {
        Size = UDim2.new(1, -72, 0, 38), Position = UDim2.new(0, 14, 1, -52), BackgroundColor3 = Theme.Lime,
        Text = "Get Started", Font = Fonts.Bold, TextSize = 13, TextColor3 = Theme.Black, AutoButtonColor = true
    }, card)
    Round(go, 19)
    local star = New("TextButton", {
        Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(1, -52, 1, -52), BackgroundColor3 = Theme.Black,
        Text = "★", Font = Fonts.Bold, TextSize = 16, TextColor3 = Theme.Lime, AutoButtonColor = true
    }, card)
    Round(star, 19)
    PressFx(go)
    PressFx(star)

    local function refresh()
        CountTo(speed, State.FlySpeed, tostring)
        styleLbl.Text = "studs / sec\nStyle: " .. FlyStyles[State.FlyStyleIndex]
        go.Text = State.Fly and "Disable Fly" or "Enable Fly"
    end
    Reg("Fly", refresh)
    Reg("FlySpeed", refresh)
    Reg("FlyStyleIndex", refresh)
    refresh()

    go.MouseButton1Click:Connect(function()
        SetFlyEnabled(not State.Fly)
    end)
    star.MouseButton1Click:Connect(function()
        State.FlyStyleIndex = (State.FlyStyleIndex % #FlyStyles) + 1
        Play("cycle", 0.8 + State.FlyStyleIndex * 0.1)
        Touch("FlyStyleIndex", "Fly style: " .. FlyStyles[State.FlyStyleIndex])
    end)
    return card
end

do -- row 3: table + fly card
    if split then
        local row = Clear(OV, UDim2.new(1, 0, 0, 250))
        BuildTableCard(row, UDim2.new(0.58, -5, 1, 0), UDim2.new(0, 0, 0, 0))
        BuildFlyCard(row, UDim2.new(0.42, -5, 1, 0), UDim2.new(0.58, 5, 0, 0))
    else
        BuildTableCard(OV, UDim2.new(1, 0, 0, 260))
        BuildFlyCard(OV, UDim2.new(1, 0, 0, 190))
    end
end

if SearchBox then
    SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        Play("type", 0.9 + math.random() * 0.4)
        local q = SearchBox.Text:lower()
        for _, e in ipairs(FilterRows) do
            e.row.Visible = (q == "") or (e.name:find(q, 1, true) ~= nil) or (e.cat:find(q, 1, true) ~= nil)
        end
        if q ~= "" then SelectPage("Overview") end
    end)
end

-- ==========================================
-- FEATURE PAGES (all v3 controls kept)
-- ==========================================
local FarmTab = NewPage("AutoFarm")
local UpgradesTab = NewPage("Upgrades")
local AnimalsTab = NewPage("Animals")
local PlayerTab = NewPage("Player")
local SettingsTab = NewPage("Settings")
local HelpTab = NewPage("Help Center")

local function CategorySub(sub, catName)
    AddUpdater(function()
        for _, cat in ipairs(Categories) do
            if cat.name == catName then
                sub.Text = Snap.per[catName] .. " of " .. #cat.items .. " features active"
            end
        end
    end)
end

-- [AutoFarm]
CategorySub(PageHeader(FarmTab, "AutoFarm"), "AutoFarm")
AddToggle(FarmTab, "Auto Throw", "AutoThrow")
AddToggle(FarmTab, "Fast Reveal / Skip Animations", "FastReveal")
AddToggle(FarmTab, "Auto Train", "AutoTrain")
AddToggle(FarmTab, "Auto Training Bonus", "AutoTrainingBonus")
AddToggle(FarmTab, "Smart Training Cycles", "SmartTrainingCycles")
AddToggle(FarmTab, "Auto Claim Free Rewards", "AutoClaimFreeRewards")
AddToggle(FarmTab, "Auto Claim Offline Earnings", "AutoClaimOffline")

-- [Upgrades]
CategorySub(PageHeader(UpgradesTab, "Upgrades"), "Upgrades")
AddToggle(UpgradesTab, "Auto Buy Food", "AutoBuyFood")
AddToggle(UpgradesTab, "Auto Equip Best Food", "AutoEquipBestFood")
AddToggle(UpgradesTab, "Auto Upgrade Training Stand", "AutoUpgradeStand")
AddToggle(UpgradesTab, "Auto Upgrade Plot", "AutoUpgradePlot")
AddToggle(UpgradesTab, "Auto Approach Upgrade Stations", "AutoApproachStations")

-- [Animals]
CategorySub(PageHeader(AnimalsTab, "Animals"), "Animals")
AddToggle(AnimalsTab, "Auto Index", "AutoIndex")
AddToggle(AnimalsTab, "Smart Index Progression", "SmartIndexProgression")
AddToggle(AnimalsTab, "Auto Equip Best Animals", "AutoEquipBestAnimals")
AddToggle(AnimalsTab, "Auto Sell Unprotected Animals", "AutoSellUnprotectedAnimals")
AddToggle(AnimalsTab, "Auto Sell Pets", "AutoSellPets")
AddToggle(AnimalsTab, "Anti Full Backpack", "AntiFullBackpack")
AddCycle(AnimalsTab, "Rarity Filter", Rarities, "RarityFilterIndex")
AddToggle(AnimalsTab, "Protected Pet Filtering", "ProtectedPetFiltering")

-- [Player]
do
    local sub = PageHeader(PlayerTab, "Player")
    AddUpdater(function() sub.Text = "Fly is " .. (State.Fly and "ON" or "OFF") .. "  |  Style: " .. FlyStyles[State.FlyStyleIndex] end)
end
AddToggle(PlayerTab, "Fly", "Fly")
AddStep(PlayerTab, "Fly Speed", "FlySpeed", 10, 15, 250)
AddStep(PlayerTab, "Fly Smoothness", "FlySmoothness", 2, 2, 30)
AddToggle(PlayerTab, "Fly Noclip", "FlyNoclip")
AddCycle(PlayerTab, "Fly Animations", FlyStyles, "FlyStyleIndex")

local FlyKeyOptions = {Enum.KeyCode.F, Enum.KeyCode.G, Enum.KeyCode.V, Enum.KeyCode.X, Enum.KeyCode.RightControl}
local FlyKeyNames = {"F", "G", "V", "X", "RightCtrl"}
local flyKeyIdx = 1
do
    local row = RowBase(PlayerTab, true)
    Text(row, "Fly Keybind", 13, Theme.Text, Fonts.Semi, Left, {Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -130, 1, 0)})
    local pill = Box(row, UDim2.new(0, 104, 0, 28), UDim2.new(1, -116, 0.5, -14), Theme.CardAlt, 14)
    Outline(pill, Theme.Lime, 1, 0.5)
    local val = Text(pill, FlyKeyNames[flyKeyIdx], 12, Theme.Lime, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 1, 0)})
    row.MouseButton1Click:Connect(function()
        flyKeyIdx = (flyKeyIdx % #FlyKeyOptions) + 1
        Play("cycle", 0.8 + flyKeyIdx * 0.12)
        State.FlyKey = FlyKeyOptions[flyKeyIdx]
        val.Text = FlyKeyNames[flyKeyIdx]
        if LogActivity then LogActivity("Fly keybind: " .. FlyKeyNames[flyKeyIdx]) end
    end)
end
AddToggle(PlayerTab, "Mobile Fly Controls", "MobileFlyControls")

-- [Settings]
do
    local sub = PageHeader(SettingsTab, "Settings")
    sub.Text = "Hub options"
    AddToggle(SettingsTab, "Anti-AFK Protection", "AntiAFK")
    AddToggle(SettingsTab, "Sound Effects", "SoundOn")
    AddCycle(SettingsTab, "Sound Volume", VolNames, "SoundVolIndex")
    local row = RowBase(SettingsTab, true)
    Text(row, "Unload Hub (close and stop everything)", 13, Theme.Danger, Fonts.Semi, Left,
        {Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -28, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd})
    row.MouseButton1Click:Connect(function()
        Play("close", 0.6)
        ScreenGui:Destroy()
    end)
end

-- [Help Center]
do
    local sub = PageHeader(HelpTab, "Help Center")
    sub.Text = "Controls and shortcuts"
    local tips = {
        "R button (left side) or RightShift: show / hide the hub.",
        "Fly key (default F, changeable in Player): toggle fly. Hold Space / Ctrl to go up / down.",
        "Mobile: enable Fly, then use the on-screen FWD / UP / DOWN pad.",
        "Ctrl + K: jump to the search box. Search filters the Quick Toggles list.",
        "Drag the hub by its top bar. Scroll any page with your finger or mouse wheel.",
    }
    for _, t in ipairs(tips) do
        local row = Card(HelpTab, UDim2.new(1, 0, 0, 50))
        Text(row, t, 12, Theme.Text, Fonts.Reg, Left,
            {Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -28, 1, 0), TextWrapped = true})
    end
end

-- ==========================================
-- NOTIFICATIONS / ACTIVITIES / QUICK ACTIONS PANEL
-- ==========================================
local NotifLog, ActLog = {}, {}
local NotifBox, ActBox = nil, nil

local function AgoText(t)
    local s = os.clock() - t
    if s < 5 then return "Just now" end
    if s < 60 then return math.floor(s) .. " sec ago" end
    if s < 3600 then return math.floor(s / 60) .. " min ago" end
    return math.floor(s / 3600) .. " hr ago"
end

local function RenderLog(box, log, maxN, letter)
    if not box then return end
    for _, c in ipairs(box:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    for i = #log, math.max(1, #log - maxN + 1), -1 do
        local e = log[i]
        local row = Clear(box, UDim2.new(1, 0, 0, 38))
        local ic = Box(row, UDim2.new(0, 22, 0, 22), UDim2.new(0, 0, 0, 4), Theme.CardAlt, 11)
        Text(ic, letter, 11, Theme.Lime, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 1, 0)})
        Text(row, e.text, 12, Theme.Text, Fonts.Semi, Left,
            {Position = UDim2.new(0, 32, 0, 0), Size = UDim2.new(1, -32, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd})
        Text(row, AgoText(e.t), 10, Theme.Sub, Fonts.Reg, Left, {Position = UDim2.new(0, 32, 0, 19), Size = UDim2.new(1, -32, 0, 14)})
    end
end

local function RenderPanels()
    RenderLog(NotifBox, NotifLog, 4, "!")
    RenderLog(ActBox, ActLog, 4, "~")
end

Notify = function(text)
    task.delay(0.1, function() Play("notify", 1.2, 0.6) end)
    table.insert(NotifLog, {text = text, t = os.clock()})
    if #NotifLog > 30 then table.remove(NotifLog, 1) end
    RenderPanels()
end

LogActivity = function(text)
    table.insert(ActLog, {text = text, t = os.clock()})
    if #ActLog > 30 then table.remove(ActLog, 1) end
    RenderPanels()
end

local function BuildActivityPanel(scroll)
    local function Title(t)
        Text(scroll, t, 15, Theme.Text, Fonts.Bold, Left, {Size = UDim2.new(1, 0, 0, 22)})
    end
    local function Divider()
        Box(scroll, UDim2.new(1, 0, 0, 1), nil, Theme.Stroke)
    end

    Title("Notifications")
    NotifBox = Clear(scroll, UDim2.new(1, 0, 0, 4 * 38 + 3 * 4))
    New("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, NotifBox)
    Divider()

    Title("Activities")
    ActBox = Clear(scroll, UDim2.new(1, 0, 0, 4 * 38 + 3 * 4))
    New("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, ActBox)
    Divider()

    Title("Quick Actions")
    local quick = {{"AutoThrow", "Auto Throw", "T"}, {"AutoTrain", "Auto Train", "R"}, {"AutoBuyFood", "Auto Buy Food", "B"},
        {"AutoIndex", "Auto Index", "I"}, {"Fly", "Fly", "F"}}
    for _, q in ipairs(quick) do
        local key, label, letter = q[1], q[2], q[3]
        local row = New("TextButton", {Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Theme.Lime, BackgroundTransparency = 1,
            Text = "", AutoButtonColor = false}, scroll)
        Round(row, 18)
        local av = Box(row, UDim2.new(0, 24, 0, 24), UDim2.new(0, 6, 0.5, -12), Theme.CardAlt, 12)
        local avl = Text(av, letter, 11, Theme.Lime, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 1, 0)})
        local name = Text(row, label, 12, Theme.Sub, Fonts.Semi, Left, {Position = UDim2.new(0, 38, 0, 0), Size = UDim2.new(1, -100, 1, 0)})
        local chip = Box(row, UDim2.new(0, 36, 0, 22), UDim2.new(1, -44, 0.5, -11), Theme.Black, 11, {Visible = false})
        Text(chip, "ON", 10, Theme.Lime, Fonts.Bold, Center, {Size = UDim2.new(1, 0, 1, 0)})
        local function refresh()
            local on = State[key]
            row.BackgroundTransparency = on and 0 or 1
            name.TextColor3 = on and Theme.Black or Theme.Sub
            name.Font = on and Fonts.Bold or Fonts.Semi
            av.BackgroundColor3 = on and Theme.Black or Theme.CardAlt
            chip.Visible = on
        end
        Reg(key, refresh)
        refresh()
        row.MouseButton1Click:Connect(function()
            SetState(key, not State[key])
        end)
    end
end

if RightPanel then
    local rs = MakeScroll(RightPanel)
    rs.UIListLayout.Padding = UDim.new(0, 8)
    Padding(rs, 14, 14, 14, 14)
    BuildActivityPanel(rs)
else
    local act = NewPage("Activity")
    local sub = PageHeader(act, "Activity")
    sub.Text = "Notifications, activities and quick actions"
    BuildActivityPanel(act)
end

-- ==========================================
-- BACKGROUND LOOPS & INPUT HANDLERS
-- ==========================================
Track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == State.FlyKey then
        SetFlyEnabled(not State.Fly)
    elseif input.KeyCode == Enum.KeyCode.RightShift then
        SetHubVisible(not MainFrame.Visible)
    elseif input.KeyCode == Enum.KeyCode.K and SearchBox
        and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)) then
        if not MainFrame.Visible then SetHubVisible(true) end
        task.defer(function() SearchBox:CaptureFocus() end)
    end
end))

-- Main Automation Loop (unchanged from v3)
task.spawn(function()
    local cycleCounter = 0
    while task.wait(0.22) do
        if not alive or not ScreenGui.Parent then break end

        -- AutoFarm
        if State.AutoThrow then
            FireRemotesByKeywords({"Throw", "Feed", "Launch"}, 1)
            local char = LocalPlayer.Character
            local tool = char and char:FindFirstChildOfClass("Tool")
            if tool then pcall(function() tool:Activate() end) end
        end

        if State.FastReveal then
            SkipRevealAnimations()
        end

        if State.SmartTrainingCycles then
            cycleCounter += 1
            if cycleCounter % 15 == 0 then
                State.TrainCyclePhase = (State.TrainCyclePhase == "Train") and "Throw" or "Train"
            end
        else
            State.TrainCyclePhase = "Train"
        end

        if State.AutoTrain and (not State.SmartTrainingCycles or State.TrainCyclePhase == "Train") then
            FireRemotesByKeywords({"Train", "Strength", "PullUp", "Lift", "Workout"})
        end

        if State.AutoTrainingBonus then
            FireRemotesByKeywords({"TrainingBonus", "Bonus", "BoostClaim", "ClaimBonus"})
        end

        if State.AutoClaimFreeRewards then
            FireRemotesByKeywords({"FreeReward", "DailyReward", "Gift", "RewardClaim", "ClaimReward"})
        end

        if State.AutoClaimOffline then
            FireRemotesByKeywords({"Offline", "OfflineReward", "OfflineEarnings", "ClaimOffline"})
        end

        -- Upgrades
        if State.AutoEquipBestFood then
            EquipBestFoodTool()
        end

        if State.AutoBuyFood then
            FireRemotesByKeywords({"BuyFood", "PurchaseFood", "Buy"})
        end

        if State.AutoUpgradeStand then
            FireRemotesByKeywords({"UpgradeStand", "TrainStand", "StandUpgrade"})
        end

        if State.AutoUpgradePlot then
            FireRemotesByKeywords({"UpgradePlot", "PlotUpgrade", "BaseUpgrade", "UpgradeBase", "Upgrade"})
        end

        if State.AutoApproachStations and (State.AutoBuyFood or State.AutoUpgradeStand or State.AutoUpgradePlot) then
            MoveNearKeyword({"stand", "upgrade", "plot", "shop", "food"})
        end

        -- Animals
        if State.AutoIndex or State.SmartIndexProgression then
            FireRemotesByKeywords({"Index", "RegisterAnimal", "ClaimIndex", "UnlockAnimal"})
        end

        if State.AutoEquipBestAnimals then
            FireRemotesByKeywords({"EquipBest", "BestAnimal", "EquipPet"})
        end

        if State.AutoSellUnprotectedAnimals then
            FireRemotesByKeywords({"SellAnimal", "SellAll", "SellUnprotected"}, Rarities[State.RarityFilterIndex], State.ProtectedPetFiltering)
        end

        if State.AutoSellPets then
            FireRemotesByKeywords({"SellPet", "SellPets", "Sell"}, Rarities[State.RarityFilterIndex], State.ProtectedPetFiltering)
        end

        if State.AntiFullBackpack then
            local backpack = LocalPlayer:FindFirstChild("Backpack")
            if backpack and #backpack:GetChildren() >= 25 then
                FireRemotesByKeywords({"SellAll", "SellAnimal", "SellPet"}, Rarities[State.RarityFilterIndex], State.ProtectedPetFiltering)
            end
        end
    end
end)

-- Running-feature sounds: every active feature "ticks" with its own pitch
task.spawn(function()
    while task.wait(1.1) do
        if not alive or not ScreenGui.Parent then break end
        if State.SoundOn then
            local count = 0
            for _, cat in ipairs(Categories) do
                for _, it in ipairs(cat.items) do
                    if State[it[1]] then count += 1 end
                end
            end
            if count > 0 then
                local vol = math.clamp(1.4 / math.sqrt(count), 0.4, 1)
                local n = 0
                for ci, cat in ipairs(Categories) do
                    for ii, it in ipairs(cat.items) do
                        if State[it[1]] then
                            n += 1
                            if n <= 8 then
                                task.delay(n * 0.09, function()
                                    Play("tick", 0.8 + ci * 0.12 + ii * 0.05, vol)
                                end)
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- Dashboard refresh loop (FPS graph, ping, session time, "x min ago" labels)
task.spawn(function()
    local tick = 0
    while task.wait(0.5) do
        if not alive or not ScreenGui.Parent then break end
        tick += 1

        Snap.fps = math.floor(fpsSmooth + 0.5)
        local ok, ping = pcall(function()
            return math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue())
        end)
        Snap.ping = ok and ping or 0

        local sec = math.floor(os.clock() - startClock)
        if sec >= 3600 then
            Snap.session = string.format("%d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
        else
            Snap.session = string.format("%02d:%02d", sec // 60, sec % 60)
        end

        table.remove(FpsHistory, 1)
        table.insert(FpsHistory, Snap.fps)

        if MainFrame.Visible and Pages.Overview and Pages.Overview.Visible then
            Play("graph", 0.6 + math.clamp(Snap.fps, 10, 120) / 100, 1)
            if Snap.fps < 25 then Play("warn", 1.2, 0.8) end
        end

        if MainFrame.Visible then
            RefreshStats()
            if tick % 10 == 0 then RenderPanels() end
        end
    end
end)

-- Fly & Noclip Render Loop (unchanged logic from v3)
Track(RunService.RenderStepped:Connect(function(dt)
    if dt > 0 then
        fpsSmooth = fpsSmooth + ((1 / dt) - fpsSmooth) * 0.1
    end

    local pt = 0.5 + 0.5 * math.sin(os.clock() * 5)
    for _, d in ipairs(PulseDots) do
        if d.Visible then d.BackgroundTransparency = 0.7 * (1 - pt) end
    end
    if LiveLbl then LiveLbl.TextTransparency = 0.6 * (1 - pt) end
    if FlyGradient then FlyGradient.Rotation = 60 + math.sin(os.clock() * 0.8) * 25 end
    if ToggleStroke then ToggleStroke.Transparency = 0.2 + 0.6 * (1 - pt) end

    local showPad = State.Fly and State.MobileFlyControls and (UserInputService.TouchEnabled or mode ~= "wide")
    MobileFlyPad.Visible = showPad and true or false
    if not State.Fly then
        mobileFlyState.Up, mobileFlyState.Down, mobileFlyState.Forward = false, false, false
    end

    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end

    if State.Fly then
        if not flyBodyVel or not flyBodyVel.Parent or not flyBodyGyro or not flyBodyGyro.Parent then
            StartFly()
        end
        if not flyBodyVel or not flyBodyGyro then return end

        if State.FlyNoclip then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end

        local moveDir = hum.MoveDirection
        local vertical = 0

        if UserInputService:IsKeyDown(Enum.KeyCode.Space) or mobileFlyState.Up then
            vertical += 1
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) or mobileFlyState.Down then
            vertical -= 1
        end
        if mobileFlyState.Forward and moveDir.Magnitude < 0.1 then
            moveDir = Vector3.new(Camera.CFrame.LookVector.X, 0, Camera.CFrame.LookVector.Z)
            if moveDir.Magnitude > 0 then moveDir = moveDir.Unit end
        end

        local desiredVel = (moveDir * State.FlySpeed) + Vector3.new(0, vertical * State.FlySpeed, 0)
        flyAnimPhase += dt * (4 + (State.FlySpeed * 0.08))

        local styleName = FlyStyles[State.FlyStyleIndex]
        local tiltX, tiltZ = 0, 0
        if styleName == "Glide" then
            tiltX = math.rad(-14 * math.clamp(desiredVel.Magnitude / math.max(State.FlySpeed, 1), 0, 1))
        elseif styleName == "Super" then
            tiltX = math.rad(-45 * math.clamp(desiredVel.Magnitude / math.max(State.FlySpeed, 1), 0, 1))
        elseif styleName == "Swim" then
            desiredVel += Vector3.new(0, math.sin(flyAnimPhase) * 6, 0)
            tiltX = math.rad(-25 + math.cos(flyAnimPhase) * 10)
        elseif styleName == "Spin" then
            tiltZ = flyAnimPhase * 2.2
        elseif styleName == "Wave" then
            desiredVel += Vector3.new(0, math.sin(flyAnimPhase * 1.4) * 10, 0)
        elseif styleName == "Hover" then
            desiredVel += Vector3.new(0, math.cos(flyAnimPhase * 0.8) * 3.5, 0)
        end

        local alpha = math.clamp(dt * State.FlySmoothness, 0.02, 1)
        flyBodyVel.Velocity = flyBodyVel.Velocity:Lerp(desiredVel, alpha)

        local lookPos = root.Position + Camera.CFrame.LookVector
        local baseGyro = CFrame.lookAt(root.Position, lookPos) * CFrame.Angles(tiltX, 0, tiltZ)
        flyBodyGyro.CFrame = flyBodyGyro.CFrame:Lerp(baseGyro, alpha)
    else
        if flyBodyVel or flyBodyGyro then
            StopFly()
        end
    end
end))

-- Anti-AFK Protection
Track(LocalPlayer.Idled:Connect(function()
    if State.AntiAFK then
        pcall(function()
            VirtualUser:Button2Down(Vector2.new(0, 0), Camera.CFrame)
            task.wait(0.4)
            VirtualUser:Button2Up(Vector2.new(0, 0), Camera.CFrame)
        end)
    end
end))

-- ==========================================
-- START
-- ==========================================
SelectPage("Overview")
Notify("RUBO HUB v4.0 loaded")
LogActivity("Dashboard ready")
RefreshStats()
SetHubVisible(true)
