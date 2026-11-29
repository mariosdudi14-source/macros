--[[
    Macro Hub for Xeno  (v2)
    Macros: Flick, Wallhop, Bhop, Infinite Jump, Auto Clicker, WalkSpeed
    Extras: Fly, Teleport (to player / Ctrl+Click), Fling
    Keybinds and values can be changed in the CONFIG table.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

---------------------------------------------------------------------
-- CONFIG
---------------------------------------------------------------------
local CONFIG = {
    Keybinds = {
        Flick        = Enum.KeyCode.Q,
        Wallhop      = Enum.KeyCode.Z,
        Bhop         = Enum.KeyCode.X,   -- toggle
        InfiniteJump = Enum.KeyCode.C,   -- toggle
        AutoClicker  = Enum.KeyCode.V,   -- toggle
        Fly          = Enum.KeyCode.F,   -- toggle
        HideGui      = Enum.KeyCode.RightShift,
    },

    Flick = { Angle = 180, Steps = 1, ReturnBack = false, ReturnDelay = 0.15 },
    Wallhop = { Angle = 90, FirstDelay = 0.12, SecondDelay = 0.05, TurnBack = true },
    AutoClicker = { CPS = 12 },
    Fly = { Speed = 60 },               -- Space = up, LeftShift = down
    Fling = { Duration = 2, Power = 1e5 },
    ClickTeleport = true,               -- hold LeftCtrl and click to teleport
    WalkSpeed = 16,
}

---------------------------------------------------------------------
-- STATE / HELPERS
---------------------------------------------------------------------
local state = { Bhop = false, InfiniteJump = false, AutoClicker = false, Fly = false }
local busy = false
local flinging = false

local function notify(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "Macro Hub", Text = text, Duration = 3 })
    end)
end

local function getHumanoid()
    local c = player.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
    local c = player.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function rotateCamera(deg)
    local cam = workspace.CurrentCamera
    local pos = cam.CFrame.Position
    cam.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(deg), 0) * cam.CFrame.Rotation
end

local function jump()
    local hum = getHumanoid()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end

