
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    Players.PlayerAdded:Wait()
    LocalPlayer = Players.LocalPlayer
end

local env = (type(getgenv) == "function" and getgenv()) or _G
if type(env.__IbnDetectedCleanup) == "function" then
    pcall(env.__IbnDetectedCleanup)
end

local function getGuiParent()
    local ok, cg = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok and cg then
        local testOk = pcall(function()
            local probe = Instance.new("Folder")
            probe.Parent = cg
            probe:Destroy()
        end)
        if testOk then
            return cg
        end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local GuiParent = getGuiParent()

local Connections = {}
local function track(conn)
    table.insert(Connections, conn)
    return conn
end

local State = {
    MenuOpen = true,
    ActiveTab = "Rage",

    Aimbot = false,
    AimbotKey = "RMB",
    AimbotPart = "Head",
    AimbotSmooth = 0.25,
    AimbotFOV = 150,
    ShowFOV = true,
    AimbotTeamCheck = false,
    AimbotWallCheck = false,

    Ragebot = false,
    RageFOV = 360,
    RagePriority = "Closest",
    RagePart = "Head",
    RageTeamCheck = false,
    RageWallCheck = false,
    RageAutoFire = true,

    TargetStrafe = false,
    StrafeRadius = 8,
    StrafeSpeed = 8,

    HitboxExpander = false,
    HitboxSize = 8,
    HitboxPart = "HumanoidRootPart",
    HitboxTeamCheck = false,

    Triggerbot = false,
    TriggerDelayMs = 20,
    TriggerTeamCheck = false,

    Bhop = false,
    BhopSpeed = 36,
    BhopBoost = true,

    Spinbot = false,
    SpinSpeed = 900,

    AntiAim = false,
    AntiAimMode = "Jitter",
    AntiAimJitterAngle = 110,
    AntiAimSpeed = 28,

    Boxes = false,
    BoxFill = true,
    BoxNames = true,
    BoxHealth = true,
    Tracers = false,
    EspTeamCheck = false,
    EspMaxDistance = 2000,
    BoxColorIndex = 2,

    PlayerChams = false,
    ChamsThroughWalls = true,
    ChamsColorIndex = 2,
    ChamsOutlineIndex = 1,
    ChamsFillTransparency = 0.45,

    ViewmodelChams = false,
    ViewmodelMaterial = "ForceField",
    ViewmodelColorIndex = 6,
    ViewmodelTransparency = 0.2,

    FOVEnabled = false,
    FOVValue = 95,

    ThirdPerson = false,
    ThirdPersonMaxZoom = 100,

    SkyboxPreset = "Default",
}

local ColorPalette = {
    { Name = "White", Color = Color3.fromRGB(245, 245, 245) },
    { Name = "Crimson", Color = Color3.fromRGB(235, 78, 102) },
    { Name = "Emerald", Color = Color3.fromRGB(111, 196, 145) },
    { Name = "Amber", Color = Color3.fromRGB(235, 175, 85) },
    { Name = "Ice", Color = Color3.fromRGB(110, 190, 255) },
    { Name = "Violet", Color = Color3.fromRGB(185, 130, 255) },
}

local SkyPresets = {
    ["Default"] = nil,
    ["Night Nebula"] = {
        Bk = "rbxassetid://159454299", Dn = "rbxassetid://159454296",
        Ft = "rbxassetid://159454293", Lf = "rbxassetid://159454286",
        Rt = "rbxassetid://159454300", Up = "rbxassetid://159454288",
    },
    ["Purple Galaxy"] = {
        Bk = "rbxassetid://149397692", Dn = "rbxassetid://149397686",
        Ft = "rbxassetid://149397697", Lf = "rbxassetid://149397684",
        Rt = "rbxassetid://149397688", Up = "rbxassetid://149397702",
    },
    ["Crimson Dusk"] = {
        Bk = "rbxassetid://12064107", Dn = "rbxassetid://12064152",
        Ft = "rbxassetid://12064121", Lf = "rbxassetid://12063984",
        Rt = "rbxassetid://12064115", Up = "rbxassetid://12064131",
    },
    ["Void Dark"] = {
        Bk = "rbxassetid://570557514", Dn = "rbxassetid://570557775",
        Ft = "rbxassetid://570557559", Lf = "rbxassetid://570557620",
        Rt = "rbxassetid://570557672", Up = "rbxassetid://570557727",
    },
}

local OriginalFOV = (Workspace.CurrentCamera and Workspace.CurrentCamera.FieldOfView) or 70
local OriginalCamMode = LocalPlayer.CameraMode
local OriginalMinZoom = LocalPlayer.CameraMinZoomDistance
local OriginalMaxZoom = LocalPlayer.CameraMaxZoomDistance
local SavedSky = nil
local CustomSky = nil
local ViewmodelBackups = {}
local HitboxBackups = {}
local ChamsHighlights = {}

do
    local existingSky = Lighting:FindFirstChildOfClass("Sky")
    if existingSky then
        SavedSky = existingSky:Clone()
    end
end

local MenuGui = Instance.new("ScreenGui")
MenuGui.Name = "IbnDetected_MenuGui"
MenuGui.ResetOnSpawn = false
MenuGui.IgnoreGuiInset = true
MenuGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
MenuGui.DisplayOrder = 100
MenuGui.Parent = GuiParent

local OverlayGui = Instance.new("ScreenGui")
OverlayGui.Name = "IbnDetected_OverlayGui"
OverlayGui.ResetOnSpawn = false
OverlayGui.IgnoreGuiInset = true
OverlayGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
OverlayGui.DisplayOrder = 50
OverlayGui.Parent = GuiParent

local FOVCircle = Instance.new("Frame")
FOVCircle.Name = "FOVCircle"
FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
FOVCircle.Size = UDim2.new(0, State.AimbotFOV * 2, 0, State.AimbotFOV * 2)
FOVCircle.BackgroundTransparency = 1
FOVCircle.Visible = false
FOVCircle.Parent = OverlayGui

local FOVCorner = Instance.new("UICorner")
FOVCorner.CornerRadius = UDim.new(1, 0)
FOVCorner.Parent = FOVCircle

local FOVStroke = Instance.new("UIStroke")
FOVStroke.Color = Color3.fromRGB(255, 255, 255)
FOVStroke.Thickness = 1.25
FOVStroke.Transparency = 0.25
FOVStroke.Parent = FOVCircle

