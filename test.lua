--==================================================================
-- SQL Panel — Édition Combat (Sniper Arena / jeux de tir)
--==================================================================
local Players       = game:GetService("Players")
local RunService    = game:GetService("RunService")
local UIS           = game:GetService("UserInputService")
local TweenService  = game:GetService("TweenService")
local Lighting      = game:GetService("Lighting")
local Workspace     = game:GetService("Workspace")
local StarterGui    = game:GetService("StarterGui")
local HttpService   = game:GetService("HttpService")
local CAS           = game:GetService("ContextActionService")
local VIM           = game:GetService("VirtualInputManager")
local LP            = Players.LocalPlayer

local CONFIG = {
    StaffBaseCFrame = CFrame.new(0, 60, 0),
    StaffKeywords   = {"staff","modo","moderateur","moderator","admin","owner","gérant","gerant"},
    EspColor        = Color3.fromRGB(0, 255, 140),
    EspMaxDist      = 2500,
    XrayAlpha       = 0.72,
}

local mouseRel  = getgenv().mousemoverel or (type(mousemoverel) == "function" and mousemoverel) or nil
local m1click   = getgenv().mouse1click  or (type(mouse1click)  == "function" and mouse1click)  or nil
local m1press   = getgenv().mouse1press  or (type(mouse1press)  == "function" and mouse1press)  or nil
local m1release = getgenv().mouse1release or (type(mouse1release) == "function" and mouse1release) or nil

for _, k in ipairs({"SQLPanelGui","SQLPanelBtn","SQLAimGui"}) do
    if getgenv()[k] then pcall(function() getgenv()[k]:Destroy() end) end
end
if getgenv().SQLPanelConns then
    for _, c in ipairs(getgenv().SQLPanelConns) do pcall(function() c:Disconnect() end) end
end
getgenv().SQLPanelConns = {}
local function keep(conn) table.insert(getgenv().SQLPanelConns, conn) return conn end
pcall(function() CAS:UnbindAction("SQLToggle") end)
pcall(function() RunService:UnbindFromRenderStep("SQLAim") end)

local C = {
    bg = Color3.fromRGB(24,24,27), side = Color3.fromRGB(31,31,35), card = Color3.fromRGB(39,39,44),
    card2 = Color3.fromRGB(51,51,57), stroke = Color3.fromRGB(64,64,70), txt = Color3.fromRGB(238,238,244),
    txtDim = Color3.fromRGB(150,150,160), accent = Color3.fromRGB(10,132,255),
    green = Color3.fromRGB(48,209,88), red = Color3.fromRGB(255,69,58), gold = Color3.fromRGB(255,200,0),
}

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do if k ~= "Parent" then o[k] = v end end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r) return new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o) end
local function stroke(o, col, t) return new("UIStroke", {Color = col or C.stroke, Thickness = t or 1}, o) end

local gui
local function notify(text, isErr)
    if not gui then return end
    local box = new("Frame", {
        Size = UDim2.fromOffset(280, 34), Position = UDim2.new(0.5, -140, 1, -50),
        BackgroundColor3 = C.card2, BorderSizePixel = 0, ZIndex = 50,
    }, gui)
    corner(box, 9); stroke(box, isErr and C.red or C.accent, 1)
    new("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
        TextSize = 12, TextColor3 = C.txt, Text = text, TextWrapped = true, ZIndex = 51}, box)
    TweenService:Create(box, TweenInfo.new(0.25), {Position = UDim2.new(0.5, -140, 1, -95)}):Play()
    task.delay(2.4, function()
        if box and box.Parent then
            local t = TweenService:Create(box, TweenInfo.new(0.25), {Position = UDim2.new(0.5, -140, 1, -50)})
            t:Play(); t.Completed:Wait(); box:Destroy()
        end
    end)
end

local function makeGui(name)
    local g = Instance.new("ScreenGui")
    g.Name = name; g.ResetOnSpawn = false
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    g.IgnoreGuiInset = true
    local ok = pcall(function() g.Parent = game:GetService("CoreGui") end)
    if not ok then g.Parent = LP:WaitForChild("PlayerGui") end
    return g
end

gui = makeGui("SQLPanel"); getgenv().SQLPanelGui = gui
local guiBtn = makeGui("SQLPanelBtn"); getgenv().SQLPanelBtn = guiBtn; guiBtn.Enabled = false
local aimGui = makeGui("SQLAim"); getgenv().SQLAimGui = aimGui; aimGui.DisplayOrder = 20

local win = new("Frame", {
    Size = UDim2.fromOffset(620, 490), Position = UDim2.new(0.5, -310, 0.5, -245),
    BackgroundColor3 = C.bg, BorderSizePixel = 0,
}, gui)
corner(win, 13); stroke(win, C.stroke, 1)

local function setMenu(v) gui.Enabled = v; guiBtn.Enabled = not v end

local reopen = new("TextButton", {
    Size = UDim2.fromOffset(48, 48), Position = UDim2.new(1, -66, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
    BackgroundColor3 = C.accent, BorderSizePixel = 0, Font = Enum.Font.GothamBold,
    TextSize = 13, TextColor3 = C.txt, Text = "F1",
}, guiBtn)
corner(reopen, 24); stroke(reopen, C.stroke, 1)
reopen.MouseButton1Click:Connect(function() setMenu(true) end)

local titlebar = new("Frame", {Size = UDim2.new(1,0,0,38), BackgroundColor3 = C.side, BorderSizePixel = 0}, win)
corner(titlebar, 13)
new("Frame", {Size = UDim2.new(1,0,0,13), Position = UDim2.new(0,0,0,25), BackgroundColor3 = C.side, BorderSizePixel = 0}, titlebar)
new("TextLabel", {Size = UDim2.new(1,-120,1,0), Position = UDim2.new(0,96,0,0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.txt,
    Text = "SQL Panel  —  Combat", TextXAlignment = Enum.TextXAlignment.Left}, titlebar)

local function light(x, col, cb)
    local b = new("TextButton", {Size = UDim2.fromOffset(12,12), Position = UDim2.fromOffset(x,13),
        BackgroundColor3 = col, BorderSizePixel = 0, Text = ""}, titlebar)
    corner(b, 6); b.MouseButton1Click:Connect(cb)
end
light(14, Color3.fromRGB(255,95,87), function() setMenu(false) end)
light(32, Color3.fromRGB(255,189,46), function() win.Size = UDim2.fromOffset(620, 38) end)
light(50, Color3.fromRGB(40,200,64), function() win.Size = UDim2.fromOffset(620, 490) end)

do
    local dragging, start, origin
    titlebar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; start = i.Position; origin = win.Position
        end
    end)
    keep(UIS.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            win.Position = UDim2.new(origin.X.Scale, origin.X.Offset + (i.Position.X - start.X),
                                     origin.Y.Scale, origin.Y.Offset + (i.Position.Y - start.Y))
        end
    end))
    keep(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end))
