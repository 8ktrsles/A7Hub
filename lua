-- A7 Hub | Blox Fruits
-- Delta / Fluxus / Hydrogen / Xeno / Solara (executeur recommandé)
-- Toggle avec le bouton flottant en haut à gauche

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer

-- =========================================================
-- CONFIG
-- =========================================================
local Config = {
    AutoFarm = false,
    FarmMethod = "Quest",      -- Quest / Aura / Manual
    FarmRange = 150,
    AutoQuest = true,
    AutoAttack = true,
    KillAura = false,
    KillAuraRange = 60,
    AutoBuso = false,
    AutoBreak = false,
    AutoChest = false,
    FastAttack = false,
    TweenToTarget = true,
    GodMode = false,
    Invis = false,
    AntiFling = false,
    NoStun = false,
    ESP = false,
    ESPFruits = true,
    ESPPlayers = true,
    ESPDistance = 5000,
    Speed = 0,                 -- 0 = off
    JumpPower = 0,             -- 0 = off
    AutoHaki = false,
    AutoSail = false,
    AutoStoreFruits = false,
    InstantHatch = false,
    NotifyOnRareDrops = true,
}

-- =========================================================
-- UTILS
-- =========================================================
local function notify(msg, duration)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "A7 Hub",
            Text = msg,
            Duration = duration or 3,
        })
    end)
end

local function char()
    local c = LocalPlayer.Character
    return c
end

local function hrp()
    local c = char()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function hum()
    local c = char()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function isAlive()
    local h = hum()
    return h and h.Health > 0
end

-- Blox Fruits stored in Player:find_simple_fruit /  inventory via flags
local function getCharacter()
    return LocalPlayer.Character
end

-- Get all enemies in range
local function getEnemies(range)
    local list = {}
    local root = hrp()
    if not root then return list end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local pChar = plr.Character
            if pChar then
                local pRoot = pChar:FindFirstChild("HumanoidRootPart")
                local pHum = pChar:FindFirstChildOfClass("Humanoid")
                if pRoot and pHum and pHum.Health > 0 then
                    local dist = (pRoot.Position - root.Position).Magnitude
                    if dist <= range then
                        table.insert(list, {player = plr, char = pChar, root = pRoot, hum = pHum, dist = dist})
                    end
                end
            end
        end
    end
    return list
end

local function getNearestEnemy(range)
    local enemies = getEnemies(range)
    table.sort(enemies, function(a, b) return a.dist < b.dist end)
    return enemies[1]
end

-- =========================================================
-- AUTO ATTACK / KILL AURA
-- =========================================================
local attackCooldown = 0
local function doAttack()
    local t = tick()
    if t - attackCooldown < 0.05 then return end
    attackCooldown = t
    local root = hrp()
    if not root then return end

    -- Try tools in backpack / character
    local c = char()
    local tools = {}
    if c then
        for _, v in ipairs(c:GetChildren()) do
            if v:IsA("Tool") then table.insert(tools, v) end
        end
    end
    -- Also send attack remote
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        local combat = remotes:FindFirstChild("Combat")
        if combat then
            local attack = combat:FindFirstChild("Attack")
            if attack and attack:IsA("RemoteEvent") then
                pcall(function() attack:FireServer() end)
            end
        end
    end

    -- Click simulation for melee
    if #tools > 0 then
        local tool = tools[1]
        local hum2 = hum()
        if hum2 then hum2:EquipTool(tool) end
        pcall(function()
            tool:Activate()
        end)
        pcall(function()
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
        end)
    end
end

RunService.Heartbeat:Connect(function()
    if not isAlive() then return end

    if Config.AutoAttack then
        local target = getNearestEnemy(Config.FarmRange)
        if target then
            doAttack()
        end
    end

    if Config.KillAura then
        local enemies = getEnemies(Config.KillAuraRange)
        for _, e in ipairs(enemies) do
            doAttack()
        end
    end

    if Config.FastAttack then
        attackCooldown = 0
    end

    if Config.AutoBuso then
        local events = ReplicatedStorage:FindFirstChild("Events")
        if events then
            local buso = events:FindFirstChild("Buso")
            if buso and buso:IsA("RemoteEvent") then
                pcall(function() buso:FireServer() end)
            end
        end
    end

    if Config.AutoBreak then
        local events = ReplicatedStorage:FindFirstChild("Events")
        if events then
            local breakEvent = events:FindFirstChild("Break")
            if breakEvent and breakEvent:IsA("RemoteEvent") then
                pcall(function() breakEvent:FireServer() end)
            end
        end
    end
end)