local Theme = {
    Bg = Color3.fromRGB(20, 20, 20),
    Surface = Color3.fromRGB(27, 27, 27),
    Card = Color3.fromRGB(35, 35, 35),
    Control = Color3.fromRGB(43, 43, 43),
    Border = Color3.fromRGB(52, 52, 52),
    TextStrong = Color3.fromRGB(232, 228, 224),
    TextPrimary = Color3.fromRGB(196, 192, 188),
    TextMuted = Color3.fromRGB(135, 135, 135),
    Accent = Color3.fromRGB(255, 255, 255),
    AccentText = Color3.fromRGB(20, 20, 20),
    Success = Color3.fromRGB(111, 196, 145),
    Danger = Color3.fromRGB(220, 100, 120),
}

local function tween(obj, props, t)
    local info = TweenInfo.new(t or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local tw = TweenService:Create(obj, info, props)
    tw:Play()
    return tw
end

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 580, 0, 440)
MainFrame.Position = UDim2.new(0.5, -290, 0.5, -220)
MainFrame.BackgroundColor3 = Theme.Bg
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = MenuGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 8)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Theme.Border
MainStroke.Thickness = 1
MainStroke.Parent = MainFrame

local TitleBar = Instance.new("Frame")
TitleBar.Name = "TitleBar"
TitleBar.Size = UDim2.new(1, 0, 0, 40)
TitleBar.BackgroundColor3 = Theme.Surface
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame

local TitleSep = Instance.new("Frame")
TitleSep.Size = UDim2.new(1, 0, 0, 1)
TitleSep.Position = UDim2.new(0, 0, 1, -1)
TitleSep.BackgroundColor3 = Theme.Border
TitleSep.BorderSizePixel = 0
TitleSep.Parent = TitleBar

local TitleText = Instance.new("TextLabel")
TitleText.Size = UDim2.new(0, 220, 1, 0)
TitleText.Position = UDim2.new(0, 14, 0, 0)
TitleText.BackgroundTransparency = 1
TitleText.Font = Enum.Font.GothamBold
TitleText.Text = "IbnDetected"
TitleText.TextColor3 = Theme.TextStrong
TitleText.TextSize = 14
TitleText.TextXAlignment = Enum.TextXAlignment.Left
TitleText.Parent = TitleBar

local HintText = Instance.new("TextLabel")
HintText.Size = UDim2.new(0, 190, 1, 0)
HintText.Position = UDim2.new(1, -240, 0, 0)
HintText.BackgroundTransparency = 1
HintText.Font = Enum.Font.Gotham
HintText.Text = "RightShift: Toggle"
HintText.TextColor3 = Theme.TextMuted
HintText.TextSize = 11
HintText.TextXAlignment = Enum.TextXAlignment.Right
HintText.Parent = TitleBar

local UnloadBtn = Instance.new("TextButton")
UnloadBtn.Size = UDim2.new(0, 24, 0, 24)
UnloadBtn.Position = UDim2.new(1, -34, 0.5, -12)
UnloadBtn.BackgroundColor3 = Theme.Card
UnloadBtn.Font = Enum.Font.GothamBold
UnloadBtn.Text = "X"
UnloadBtn.TextColor3 = Theme.TextMuted
UnloadBtn.TextSize = 11
UnloadBtn.AutoButtonColor = false
UnloadBtn.Parent = TitleBar

local UnloadCorner = Instance.new("UICorner")
UnloadCorner.CornerRadius = UDim.new(0, 5)
UnloadCorner.Parent = UnloadBtn

UnloadBtn.MouseEnter:Connect(function()
    tween(UnloadBtn, { BackgroundColor3 = Theme.Control, TextColor3 = Theme.Danger }, 0.12)
end)
UnloadBtn.MouseLeave:Connect(function()
    tween(UnloadBtn, { BackgroundColor3 = Theme.Card, TextColor3 = Theme.TextMuted }, 0.12)
end)

do
    local dragging = false
    local dragStart = Vector2.zero
    local startPos = UDim2.new()

    track(TitleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = MainFrame.Position
        end
    end))

    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
            MainFrame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end))
end

local TabRail = Instance.new("Frame")
TabRail.Size = UDim2.new(0, 130, 1, -40)
TabRail.Position = UDim2.new(0, 0, 0, 40)
TabRail.BackgroundColor3 = Theme.Surface
TabRail.BorderSizePixel = 0
TabRail.Parent = MainFrame

local RailSep = Instance.new("Frame")
RailSep.Size = UDim2.new(0, 1, 1, 0)
RailSep.Position = UDim2.new(1, -1, 0, 0)
RailSep.BackgroundColor3 = Theme.Border
RailSep.BorderSizePixel = 0
RailSep.Parent = TabRail

local RailLayout = Instance.new("UIListLayout")
RailLayout.Padding = UDim.new(0, 6)
RailLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
RailLayout.Parent = TabRail

local RailPad = Instance.new("UIPadding")
RailPad.PaddingTop = UDim.new(0, 10)
RailPad.PaddingLeft = UDim.new(0, 8)
RailPad.PaddingRight = UDim.new(0, 8)
RailPad.Parent = TabRail

local ContentHost = Instance.new("Frame")
ContentHost.Size = UDim2.new(1, -130, 1, -40)
ContentHost.Position = UDim2.new(0, 130, 0, 40)
ContentHost.BackgroundColor3 = Theme.Bg
ContentHost.BorderSizePixel = 0
ContentHost.Parent = MainFrame

local TabButtons = {}
local TabPages = {}

local function createTabPage(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 32)
    btn.BackgroundColor3 = Theme.Surface
    btn.Font = Enum.Font.GothamSemibold
    btn.Text = name
    btn.TextColor3 = Theme.TextMuted
    btn.TextSize = 12
    btn.AutoButtonColor = false
    btn.Parent = TabRail

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = btn

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 4
    page.ScrollBarImageColor3 = Theme.Border
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = ContentHost

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.Parent = page

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 14)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)
    pad.Parent = page

    TabButtons[name] = btn
    TabPages[name] = page

    btn.MouseButton1Click:Connect(function()
        State.ActiveTab = name
        for tName, tBtn in pairs(TabButtons) do
            local active = (tName == name)
            tween(tBtn, {
                BackgroundColor3 = active and Theme.Control or Theme.Surface,
                TextColor3 = active and Theme.TextStrong or Theme.TextMuted,
            }, 0.14)
            TabPages[tName].Visible = active
        end
    end)

    return page
end