end

local sidebar = new("Frame", {Size = UDim2.new(0,148,1,-46), Position = UDim2.new(0,0,0,40),
    BackgroundColor3 = C.side, BorderSizePixel = 0}, win)
local content = new("Frame", {Size = UDim2.new(1,-160,1,-54), Position = UDim2.new(0,152,0,46),
    BackgroundTransparency = 1}, win)

local function makeButton(parent, text, cb, accent)
    local b = new("TextButton", {Size = UDim2.new(1,0,0,32), BackgroundColor3 = accent or C.card,
        BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.txt,
        Text = text, AutoButtonColor = false}, parent)
    corner(b, 8); stroke(b, C.stroke, 1)
    b.MouseEnter:Connect(function() TweenService:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = C.card2}):Play() end)
    b.MouseLeave:Connect(function() TweenService:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = accent or C.card}):Play() end)
    b.MouseButton1Click:Connect(function() pcall(cb) end)
    return b
end

local function makeToggle(parent, text, default, cb)
    local state = default or false
    local holder = new("Frame", {Size = UDim2.new(1,0,0,34), BackgroundColor3 = C.card, BorderSizePixel = 0}, parent)
    corner(holder, 8); stroke(holder)
    new("TextLabel", {Size = UDim2.new(1,-64,1,0), Position = UDim2.fromOffset(12,0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.txt, Text = text,
        TextXAlignment = Enum.TextXAlignment.Left}, holder)
    local pill = new("Frame", {Size = UDim2.fromOffset(40,20), Position = UDim2.new(1,-52,0.5,-10),
        BackgroundColor3 = C.card2, BorderSizePixel = 0}, holder)
    corner(pill, 10)
    local knob = new("Frame", {Size = UDim2.fromOffset(16,16), Position = UDim2.new(0,2,0.5,-8),
        BackgroundColor3 = C.txt, BorderSizePixel = 0}, holder)
    corner(knob, 8)
    local btn = new("TextButton", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = ""}, holder)
    local function set(v)
        state = v
        TweenService:Create(pill, TweenInfo.new(0.15), {BackgroundColor3 = v and C.accent or C.card2}):Play()
        TweenService:Create(knob, TweenInfo.new(0.15),
            {Position = v and UDim2.new(1,-18,0.5,-8) or UDim2.new(0,2,0.5,-8)}):Play()
        pcall(cb, v)
    end
    btn.MouseButton1Click:Connect(function() set(not state) end)
    return set
end

local function makeSlider(parent, text, min, max, default, cb)
    local holder = new("Frame", {Size = UDim2.new(1,0,0,46), BackgroundColor3 = C.card, BorderSizePixel = 0}, parent)
    corner(holder, 8); stroke(holder)
    local lbl = new("TextLabel", {Size = UDim2.new(1,-24,0,18), Position = UDim2.fromOffset(12,6),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.txt,
        Text = text .. "   " .. tostring(default), TextXAlignment = Enum.TextXAlignment.Left}, holder)
    local track = new("Frame", {Size = UDim2.new(1,-24,0,5), Position = UDim2.new(0,12,0,30),
        BackgroundColor3 = C.card2, BorderSizePixel = 0}, holder)
    corner(track, 3)
    local fill = new("Frame", {Size = UDim2.fromScale((default-min)/(max-min),1), BackgroundColor3 = C.accent,
        BorderSizePixel = 0}, track)
    corner(fill, 3)
    local hit = new("TextButton", {Size = UDim2.new(1,0,0,18), Position = UDim2.new(0,0,0,22),
        BackgroundTransparency = 1, Text = ""}, holder)
    local sliding = false
    local function apply(x)
        local a = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local v = math.floor(min + (max-min) * a + 0.5)
        fill.Size = UDim2.fromScale(a,1)
        lbl.Text = text .. "   " .. tostring(v)
        pcall(cb, v)
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then sliding = true; apply(i.Position.X) end
    end)
    keep(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then sliding = false end
    end))
    keep(UIS.InputChanged:Connect(function(i)
        if sliding and i.UserInputType == Enum.UserInputType.MouseMovement then apply(i.Position.X) end
    end))
    return apply
end

local function makeLabel(parent, text)
    return new("TextLabel", {Size = UDim2.new(1,0,0,40), BackgroundTransparency = 1, Font = Enum.Font.Gotham,
        TextSize = 11, TextColor3 = C.txtDim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        Text = text}, parent)
end

local function makePage()
    local p = new("ScrollingFrame", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, BorderSizePixel = 0,
        CanvasSize = UDim2.new(0,0,0,0), ScrollBarThickness = 4, ScrollBarImageColor3 = C.stroke, Visible = false}, content)
    new("UIListLayout", {Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder}, p)
    new("UIPadding", {PaddingLeft = UDim.new(0,6), PaddingRight = UDim.new(0,10)}, p)
    local function upd() p.CanvasSize = UDim2.new(0,0,0, p.UIListLayout.AbsoluteContentSize.Y + 12) end
    p.ChildAdded:Connect(upd)
    p.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(upd)
    return p
end

local function makeTitle(page, text)
    return new("TextLabel", {Size = UDim2.new(1,0,0,22), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 13, TextColor3 = C.txtDim, Text = text, TextXAlignment = Enum.TextXAlignment.Left}, page)
end

local pages, tabBtns = {}, {}
local function addTab(name, order)
    local btn = new("TextButton", {Size = UDim2.new(1,-16,0,30), Position = UDim2.new(0,8,0,order*34),
        BackgroundColor3 = C.side, BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 12,
        TextColor3 = C.txtDim, Text = name, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false}, sidebar)
    corner(btn, 7)
    new("UIPadding", {PaddingLeft = UDim.new(0,10)}, btn)
    local page = makePage()
    pages[name] = page; tabBtns[name] = btn
    btn.MouseButton1Click:Connect(function()
        for n, p in pairs(pages) do
            p.Visible = (n == name)
            tabBtns[n].BackgroundColor3 = (n == name) and C.card or C.side
            tabBtns[n].TextColor3 = (n == name) and C.txt or C.txtDim
        end
    end)
    return page
end

--============================== ÉTAT ===============================
local state = {
    noclip = false, fly = false, flySpeed = 60, invisible = false,
    esp = false, xray = false, antivc = false, realistic = false, target = nil,
    god = false, killAura = false, killAuraRadius = 40, infJump = false,
    fullbright = false, hitbox = false, hitboxSize = 8,
}

local aim = {
    on = false, mode = "Caméra", part = "Auto", fovDeg = 30, smooth = 18,
    predict = 1, projSpeed = 500, holdRMB = false, team = false, walls = true,
    ff = true, maxDist = 1500, stick = 0.4, shoot = false, shootDelay = 0.12,
    shootAngle = 1.5, requireTool = false, showFov = true, clickHold = 25,
}