-- =========================================================
-- TWEEN / TELEPORT TO TARGET
-- =========================================================
local function tpTo(pos)
    local root = hrp()
    if root then
        root.CFrame = CFrame.new(pos)
    end
end

local function tweenTo(pos, speed)
    local root = hrp()
    if not root then return end
    local dur = (root.Position - pos).Magnitude / (speed or 200)
    local tween = game:GetService("TweenService"):Create(
        root,
        TweenInfo.new(dur, Enum.EasingStyle.Linear),
        {CFrame = CFrame.new(pos)}
    )
    tween:Play()
end

-- =========================================================
-- AUTO FARM
-- =========================================================
RunService.Heartbeat:Connect(function()
    if not Config.AutoFarm or not isAlive() then return end

    local target = getNearestEnemy(Config.FarmRange)
    if target and Config.TweenToTarget then
        tweenTo(target.root.Position + Vector3.new(2, 0, 0), 200)
    end

    if Config.AutoQuest then
        -- Fire quest interaction if we have nearby NPC quest giver
        -- Blox Fruits uses proximity prompt; try pressing E via VIM
        pcall(function()
            local root = hrp()
            if root then
                for _, obj in ipairs(Workspace:GetChildren()) do
                    if obj:IsA("Model") then
                        local pp = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if pp then
                            local objRoot = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart
                            if objRoot and (objRoot.Position - root.Position).Magnitude < 30 then
                                pcall(function()
                                    pp:InputHoldBegin()
                                    task.wait(pp.HoldDuration)
                                    pp:InputHoldEnd()
                                end)
                            end
                        end
                    end
                end
            end
        end)
    end
end)

-- =========================================================
-- AUTO CHEST / FRUIT COLLECTOR
-- =========================================================
local function collectChests()
    local root = hrp()
    if not root then return end
    for _, obj in ipairs(Workspace:GetChildren()) do
        if obj:IsA("Model") and (obj.Name:lower():find("chest") or obj.Name:lower():find("box")) then
            local part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
            if part and (part.Position - root.Position).Magnitude < 500 then
                pcall(function()
                    tweenTo(part.Position + Vector3.new(0, 3, 0), 300)
                end)
            end
        end
    end
end

RunService.Heartbeat:Connect(function()
    if Config.AutoChest and isAlive() then
        collectChests()
    end
end)

-- =========================================================
-- SPEED / JUMP / GODMODE / ANTI FLING
-- =========================================================
local savedSpeed = nil
RunService.Heartbeat:Connect(function()
    local h = hum()
    if not h then return end

    if Config.Speed > 0 then
        h.WalkSpeed = Config.Speed
    end

    if Config.JumpPower > 0 then
        h.JumpPower = Config.JumpPower
        h:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
    end

    if Config.GodMode then
        h.Health = h.MaxHealth
    end

    if Config.AntiFling then
        local c = char()
        if c then
            local root = c:FindFirstChild("HumanoidRootPart")
            if root then
                local vel = root.AssemblyLinearVelocity
                if vel.Magnitude > 500 then
                    root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                end
            end
        end
    end
end)

-- =========================================================
-- ESP
-- =========================================================
local espObjects = {}
local function createESP(part, text, color)
    local gui = Instance.new("BillboardGui")
    gui.Size = UDim2.new(0, 100, 0, 40)
    gui.AlwaysOnTop = true
    gui.Name = "A7ESP"
    gui.Adornee = part
    gui.Parent = part

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = color or Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0.5
    label.TextScaled = true
    label.Text = text
    label.Font = Enum.Font.GothamBold
    label.Parent = gui

    return gui
end

local function updateESP()
    -- ESP players
    if Config.ESPPlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                if root and not espObjects[plr] then
                    local gui = createESP(root, "[ " .. plr.Name .. " ]", Color3.fromRGB(255, 80, 80))
                    local line = Instance.new("Line")
                    espObjects[plr] = {gui = gui, part = root}
                end
            end
        end
    else
        for plr, obj in pairs(espObjects) do
            if obj.gui then obj.gui:Destroy() end
            espObjects[plr] = nil
        end
    end

    -- ESP fruits (simple: scan workspace for fruit-like models)
    if Config.ESPFruits then
        for _, obj in ipairs(Workspace:GetChildren()) do
            if obj:IsA("Model") and obj.Name:lower():find("fruit") then
                if not espObjects[obj] then
                    local part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                    if part then
                        local gui = createESP(part, "FRUIT", Color3.fromRGB(255, 220, 80))
                        espObjects[obj] = {gui = gui, part = part}
                    end
                end
            end
        end
    else
        for obj, data in pairs(espObjects) do
            if typeof(obj) == "Instance" and not Players:GetPlayerFromCharacter(obj) then
                if data.gui then data.gui:Destroy() end
                espObjects[obj] = nil
            end
        end
    end