local function addSection(page, title)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 20)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = string.upper(title)
    lbl.TextColor3 = Theme.TextMuted
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = page
end

local function addToggle(page, label, initial, onChanged)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = Theme.Card
    row.BorderSizePixel = 0
    row.Parent = page

    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(0, 6)
    rc.Parent = row

    local rs = Instance.new("UIStroke")
    rs.Color = Theme.Border
    rs.Thickness = 1
    rs.Parent = row

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, -66, 1, 0)
    txt.Position = UDim2.new(0, 12, 0, 0)
    txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.GothamMedium
    txt.Text = label
    txt.TextColor3 = Theme.TextStrong
    txt.TextSize = 12
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Parent = row

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 38, 0, 20)
    pill.Position = UDim2.new(1, -48, 0.5, -10)
    pill.BackgroundColor3 = initial and Theme.Accent or Theme.Control
    pill.BorderSizePixel = 0
    pill.Parent = row

    local pc = Instance.new("UICorner")
    pc.CornerRadius = UDim.new(1, 0)
    pc.Parent = pill

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = initial and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
    knob.BackgroundColor3 = initial and Theme.AccentText or Theme.TextPrimary
    knob.BorderSizePixel = 0
    knob.Parent = pill

    local kc = Instance.new("UICorner")
    kc.CornerRadius = UDim.new(1, 0)
    kc.Parent = knob

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 1, 0)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Parent = row

    local val = initial
    local function setState(newVal)
        val = newVal
        tween(pill, { BackgroundColor3 = val and Theme.Accent or Theme.Control }, 0.14)
        tween(knob, {
            Position = val and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
            BackgroundColor3 = val and Theme.AccentText or Theme.TextPrimary,
        }, 0.14)
        onChanged(val)
    end

    hit.MouseButton1Click:Connect(function()
        setState(not val)
    end)

    return setState
end

local function addSlider(page, label, minVal, maxVal, initial, step, suffix, onChanged)
    local box = Instance.new("Frame")
    box.Size = UDim2.new(1, 0, 0, 48)
    box.BackgroundColor3 = Theme.Card
    box.BorderSizePixel = 0
    box.Parent = page

    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 6)
    bc.Parent = box

    local bs = Instance.new("UIStroke")
    bs.Color = Theme.Border
    bs.Thickness = 1
    bs.Parent = box

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, -90, 0, 22)
    txt.Position = UDim2.new(0, 12, 0, 4)
    txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.GothamMedium
    txt.Text = label
    txt.TextColor3 = Theme.TextPrimary
    txt.TextSize = 12
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Parent = box

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.new(0, 70, 0, 22)
    valLbl.Position = UDim2.new(1, -82, 0, 4)
    valLbl.BackgroundTransparency = 1
    valLbl.Font = Enum.Font.GothamSemibold
    valLbl.Text = tostring(initial) .. (suffix or "")
    valLbl.TextColor3 = Theme.TextStrong
    valLbl.TextSize = 11
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Parent = box

    local trackBar = Instance.new("Frame")
    trackBar.Size = UDim2.new(1, -24, 0, 6)
    trackBar.Position = UDim2.new(0, 12, 0, 32)
    trackBar.BackgroundColor3 = Theme.Control
    trackBar.BorderSizePixel = 0
    trackBar.Parent = box

    local tc = Instance.new("UICorner")
    tc.CornerRadius = UDim.new(1, 0)
    tc.Parent = trackBar

    local initAlpha = math.clamp((initial - minVal) / (maxVal - minVal), 0, 1)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(initAlpha, 0, 1, 0)
    fill.BackgroundColor3 = Theme.Accent
    fill.BorderSizePixel = 0
    fill.Parent = trackBar

    local fc = Instance.new("UICorner")
    fc.CornerRadius = UDim.new(1, 0)
    fc.Parent = fill

    local dragging = false
    local function updateFromX(x)
        local absPos = trackBar.AbsolutePosition.X
        local absSize = math.max(trackBar.AbsoluteSize.X, 1)
        local alpha = math.clamp((x - absPos) / absSize, 0, 1)
        local raw = minVal + (maxVal - minVal) * alpha
        local stepped = math.floor(raw / step + 0.5) * step
        stepped = math.clamp(stepped, minVal, maxVal)
        if step >= 1 then
            stepped = math.floor(stepped + 0.5)
        else
            stepped = math.floor(stepped * 100 + 0.5) / 100
        end
        local snappedAlpha = (stepped - minVal) / (maxVal - minVal)
        fill.Size = UDim2.new(snappedAlpha, 0, 1, 0)
        valLbl.Text = tostring(stepped) .. (suffix or "")
        onChanged(stepped)
    end

    track(trackBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            updateFromX(input.Position.X)
        end
    end))

    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            updateFromX(input.Position.X)
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end))
end