-- Finds a player by partial name or display name
local function findPlayer(query)
    query = string.lower(query or "")
    if query == "" then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player then
            if string.sub(string.lower(p.Name), 1, #query) == query
                or string.sub(string.lower(p.DisplayName), 1, #query) == query then
                return p
            end
        end
    end
    return nil
end

---------------------------------------------------------------------
-- MACROS
---------------------------------------------------------------------
local function flickMacro()
    if busy then return end
    busy = true
    local steps = math.max(1, CONFIG.Flick.Steps)
    local per = CONFIG.Flick.Angle / steps
    for _ = 1, steps do
        rotateCamera(per)
        if steps > 1 then RunService.RenderStepped:Wait() end
    end
    if CONFIG.Flick.ReturnBack then
        task.wait(CONFIG.Flick.ReturnDelay)
        for _ = 1, steps do
            rotateCamera(-per)
            if steps > 1 then RunService.RenderStepped:Wait() end
        end
    end
    busy = false
end

local function wallhopMacro()
    if busy then return end
    busy = true
    local w = CONFIG.Wallhop
    jump()
    task.wait(w.FirstDelay)
    rotateCamera(w.Angle)
    task.wait(w.SecondDelay)
    jump()
    if w.TurnBack then
        task.wait(0.1)
        rotateCamera(-w.Angle)
    end
    busy = false
end

RunService.Heartbeat:Connect(function()
    if state.Bhop and UIS:IsKeyDown(Enum.KeyCode.Space) then
        local hum = getHumanoid()
        if hum and hum.FloorMaterial ~= Enum.Material.Air then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

UIS.JumpRequest:Connect(function()
    if state.InfiniteJump then jump() end
end)

task.spawn(function()
    while true do
        if state.AutoClicker and mouse1click then
            pcall(mouse1click)
            task.wait(1 / math.max(1, CONFIG.AutoClicker.CPS))
        else
            task.wait(0.1)
        end
    end
end)

local function applyWalkSpeed()
    local hum = getHumanoid()
    if hum then hum.WalkSpeed = CONFIG.WalkSpeed end
end

---------------------------------------------------------------------
-- FLY
---------------------------------------------------------------------
local flyConn, flyBV, flyBG

local function stopFly()
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
    local hum = getHumanoid()
    if hum then
        hum.PlatformStand = false
        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
end

local function startFly()
    local root, hum = getRoot(), getHumanoid()
    if not (root and hum) then return false end
    stopFly()

    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = root

    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    flyBG.P = 9e4
    flyBG.CFrame = root.CFrame
    flyBG.Parent = root

    hum.PlatformStand = true

    flyConn = RunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        local dir = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.yAxis end

        flyBV.Velocity = dir.Magnitude > 0 and dir.Unit * CONFIG.Fly.Speed or Vector3.zero
        flyBG.CFrame = cam.CFrame
    end)
    return true
end

---------------------------------------------------------------------
-- TELEPORT
---------------------------------------------------------------------
local function teleportToPlayer(name)
    local target = findPlayer(name)
    if not target then notify("Player not found") return end
    local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    local root = getRoot()
    if not (tRoot and root) then notify("Character not loaded") return end
    root.CFrame = tRoot.CFrame * CFrame.new(0, 0, 3)
end

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if CONFIG.ClickTeleport
        and input.UserInputType == Enum.UserInputType.MouseButton1
        and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
        local root = getRoot()
        if root and mouse.Hit then
            root.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
        end
    end
end)

---------------------------------------------------------------------
-- FLING
---------------------------------------------------------------------
local function flingPlayer(name)
    if flinging then return end
    local target = findPlayer(name)
    if not target then notify("Player not found") return end

    local root = getRoot()
    local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not (root and tRoot) then notify("Character not loaded") return end

    flinging = true
    local origin = root.CFrame
    local power = CONFIG.Fling.Power
    local t0 = os.clock()

    local hbConn = RunService.Heartbeat:Connect(function()
        if not (root.Parent and tRoot.Parent) then return end
        root.CFrame = tRoot.CFrame
        root.AssemblyAngularVelocity = Vector3.new(0, power, 0)
        root.AssemblyLinearVelocity = Vector3.new(power, power, power)
    end)

    local noclipConn = RunService.Stepped:Connect(function()
        local char = player.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end
    end)

    while os.clock() - t0 < CONFIG.Fling.Duration and root.Parent and tRoot.Parent do
        task.wait()
    end

    hbConn:Disconnect()
    noclipConn:Disconnect()
    if root.Parent then
        root.AssemblyAngularVelocity = Vector3.zero
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = origin
    end
    flinging = false
end

---------------------------------------------------------------------
-- RESPAWN HANDLING
---------------------------------------------------------------------
player.CharacterAdded:Connect(function()
    state.Fly = false
    if flyConn then flyConn:Disconnect() flyConn = nil end
    flyBV, flyBG = nil, nil
    task.wait(0.5)
    applyWalkSpeed()
    if _G.__MacroHubRefresh then _G.__MacroHubRefresh() end
end)
applyWalkSpeed()

---------------------------------------------------------------------
-- GUI
---------------------------------------------------------------------
local parent = (gethui and gethui()) or game:GetService("CoreGui")
local old = parent:FindFirstChild("MacroHub")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "MacroHub"
gui.ResetOnSpawn = false
gui.Parent = parent

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(230, 0)
frame.AutomaticSize = Enum.AutomaticSize.Y
frame.Position = UDim2.fromOffset(40, 100)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local pad = Instance.new("UIPadding", frame)
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.PaddingTop = UDim.new(0, 6)
pad.PaddingBottom = UDim.new(0, 10)

local layout = Instance.new("UIListLayout", frame)
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder

local order = 0
local function nextOrder() order += 1 return order end

local function label(text, size, color, font)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 0, size or 24)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = color or Color3.new(1, 1, 1)
    l.Font = font or Enum.Font.GothamBold
    l.TextSize = 14
    l.TextWrapped = true
    l.LayoutOrder = nextOrder()
    l.Parent = frame
    return l
end

local function styleBtn(b)
    b.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.Gotham
    b.TextSize = 14
    b.BorderSizePixel = 0
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
end

local function makeButton(text, callback, width, parentFrame)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(width or 1, 0, 0, 30)
    b.Text = text
    styleBtn(b)
    if not parentFrame then b.LayoutOrder = nextOrder() end
    b.Parent = parentFrame or frame
    b.MouseButton1Click:Connect(callback)
    return b
end