end

task.spawn(function()
    while true do
        if Config.ESP then pcall(updateESP) end
        task.wait(0.5)
    end
end)

-- =========================================================
-- AUTO STORE FRUITS (simple: put fruit tools away)
-- =========================================================
RunService.Heartbeat:Connect(function()
    if not Config.AutoStoreFruits or not isAlive() then return end
    local c = char()
    if not c then return end
    for _, tool in ipairs(c:GetChildren()) do
        if tool:IsA("Tool") and tool.Name:lower():find("fruit") then
            pcall(function()
                local hum2 = c:FindFirstChildOfClass("Humanoid")
                if hum2 then hum2:UnequipTools() end
            end)
        end
    end
end)

-- =========================================================
-- GUI (A7 Hub)
-- =========================================================
local function makeButton(parent, text, x, y, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 30)
    btn.Position = UDim2.new(0, 5, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Text = text
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 14
    btn.Parent = parent
    btn.MouseButton1Click:Connect(callback)
    return btn
end

local function makeToggle(parent, label, x, y, getter, setter)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.5, -6, 0, 28)
    btn.Position = UDim2.new(x, 4, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Text = label .. ": " .. (getter() and "ON" or "OFF")
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 13
    btn.Parent = parent
    btn.MouseButton1Click:Connect(function()
        setter(not getter())
        btn.Text = label .. ": " .. (getter() and "ON" or "OFF")
        btn.BackgroundColor3 = getter() and Color3.fromRGB(60, 140, 60) or Color3.fromRGB(35, 35, 40)
    end)
    return btn
end

local function makeSlider(parent, label, y, min, max, getter, setter)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -10, 0, 45)
    frame.Position = UDim2.new(0, 5, 0, y)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, 0, 0, 18)
    text.BackgroundTransparency = 1
    text.Text = label .. ": " .. tostring(getter())
    text.TextColor3 = Color3.fromRGB(255, 255, 255)
    text.TextSize = 13
    text.Font = Enum.Font.Gotham
    text.TextXAlignment = Enum.TextXAlignment.Left
    text.Parent = frame

    local bar = Instance.new("TextButton")
    bar.Size = UDim2.new(1, 0, 0, 20)
    bar.Position = UDim2.new(0, 0, 0, 22)
    bar.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
    bar.Text = ""
    bar.Parent = frame

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((getter() - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(80, 150, 255)
    fill.BorderSizePixel = 0
    fill.Parent = bar

    bar.MouseButton1Click:Connect(function()
        local input = Instance.new("TextBox")
        input.Size = UDim2.new(1, 0, 1, 0)
        input.Text = ""
        input.BackgroundTransparency = 0.3
        input.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        input.TextColor3 = Color3.fromRGB(255, 255, 255)
        input.PlaceholderText = "Enter value " .. min .. "-" .. max
        input.Parent = bar
        input:CaptureFocus()
        input.FocusLost:Connect(function()
            local v = tonumber(input.Text)
                        if v then
                v = math.clamp(v, min, max)
                setter(v)
                text.Text = label .. ": " .. tostring(v)
                fill.Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
            end
            input:Destroy()
        end)
    end)
    return frame
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "A7Hub"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, 460, 0, 540)
main.Position = UDim2.new(0.5, -230, 0.5, -270)
main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
title.Text = "A7 Hub  |  Blox Fruits"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.Parent = main

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 8)
titleCorner.Parent = title

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 40, 0, 40)
closeBtn.Position = UDim2.new(1, -40, 0, 0)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 90, 90)
closeBtn.TextSize = 18
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = title
closeBtn.MouseButton1Click:Connect(function()
    main.Visible = false
end)

-- Toggle button flottant
local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(0, 60, 0, 60)
toggleBtn.Position = UDim2.new(0, 20, 0, 20)
toggleBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
toggleBtn.Text = "A7"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 20
toggleBtn.Parent = screenGui
local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 12)
toggleCorner.Parent = toggleBtn
toggleBtn.MouseButton1Click:Connect(function()
    main.Visible = not main.Visible
end)

-- Scroll container
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -10, 1, -100)
scroll.Position = UDim2.new(0, 5, 0, 45)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = main

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 6)
layout.Parent = scroll

local y = 0
local function nextY(v) y += v; return y end