local function addSelector(page, label, options, initialIndex, onChanged)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = Theme.Card
    row.BorderSizePixel = 0
    row.Parent = page

    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(0, 6)
    rc.Parent = row

    local rs = Instance.new("UIStroke")
    rs.Color = Theme.Border
    rs.Thickness = 1
    rs.Parent = row

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(0.55, 0, 1, 0)
    txt.Position = UDim2.new(0, 12, 0, 0)
    txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.GothamMedium
    txt.Text = label
    txt.TextColor3 = Theme.TextPrimary
    txt.TextSize = 12
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 150, 0, 24)
    btn.Position = UDim2.new(1, -160, 0.5, -12)
    btn.BackgroundColor3 = Theme.Control
    btn.Font = Enum.Font.GothamSemibold
    btn.Text = options[initialIndex]
    btn.TextColor3 = Theme.TextStrong
    btn.TextSize = 11
    btn.AutoButtonColor = false
    btn.Parent = row

    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 5)
    bc.Parent = btn

    local idx = initialIndex
    btn.MouseButton1Click:Connect(function()
        idx = (idx % #options) + 1
        btn.Text = options[idx]
        onChanged(options[idx], idx)
    end)
end

local function restoreHitboxes()
    for part, orig in pairs(HitboxBackups) do
        if part and part.Parent then
            pcall(function()
                part.Size = orig.Size
                part.Transparency = orig.Transparency
                part.CanCollide = orig.CanCollide
                part.Material = orig.Material
            end)
        end
    end
    table.clear(HitboxBackups)
end

local function clearPlayerChams()
    for plr, hl in pairs(ChamsHighlights) do
        if hl then
            pcall(function()
                hl:Destroy()
            end)
        end
        ChamsHighlights[plr] = nil
    end
end

local function restoreViewmodelChams()
    for part, orig in pairs(ViewmodelBackups) do
        if part and part.Parent then
            pcall(function()
                part.Material = orig.Material
                part.Color = orig.Color
                part.Transparency = orig.Transparency
            end)
        end
    end
    table.clear(ViewmodelBackups)
end

local function restoreAutoRotate()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.AutoRotate = true
    end
end

local function applySkybox(presetName)
    if CustomSky then
        CustomSky:Destroy()
        CustomSky = nil
    end

    local currentSky = Lighting:FindFirstChildOfClass("Sky")
    if presetName == "Default" then
        if currentSky then
            currentSky:Destroy()
        end
        if SavedSky then
            SavedSky:Clone().Parent = Lighting
        end
        return
    end

    local data = SkyPresets[presetName]
    if not data then
        return
    end

    if currentSky then
        currentSky:Destroy()
    end

    local sky = Instance.new("Sky")
    sky.Name = "IbnDetectedSky"
    sky.SkyboxBk = data.Bk
    sky.SkyboxDn = data.Dn
    sky.SkyboxFt = data.Ft
    sky.SkyboxLf = data.Lf
    sky.SkyboxRt = data.Rt
    sky.SkyboxUp = data.Up
    sky.Parent = Lighting
    CustomSky = sky
end

local RagePage = createTabPage("Rage")
local LegitPage = createTabPage("Legit")
local EspPage = createTabPage("ESP & Chams")
local MovementPage = createTabPage("Movement")
local WorldPage = createTabPage("World")

addSection(RagePage, "Ragebot")
addToggle(RagePage, "Enable Ragebot", State.Ragebot, function(v) State.Ragebot = v end)
addSlider(RagePage, "Rage FOV", 30, 360, State.RageFOV, 10, "°", function(v) State.RageFOV = v end)
addSelector(RagePage, "Target Part", { "Head", "HumanoidRootPart", "UpperTorso" }, 1, function(v) State.RagePart = v end)
addSelector(RagePage, "Rage Priority", { "Closest", "FOV", "Health" }, 1, function(v) State.RagePriority = v end)
addToggle(RagePage, "Rage Auto-Fire", State.RageAutoFire, function(v) State.RageAutoFire = v end)
addToggle(RagePage, "Rage Team Check", State.RageTeamCheck, function(v) State.RageTeamCheck = v end)
addToggle(RagePage, "Rage Wall Check", State.RageWallCheck, function(v) State.RageWallCheck = v end)

addSection(RagePage, "Hitbox Expander")
addToggle(RagePage, "Enable Hitbox Expander", State.HitboxExpander, function(v)
    State.HitboxExpander = v
    if not v then
        restoreHitboxes()
    end
end)
addSelector(RagePage, "Hitbox Part", { "HumanoidRootPart", "Head" }, 1, function(v)
    restoreHitboxes()
    State.HitboxPart = v
end)
addSlider(RagePage, "Hitbox Size", 2, 22, State.HitboxSize, 1, "st", function(v) State.HitboxSize = v end)
addToggle(RagePage, "Hitbox Team Check", State.HitboxTeamCheck, function(v)
    restoreHitboxes()
    State.HitboxTeamCheck = v
end)

addSection(RagePage, "Target Strafe")
addToggle(RagePage, "Enable Target Strafe", State.TargetStrafe, function(v) State.TargetStrafe = v end)
addSlider(RagePage, "Strafe Radius", 3, 25, State.StrafeRadius, 1, "st", function(v) State.StrafeRadius = v end)
addSlider(RagePage, "Strafe Speed", 2, 24, State.StrafeSpeed, 1, "rad", function(v) State.StrafeSpeed = v end)

addSection(RagePage, "Spinbot & Anti-Aim")
addToggle(RagePage, "Enable Spinbot", State.Spinbot, function(v)
    State.Spinbot = v
    if not v and not State.AntiAim then
        restoreAutoRotate()
    end
end)
addSlider(RagePage, "Spin Speed", 90, 2520, State.SpinSpeed, 45, "°/s", function(v) State.SpinSpeed = v end)
addToggle(RagePage, "Enable Anti-Aim", State.AntiAim, function(v)
    State.AntiAim = v
    if not v and not State.Spinbot then
        restoreAutoRotate()
    end
end)
addSelector(RagePage, "Anti-Aim Yaw", { "Jitter", "Spin", "Backward", "Random" }, 1, function(v) State.AntiAimMode = v end)
addSlider(RagePage, "Jitter Angle", 15, 180, State.AntiAimJitterAngle, 5, "°", function(v) State.AntiAimJitterAngle = v end)
addSlider(RagePage, "Jitter Rate", 4, 60, State.AntiAimSpeed, 2, "Hz", function(v) State.AntiAimSpeed = v end)

addSection(LegitPage, "Aimbot")
addToggle(LegitPage, "Enable Aimbot", State.Aimbot, function(v) State.Aimbot = v end)
addSelector(LegitPage, "Aim Key", { "RMB", "LeftAlt", "E", "Q", "Always" }, 1, function(v) State.AimbotKey = v end)
addSelector(LegitPage, "Target Part", { "Head", "HumanoidRootPart", "UpperTorso" }, 1, function(v) State.AimbotPart = v end)
addSlider(LegitPage, "Smoothness", 0.05, 1.0, State.AimbotSmooth, 0.05, "", function(v) State.AimbotSmooth = v end)
addSlider(LegitPage, "FOV Radius", 30, 500, State.AimbotFOV, 5, "px", function(v) State.AimbotFOV = v end)
addToggle(LegitPage, "Show FOV Circle", State.ShowFOV, function(v) State.ShowFOV = v end)
addToggle(LegitPage, "Aimbot Team Check", State.AimbotTeamCheck, function(v) State.AimbotTeamCheck = v end)
addToggle(LegitPage, "Aimbot Wall Check", State.AimbotWallCheck, function(v) State.AimbotWallCheck = v end)

addSection(LegitPage, "Triggerbot")
addToggle(LegitPage, "Enable Triggerbot", State.Triggerbot, function(v) State.Triggerbot = v end)
addSlider(LegitPage, "Trigger Delay", 0, 300, State.TriggerDelayMs, 10, "ms", function(v) State.TriggerDelayMs = v end)
addToggle(LegitPage, "Trigger Team Check", State.TriggerTeamCheck, function(v) State.TriggerTeamCheck = v end)

addSection(EspPage, "Boxes & Tracers ESP")
addToggle(EspPage, "Enable Boxes ESP", State.Boxes, function(v) State.Boxes = v end)
addToggle(EspPage, "Box Fill Tint", State.BoxFill, function(v) State.BoxFill = v end)
addToggle(EspPage, "Show Names & Distance", State.BoxNames, function(v) State.BoxNames = v end)
addToggle(EspPage, "Show Health Bar", State.BoxHealth, function(v) State.BoxHealth = v end)
addToggle(EspPage, "Enable Tracers", State.Tracers, function(v) State.Tracers = v end)
addToggle(EspPage, "ESP Team Check", State.EspTeamCheck, function(v) State.EspTeamCheck = v end)
addSlider(EspPage, "Max Distance", 100, 3000, State.EspMaxDistance, 50, "m", function(v) State.EspMaxDistance = v end)
addSelector(EspPage, "Box & Tracer Color", { "White", "Crimson", "Emerald", "Amber", "Ice", "Violet" }, 2, function(_, idx)
    State.BoxColorIndex = idx
end)

addSection(EspPage, "Player Chams (Wallhack)")
addToggle(EspPage, "Enable Player Chams", State.PlayerChams, function(v)
    State.PlayerChams = v
    if not v then
        clearPlayerChams()
    end
end)
addToggle(EspPage, "Chams Through Walls", State.ChamsThroughWalls, function(v) State.ChamsThroughWalls = v end)
addSelector(EspPage, "Chams Fill Color", { "White", "Crimson", "Emerald", "Amber", "Ice", "Violet" }, 2, function(_, idx)
    State.ChamsColorIndex = idx
end)
addSelector(EspPage, "Chams Outline Color", { "White", "Crimson", "Emerald", "Amber", "Ice", "Violet" }, 1, function(_, idx)
    State.ChamsOutlineIndex = idx
end)
addSlider(EspPage, "Chams Fill Transparency", 0, 0.9, State.ChamsFillTransparency, 0.05, "", function(v)
    State.ChamsFillTransparency = v
end)

addSection(EspPage, "Viewmodel Chams")
addToggle(EspPage, "Enable Viewmodel Chams", State.ViewmodelChams, function(v)
    State.ViewmodelChams = v
    if not v then
        restoreViewmodelChams()
    end
end)
addSelector(EspPage, "Viewmodel Material", { "ForceField", "Neon", "Glass", "SmoothPlastic" }, 1, function(v)
    State.ViewmodelMaterial = v
end)
addSelector(EspPage, "Viewmodel Color", { "White", "Crimson", "Emerald", "Amber", "Ice", "Violet" }, 6, function(_, idx)
    State.ViewmodelColorIndex = idx
end)
addSlider(EspPage, "Viewmodel Transparency", 0, 0.9, State.ViewmodelTransparency, 0.05, "", function(v)
    State.ViewmodelTransparency = v
end)

addSection(MovementPage, "Bunny Hop (Hold Space)")
addToggle(MovementPage, "Enable Bhop", State.Bhop, function(v) State.Bhop = v end)
addToggle(MovementPage, "Bhop Speed Boost", State.BhopBoost, function(v) State.BhopBoost = v end)
addSlider(MovementPage, "Bhop Speed", 16, 120, State.BhopSpeed, 2, "st/s", function(v) State.BhopSpeed = v end)

addSection(WorldPage, "Camera & FOV")
addToggle(WorldPage, "Enable FOV Changer", State.FOVEnabled, function(v)
    State.FOVEnabled = v
    if not v and Workspace.CurrentCamera then
        Workspace.CurrentCamera.FieldOfView = OriginalFOV
    end
end)
addSlider(WorldPage, "Field of View", 40, 120, State.FOVValue, 1, "°", function(v)
    State.FOVValue = v
end)

addSection(WorldPage, "Third Person Unlocker")
addToggle(WorldPage, "Unlock Third Person", State.ThirdPerson, function(v)
    State.ThirdPerson = v
    if not v then
        pcall(function()
            LocalPlayer.CameraMode = OriginalCamMode
            LocalPlayer.CameraMinZoomDistance = OriginalMinZoom
            LocalPlayer.CameraMaxZoomDistance = OriginalMaxZoom
        end)
    end
end)
addSlider(WorldPage, "Max Zoom Distance", 16, 300, State.ThirdPersonMaxZoom, 4, "st", function(v)
    State.ThirdPersonMaxZoom = v
end)

addSection(WorldPage, "Skybox Changer")
addSelector(WorldPage, "Skybox Preset", { "Default", "Night Nebula", "Purple Galaxy", "Crimson Dusk", "Void Dark" }, 1, function(v)
    State.SkyboxPreset = v
    applySkybox(v)
end)

TabButtons["Rage"].BackgroundColor3 = Theme.Control
TabButtons["Rage"].TextColor3 = Theme.TextStrong
TabPages["Rage"].Visible = true

local function isEnemy(player)
    if player == LocalPlayer then
        return false
    end
    if LocalPlayer.Team and player.Team and LocalPlayer.Team == player.Team then
        return false
    end
    return true
end

local function isAlive(character)
    if not character then
        return false, nil
    end
    local hum = character:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then
        return false, nil
    end
    return true, hum
end

local function getCharacterRoot(char)
    if not char then
        return nil
    end
    return char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("Torso")
        or char:FindFirstChild("UpperTorso")
        or char.PrimaryPart
        or char:FindFirstChild("Head")
end

local function isVisible(origin, targetPart, targetChar)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignore = {}
    if LocalPlayer.Character then
        table.insert(ignore, LocalPlayer.Character)
    end
    if Workspace.CurrentCamera then
        table.insert(ignore, Workspace.CurrentCamera)
    end
    params.FilterDescendantsInstances = ignore

    local dir = targetPart.Position - origin
    local result = Workspace:Raycast(origin, dir, params)
    if not result then
        return true
    end
    return result.Instance and result.Instance:IsDescendantOf(targetChar)
end

local function getAimOrigin2D(cam)
    if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition then
        return Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
    end
    return UserInputService:GetMouseLocation()
end

local function isAimKeyDown()
    if State.AimbotKey == "Always" then
        return true
    elseif State.AimbotKey == "RMB" then
        return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    elseif State.AimbotKey == "LeftAlt" then
        return UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)
    elseif State.AimbotKey == "E" then
        return UserInputService:IsKeyDown(Enum.KeyCode.E)
    elseif State.AimbotKey == "Q" then
        return UserInputService:IsKeyDown(Enum.KeyCode.Q)
    end
    return false
