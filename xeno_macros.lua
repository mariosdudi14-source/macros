--[[
    Macro Hub for Xeno
    Macros: Flick, Wallhop, Bhop, Infinite Jump, Auto Clicker, WalkSpeed
    Keybinds can be changed in the CONFIG table below.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

---------------------------------------------------------------------
-- CONFIG
---------------------------------------------------------------------
local CONFIG = {
    Keybinds = {
        Flick        = Enum.KeyCode.Q,
        Wallhop      = Enum.KeyCode.Z,
        Bhop         = Enum.KeyCode.X,        -- toggle
        InfiniteJump = Enum.KeyCode.C,        -- toggle
        AutoClicker  = Enum.KeyCode.V,        -- toggle
        HideGui      = Enum.KeyCode.RightShift,
    },

    Flick = {
        Angle = 180,        -- degrees to rotate the camera
        Steps = 1,          -- 1 = instant, higher = smoother over several frames
        ReturnBack = false, -- rotate back after the flick
        ReturnDelay = 0.15,
    },

    Wallhop = {
        Angle = 90,         -- camera turn used to push off the wall
        FirstDelay = 0.12,  -- time between first jump and the turn
        SecondDelay = 0.05, -- time between the turn and the second jump
        TurnBack = true,    -- turn back to the original direction after
    },

    AutoClicker = { CPS = 12 },
    WalkSpeed = 16,
}

---------------------------------------------------------------------
-- STATE
---------------------------------------------------------------------
local state = {
    Bhop = false,
    InfiniteJump = false,
    AutoClicker = false,
    Busy = false,
}

local function getHumanoid()
    local char = player.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function rotateCamera(deg)
    local cam = workspace.CurrentCamera
    local pos = cam.CFrame.Position
    cam.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(deg), 0) * cam.CFrame.Rotation
end

local function jump()
    local hum = getHumanoid()
    if hum then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end

---------------------------------------------------------------------
-- MACROS
---------------------------------------------------------------------
local function flickMacro()
    if state.Busy then return end
    state.Busy = true

    local steps = math.max(1, CONFIG.Flick.Steps)
    local perStep = CONFIG.Flick.Angle / steps
    for _ = 1, steps do
        rotateCamera(perStep)
        if steps > 1 then RunService.RenderStepped:Wait() end
    end

    if CONFIG.Flick.ReturnBack then
        task.wait(CONFIG.Flick.ReturnDelay)
        for _ = 1, steps do
            rotateCamera(-perStep)
            if steps > 1 then RunService.RenderStepped:Wait() end
        end
    end

    state.Busy = false
end

local function wallhopMacro()
    if state.Busy then return end
    state.Busy = true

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

    state.Busy = false
end

-- Bhop: keep jumping while Space is held
RunService.Heartbeat:Connect(function()
    if state.Bhop and UIS:IsKeyDown(Enum.KeyCode.Space) then
        local hum = getHumanoid()
        if hum and hum.FloorMaterial ~= Enum.Material.Air then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

-- Infinite jump
UIS.JumpRequest:Connect(function()
    if state.InfiniteJump then
        jump()
    end
end)

-- Auto clicker (needs executor support for mouse1click)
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

-- WalkSpeed (re-applied on respawn)
local function applyWalkSpeed()
    local hum = getHumanoid()
    if hum then hum.WalkSpeed = CONFIG.WalkSpeed end
end
player.CharacterAdded:Connect(function()
    task.wait(0.5)
    applyWalkSpeed()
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
frame.Size = UDim2.fromOffset(220, 300)
frame.Position = UDim2.fromOffset(40, 120)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Text = "Macro Hub"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = frame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = frame

title.LayoutOrder = 0
local pad = Instance.new("UIPadding", frame)
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.PaddingTop = UDim.new(0, 4)

local function makeButton(text, order, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 30)
    b.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.Gotham
    b.TextSize = 14
    b.Text = text
    b.LayoutOrder = order
    b.BorderSizePixel = 0
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    b.MouseButton1Click:Connect(function() callback(b) end)
    return b
end

local function makeToggle(label, key, order)
    local function refresh(b)
        local on = state[key]
        b.Text = string.format("%s [%s]: %s", label, CONFIG.Keybinds[key].Name, on and "ON" or "OFF")
        b.BackgroundColor3 = on and Color3.fromRGB(40, 120, 70) or Color3.fromRGB(45, 45, 55)
    end
    local btn
    btn = makeButton("", order, function(b)
        state[key] = not state[key]
        refresh(b)
    end)
    refresh(btn)
    return btn, refresh
end

makeButton("Flick [" .. CONFIG.Keybinds.Flick.Name .. "]", 1, function() task.spawn(flickMacro) end)
makeButton("Wallhop [" .. CONFIG.Keybinds.Wallhop.Name .. "]", 2, function() task.spawn(wallhopMacro) end)

local toggles = {}
local _, r1 = makeToggle("Bhop", "Bhop", 3);                 toggles.Bhop = r1
local _, r2 = makeToggle("Inf Jump", "InfiniteJump", 4);     toggles.InfiniteJump = r2
local _, r3 = makeToggle("Auto Click", "AutoClicker", 5);    toggles.AutoClicker = r3

-- Keep a reference to buttons so hotkeys can refresh their look
local buttons = {}
for _, child in ipairs(frame:GetChildren()) do
    if child:IsA("TextButton") then buttons[child.LayoutOrder] = child end
end
local toggleOrder = { Bhop = 3, InfiniteJump = 4, AutoClicker = 5 }

-- WalkSpeed box
local wsBox = Instance.new("TextBox")
wsBox.Size = UDim2.new(1, 0, 0, 30)
wsBox.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
wsBox.TextColor3 = Color3.new(1, 1, 1)
wsBox.PlaceholderText = "WalkSpeed (Enter to apply)"
wsBox.Text = ""
wsBox.Font = Enum.Font.Gotham
wsBox.TextSize = 14
wsBox.LayoutOrder = 6
wsBox.BorderSizePixel = 0
wsBox.Parent = frame
Instance.new("UICorner", wsBox).CornerRadius = UDim.new(0, 6)
wsBox.FocusLost:Connect(function(enter)
    local n = tonumber(wsBox.Text)
    if enter and n then
        CONFIG.WalkSpeed = math.clamp(n, 0, 500)
        applyWalkSpeed()
    end
end)

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, 0, 0, 30)
hint.BackgroundTransparency = 1
hint.TextColor3 = Color3.fromRGB(150, 150, 160)
hint.Font = Enum.Font.Gotham
hint.TextSize = 12
hint.TextWrapped = true
hint.Text = "Hide/show GUI: " .. CONFIG.Keybinds.HideGui.Name
hint.LayoutOrder = 7
hint.Parent = frame

---------------------------------------------------------------------
-- HOTKEYS
---------------------------------------------------------------------
local function setToggle(key, value)
    state[key] = value
    local b = buttons[toggleOrder[key]]
    local labels = { Bhop = "Bhop", InfiniteJump = "Inf Jump", AutoClicker = "Auto Click" }
    if b then
        b.Text = string.format("%s [%s]: %s", labels[key], CONFIG.Keybinds[key].Name, value and "ON" or "OFF")
        b.BackgroundColor3 = value and Color3.fromRGB(40, 120, 70) or Color3.fromRGB(45, 45, 55)
    end
end

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    local k = input.KeyCode
    local b = CONFIG.Keybinds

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
    elseif k == b.HideGui then
        frame.Visible = not frame.Visible
    end
end)