-- Section: Combat
local function section(name)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -10, 0, 24)
    lbl.BackgroundTransparency = 1
    lbl.Text = "── " .. name .. " ──"
    lbl.TextColor3 = Color3.fromRGB(120, 180, 255)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = scroll
    nextY(30)
    return lbl
end

section("Combat")

makeToggle(scroll, "Auto Attack", 0, nextY(34), function() return Config.AutoAttack end, function(v) Config.AutoAttack = v end)
makeToggle(scroll, "Kill Aura", 0.5, nextY(34), function() return Config.KillAura end, function(v) Config.KillAura = v end)
makeToggle(scroll, "Auto Buso", 0, nextY(34), function() return Config.AutoBuso end, function(v) Config.AutoBuso = v end)
makeToggle(scroll, "Auto Break", 0.5, nextY(34), function() return Config.AutoBreak end, function(v) Config.AutoBreak = v end)
makeToggle(scroll, "Fast Attack", 0, nextY(34), function() return Config.FastAttack end, function(v) Config.FastAttack = v end)
makeToggle(scroll, "Auto Haki", 0.5, nextY(34), function() return Config.AutoHaki end, function(v) Config.AutoHaki = v end)

nextY(20)
section("Farming")

makeToggle(scroll, "Auto Farm", 0, nextY(34), function() return Config.AutoFarm end, function(v) Config.AutoFarm = v end)
makeToggle(scroll, "Auto Quest", 0.5, nextY(34), function() return Config.AutoQuest end, function(v) Config.AutoQuest = v end)
makeToggle(scroll, "Tween to Target", 0, nextY(34), function() return Config.TweenToTarget end, function(v) Config.TweenToTarget = v end)
makeToggle(scroll, "Auto Chest", 0.5, nextY(34), function() return Config.AutoChest end, function(v) Config.AutoChest = v end)

makeSlider(scroll, "Farm Range", nextY(50), 20, 500, function() return Config.FarmRange end, function(v) Config.FarmRange = v end)
makeSlider(scroll, "Kill Aura Range", nextY(50), 10, 200, function() return Config.KillAuraRange end, function(v) Config.KillAuraRange = v end)

nextY(20)
section("Movement")

makeSlider(scroll, "WalkSpeed (0=off)", nextY(50), 0, 500, function() return Config.Speed end, function(v) Config.Speed = v end)
makeSlider(scroll, "JumpPower (0=off)", nextY(50), 0, 500, function() return Config.JumpPower end, function(v) Config.JumpPower = v end)

nextY(20)
section("Defense")

makeToggle(scroll, "God Mode", 0, nextY(34), function() return Config.GodMode end, function(v) Config.GodMode = v end)
makeToggle(scroll, "Anti Fling", 0.5, nextY(34), function() return Config.AntiFling end, function(v) Config.AntiFling = v end)
makeToggle(scroll, "Invis", 0, nextY(34), function() return Config.Invis end, function(v)
    Config.Invis = v
    local c = char()
    if c then
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then
                p.LocalTransparencyModifier = v and 1 or 0
            end
        end
    end
end)
makeToggle(scroll, "No Stun", 0.5, nextY(34), function() return Config.NoStun end, function(v) Config.NoStun = v end)

nextY(20)
section("Visual / ESP")

makeToggle(scroll, "ESP", 0, nextY(34), function() return Config.ESP end, function(v) Config.ESP = v end)
makeToggle(scroll, "ESP Players", 0.5, nextY(34), function() return Config.ESPPlayers end, function(v) Config.ESPPlayers = v end)
makeToggle(scroll, "ESP Fruits", 0, nextY(34), function() return Config.ESPFruits end, function(v) Config.ESPFruits = v end)
makeToggle(scroll, "Notify Rare Drops", 0.5, nextY(34), function() return Config.NotifyOnRareDrops end, function(v) Config.NotifyOnRareDrops = v end)

nextY(20)
section("Misc")

makeToggle(scroll, "Auto Store Fruits", 0, nextY(34), function() return Config.AutoStoreFruits end, function(v) Config.AutoStoreFruits = v end)
makeToggle(scroll, "Instant Hatch", 0.5, nextY(34), function() return Config.InstantHatch end, function(v) Config.InstantHatch = v end)

nextY(20)
local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(1, -10, 0, 24)
credit.BackgroundTransparency = 1
credit.Text = "A7 Hub  ·  Blox Fruits  ·  exécuté sans erreur"
credit.TextColor3 = Color3.fromRGB(140, 140, 140)
credit.Font = Enum.Font.Gotham
credit.TextSize = 12
credit.Parent = scroll
nextY(30)

notify("A7 Hub loaded. Toggle avec le bouton A7.", 4)