local function char() return LP.Character end
local function hrp() local c = char() return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = char() return c and c:FindFirstChildOfClass("Humanoid") end
local function allPlayers()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then t[#t+1] = p end end
    return t
end
local function distTo(plr)
    local a, b = hrp(), plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if a and b then return math.floor((a.Position - b.Position).Magnitude) end
    return -1
end
local function sameTeam(plr) return plr.Team ~= nil and LP.Team ~= nil and plr.Team == LP.Team end

--============================= PLAYER ==============================
local pPlayer = addTab("Player", 0)

makeSlider(pPlayer, "Vitesse de marche", 1, 400, 16, function(v)
    local h = hum(); if h then h.WalkSpeed = v end
end)
makeSlider(pPlayer, "Puissance de saut", 20, 400, 50, function(v)
    local h = hum(); if h then h.UseJumpPower = true; h.JumpPower = v end
end)

makeToggle(pPlayer, "Saut infini", false, function(v) state.infJump = v end)
keep(UIS.JumpRequest:Connect(function()
    if state.infJump then
        local h = hum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end))

makeToggle(pPlayer, "Noclip", false, function(v) state.noclip = v end)
keep(RunService.Stepped:Connect(function()
    if not state.noclip then return end
    local c = char(); if not c then return end
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = false end
    end
end))

-- Fly
local flyBV, flyBG
local function stopFly()
    state.fly = false
    if flyBV then flyBV:Destroy(); flyBV = nil end
    if flyBG then flyBG:Destroy(); flyBG = nil end
    local h = hum(); if h then h.PlatformStand = false end
end
local function startFly()
    local r = hrp(); if not r then notify("Pas de personnage", true) return end
    local h = hum(); if h then h.PlatformStand = true end
    state.fly = true
    flyBV = Instance.new("BodyVelocity", r)
    flyBV.MaxForce = Vector3.new(1e6,1e6,1e6); flyBV.Velocity = Vector3.zero
    flyBG = Instance.new("BodyGyro", r)
    flyBG.MaxTorque = Vector3.new(1e6,1e6,1e6); flyBG.P = 3000
    flyBG.CFrame = r.CFrame
end
local flyToggle
flyToggle = makeToggle(pPlayer, "Fly (WASD / Espace / Shift)", false, function(v)
    if v then startFly() else stopFly() end
end)
makeSlider(pPlayer, "Vitesse de fly", 10, 500, 60, function(v) state.flySpeed = v end)
keep(RunService.RenderStepped:Connect(function()
    if not state.fly or not flyBV then return end
    local r = hrp(); if not r then return end
    local cam = Workspace.CurrentCamera
    local dir = Vector3.zero
    if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
    if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.yAxis end
    flyBV.Velocity = dir.Magnitude > 0 and dir.Unit * state.flySpeed or Vector3.zero
    if flyBG then flyBG.CFrame = CFrame.new(r.Position) * (cam.CFrame - cam.CFrame.Position) end
end))

-- Invisibilité
local invSaved = {}
local invConn
local function isHideable(d)
    return d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") or d:IsA("ParticleEmitter")
        or d:IsA("Trail") or d:IsA("Beam") or d:IsA("BillboardGui")
end
local function applyInvis()
    local c = char(); if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    if h then
        pcall(function()
            h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
        end)
    end
    for _, d in ipairs(c:GetDescendants()) do
        if isHideable(d) then
            if invSaved[d] == nil then
                if d:IsA("BillboardGui") then invSaved[d] = {"B", d.Enabled}
                elseif d:IsA("ParticleEmitter") then invSaved[d] = {"E", d.Enabled}
                else invSaved[d] = {"T", d.Transparency} end
            end
            if d:IsA("BillboardGui") then d.Enabled = false
            elseif d:IsA("ParticleEmitter") then d.Enabled = false
            else d.Transparency = 1 end
        end
    end
    local tool = c:FindFirstChildOfClass("Tool")
    if tool then
        for _, d in ipairs(tool:GetDescendants()) do
            if d:IsA("BasePart") then
                if invSaved[d] == nil then invSaved[d] = {"T", d.Transparency} end
                d.Transparency = 1
            end
        end
    end
end
local function clearInvis()
    for d, o in pairs(invSaved) do
        pcall(function()
            if not d.Parent then return end
            if o[1] == "B" then d.Enabled = o[2]
            elseif o[1] == "E" then d.Enabled = o[2]
            else d.Transparency = o[2] end
        end)
    end
    invSaved = {}
    local h = hum()
    if h then pcall(function()
        h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
        h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
    end) end
end
makeToggle(pPlayer, "Invisible (corps + accessoires + outil)", false, function(v)
    state.invisible = v
    if v then
        applyInvis()
        local c = char()
        if c then
            if invConn then invConn:Disconnect() end
            invConn = c.DescendantAdded:Connect(function() if state.invisible then task.defer(applyInvis) end end)
        end
        notify("Invisible ON")
    else
        if invConn then invConn:Disconnect(); invConn = nil end
        clearInvis(); notify("Invisible OFF")
    end
end)
keep(task.spawn(function()
    while gui.Parent do
        task.wait(0.12)
        if state.invisible then pcall(applyInvis) end
    end
end))

-- Godmode
local godHealth = 1e7
local function godApply()
    local h = hum(); if not h then return end
    pcall(function()
        h.MaxHealth = godHealth
        h.Health = godHealth
        h.BreakJointsOnDeath = false
    end)
end
makeToggle(pPlayer, "Godmode (soin forcé)", false, function(v)
    state.god = v
    if v then godApply(); notify("Godmode ON") else notify("Godmode OFF") end
end)
keep(task.spawn(function()
    while gui.Parent do
        task.wait(0.08)
        if state.god then
            local h = hum()
            if h and (h.Health < h.MaxHealth or h.MaxHealth ~= godHealth) then godApply() end
        end
    end
end))

makeToggle(pPlayer, "Anti-AFK", true, function() end)
keep(LP.Idled:Connect(function()
    pcall(function()
        VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
        VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
    end)
end))

local fbSaved
makeToggle(pPlayer, "Fullbright", false, function(v)
    state.fullbright = v
    if v then
        fbSaved = {Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows, Lighting.FogEnd, Lighting.OutdoorAmbient}
        Lighting.Brightness = 3; Lighting.ClockTime = 14; Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e6; Lighting.OutdoorAmbient = Color3.fromRGB(160,160,160)
    elseif fbSaved then
        Lighting.Brightness = fbSaved[1]; Lighting.ClockTime = fbSaved[2]
        Lighting.GlobalShadows = fbSaved[3]; Lighting.FogEnd = fbSaved[4]; Lighting.OutdoorAmbient = fbSaved[5]
    end
end)

makeTitle(pPlayer, "Joueurs du serveur")
local listScroll = new("ScrollingFrame", {Size = UDim2.new(1,0,0,240), BackgroundTransparency = 1,
    BorderSizePixel = 0, CanvasSize = UDim2.new(0,0,0,0), ScrollBarThickness = 4,
    ScrollBarImageColor3 = C.stroke}, pPlayer)
new("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder}, listScroll)

local playerRows = {}
local function buildPlayerRow(plr)
    local row = new("Frame", {Size = UDim2.new(1,-8,0,30), BackgroundColor3 = C.card, BorderSizePixel = 0}, listScroll)
    corner(row, 7)
    local lbl = new("TextLabel", {Size = UDim2.new(1,-130,1,0), Position = UDim2.fromOffset(10,0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = C.txt,
        Text = plr.DisplayName .. " (@" .. plr.Name .. ")  [" .. distTo(plr) .. " st]",
        TextXAlignment = Enum.TextXAlignment.Left}, row)
    local tp = new("TextButton", {Size = UDim2.fromOffset(52,22), Position = UDim2.new(1,-120,0.5,-11),
        BackgroundColor3 = C.accent, BorderSizePixel = 0, Font = Enum.Font.GothamMedium,
        TextSize = 11, TextColor3 = C.txt, Text = "TP"}, row)
    corner(tp, 6)
    tp.MouseButton1Click:Connect(function()
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        local mine = hrp()
        if r and mine then mine.CFrame = r.CFrame + Vector3.new(0,3,0); notify("TP vers " .. plr.Name) end
    end)
    local sp = new("TextButton", {Size = UDim2.fromOffset(60,22), Position = UDim2.new(1,-62,0.5,-11),
        BackgroundColor3 = C.card2, BorderSizePixel = 0, Font = Enum.Font.GothamMedium,
        TextSize = 11, TextColor3 = C.txt, Text = "Spectate"}, row)
    corner(sp, 6)
    sp.MouseButton1Click:Connect(function()
        local h = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
        if h then Workspace.CurrentCamera.CameraSubject = h; notify("Spectate : " .. plr.Name) end
    end)
    playerRows[plr] = {row = row, lbl = lbl}
end
local function refreshList()
    for _, o in pairs(playerRows) do if o.row then o.row:Destroy() end end
    playerRows = {}
    local list = allPlayers()
    for _, plr in ipairs(list) do buildPlayerRow(plr) end
    listScroll.CanvasSize = UDim2.new(0,0,0, #list * 34)
end
refreshList()
keep(Players.PlayerAdded:Connect(function() task.wait(0.5) refreshList() end))
keep(Players.PlayerRemoving:Connect(function(p) task.wait(0.5) playerRows[p] = nil; refreshList() end))
keep(task.spawn(function()
    while gui.Parent do
        task.wait(1)
        for plr, o in pairs(playerRows) do
            if o.lbl and o.lbl.Parent and plr.Character then
                o.lbl.Text = plr.DisplayName .. " (@" .. plr.Name .. ")  [" .. distTo(plr) .. " st]"
            end
        end
    end
end))

--============================= AIMBOT ==============================
local pAim = addTab("Aimbot", 1)
makeTitle(pAim, "Ciblage")

local fovCircle = new("Frame", {
    Size = UDim2.fromOffset(600,600), Position = UDim2.new(0.5,0,0.5,0), AnchorPoint = Vector2.new(0.5,0.5),
    BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false}, aimGui)
new("UICorner", {CornerRadius = UDim.new(1,0)}, fovCircle)
stroke(fovCircle, C.accent, 1)

local hud = new("TextLabel", {Size = UDim2.fromOffset(600,18), Position = UDim2.new(0.5,0,0.5,320),
    AnchorPoint = Vector2.new(0.5,0), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 12,
    TextColor3 = C.gold, TextStrokeTransparency = 0.3, Text = "", Visible = false}, aimGui)

local function syncFovVis() fovCircle.Visible = aim.on and aim.showFov end

local modeBtn
local MODES = {"Caméra", "Instantané", "Souris", "Silent"}
local function setMode(m)
    aim.mode = m
    if modeBtn then modeBtn.Text = "Mode : " .. m end
    notify("Mode de visée : " .. m)
end
modeBtn = makeButton(pAim, "Mode : Caméra", function()
    local i = table.find(MODES, aim.mode) or 1
    setMode(MODES[(i % #MODES) + 1])
end)

makeToggle(pAim, "Aimbot", false, function(v)
    aim.on = v
    syncFovVis(); hud.Visible = v
    if not v then hud.Text = "" end
    notify(v and "Aimbot ON" or "Aimbot OFF")
end)

makeToggle(pAim, "Auto shoot", false, function(v) aim.shoot = v; notify(v and "Auto shoot ON" or "Auto shoot OFF") end)
makeToggle(pAim, "Viser seulement en clic droit", false, function(v) aim.holdRMB = v end)
makeToggle(pAim, "Ignorer les coéquipiers", false, function(v) aim.team = v end)
makeToggle(pAim, "Exiger une ligne de vue", true, function(v) aim.walls = v end)
makeToggle(pAim, "Ignorer les joueurs sous ForceField", true, function(v) aim.ff = v end)
makeToggle(pAim, "Afficher le cercle de FOV", true, function(v) aim.showFov = v; syncFovVis() end)
makeToggle(pAim, "Tirer seulement avec une arme équipée", false, function(v) aim.requireTool = v end)

local partBtn
local PARTS = {"Auto", "Tête", "Torse", "Le plus proche"}
partBtn = makeButton(pAim, "Zone visée : Auto", function()
    local i = table.find(PARTS, aim.part) or 1
    aim.part = PARTS[(i % #PARTS) + 1]
    partBtn.Text = "Zone visée : " .. aim.part
end)

makeSlider(pAim, "Champ de visée (deg)", 2, 90, 30, function(v) aim.fovDeg = v end)
makeSlider(pAim, "Douceur (0 = instantané)", 0, 100, 18, function(v) aim.smooth = v end)
makeSlider(pAim, "Prédiction", 0, 300, 100, function(v) aim.predict = v / 100 end)
makeSlider(pAim, "Vitesse projectile (studs/s)", 50, 3000, 500, function(v) aim.projSpeed = v end)
makeSlider(pAim, "Distance max (studs)", 100, 5000, 1500, function(v) aim.maxDist = v end)
makeSlider(pAim, "Maintien de la cible (s)", 0, 200, 40, function(v) aim.stick = v / 100 end)
makeSlider(pAim, "Délai de tir (ms)", 30, 900, 120, function(v) aim.shootDelay = v / 1000 end)
makeSlider(pAim, "Durée du clic (ms)", 10, 200, 25, function(v) aim.clickHold = v end)
makeSlider(pAim, "Seuil de tir (deg)", 1, 40, 15, function(v) aim.shootAngle = v / 10 end)

makeButton(pAim, "Preset RAGE", function()
    aim.smooth = 0; aim.shootAngle = 3.5; aim.shootDelay = 0.06; aim.fovDeg = 60
    aim.walls = false; aim.part = "Tête"; partBtn.Text = "Zone visée : Tête"
    notify("RAGE : snap total, FOV 60°, tête")
end)
makeButton(pAim, "Preset Sniper (légal)", function()
    aim.smooth = 30; aim.shootAngle = 1.2; aim.shootDelay = 0.3; aim.fovDeg = 12
    aim.walls = true; aim.part = "Tête"; partBtn.Text = "Zone visée : Tête"
    notify("Sniper : lent, FOV réduit, tête")
end)
makeLabel(pAim, "Le mode Caméra suit la cible sans toucher à la souris. Le mode Silent ne bouge pas la caméra (expérimental selon le jeu).")

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function isVisible(part)
    local cam = Workspace.CurrentCamera
    local c = char()
    rayParams.FilterDescendantsInstances = {cam, c or cam}
    local origin = cam.CFrame.Position
    local hit = Workspace:Raycast(origin, part.Position - origin, rayParams)
    if not hit then return true end
    if (hit.Position - origin).Magnitude < 5 then return true end
    return hit.Instance:IsDescendantOf(part.Parent)
end

local function aimPoint(plr)
    local c = plr.Character
    if not c then return nil end
    local order
    if aim.part == "Tête" then order = {"Head"}
    elseif aim.part == "Torse" then order = {"UpperTorso", "Torso"}
    elseif aim.part == "Le plus proche" then order = {"Head", "UpperTorso", "Torso", "HumanoidRootPart"}
    else order = {"Head", "UpperTorso", "Torso", "HumanoidRootPart"} end

    local camPos = Workspace.CurrentCamera.CFrame.Position
    local best, bestD
    for _, name in ipairs(order) do
        local p = c:FindFirstChild(name)
        if p and p:IsA("BasePart") then
            if aim.part == "Le plus proche" then
                local d = (p.Position - camPos).Magnitude
                if not bestD or d < bestD then best, bestD = p, d end
            else
                if not aim.walls or isVisible(p) then return p end
                best = best or p
            end
        end
    end
    return best
end

local function predictPos(part)
    local pos = part.Position
    if aim.predict <= 0 then return pos end
    local camPos = Workspace.CurrentCamera.CFrame.Position
    local dist = (pos - camPos).Magnitude
    local t = (dist / aim.projSpeed) * aim.predict
    local ping = 0
    pcall(function() ping = LP:GetNetworkPing() end)
    return pos + part.AssemblyLinearVelocity * (t + ping)
end

local function validTarget(plr)
    local c = plr.Character
    if not c then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return false end
    if aim.team and sameTeam(plr) then return false end
    if aim.ff and c:FindFirstChildOfClass("ForceField") then return false end
    local r = c:FindFirstChild("HumanoidRootPart")
    if not r then return false end
    local mine = hrp()
    if mine and (r.Position - mine.Position).Magnitude > aim.maxDist then return false end
    return true
end

local function angleOf(pos)
    local cam = Workspace.CurrentCamera
    local dir = (pos - cam.CFrame.Position).Unit
    return math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(dir), -1, 1)))
end

local locked, lockedAt, switchAt = nil, 0, 0

local function getTarget()
    local best, bestScore
    local now = os.clock()

    local function consider(plr, fov)
        if not validTarget(plr) then return end
        local part = aimPoint(plr)
        if not part then return end
        local pos = predictPos(part)
        local ang = angleOf(pos)
        if ang > fov then return end
        local score = ang
        if plr == locked then score = score * 0.4 end
        if state.target and plr == state.target then score = score * 0.25 end
        if not bestScore or score < bestScore then
            bestScore = score
            best = {plr = plr, part = part, pos = pos, ang = ang}
        end
    end

    if locked and locked.Parent and validTarget(locked) and (now - switchAt) < aim.stick then
        consider(locked, aim.fovDeg * 2)
        if best then lockedAt = now; return best end
    end

    if state.target and state.target.Parent then
        consider(state.target, aim.fovDeg)
        if best then locked = state.target; lockedAt = now; return best end
    end

    for _, plr in ipairs(allPlayers()) do consider(plr, aim.fovDeg) end

    if best then
        if locked ~= best.plr then switchAt = now end
        locked = best.plr; lockedAt = now
    elseif locked and (now - lockedAt) > 0.6 then
        locked = nil
    end
    return best
end

local lastShot, clickIndex = 0, 0
local function shoot(screenPos)
    local now = os.clock()
    if now - lastShot < aim.shootDelay then return end
    lastShot = now

    if m1click then pcall(m1click) end
    if m1press and m1release then
        pcall(m1press)
        task.delay(aim.clickHold / 1000, function() pcall(m1release) end)
        return
    end

    local cam = Workspace.CurrentCamera
    local vp = cam.ViewportSize
    local p = screenPos or Vector2.new(vp.X / 2, vp.Y / 2)
    clickIndex += 1
    local idx = clickIndex
    pcall(function()
        VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, idx)
        task.delay(aim.clickHold / 1000, function()
            pcall(function() VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, idx) end)
        end)
    end)
end

RunService:BindToRenderStep("SQLAim", Enum.RenderPriority.Last.Value, function(dt)
    if not aim.on then return end
    local h = hum()
    if not h or h.Health <= 0 then return end

    local cam = Workspace.CurrentCamera
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)

    if aim.showFov then
        local rpx = math.tan(math.rad(aim.fovDeg)) / math.tan(math.rad(cam.FieldOfView / 2)) * (vp.Y / 2)
        rpx = math.clamp(rpx, 4, 4000)
        fovCircle.Size = UDim2.fromOffset(rpx * 2, rpx * 2)
    end

    if aim.holdRMB and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        hud.Text = ""; return
    end

    local t = getTarget()
    if not t then hud.Text = "—"; return end

    local alpha
    if aim.smooth <= 0 then alpha = 1 else alpha = 1 - math.exp(-dt * (100 / math.max(aim.smooth, 1))) end

    if aim.mode == "Caméra" then
        cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, t.pos), alpha)
    elseif aim.mode == "Instantané" then
        cam.CFrame = CFrame.lookAt(cam.CFrame.Position, t.pos)
    elseif aim.mode == "Souris" and mouseRel then
        local sp = cam:WorldToViewportPoint(t.pos)
        pcall(mouseRel, (sp.X - center.X) * alpha, (sp.Y - center.Y) * alpha)
    end

    local cam2 = Workspace.CurrentCamera
    local ang = angleOf(t.pos)
    local sp2 = cam2:WorldToViewportPoint(t.pos)
    local th = t.plr.Character and t.plr.Character:FindFirstChildOfClass("Humanoid")

    hud.Text = string.format("%s | %d st | %d hp | %.1f° | %s",
        t.plr.Name, distTo(t.plr), th and math.floor(th.Health) or 0, ang, aim.mode)

    if aim.shoot and ang <= aim.shootAngle then
        local tool = char() and char():FindFirstChildOfClass("Tool")
        local okTool = (not aim.requireTool) or tool ~= nil
        local okWall = (not aim.walls) or isVisible(t.part)
        if okTool and okWall then
            if aim.mode == "Silent" then
                shoot(Vector2.new(sp2.X, sp2.Y))
            else
                shoot()
            end
        end
    end
end)

--============================== COMBAT =============================
local pCombat = addTab("Combat", 2)

makeToggle(pCombat, "Kill Aura", false, function(v) state.killAura = v; notify(v and "Kill Aura ON" or "Kill Aura OFF") end)
makeSlider(pCombat, "Rayon de la kill aura", 5, 150, 40, function(v) state.killAuraRadius = v end)
makeToggle(pCombat, "Hitbox expander", false, function(v)
    state.hitbox = v
    notify(v and "Hitbox élargie" or "Hitbox normale")
end)
makeSlider(pCombat, "Taille de la hitbox", 4, 25, 8, function(v) state.hitboxSize = v end)

local hitboxSaved = {}
local function hitboxSet(on)
    for _, plr in ipairs(allPlayers()) do
        local c = plr.Character
        if c then
            for _, nm in ipairs({"Head", "HumanoidRootPart", "UpperTorso", "Torso"}) do
                local p = c:FindFirstChild(nm)
                if p and p:IsA("BasePart") then
                    if on then
                        if not hitboxSaved[p] then hitboxSaved[p] = p.Size end
                        p.Size = Vector3.new(state.hitboxSize, state.hitboxSize, state.hitboxSize)
                    else
                        local s = hitboxSaved[p]
                        if s then pcall(function() p.Size = s end); hitboxSaved[p] = nil end
                    end
                end
            end
        end
    end
end

keep(task.spawn(function()
    while gui.Parent do
        task.wait(0.15)
        if state.killAura then
            local mine = hrp()
            if mine then
                for _, plr in ipairs(allPlayers()) do
                    local c = plr.Character
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    local hh = c and c:FindFirstChildOfClass("Humanoid")
                    if r and hh and hh.Health > 0 and (r.Position - mine.Position).Magnitude <= state.killAuraRadius then
                        if not (aim.team and sameTeam(plr)) then hh.Health = 0 end
                    end
                end
            end
        end
        if state.hitbox then hitboxSet(true) end
    end
end))

makeButton(pCombat, "TUER TOUT LE MONDE (local)", function()
    local n = 0
    for _, plr in ipairs(allPlayers()) do
        local hh = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
        if hh and hh.Health > 0 then hh.Health = 0; n += 1 end
    end
    notify(n .. " joueur(s) tués (local)")
end)

makeButton(pCombat, "TP tout le monde sur moi", function()
    local mine = hrp(); if not mine then return end
    local i = 0
    for _, plr in ipairs(allPlayers()) do
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then i += 1; r.CFrame = mine.CFrame + Vector3.new(math.cos(i) * 6, 0, math.sin(i) * 6) end
    end
    notify(i .. " joueur(s) TP")
end)

makeButton(pCombat, "Regrouper tout le monde devant moi", function()
    local mine = hrp(); if not mine then return end
    local base = mine.CFrame * CFrame.new(0, 0, -12)
    local i = 0
    for _, plr in ipairs(allPlayers()) do
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then i += 1; r.CFrame = base + Vector3.new((i % 6) * 4, 0, math.floor(i / 6) * 4) end
    end
    notify("Joueurs regroupés")
end)

makeButton(pCombat, "Geler tout le monde", function()
    for _, plr in ipairs(allPlayers()) do
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then r.Anchored = true end
    end
    notify("Joueurs gelés (local)")
end)

makeButton(pCombat, "Dégeler tout le monde", function()
    for _, plr in ipairs(allPlayers()) do
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then r.Anchored = false end
    end
    notify("Joueurs dégelés")
end)

makeLabel(pCombat, "Kill aura, kill all et gel sont locaux : l'ennemi apparaît mort chez toi. Sur les jeux à hitreg client, ça peut valider côté serveur.")

--============================== GAME ===============================
local pGame = addTab("Game", 3)
makeTitle(pGame, "Staff")
makeButton(pGame, "Se TP à la base du staff", function()
    local r = hrp(); if not r then return end
    r.CFrame = CONFIG.StaffBaseCFrame + Vector3.new(0,3,0)
    notify("TP base staff")
end)
makeButton(pGame, "Vérifier la présence de modérateurs", function()
    local found = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        local n = plr.Name:lower()
        for _, k in ipairs(CONFIG.StaffKeywords) do
            if n:find(k, 1, true) then found[#found+1] = plr.Name; break end
        end
    end
    if #found == 0 then notify("Aucun modérateur détecté", true)
    else notify("Modos : " .. table.concat(found, ", ")) end
end)

makeTitle(pGame, "Animations")
local ANIM_PACKS = {
    {"Zombie", {616163682,616164209,616165030,616166028,616165531}},
    {"Ninja", {656118852,656117878,656121766,656114359,656115278}},
    {"Robot", {616006778,616008087,616013216,616010382,616008936}},
    {"Mage", {707742639,707743089,707743145,707743291,707743337}},
    {"Werewolf", {1083218792,1083173871,1083455352,1083219259,1083219508}},
    {"Levitation", {1092114403,1092114923,1092115259,1092115395,1092115545}},
    {"Astronaut", {891621366,891633237,891627525,891617692,891640476}},
    {"Pirate", {750781025,750782847,750783087,750782125,750781639}},
    {"Cartoony", {507766666,507777826,507767714,507765000,507767968}},
    {"Toy", {782841498,782845736,782842708,782843345,782844242}},
    {"Stylish", {616136790,616138447,616139451,616140816,616141183}},
}
local currentAnims = {}
local function stopAnims()
    for _, t in ipairs(currentAnims) do pcall(function() t:Stop(); t:Destroy() end) end
    currentAnims = {}
end
local function playPack(name, ids)
    stopAnims()
    local h = hum(); if not h then return end
    local animator = h:FindFirstChildOfClass("Animator")
    if not animator then return end
    for _, id in ipairs(ids) do
        local a = Instance.new("Animation")
        a.AnimationId = "rbxassetid://" .. id
        local ok, t = pcall(function() return animator:LoadAnimation(a) end)
        if ok and t then t.Looped = true; t:Play(); currentAnims[#currentAnims+1] = t end
    end
    notify("Pack : " .. name)
end
local animGrid = new("Frame", {Size = UDim2.new(1,0,0,190), BackgroundTransparency = 1}, pGame)
new("UIGridLayout", {CellSize = UDim2.fromOffset(98,26), CellPadding = UDim2.fromOffset(5,5),
    SortOrder = Enum.SortOrder.LayoutOrder}, animGrid)
for _, pack in ipairs(ANIM_PACKS) do
    makeButton(animGrid, pack[1], function() playPack(pack[1], pack[2]) end)
end
makeButton(pGame, "Reset animations", function() stopAnims(); notify("Animations reset") end)

makeTitle(pGame, "Avatars")
makeToggle(pGame, "Mode Réaliste", false, function(v)
    state.realistic = v
    local h = hum()
    if v then
        if h then h.WalkSpeed = 14; h.CameraOffset = Vector3.new(1.6,0.6,0) end
        UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
        playPack("Réaliste", {507777826, 507767714})
    else
        if h then h.CameraOffset = Vector3.zero end
        UIS.MouseBehavior = Enum.MouseBehavior.Default
    end
end)
makeButton(pGame, "Avatar Glitch (noir + fly)", function()
    local c, h = char(), hum()
    if not c or not h then return end
    for _, v in ipairs(c:GetChildren()) do
        if v:IsA("Accessory") or v:IsA("Shirt") or v:IsA("Pants") or v:IsA("ShirtGraphic") then v:Destroy() end
    end
    local d = Instance.new("HumanoidDescription")
    local black = Color3.new(0,0,0)
    d.HeadColor, d.TorsoColor, d.LeftArmColor = black, black, black
    d.RightArmColor, d.LeftLegColor, d.RightLegColor = black, black, black
    d.HeightScale, d.WidthScale, d.BodyTypeScale = 1.25, 1.25, 1
    pcall(function() h:ApplyDescription(d) end)
    task.wait(0.4)
    if not state.fly then flyToggle(true) end
    notify("Avatar Glitch activé")
end)

--============================= ANTI-VC =============================
local pVc = addTab("Anti-VC", 4)
makeTitle(pVc, "Voice chat")

local vci
pcall(function() vci = game:FindService("VoiceChatInternal") end)

local function vcFix()
    local vcs = game:FindService("VoiceChatService")
    if vcs then
        pcall(function() vcs.EnableDefaultVoice = true end)
        pcall(function() vcs:JoinVoice() end)
    end
    if vci then
        pcall(function() vci:JoinVoice() end)
        pcall(function() vci:RejoinVoice() end)
        pcall(function() vci.EnableDefaultVoice = true end)
    end
    local adi = LP:FindFirstChildOfClass("AudioDeviceInput")
    if not adi then
        local ok, o = pcall(function() return Instance.new("AudioDeviceInput") end)
        if ok and o then adi = o; adi.Parent = LP end
    end
    if adi then
        pcall(function()
            adi.Muted = false
            adi.Volume = 1
            adi.VoiceActivityDetectionMode = Enum.VoiceActivityDetectionMode.AudioActivity
        end)
    end
    local sp = LP:FindFirstChildOfClass("AudioDeviceOutput")
    if sp then pcall(function() sp.Volume = 1 end) end
    pcall(function() game:GetService("SoundService").AmbientReverb = Enum.ReverbType.NoReverb end)
end

local vcRunning = false
local function vcLoop()
    if vcRunning then return end
    vcRunning = true
    task.spawn(function()
        while state.antivc do
            task.wait(1.5)
            if state.antivc then pcall(vcFix) end
        end
        vcRunning = false
    end)
end

makeToggle(pVc, "Anti ban Voice Chat", false, function(v)
    state.antivc = v
    if v then vcFix(); vcLoop(); notify("Anti VC ban ON")
    else notify("Anti VC ban OFF") end
end)
makeButton(pVc, "Fix Voice immédiat", function() vcFix(); notify("VoiceChat relancé") end)
makeButton(pVc, "Rejoindre le salon vocal", function()
    pcall(function() if vci then vci:JoinVoice() end end)
    notify("JoinVoice")
end)
makeLabel(pVc, "Si le salon reste muet, active puis désactive le toggle : la boucle relance la connexion vocale toutes les 1,5 s et force le micro non muet.")

--============================== TROLL ==============================
local pTroll = addTab("Troll", 5)
local function targetPlayer()
    if state.target and state.target.Parent then return state.target end
    notify("Sélectionne une cible dans l'onglet Target", true)
    return nil
end
makeButton(pTroll, "Voler le skin de la cible", function()
    local t = targetPlayer(); if not t then return end
    local h = t.Character and t.Character:FindFirstChildOfClass("Humanoid")
    local myH = hum()
    if not h or not myH then return end
    local ok = pcall(function()
        local d = h:FindFirstChildOfClass("HumanoidDescription")
        if not d then d = Players:GetHumanoidDescriptionFromUserId(t.UserId) end
        myH:ApplyDescription(d)
    end)
    notify(ok and ("Skin volé à " .. t.Name) or "Échec", not ok)
end)
makeButton(pTroll, "Téléporter la cible vers moi", function()
    local t = targetPlayer(); if not t then return end
    local r = t.Character and t.Character:FindFirstChild("HumanoidRootPart")
    local m = hrp()
    if r and m then r.CFrame = m.CFrame + Vector3.new(3,0,0) end
end)
makeButton(pTroll, "Propulser la cible dans le ciel", function()
    local t = targetPlayer(); if not t then return end
    local r = t.Character and t.Character:FindFirstChild("HumanoidRootPart")
    if r then r.CFrame = r.CFrame + Vector3.new(0, 250, 0) end
end)
makeButton(pTroll, "Enfermer la cible (murs)", function()
    local t = targetPlayer(); if not t then return end
    local r = t.Character and t.Character:FindFirstChild("HumanoidRootPart")
    if not r then return end
    for _, off in ipairs({Vector3.new(4,0,0), Vector3.new(-4,0,0), Vector3.new(0,0,4), Vector3.new(0,0,-4)}) do
        local p = Instance.new("Part")
        p.Size = Vector3.new(0.5, 8, 8); p.Anchored = true; p.CanCollide = true
        p.Color = C.accent; p.Material = Enum.Material.Neon
        p.CFrame = CFrame.new(r.Position + off)
        p.Parent = Workspace
    end
    notify("Cible enfermée (local)")
end)

--=============================== ESP ===============================
local pEsp = addTab("ESP", 6)
local espObjs = {}
local function clearEsp()
    for plr, o in pairs(espObjs) do
        pcall(function() o.bb:Destroy() end)
        pcall(function() o.hl:Destroy() end)
        espObjs[plr] = nil
    end
end
local function addEsp(plr)
    local c = plr.Character
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if not r then return end
    local col = CONFIG.EspColor
    if plr.Team then col = plr.Team.TeamColor.Color end
    local bb = new("BillboardGui", {Size = UDim2.fromOffset(180,52), StudsOffset = Vector3.new(0,3.6,0),
        AlwaysOnTop = true, MaxDistance = CONFIG.EspMaxDist}, r)
    new("TextLabel", {Size = UDim2.new(1,0,0,16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 11, TextColor3 = col, TextStrokeTransparency = 0.4, Text = plr.Name}, bb)
    local info = new("TextLabel", {Size = UDim2.new(1,0,0,14), Position = UDim2.new(0,0,0,15),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.txt,
        TextStrokeTransparency = 0.5, Text = "..."}, bb)
    local barBg = new("Frame", {Size = UDim2.new(1,0,0,4), Position = UDim2.new(0,0,0,31),
        BackgroundColor3 = Color3.new(0,0,0), BorderSizePixel = 0}, bb)
    local bar = new("Frame", {Size = UDim2.fromScale(1,1), BackgroundColor3 = C.green, BorderSizePixel = 0}, barBg)
    local hl = new("Highlight", {FillColor = col, FillTransparency = 0.75, OutlineColor = col,
        OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, c)
    espObjs[plr] = {bb = bb, hl = hl, info = info, bar = bar}
end
makeToggle(pEsp, "ESP All", false, function(v)
    state.esp = v
    if not v then clearEsp(); return end
    for _, plr in ipairs(allPlayers()) do addEsp(plr) end
    task.spawn(function()
        while state.esp do
            task.wait(0.25)
            for _, plr in ipairs(allPlayers()) do
                local c = plr.Character
                local hh = c and c:FindFirstChildOfClass("Humanoid")
                if c and c:FindFirstChild("HumanoidRootPart") then
                    if not espObjs[plr] then addEsp(plr) end
                    local o = espObjs[plr]
                    if o then
                        local d = distTo(plr)
                        o.info.Text = (d >= 0 and (d .. " studs") or "?") ..
                            (hh and ("  " .. math.floor(hh.Health) .. "hp") or "")
                        if hh then
                            o.bar.Size = UDim2.fromScale(math.clamp(hh.Health / math.max(hh.MaxHealth, 1), 0, 1), 1)
                        end
                        o.bb.Enabled = (d < CONFIG.EspMaxDist)
                    end
                end
            end
        end
    end)
end)
makeButton(pEsp, "Rafraîchir l'ESP", function()
    if state.esp then clearEsp(); for _, plr in ipairs(allPlayers()) do addEsp(plr) end end
end)

local xraySaved = {}
local function isCharPart(p)
    local m = p:FindFirstAncestorOfClass("Model")
    return m ~= nil and Players:GetPlayerFromCharacter(m) ~= nil
end
makeToggle(pEsp, "X-Ray murs", false, function(v)
    state.xray = v
    if v then
        task.spawn(function()
            local n = 0
            for _, d in ipairs(Workspace:GetDescendants()) do
                if not state.xray then break end
                if d:IsA("BasePart") and d.Transparency < 1 and not isCharPart(d) then
                    xraySaved[d] = d.LocalTransparencyModifier
                    d.LocalTransparencyModifier = CONFIG.XrayAlpha
                    n += 1
                end
                if n % 400 == 0 then task.wait() end
            end
        end)
    else
        for part, val in pairs(xraySaved) do pcall(function() part.LocalTransparencyModifier = val end) end
        xraySaved = {}
    end
end)

--============================== TARGET =============================
local pTarg = addTab("Target", 7)
local targList = new("ScrollingFrame", {Size = UDim2.new(1,0,0,180), BackgroundTransparency = 1,
    CanvasSize = UDim2.new(0,0,0,0), ScrollBarThickness = 4}, pTarg)
new("UIListLayout", {Padding = UDim.new(0,4)}, targList)

local targLabel = new("TextLabel", {Size = UDim2.new(1,0,0,60), BackgroundColor3 = C.card, BorderSizePixel = 0,
    Font = Enum.Font.Code, TextSize = 11, TextColor3 = C.txt, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextVerticalAlignment = Enum.TextVerticalAlignment.Top,
    Text = "Aucune cible sélectionnée."}, pTarg)
corner(targLabel, 8); stroke(targLabel)

local beacon
local function setTarget(plr)
    state.target = plr
    if beacon then pcall(function() beacon:Destroy() end); beacon = nil end
    local c = plr.Character
    if c then
        beacon = new("Highlight", {FillColor = C.gold, FillTransparency = 0.7,
            OutlineColor = C.gold, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, c)
    end
    targLabel.Text = plr.Name .. " | " .. distTo(plr) .. " st | " .. plr.UserId
    notify("Cible : " .. plr.Name)
end
local function refreshTarg()
    for _, c in ipairs(targList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
    for _, plr in ipairs(allPlayers()) do
        local b = new("TextButton", {Size = UDim2.new(1,-6,0,26), BackgroundColor3 = C.card, BorderSizePixel = 0,
            Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = C.txt, Text = plr.Name,
            TextXAlignment = Enum.TextXAlignment.Left}, targList)
        corner(b, 6)
        new("UIPadding", {PaddingLeft = UDim.new(0,8)}, b)
        b.MouseButton1Click:Connect(function() setTarget(plr) end)
    end
    targList.CanvasSize = UDim2.new(0,0,0, #allPlayers() * 30)
end
refreshTarg()
keep(Players.PlayerAdded:Connect(function() task.wait(0.5) refreshTarg() end))
keep(Players.PlayerRemoving:Connect(function() task.wait(0.5) refreshTarg() end))
makeButton(pTarg, "Retirer la cible", function()
    if beacon then pcall(function() beacon:Destroy() end); beacon = nil end
    state.target = nil
    targLabel.Text = "Aucune cible sélectionnée."
end)

--============================== AUTRES =============================
local pOther = addTab("Autres", 8)
local function loadRemote(url, name)
    notify("Chargement " .. name .. "...")
    local ok = pcall(function() loadstring(game:HttpGet(url))() end)
    notify(ok and (name .. " chargé") or ("Échec " .. name), not ok)
end
makeButton(pOther, "Infinity Yield", function()
    loadRemote("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source", "Infinity Yield")
end)
makeButton(pOther, "Nameless Admin", function()
    loadRemote("https://raw.githubusercontent.com/NotApro/nameless/main/nameless", "Nameless Admin")
end)
makeButton(pOther, "Rejoindre un serveur par JobId", function()
    local id = "METTRE_JOBID_ICI"
    pcall(function() game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, id, LP) end)
end)
makeButton(pOther, "Copier le JobId", function()
    pcall(function() setclipboard(tostring(game.JobId)) end)
    notify("JobId copié : " .. tostring(game.JobId))
end)

--============================= STARTUP =============================
pPlayer.Visible = true
tabBtns["Player"].BackgroundColor3 = C.card
tabBtns["Player"].TextColor3 = C.txt

CAS:BindActionAtPriority("SQLToggle", function(_, st)
    if st == Enum.UserInputState.Begin then
        setMenu(not gui.Enabled)
        return Enum.ContextActionResult.Sink
    end
    return Enum.ContextActionResult.Pass
end, false, 3000, Enum.KeyCode.F1)

LP.CharacterAdded:Connect(function(c)
    c:WaitForChild("Humanoid")
    task.wait(0.6)
    if state.fly then stopFly(); task.wait(0.1); startFly() end
    if state.invisible then invSaved = {}; applyInvis() end
    if state.god then godApply() end
end)

notify("SQL Panel chargé — F1 pour masquer")
print("[SQL Panel] loaded")