local toggleButtons = {}
local toggleLabels = { Bhop = "Bhop", InfiniteJump = "Inf Jump", AutoClicker = "Auto Click", Fly = "Fly" }

local function refreshToggle(key)
    local b = toggleButtons[key]
    if not b then return end
    local on = state[key]
    b.Text = string.format("%s [%s]: %s", toggleLabels[key], CONFIG.Keybinds[key].Name, on and "ON" or "OFF")
    b.BackgroundColor3 = on and Color3.fromRGB(40, 120, 70) or Color3.fromRGB(45, 45, 55)
end

local function setToggle(key, value)
    if key == "Fly" then
        if value then
            if not startFly() then notify("Can't fly right now") value = false end
        else
            stopFly()
        end
    end
    state[key] = value
    refreshToggle(key)
end

_G.__MacroHubRefresh = function()
    for k in pairs(toggleButtons) do refreshToggle(k) end
end

local function makeToggle(key)
    local b = makeButton("", function() setToggle(key, not state[key]) end)
    toggleButtons[key] = b
    refreshToggle(key)
end

local function makeBox(placeholder, callback)
    local t = Instance.new("TextBox")
    t.Size = UDim2.new(1, 0, 0, 30)
    t.PlaceholderText = placeholder
    t.Text = ""
    t.ClearTextOnFocus = false
    styleBtn(t)
    t.LayoutOrder = nextOrder()
    t.Parent = frame
    if callback then t.FocusLost:Connect(function(enter) callback(t, enter) end) end
    return t
end

label("Macro Hub", 24)

label("Macros", 18, Color3.fromRGB(150, 150, 160), Enum.Font.Gotham)
makeButton("Flick [" .. CONFIG.Keybinds.Flick.Name .. "]", function() task.spawn(flickMacro) end)
makeButton("Wallhop [" .. CONFIG.Keybinds.Wallhop.Name .. "]", function() task.spawn(wallhopMacro) end)
makeToggle("Bhop")
makeToggle("InfiniteJump")
makeToggle("AutoClicker")

label("Movement", 18, Color3.fromRGB(150, 150, 160), Enum.Font.Gotham)
makeToggle("Fly")
makeBox("WalkSpeed (Enter to apply)", function(box, enter)
    local n = tonumber(box.Text)
    if enter and n then
        CONFIG.WalkSpeed = math.clamp(n, 0, 500)
        applyWalkSpeed()
    end
end)

label("Players", 18, Color3.fromRGB(150, 150, 160), Enum.Font.Gotham)
local targetBox = makeBox("Player name (partial ok)")

local row = Instance.new("Frame")
row.Size = UDim2.new(1, 0, 0, 30)
row.BackgroundTransparency = 1
row.LayoutOrder = nextOrder()
row.Parent = frame
local rowLayout = Instance.new("UIListLayout", row)
rowLayout.FillDirection = Enum.FillDirection.Horizontal
rowLayout.Padding = UDim.new(0, 6)

local tpBtn = makeButton("Teleport", function() teleportToPlayer(targetBox.Text) end, 0.5, row)
local flBtn = makeButton("Fling", function() task.spawn(flingPlayer, targetBox.Text) end, 0.5, row)
tpBtn.Size = UDim2.new(0.5, -3, 1, 0)
flBtn.Size = UDim2.new(0.5, -3, 1, 0)

label("Ctrl+Click = teleport to mouse\nHide/show GUI: " .. CONFIG.Keybinds.HideGui.Name,
    34, Color3.fromRGB(150, 150, 160), Enum.Font.Gotham).TextSize = 12

---------------------------------------------------------------------
-- HOTKEYS
---------------------------------------------------------------------
UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    local k, b = input.KeyCode, CONFIG.Keybinds

    if k == b.Flick then
        task.spawn(flickMacro)
    elseif k == b.Wallhop then
        task.spawn(wallhopMacro)
    elseif k == b.Bhop then
        setToggle("Bhop", not state.Bhop)
    elseif k == b.InfiniteJump then
        setToggle("InfiniteJump", not state.InfiniteJump)
    elseif k == b.AutoClicker then
        setToggle("AutoClicker", not state.AutoClicker)
    elseif k == b.Fly then
        setToggle("Fly", not state.Fly)
    elseif k == b.HideGui then
        frame.Visible = not frame.Visible
    end
end)