end

local function firePrimaryClick()
    if type(mouse1click) == "function" then
        pcall(mouse1click)
        return
    end
    pcall(function()
        local vim = game:GetService("VirtualInputManager")
        local cam = Workspace.CurrentCamera
        local x = cam and (cam.ViewportSize.X * 0.5) or 0
        local y = cam and (cam.ViewportSize.Y * 0.5) or 0
        vim:SendMouseButtonEvent(x, y, 0, true, game, 0)
        task.defer(function()
            pcall(function()
                vim:SendMouseButtonEvent(x, y, 0, false, game, 0)
            end)
        end)
    end)
end

local EspEntries = {}

local function createEspEntry(player)
    local container = Instance.new("Frame")
    container.BackgroundTransparency = 1
    container.Visible = false
    container.Parent = OverlayGui

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(1, 0, 1, 0)
    fill.BackgroundTransparency = 0.85
    fill.BorderSizePixel = 0
    fill.ZIndex = 1
    fill.Parent = container

    local function makeEdge()
        local edge = Instance.new("Frame")
        edge.BorderSizePixel = 0
        edge.ZIndex = 2
        edge.Parent = container
        return edge
    end

    local topEdge = makeEdge()
    topEdge.Size = UDim2.new(1, 0, 0, 1)
    topEdge.Position = UDim2.new(0, 0, 0, 0)

    local botEdge = makeEdge()
    botEdge.Size = UDim2.new(1, 0, 0, 1)
    botEdge.Position = UDim2.new(0, 0, 1, -1)

    local leftEdge = makeEdge()
    leftEdge.Size = UDim2.new(0, 1, 1, 0)
    leftEdge.Position = UDim2.new(0, 0, 0, 0)

    local rightEdge = makeEdge()
    rightEdge.Size = UDim2.new(0, 1, 1, 0)
    rightEdge.Position = UDim2.new(1, -1, 0, 0)

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(0, 200, 0, 16)
    nameLbl.Position = UDim2.new(0.5, -100, 0, -17)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Font = Enum.Font.GothamSemibold
    nameLbl.TextSize = 11
    nameLbl.TextColor3 = Theme.TextStrong
    nameLbl.TextStrokeTransparency = 0.3
    nameLbl.Text = player.Name
    nameLbl.ZIndex = 3
    nameLbl.Parent = container

    local hpBg = Instance.new("Frame")
    hpBg.Size = UDim2.new(0, 3, 1, 0)
    hpBg.Position = UDim2.new(0, -6, 0, 0)
    hpBg.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    hpBg.BorderSizePixel = 0
    hpBg.ZIndex = 2
    hpBg.Parent = container

    local hpFill = Instance.new("Frame")
    hpFill.AnchorPoint = Vector2.new(0, 1)
    hpFill.Position = UDim2.new(0, 0, 1, 0)
    hpFill.Size = UDim2.new(1, 0, 1, 0)
    hpFill.BackgroundColor3 = Theme.Success
    hpFill.BorderSizePixel = 0
    hpFill.ZIndex = 3
    hpFill.Parent = hpBg

    local tracer = Instance.new("Frame")
    tracer.AnchorPoint = Vector2.new(0.5, 0.5)
    tracer.BorderSizePixel = 0
    tracer.Visible = false
    tracer.ZIndex = 1
    tracer.Parent = OverlayGui

    EspEntries[player] = {
        Container = container,
        Fill = fill,
        Edges = { topEdge, botEdge, leftEdge, rightEdge },
        NameLabel = nameLbl,
        HpBg = hpBg,
        HpFill = hpFill,
        Tracer = tracer,
    }
end

local function removeEspEntry(player)
    local entry = EspEntries[player]
    if entry then
        entry.Container:Destroy()
        entry.Tracer:Destroy()
        EspEntries[player] = nil
    end
    if ChamsHighlights[player] then
        pcall(function()
            ChamsHighlights[player]:Destroy()
        end)
        ChamsHighlights[player] = nil
    end
end

for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= LocalPlayer then
        createEspEntry(plr)
    end
end

track(Players.PlayerAdded:Connect(function(plr)
    if plr ~= LocalPlayer then
        createEspEntry(plr)
    end
end))

track(Players.PlayerRemoving:Connect(function(plr)
    removeEspEntry(plr)
end))

local function findAimbotTarget(cam)
    local center = getAimOrigin2D(cam)
    local bestPart = nil
    local bestDist = State.AimbotFOV

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and (not State.AimbotTeamCheck or isEnemy(plr)) then
            local char = plr.Character
            local alive = isAlive(char)
            if alive then
                local part = char:FindFirstChild(State.AimbotPart) or getCharacterRoot(char)
                if part and part:IsA("BasePart") then
                    local screenPos, onScreen = cam:WorldToViewportPoint(part.Position)
                    if onScreen and screenPos.Z > 0 then
                        local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                        if dist2D <= bestDist then
                            if not State.AimbotWallCheck or isVisible(cam.CFrame.Position, part, char) then
                                bestDist = dist2D
                                bestPart = part
                            end
                        end
                    end
                end
            end
        end
    end

    return bestPart
end

local function findRageTarget(cam)
    local center = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
    local camPos = cam.CFrame.Position
    local camLook = cam.CFrame.LookVector
    local bestPart = nil
    local bestChar = nil
    local bestScore = math.huge

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and (not State.RageTeamCheck or isEnemy(plr)) then
            local char = plr.Character
            local alive, hum = isAlive(char)
            if alive and hum then
                local part = char:FindFirstChild(State.RagePart) or getCharacterRoot(char)
                if part and part:IsA("BasePart") then
                    local toTarget = (part.Position - camPos).Unit
                    local angleDeg = math.deg(math.acos(math.clamp(camLook:Dot(toTarget), -1, 1)))
                    if angleDeg <= (State.RageFOV * 0.5) then
                        if not State.RageWallCheck or isVisible(camPos, part, char) then
                            local score
                            if State.RagePriority == "Health" then
                                score = hum.Health
                            elseif State.RagePriority == "FOV" then
                                local sp = cam:WorldToViewportPoint(part.Position)
                                score = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            else
                                score = (part.Position - camPos).Magnitude
                            end

                            if score < bestScore then
                                bestScore = score
                                bestPart = part
                                bestChar = char
                            end
                        end
                    end
                end
            end
        end
    end

    return bestPart, bestChar
end

local LastTriggerTick = 0
local SpinAngle = 0
local StrafeAngle = 0
local JitterFlip = false
local LastJitterTick = 0

track(RunService.RenderStepped:Connect(function(dt)
    local cam = Workspace.CurrentCamera
    if not cam then
        return
    end

    FOVCircle.Visible = (State.Aimbot and State.ShowFOV)
    FOVCircle.Size = UDim2.new(0, State.AimbotFOV * 2, 0, State.AimbotFOV * 2)
    local aimCenter = getAimOrigin2D(cam)
    FOVCircle.Position = UDim2.fromOffset(aimCenter.X, aimCenter.Y)

    if State.FOVEnabled then
        cam.FieldOfView = State.FOVValue
    end

    if State.ThirdPerson then
        pcall(function()
            LocalPlayer.CameraMode = Enum.CameraMode.Classic
            LocalPlayer.CameraMinZoomDistance = 0.5
            LocalPlayer.CameraMaxZoomDistance = State.ThirdPersonMaxZoom
        end)
    end

    if State.ViewmodelChams then
        local chamColor = ColorPalette[State.ViewmodelColorIndex].Color
        local mat = Enum.Material[State.ViewmodelMaterial] or Enum.Material.ForceField
        local function applyPartChams(obj)
            if obj:IsA("BasePart") then
                if not ViewmodelBackups[obj] and obj.Transparency < 0.99 then
                    ViewmodelBackups[obj] = {
                        Material = obj.Material,
                        Color = obj.Color,
                        Transparency = obj.Transparency,
                    }
                end
                if ViewmodelBackups[obj] then
                    obj.Material = mat
                    obj.Color = chamColor
                    obj.Transparency = State.ViewmodelTransparency
                end
            end
        end

        for _, obj in ipairs(cam:GetDescendants()) do
            applyPartChams(obj)
        end

        local localChar = LocalPlayer.Character
        if localChar then
            for _, child in ipairs(localChar:GetChildren()) do
                if child:IsA("Tool") then
                    for _, desc in ipairs(child:GetDescendants()) do
                        applyPartChams(desc)
                    end
                elseif child:IsA("BasePart") and string.find(child.Name, "Arm") then
                    applyPartChams(child)
                end
            end
        end
    end

    if State.HitboxExpander then
        local sz = Vector3.new(State.HitboxSize, State.HitboxSize, State.HitboxSize)
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and (not State.HitboxTeamCheck or isEnemy(plr)) then
                local char = plr.Character
                local alive = isAlive(char)
                if alive then
                    local part = char:FindFirstChild(State.HitboxPart) or getCharacterRoot(char)
                    if part and part:IsA("BasePart") then
                        if not HitboxBackups[part] then
                            HitboxBackups[part] = {
                                Size = part.Size,
                                Transparency = part.Transparency,
                                CanCollide = part.CanCollide,
                                Material = part.Material,
                            }
                        end
                        part.Size = sz
                        part.Transparency = 0.65
                        part.CanCollide = false
                        part.Material = Enum.Material.Neon
                    end
                end
            end
        end
    end

    local espColor = ColorPalette[State.BoxColorIndex].Color
    local chamsFillColor = ColorPalette[State.ChamsColorIndex].Color
    local chamsOutlineColor = ColorPalette[State.ChamsOutlineIndex].Color
    local camPos = cam.CFrame.Position
    local viewport = cam.ViewportSize
    local tracerOrigin = Vector2.new(viewport.X * 0.5, viewport.Y)

    for plr, entry in pairs(EspEntries) do
        local char = (plr.Parent == Players) and plr.Character or nil
        local alive, hum = isAlive(char)
        local root = alive and getCharacterRoot(char) or nil
        local allowed = (not State.EspTeamCheck) or isEnemy(plr)

        if State.PlayerChams and alive and char and allowed then
            local hl = ChamsHighlights[plr]
            if not hl or hl.Parent ~= char then
                if hl then
                    pcall(function() hl:Destroy() end)
                end
                hl = Instance.new("Highlight")
                hl.Name = "IbnDetectedChams"
                hl.Adornee = char
                hl.Parent = char
                ChamsHighlights[plr] = hl
            end
            hl.Enabled = true
            hl.DepthMode = State.ChamsThroughWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
            hl.FillColor = chamsFillColor
            hl.OutlineColor = chamsOutlineColor
            hl.FillTransparency = State.ChamsFillTransparency
            hl.OutlineTransparency = 0.1
        elseif ChamsHighlights[plr] then
            pcall(function() ChamsHighlights[plr]:Destroy() end)
            ChamsHighlights[plr] = nil
        end

        local showBox = false
        local showTracer = false

        if (State.Boxes or State.Tracers) and alive and hum and root and allowed then
            local dist = (root.Position - camPos).Magnitude
            if dist <= State.EspMaxDistance then
                local head = char:FindFirstChild("Head")
                local topWorld = (head and head:IsA("BasePart"))
                    and (head.Position + Vector3.new(0, 0.9, 0))
                    or (root.Position + Vector3.new(0, 2.8, 0))
                local botWorld = root.Position - Vector3.new(0, 3.0, 0)

                local topPos = cam:WorldToViewportPoint(topWorld)
                local botPos = cam:WorldToViewportPoint(botWorld)
                local rootPos = cam:WorldToViewportPoint(root.Position)

                if topPos.Z > 0 and botPos.Z > 0 then
                    local height = math.max(math.abs(botPos.Y - topPos.Y), 14)
                    local width = math.max(height * 0.58, 10)
                    local leftX = rootPos.X - width * 0.5
                    local topY = math.min(topPos.Y, botPos.Y)

                    if State.Boxes then
                        entry.Container.Position = UDim2.fromOffset(leftX, topY)
                        entry.Container.Size = UDim2.fromOffset(width, height)
                        entry.Fill.Visible = State.BoxFill
                        entry.Fill.BackgroundColor3 = espColor
                        for _, edge in ipairs(entry.Edges) do
                            edge.BackgroundColor3 = espColor
                        end

                        entry.NameLabel.Visible = State.BoxNames
                        entry.NameLabel.Text = string.format("%s [%.0fm]", plr.Name, dist)

                        entry.HpBg.Visible = State.BoxHealth
                        local hpFrac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                        entry.HpFill.Size = UDim2.new(1, 0, hpFrac, 0)
                        entry.HpFill.BackgroundColor3 = Color3.fromRGB(220 * (1 - hpFrac), 210 * hpFrac, 80)

                        showBox = true
                    end

                    if State.Tracers then
                        local target2D = Vector2.new(rootPos.X, math.max(topPos.Y, botPos.Y))
                        local delta = target2D - tracerOrigin
                        local len = delta.Magnitude
                        local mid = (tracerOrigin + target2D) * 0.5
                        entry.Tracer.Position = UDim2.fromOffset(mid.X, mid.Y)
                        entry.Tracer.Size = UDim2.fromOffset(len, 1.5)
                        entry.Tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
                        entry.Tracer.BackgroundColor3 = espColor
                        showTracer = true
                    end
                end
            end
        end

        entry.Container.Visible = showBox
        entry.Tracer.Visible = showTracer
    end

    local rageTarget, rageChar = nil, nil
    if State.Ragebot then
        rageTarget, rageChar = findRageTarget(cam)
        if rageTarget then
            cam.CFrame = CFrame.lookAt(cam.CFrame.Position, rageTarget.Position)
            if State.RageAutoFire and (os.clock() - LastTriggerTick) >= 0.04 then
                LastTriggerTick = os.clock()
                firePrimaryClick()
            end
        end
    elseif State.Aimbot and isAimKeyDown() then
        local target = findAimbotTarget(cam)
        if target then
            local goal = CFrame.lookAt(cam.CFrame.Position, target.Position)
            cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(State.AimbotSmooth, 0.05, 1))
        end
    end

    if State.TargetStrafe then
        local localChar = LocalPlayer.Character
        local localRoot = getCharacterRoot(localChar)
        local targetRoot = (rageChar and getCharacterRoot(rageChar)) or nil
        if not targetRoot then
            local _, fallbackChar = findRageTarget(cam)
            targetRoot = fallbackChar and getCharacterRoot(fallbackChar)
        end
        if localRoot and targetRoot then
            StrafeAngle = (StrafeAngle + State.StrafeSpeed * dt) % (math.pi * 2)
            local offset = Vector3.new(math.cos(StrafeAngle) * State.StrafeRadius, 0, math.sin(StrafeAngle) * State.StrafeRadius)
            local dest = targetRoot.Position + offset
            localRoot.CFrame = CFrame.lookAt(Vector3.new(dest.X, localRoot.Position.Y, dest.Z), Vector3.new(targetRoot.Position.X, localRoot.Position.Y, targetRoot.Position.Z))
        end
    end

    if State.Triggerbot and (os.clock() - LastTriggerTick) * 1000 >= State.TriggerDelayMs then
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ignore = { cam }
        if LocalPlayer.Character then
            table.insert(ignore, LocalPlayer.Character)
        end
        params.FilterDescendantsInstances = ignore

        local hit = Workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 1000, params)
        if hit and hit.Instance then
            local model = hit.Instance:FindFirstAncestorOfClass("Model")
            local hitPlr = model and Players:GetPlayerFromCharacter(model)
            if hitPlr and (not State.TriggerTeamCheck or isEnemy(hitPlr)) then
                local alive = isAlive(model)
                if alive then
                    LastTriggerTick = os.clock()
                    firePrimaryClick()
                end
            end
        end
    end

    if State.Bhop and UserInputService:IsKeyDown(Enum.KeyCode.Space) then
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = getCharacterRoot(char)
        if hum and root and hum.Health > 0 then
            if hum.FloorMaterial ~= Enum.Material.Air then
                hum.Jump = true
            end
            if State.BhopBoost then
                local moveDir = hum.MoveDirection
                if moveDir.Magnitude > 0.05 then
                    local vel = root.AssemblyLinearVelocity
                    local horiz = moveDir.Unit * State.BhopSpeed
                    root.AssemblyLinearVelocity = Vector3.new(horiz.X, vel.Y, horiz.Z)
                end
            end
        end
    end

    if State.Spinbot or State.AntiAim then
        local char = LocalPlayer.Character
        local hrp = getCharacterRoot(char)
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hrp and hum and hum.Health > 0 then
            hum.AutoRotate = false
            local pos = hrp.Position
            if State.Spinbot then
                SpinAngle = (SpinAngle + State.SpinSpeed * dt) % 360
                hrp.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(SpinAngle), 0)
            elseif State.AntiAim then
                local _, baseYaw = cam.CFrame:ToEulerAnglesYXZ()
                local yawOffset = 0
                if State.AntiAimMode == "Backward" then
                    yawOffset = math.pi
                elseif State.AntiAimMode == "Spin" then
                    SpinAngle = (SpinAngle + 720 * dt) % 360
                    yawOffset = math.rad(SpinAngle)
                elseif State.AntiAimMode == "Random" then
                    yawOffset = math.rad(math.random(-180, 180))
                else
                    local interval = 1 / math.max(State.AntiAimSpeed, 1)
                    if (os.clock() - LastJitterTick) >= interval then
                        LastJitterTick = os.clock()
                        JitterFlip = not JitterFlip
                    end
                    local ang = math.rad(State.AntiAimJitterAngle)
                    yawOffset = math.pi + (JitterFlip and ang or -ang)
                end
                hrp.CFrame = CFrame.new(pos) * CFrame.Angles(0, baseYaw + yawOffset, 0)
            end
        end
    end
end))

track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then
        return
    end
    if input.KeyCode == Enum.KeyCode.RightShift or input.KeyCode == Enum.KeyCode.Insert then
        State.MenuOpen = not State.MenuOpen
        MainFrame.Visible = State.MenuOpen
    end
end))

local function cleanup()
    for _, conn in ipairs(Connections) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    table.clear(Connections)

    restoreHitboxes()
    clearPlayerChams()
    restoreViewmodelChams()
    restoreAutoRotate()
    applySkybox("Default")

    if Workspace.CurrentCamera then
        pcall(function()
            Workspace.CurrentCamera.FieldOfView = OriginalFOV
        end)
    end

    pcall(function()
        LocalPlayer.CameraMode = OriginalCamMode
        LocalPlayer.CameraMinZoomDistance = OriginalMinZoom
        LocalPlayer.CameraMaxZoomDistance = OriginalMaxZoom
    end)

    if MenuGui then
        MenuGui:Destroy()
    end
    if OverlayGui then
        OverlayGui:Destroy()
    end
end

env.__IbnDetectedCleanup = cleanup
UnloadBtn.MouseButton1Click:Connect(cleanup)
