--==================================================================
-- SQL Panel — build 9 (server-side)
--==================================================================
local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local UIS                = game:GetService("UserInputService")
local TweenService       = game:GetService("TweenService")
local Lighting           = game:GetService("Lighting")
local Workspace          = game:GetService("Workspace")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local CAS                = game:GetService("ContextActionService")
local VIM                = game:GetService("VirtualInputManager")
local LP                 = Players.LocalPlayer

local CONFIG = {
    StaffBaseCFrame = CFrame.new(0, 60, 0),
    StaffKeywords   = {"staff","modo","moderateur","moderator","admin","owner","gérant","gerant"},
    EspColor        = Color3.fromRGB(0, 255, 140),
    EspMaxDist      = 2500,
    XrayAlpha       = 0.72,
    KillDamage      = 1e6,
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
    local box = new("Frame", {Size = UDim2.fromOffset(280,34), Position = UDim2.new(0.5,-140,1,-50),
        BackgroundColor3 = C.card2, BorderSizePixel = 0, ZIndex = 50}, gui)
    corner(box, 9); stroke(box, isErr and C.red or C.accent, 1)
    new("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
        TextSize = 12, TextColor3 = C.txt, Text = text, TextWrapped = true, ZIndex = 51}, box)
    TweenService:Create(box, TweenInfo.new(0.25), {Position = UDim2.new(0.5,-140,1,-95)}):Play()
    task.delay(2.4, function()
        if box and box.Parent then
            local t = TweenService:Create(box, TweenInfo.new(0.25), {Position = UDim2.new(0.5,-140,1,-50)})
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

local win = new("Frame", {Size = UDim2.fromOffset(620,490), Position = UDim2.new(0.5,-310,0.5,-245),
    BackgroundColor3 = C.bg, BorderSizePixel = 0}, gui)
corner(win, 13); stroke(win, C.stroke, 1)

local function setMenu(v) gui.Enabled = v; guiBtn.Enabled = not v end

local reopen = new("TextButton", {Size = UDim2.fromOffset(48,48), Position = UDim2.new(1,-66,0.5,0),
    AnchorPoint = Vector2.new(0,0.5), BackgroundColor3 = C.accent, BorderSizePixel = 0,
    Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.txt, Text = "F1"}, guiBtn)
corner(reopen, 24); stroke(reopen, C.stroke, 1)
reopen.MouseButton1Click:Connect(function() setMenu(true) end)

local titlebar = new("Frame", {Size = UDim2.new(1,0,0,38), BackgroundColor3 = C.side, BorderSizePixel = 0}, win)
corner(titlebar, 13)
new("Frame", {Size = UDim2.new(1,0,0,13), Position = UDim2.new(0,0,0,25), BackgroundColor3 = C.side, BorderSizePixel = 0}, titlebar)
new("TextLabel", {Size = UDim2.new(1,-120,1,0), Position = UDim2.new(0,96,0,0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.txt,
    Text = "SQL Panel  —  build 9", TextXAlignment = Enum.TextXAlignment.Left}, titlebar)

local function light(x, col, cb)
    local b = new("TextButton", {Size = UDim2.fromOffset(12,12), Position = UDim2.fromOffset(x,13),
        BackgroundColor3 = col, BorderSizePixel = 0, Text = ""}, titlebar)
    corner(b, 6); b.MouseButton1Click:Connect(cb)
end
light(14, Color3.fromRGB(255,95,87), function() setMenu(false) end)
light(32, Color3.fromRGB(255,189,46), function() win.Size = UDim2.fromOffset(620,38) end)
light(50, Color3.fromRGB(40,200,64), function() win.Size = UDim2.fromOffset(620,490) end)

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
    local st = default or false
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
        st = v
        TweenService:Create(pill, TweenInfo.new(0.15), {BackgroundColor3 = v and C.accent or C.card2}):Play()
        TweenService:Create(knob, TweenInfo.new(0.15),
            {Position = v and UDim2.new(1,-18,0.5,-8) or UDim2.new(0,2,0.5,-8)}):Play()
        pcall(cb, v)
    end
    btn.MouseButton1Click:Connect(function() set(not st) end)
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
    return new("TextLabel", {Size = UDim2.new(1,0,0,44), BackgroundTransparency = 1, Font = Enum.Font.Gotham,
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
    noclip = false, fly = false, flySpeed = 60, invisible = false, esp = false, xray = false,
    antivc = false, realistic = false, target = nil, god = false, killAura = false,
    killAuraRadius = 40, infJump = false, fullbright = false, hitbox = false, hitboxSize = 8,
}

local aim = {
    on = false, mode = "Snap", part = "Auto", fovDeg = 45, smooth = 14, predict = 1,
    projSpeed = 500, team = false, walls = true, ff = true, maxDist = 1500, stick = 0.6,
    shootDelay = 0.12, clickHold = 25, deadzone = 0.35, gravity = 0, headOffset = 0, curve = 1,
    showFov = true, stateFilter = true, fovScale = false, rightClick = false, holdMs = 140,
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

--========================= HOOK DE DÉGÂTS ===========================
-- Capte le remote de tir du jeu et multiplie les dégâts. C'est CE qui
-- rend les kills réels côté serveur. Armé dès le chargement.
local cap = {on = true, remote = nil, args = nil, from = nil,
             pIdx = nil, partIdx = nil, dmgIdx = nil, mult = 1000, shots = 0}

local function playerFromArg(a)
    if typeof(a) ~= "Instance" then return nil end
    if a:IsA("Player") then return a end
    if a:IsA("Model") then return Players:GetPlayerFromCharacter(a) end
    local anc = a:FindFirstAncestorOfClass("Model")
    if anc then
        local p = Players:GetPlayerFromCharacter(anc)
        if p then return p end
    end
    if a.Parent and a.Parent:IsA("Player") then return a.Parent end
    return nil
end

local function scanArgs(args)
    local pIdx, partIdx, dmgIdx, victim
    for i, a in ipairs(args) do
        local p = playerFromArg(a)
        if p and p ~= LP and not victim then victim = p; pIdx = i end
        if typeof(a) == "Instance" and a:IsA("BasePart") then
            local m = a:FindFirstAncestorOfClass("Model")
            if m and Players:GetPlayerFromCharacter(m) then partIdx = partIdx or i end
        end
    end
    if not victim then return nil end
    for i, a in ipairs(args) do
        if typeof(a) == "number" and a > 0 and a < 1e6 then
            local prev = args[i-1]
            if typeof(prev) == "Instance" and prev:IsA("BasePart") then dmgIdx = i; break end
        end
    end
    if not dmgIdx then
        for i, a in ipairs(args) do
            if typeof(a) == "number" and a > 0 and a < 1e6 then dmgIdx = i; break end
        end
    end
    return {victim = victim, pIdx = pIdx, partIdx = partIdx, dmgIdx = dmgIdx}
end

local hookOK = false
if hookmetamethod and getnamecallmethod then
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if cap.on and (method == "FireServer" or method == "InvokeServer")
            and typeof(self) == "Instance"
            and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction")) then
            local args = {...}
            local info = scanArgs(args)
            if info then
                cap.remote, cap.args, cap.from = self, args, info.victim
                cap.pIdx, cap.partIdx, cap.dmgIdx = info.pIdx, info.partIdx, info.dmgIdx
                cap.shots += 1
                if cap.mult > 1 and cap.dmgIdx and typeof(args[cap.dmgIdx]) == "number" then
                    args[cap.dmgIdx] = math.max(args[cap.dmgIdx], 1) * cap.mult
                end
                return oldNamecall(self, table.unpack(args))
            end
        end
        return oldNamecall(self, ...)
    end)
    hookOK = true
end

local function buildArgs(target)
    local out = {}
    local tc = target.Character
    for i, a in ipairs(cap.args) do
        local v = a
        if i == cap.pIdx then v = target
        elseif i == cap.partIdx then
            v = tc and (tc:FindFirstChild("Head") or tc:FindFirstChild("HumanoidRootPart")) or a
        elseif i == cap.dmgIdx then v = CONFIG.KillDamage
        elseif typeof(a) == "Instance" then
            if a == cap.from then v = target
            else
                local m = a:FindFirstAncestorOfClass("Model")
                if m and cap.from and Players:GetPlayerFromCharacter(m) == cap.from and tc then
                    v = tc:FindFirstChild(a.Name, true) or a
                end
            end
        end
        out[i] = v
    end
    return out
end

local function fireAt(target)
    if not cap.remote or not cap.remote.Parent or not cap.args or not target.Character then return false end
    local ok = pcall(function()
        if cap.remote:IsA("RemoteEvent") then
            cap.remote:FireServer(table.unpack(buildArgs(target)))
        else
            cap.remote:InvokeServer(table.unpack(buildArgs(target)))
        end
    end)
    return ok
end

--============================= PLAYER ==============================
local pPlayer = addTab("Player", 0)
makeSlider(pPlayer, "Vitesse de marche", 1, 400, 16, function(v) local h = hum(); if h then h.WalkSpeed = v end end)
makeSlider(pPlayer, "Puissance de saut", 20, 400, 50, function(v)
    local h = hum(); if h then h.UseJumpPower = true; h.JumpPower = v end
end)
makeToggle(pPlayer, "Saut infini", false, function(v) state.infJump = v end)
keep(UIS.JumpRequest:Connect(function()
    if state.infJump then local h = hum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end))
makeToggle(pPlayer, "Noclip", false, function(v) state.noclip = v end)
keep(RunService.Stepped:Connect(function()
    if not state.noclip then return end
    local c = char(); if not c then return end
    for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end
end))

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
    flyBG.MaxTorque = Vector3.new(1e6,1e6,1e6); flyBG.P = 3000; flyBG.CFrame = r.CFrame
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

--========================== INVISIBILITÉ ============================
-- Réappliqué CHAQUE FRAME (Heartbeat), pas par une boucle lente :
-- le jeu réécrit la transparence, on la remet avant le rendu.
local invSaved = {}
local invApplied = false

local function hideNode(d)
    if invSaved[d] == nil then
        if d:IsA("BasePart") then invSaved[d] = {"P", d.Transparency}
        elseif d:IsA("BillboardGui") then invSaved[d] = {"B", d.Enabled}
        elseif d:IsA("ParticleEmitter") then invSaved[d] = {"E", d.Enabled}
        else invSaved[d] = {"T", d.Transparency} end
    end
    if d:IsA("BasePart") then
        d.Transparency = 1; d.LocalTransparencyModifier = 1
    elseif d:IsA("BillboardGui") then d.Enabled = false
    elseif d:IsA("ParticleEmitter") then d.Enabled = false
    else d.Transparency = 1 end
end

local function restoreNode(d)
    local o = invSaved[d]
    if not o then return end
    pcall(function()
        if o[1] == "P" then d.Transparency = o[2]; d.LocalTransparencyModifier = 0
        elseif o[1] == "B" then d.Enabled = o[2]
        elseif o[1] == "E" then d.Enabled = o[2]
        else d.Transparency = o[2] end
    end)
    invSaved[d] = nil
end

local function applyInvis()
    local c = char(); if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    if h then pcall(function()
        h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
    end) end
    for _, d in ipairs(c:GetDescendants()) do
        if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") or d:IsA("ParticleEmitter")
            or d:IsA("Trail") or d:IsA("Beam") or d:IsA("BillboardGui") then hideNode(d) end
    end
    local cam = Workspace.CurrentCamera
    if cam then
        for _, d in ipairs(cam:GetChildren()) do
            if d:IsA("BasePart") then hideNode(d)
            elseif d:IsA("Model") or d:IsA("Folder") then
                local n = d.Name:lower()
                if n:find("view") or n:find("arm") or n:find("weapon") or n:find("tool") or n:find("gun") then
                    for _, p in ipairs(d:GetDescendants()) do
                        if p:IsA("BasePart") or p:IsA("BillboardGui") then hideNode(p) end
                    end
                end
            end
        end
    end
    invApplied = true
end

local function clearInvis()
    for d in pairs(invSaved) do restoreNode(d) end
    invSaved = {}
    invApplied = false
    local h = hum()
    if h then pcall(function()
        h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
        h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
    end) end
end

makeToggle(pPlayer, "Invisible (corps + viewmodel)", false, function(v)
    state.invisible = v
    if v then applyInvis(); notify("Invisible ON") else clearInvis(); notify("Invisible OFF") end
end)
-- réapplication agressive : chaque frame
keep(RunService.Heartbeat:Connect(function()
    if state.invisible then pcall(applyInvis) end
end))

--============================ GODMODE ==============================
-- Restauration synchrone sur HealthChanged + Heartbeat : même un
-- one-shot dans la même frame est annulé.
local godHealth = 1e9
local godConn

local function godApply()
    local h = hum(); if not h then return end
    pcall(function()
        h.MaxHealth = godHealth
        h.Health = godHealth
        h.BreakJointsOnDeath = false
    end)
    if godConn then godConn:Disconnect() end
    godConn = h.HealthChanged:Connect(function(v)
        if state.god and v < h.MaxHealth then
            pcall(function() h.Health = h.MaxHealth end)
        end
    end)
end

makeToggle(pPlayer, "Godmode (restauration synchrone)", false, function(v)
    state.god = v
    if v then godApply(); notify("Godmode ON") else
        if godConn then godConn:Disconnect(); godConn = nil end
        notify("Godmode OFF")
    end
end)
keep(RunService.Heartbeat:Connect(function()
    if not state.god then return end
    local h = hum()
    if not h then return end
    if h.MaxHealth ~= godHealth then godApply(); return end
    if h.Health < h.MaxHealth then pcall(function() h.Health = h.MaxHealth end) end
end))
makeLabel(pPlayer, "Godmode : MaxHealth 1e9 + restauration chaque frame et à chaque changement de vie. Tient face aux one-shots. Invisible : forcé chaque frame, y compris en vue FPS.")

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
makeTitle(pAim, "Snap au tir")

local fovCircle = new("Frame", {Size = UDim2.fromOffset(600,600), Position = UDim2.new(0.5,0,0.5,0),
    AnchorPoint = Vector2.new(0.5,0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false}, aimGui)
new("UICorner", {CornerRadius = UDim.new(1,0)}, fovCircle)
stroke(fovCircle, C.accent, 1)

local hud = new("TextLabel", {Size = UDim2.fromOffset(620,18), Position = UDim2.new(0.5,0,0.5,320),
    AnchorPoint = Vector2.new(0.5,0), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 12,
    TextColor3 = C.gold, TextStrokeTransparency = 0.3, Text = "", Visible = false}, aimGui)

local hookDelta = nil
if hookmetamethod and getnamecallmethod then
    local oldIndex
    oldIndex = hookmetamethod(game, "__index", function(self, key)
        local val = oldIndex(self, key)
        if hookDelta and self == UIS and key == "GetMouseDelta" then
            return function(...)
                local _, _, z = val(...)
                return hookDelta[1], hookDelta[2], z
            end
        end
        return val
    end)
end

local scriptableActive = false
local function setScriptable(on)
    if scriptableActive == on then return end
    scriptableActive = on
    local cam = Workspace.CurrentCamera
    if cam then pcall(function()
        cam.CameraType = on and Enum.CameraType.Scriptable or Enum.CameraType.Custom
    end) end
end

local getTarget, applySnap, doSnapShot
local snapTarget, snapUntil = nil, 0

local function syncFovVis() fovCircle.Visible = aim.on and aim.showFov end

local MODES = {"Snap", "Suivi", "Silent"}
local modeBtn
local function setMode(m)
    aim.mode = m
    if modeBtn then modeBtn.Text = "Mode : " .. m end
    setScriptable(false)
    notify("Mode : " .. m)
end
modeBtn = makeButton(pAim, "Mode : Snap", function()
    local i = table.find(MODES, aim.mode) or 1
    setMode(MODES[(i % #MODES) + 1])
end)

local PARTS = {"Auto", "Tête", "Torse", "Le plus proche", "Dynamique"}
local partBtn
partBtn = makeButton(pAim, "Zone visée : Auto", function()
    local i = table.find(PARTS, aim.part) or 1
    aim.part = PARTS[(i % #PARTS) + 1]
    partBtn.Text = "Zone visée : " .. aim.part
end)

makeToggle(pAim, "Aimbot", false, function(v)
    aim.on = v
    hud.Visible = v
    syncFovVis()
    if not v then hud.Text = ""; setScriptable(false); snapTarget = nil; snapUntil = 0 end
    notify(v and "Aimbot ON" or "Aimbot OFF")
end)

makeToggle(pAim, "Snap aussi au clic droit", false, function(v) aim.rightClick = v end)
makeToggle(pAim, "Ignorer les coéquipiers", false, function(v) aim.team = v end)
makeToggle(pAim, "Exiger une ligne de vue", true, function(v) aim.walls = v end)
makeToggle(pAim, "Ignorer les joueurs sous ForceField", true, function(v) aim.ff = v end)
makeToggle(pAim, "Ignorer les joueurs à terre / morts", true, function(v) aim.stateFilter = v end)
makeToggle(pAim, "Afficher le cercle de FOV", true, function(v) aim.showFov = v; syncFovVis() end)
makeToggle(pAim, "FOV réduit avec la distance", false, function(v) aim.fovScale = v end)

makeSlider(pAim, "Champ de visée (deg)", 2, 120, 45, function(v) aim.fovDeg = v end)
makeSlider(pAim, "Maintien après le tir (ms)", 0, 500, 140, function(v) aim.holdMs = v end)
makeSlider(pAim, "Prédiction", 0, 300, 100, function(v) aim.predict = v / 100 end)
makeSlider(pAim, "Vitesse projectile (studs/s)", 50, 3000, 500, function(v) aim.projSpeed = v end)
makeSlider(pAim, "Compensation gravité", 0, 300, 0, function(v) aim.gravity = v / 10 end)
makeSlider(pAim, "Décalage vertical tête", 0, 40, 0, function(v) aim.headOffset = v / 20 end)
makeSlider(pAim, "Distance max (studs)", 100, 5000, 1500, function(v) aim.maxDist = v end)
makeSlider(pAim, "Maintien de la cible (s)", 0, 200, 60, function(v) aim.stick = v / 100 end)
makeSlider(pAim, "Délai de tir (ms)", 30, 900, 120, function(v) aim.shootDelay = v / 1000 end)
makeSlider(pAim, "Durée du clic (ms)", 10, 200, 25, function(v) aim.clickHold = v end)
makeSlider(pAim, "Douceur du suivi", 0, 100, 14, function(v) aim.smooth = v end)
makeSlider(pAim, "Courbe du suivi", 1, 300, 100, function(v) aim.curve = v / 100 end)
makeSlider(pAim, "Zone morte (deg)", 0, 50, 3, function(v) aim.deadzone = v / 10 end)

makeButton(pAim, "Preset Sniper Arena", function()
    setMode("Snap")
    aim.fovDeg = 25; aim.holdMs = 200; aim.gravity = 4; aim.predict = 1.6
    aim.part = "Tête"; partBtn.Text = "Zone visée : Tête"
    notify("Sniper : snap tête, gravité 4")
end)
makeButton(pAim, "Preset RAGE", function()
    setMode("Snap")
    aim.fovDeg = 90; aim.holdMs = 350; aim.part = "Tête"; partBtn.Text = "Zone visée : Tête"
    aim.walls = false
    notify("RAGE : FOV 90, maintien 350")
end)
makeButton(pAim, "Snap sans tirer (test)", function()
    local t = getTarget and getTarget()
    if not t then notify("Aucune cible dans le FOV", true); return end
    applySnap(t.pos)
    notify("Snap sur " .. t.plr.Name)
end)
makeButton(pAim, "Diagnostic aimbot", function()
    local cam = Workspace.CurrentCamera
    local before = cam.CFrame
    pcall(function() cam.CameraType = Enum.CameraType.Scriptable end)
    pcall(function() cam.CFrame = cam.CFrame * CFrame.Angles(0, math.rad(15), 0) end)
    task.wait(0.2)
    local held = (cam.CFrame.LookVector - before.LookVector).Magnitude > 0.05
    pcall(function() cam.CFrame = before; cam.CameraType = Enum.CameraType.Custom end)
    notify(string.format("mmr:%s hook:%s dmg:%s | CFrame tient:%s",
        tostring(mouseRel ~= nil), tostring(hookOK), tostring(cap.remote ~= nil), tostring(held)))
end)
makeLabel(pAim, "Snap : rien ne bouge tant que tu ne tires pas. Au clic, la souris saute sur la cible la plus proche du viseur et un tir part.")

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

local CANDIDATES = {
    Auto = {"Head","UpperTorso","Torso","HumanoidRootPart"}, ["Tête"] = {"Head"},
    Torse = {"UpperTorso","Torso"}, ["Le plus proche"] = {"Head","UpperTorso","Torso","HumanoidRootPart"},
    Dynamique = {"Head","UpperTorso","Torso","HumanoidRootPart"},
}

local function aimPoint(plr)
    local c = plr.Character
    if not c then return nil end
    local order = CANDIDATES[aim.part] or CANDIDATES.Auto
    local camPos = Workspace.CurrentCamera.CFrame.Position
    local camLook = Workspace.CurrentCamera.CFrame.LookVector
    local parts = {}
    for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then parts[d.Name] = d end end
    local found = {}
    for _, name in ipairs(order) do if parts[name] then found[#found+1] = parts[name] end end
    if #found == 0 then
        local h = c:FindFirstChildOfClass("Humanoid")
        if h and h.RootPart then found[1] = h.RootPart end
        if #found == 0 then
            for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then found[1] = d; break end end
        end
    end
    if #found == 0 then return nil end
    if aim.part == "Le plus proche" then
        local best, bestD
        for _, p in ipairs(found) do
            local d = (p.Position - camPos).Magnitude
            if not bestD or d < bestD then best, bestD = p, d end
        end
        return best
    end
    if aim.part == "Dynamique" then
        local best, bestA
        for _, p in ipairs(found) do
            local dir = p.Position - camPos
            if dir.Magnitude > 0.01 then
                local ang = math.deg(math.acos(math.clamp(camLook:Dot(dir.Unit), -1, 1)))
                if not bestA or ang < bestA then best, bestA = p, ang end
            end
        end
        if best and (not aim.walls or isVisible(best)) then return best end
        for _, p in ipairs(found) do if not aim.walls or isVisible(p) then return p end end
        return best
    end
    for _, p in ipairs(found) do if not aim.walls or isVisible(p) then return p end end
    return found[1]
end

local function predictPos(part)
    local pos = part.Position + Vector3.new(0, aim.headOffset, 0)
    if aim.predict <= 0 and aim.gravity <= 0 then return pos end
    local dist = (pos - Workspace.CurrentCamera.CFrame.Position).Magnitude
    local ping = 0
    pcall(function() ping = LP:GetNetworkPing() end)
    local t = (dist / aim.projSpeed) * aim.predict + ping
    pos = pos + part.AssemblyLinearVelocity * t
    if aim.gravity > 0 then pos = pos + Vector3.new(0, 0.5 * aim.gravity * t * t, 0) end
    return pos
end

local function validTarget(plr)
    local c = plr.Character
    if not c then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return false end
    if aim.stateFilter then
        local st = h:GetState()
        if st == Enum.HumanoidStateType.Dead or st == Enum.HumanoidStateType.FallingDown
            or st == Enum.HumanoidStateType.Ragdoll then return false end
    end
    if aim.team and sameTeam(plr) then return false end
    if aim.ff and c:FindFirstChildOfClass("ForceField") then return false end
    local r = h.RootPart or c:FindFirstChild("HumanoidRootPart")
    if not r then return false end
    local mine = hrp()
    if mine and (r.Position - mine.Position).Magnitude > aim.maxDist then return false end
    return true
end

local function angleOf(pos)
    local cam = Workspace.CurrentCamera
    local dir = pos - cam.CFrame.Position
    if dir.Magnitude < 0.01 then return 0 end
    return math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(dir.Unit), -1, 1)))
end

local function fovAt(dist)
    if not aim.fovScale then return aim.fovDeg end
    local k = math.clamp(dist / math.max(aim.maxDist, 1), 0, 1)
    return aim.fovDeg * (1 - k * 0.75)
end

local locked, lockedAt, switchAt = nil, 0, 0

function getTarget()
    local now = os.clock()
    local best, bestScore
    local function consider(plr, forceFov)
        if not validTarget(plr) then return end
        local part = aimPoint(plr)
        if not part then return end
        local pos = predictPos(part)
        local dist = (pos - Workspace.CurrentCamera.CFrame.Position).Magnitude
        local ang = angleOf(pos)
        if ang > (forceFov or fovAt(dist)) then return end
        local score = ang + dist * 0.004
        if plr == locked then score = score * 0.5 end
        if state.target and plr == state.target then score = score * 0.3 end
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
    for _, plr in ipairs(allPlayers()) do consider(plr) end
    if best then
        if locked ~= best.plr then switchAt = now end
        locked = best.plr; lockedAt = now
    elseif locked and (now - lockedAt) > 0.6 then
        locked = nil
    end
    return best
end

function applySnap(pos)
    local cam = Workspace.CurrentCamera
    local vp = cam.ViewportSize
    local sp = cam:WorldToViewportPoint(pos)
    local dx, dy = sp.X - vp.X / 2, sp.Y - vp.Y / 2
    if mouseRel then
        pcall(mouseRel, dx, dy)
    elseif hookOK then
        hookDelta = {dx, dy}
    else
        setScriptable(true)
        pcall(function() cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pos) end)
    end
end

local lastShot, clickIndex = 0, 0
local function shoot(screenPos)
    local now = os.clock()
    if now - lastShot < aim.shootDelay then return end
    lastShot = now
    local p = screenPos
    if not p then
        local ok, loc = pcall(function() return UIS:GetMouseLocation() end)
        p = (ok and loc) or Vector2.new(Workspace.CurrentCamera.ViewportSize.X / 2, Workspace.CurrentCamera.ViewportSize.Y / 2)
    end
    if m1click then pcall(m1click) end
    if m1press and m1release then
        pcall(m1press)
        task.delay(aim.clickHold / 1000, function() pcall(m1release) end)
        return
    end
    local c = char()
    local tool = c and c:FindFirstChildOfClass("Tool")
    if tool then pcall(function() tool:Activate() end) end
    clickIndex += 1
    local idx = clickIndex
    pcall(function()
        VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, idx)
        task.delay(aim.clickHold / 1000, function()
            pcall(function() VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, idx) end)
        end)
    end)
end

function doSnapShot()
    local t = getTarget()
    if not t then return end
    snapTarget = t
    snapUntil = os.clock() + (aim.holdMs / 1000)
    if aim.mode == "Silent" then
        local sp = Workspace.CurrentCamera:WorldToViewportPoint(t.pos)
        shoot(Vector2.new(sp.X, sp.Y))
        return
    end
    applySnap(t.pos)
    task.delay(0.02, function()
        if snapTarget and snapTarget.plr and snapTarget.plr.Character then shoot() end
    end)
end

keep(UIS.InputBegan:Connect(function(input, gp)
    if gp or not aim.on then return end
    local ut = input.UserInputType
    if ut == Enum.UserInputType.MouseButton1 then doSnapShot()
    elseif ut == Enum.UserInputType.MouseButton2 and aim.rightClick then doSnapShot() end
end))

RunService:BindToRenderStep("SQLAim", Enum.RenderPriority.Last.Value, function(dt)
    if not aim.on then return end
    local h = hum()
    if not h or h.Health <= 0 then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)

    if aim.showFov then
        local rpx = math.clamp(math.tan(math.rad(aim.fovDeg)) / math.tan(math.rad(cam.FieldOfView / 2)) * (vp.Y / 2), 4, 4000)
        fovCircle.Size = UDim2.fromOffset(rpx * 2, rpx * 2)
    end

    local now = os.clock()

    if aim.mode == "Suivi" then
        local t = getTarget()
        if not t then hud.Text = "—"; return end
        local alpha = 1 - math.exp(-dt * (110 / math.max(aim.smooth, 1)))
        alpha = math.clamp(alpha, 0.01, 1) ^ (1 / math.max(aim.curve, 0.01))
        local sp = cam:WorldToViewportPoint(t.pos)
        local dx, dy = sp.X - center.X, sp.Y - center.Y
        if mouseRel then pcall(mouseRel, dx * alpha, dy * alpha)
        elseif hookOK then hookDelta = {dx * alpha, dy * alpha}
        else pcall(function() cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, t.pos), alpha) end) end
        hud.Text = string.format("%s | %d st | %.1f°", t.plr.Name, distTo(t.plr), angleOf(t.pos))
        return
    end

    if snapUntil > now and snapTarget and snapTarget.plr.Character then
        local part = snapTarget.part
        if part and part.Parent then
            local pos = predictPos(part)
            applySnap(pos)
            hud.Text = string.format("SNAP %s | %d st | %.1f°", snapTarget.plr.Name, distTo(snapTarget.plr), angleOf(pos))
        end
    elseif snapUntil > 0 and snapUntil <= now then
        snapUntil = 0; snapTarget = nil
        if not mouseRel and not hookOK then setScriptable(false) end
        hud.Text = ""
    else
        hud.Text = "—"
    end
end)

--============================== COMBAT =============================
local pCombat = addTab("Combat", 2)

makeToggle(pCombat, "Kill Aura", false, function(v) state.killAura = v; notify(v and "Kill Aura ON" or "Kill Aura OFF") end)
makeSlider(pCombat, "Rayon de la kill aura", 5, 150, 40, function(v) state.killAuraRadius = v end)
makeToggle(pCombat, "Hitbox expander", false, function(v) state.hitbox = v end)
makeSlider(pCombat, "Taille de la hitbox", 4, 25, 8, function(v) state.hitboxSize = v end)

local hitboxSaved = {}
local function hitboxSet(on)
    for _, plr in ipairs(allPlayers()) do
        local c = plr.Character
        if c then
            for _, nm in ipairs({"Head","HumanoidRootPart","UpperTorso","Torso"}) do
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
    while gui.Parent do task.wait(0.15); if state.hitbox then hitboxSet(true) end end
end))

local function killAllRemote()
    local list = allPlayers()
    if #list == 0 then notify("Personne sur le serveur", true); return false end
    if not cap.remote or not cap.remote.Parent or not cap.args then
        notify("Aucun remote capté", true); return false
    end
    for _ = 1, 2 do
        for _, plr in ipairs(list) do fireAt(plr) end
        task.wait(0.08)
    end
    return true
end

local voidBusy = false
local function voidAll(duration)
    if voidBusy then return end
    voidBusy = true
    local y = (Workspace.FallenPartsDestroyHeight or -500) - 50
    task.spawn(function()
        local t0 = os.clock()
        while os.clock() - t0 < (duration or 2.5) do
            for _, plr in ipairs(allPlayers()) do
                local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if r then r.CFrame = CFrame.new(r.Position.X, y, r.Position.Z) end
            end
            RunService.Heartbeat:Wait()
        end
        voidBusy = false
    end)
end

local function killBrickAll()
    local bricks = {}
    for _, d in ipairs(Workspace:GetDescendants()) do
        local n = d.Name:lower()
        if d:IsA("BasePart") and (n:find("kill", 1, true) or n:find("lava", 1, true)
            or n:find("death", 1, true) or n:find("dead", 1, true)) then
            bricks[#bricks+1] = d
        end
    end
    if #bricks == 0 then return false end
    task.spawn(function()
        local t0 = os.clock()
        while os.clock() - t0 < 2 do
            local i = 0
            for _, plr in ipairs(allPlayers()) do
                local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if r then
                    i += 1
                    local b = bricks[(i % #bricks) + 1]
                    r.CFrame = CFrame.new(b.Position + Vector3.new(0, b.Size.Y / 2 + 3, 0))
                end
            end
            RunService.Heartbeat:Wait()
        end
    end)
    return true
end

local function killAllRafale()
    local cam = Workspace.CurrentCamera
    task.spawn(function()
        local was = cam.CameraType
        pcall(function() cam.CameraType = Enum.CameraType.Scriptable end)
        for _, plr in ipairs(allPlayers()) do
            local c = plr.Character
            local hh = c and c:FindFirstChildOfClass("Humanoid")
            local part = c and (c:FindFirstChild("Head") or (hh and hh.RootPart))
            if hh and hh.Health > 0 and part then
                for _ = 1, 3 do
                    pcall(function() cam.CFrame = CFrame.lookAt(cam.CFrame.Position, part.Position) end)
                    task.wait(0.04)
                    shoot()
                    task.wait(0.1)
                end
            end
        end
        pcall(function() cam.CameraType = was == Enum.CameraType.Scriptable and was or Enum.CameraType.Custom end)
    end)
end

local function survivors()
    local t = {}
    for _, plr in ipairs(allPlayers()) do
        local c = plr.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 then t[#t+1] = plr end
    end
    return t
end

-- Capture automatique : on tire une fois pour enregistrer le remote.
local function autoCapture()
    if cap.remote and cap.remote.Parent and cap.args then return true end
    local t = getTarget()
    if not t then
        local list = allPlayers()
        local best, bestD
        for _, plr in ipairs(list) do
            local d = distTo(plr)
            if d >= 0 and (not bestD or d < bestD) then best, bestD = plr, d end
        end
        if best then
            local c = best.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            local part = c and (c:FindFirstChild("Head") or (h and h.RootPart))
            if part then
                local cam = Workspace.CurrentCamera
                local was = cam.CameraType
                pcall(function() cam.CameraType = Enum.CameraType.Scriptable end)
                pcall(function() cam.CFrame = CFrame.lookAt(cam.CFrame.Position, part.Position) end)
                task.wait(0.06)
                shoot()
                task.wait(0.25)
                pcall(function() cam.CameraType = was end)
            end
        end
    else
        applySnap(t.pos)
        task.wait(0.05)
        shoot()
        task.wait(0.3)
    end
    return cap.remote ~= nil and cap.args ~= nil
end

local function killEverybody()
    task.spawn(function()
        if not (cap.remote and cap.args) then
            notify("Capture du remote de tir...")
            if not autoCapture() then
                notify("Pas de remote — équipe-toi d'une arme et tire une fois", true)
            end
        end
        if cap.remote and cap.args then
            for _ = 1, 4 do
                for _, plr in ipairs(allPlayers()) do fireAt(plr) end
                task.wait(0.14)
            end
        end
        local s = survivors()
        if #s > 0 then
            notify(#s .. " survivant(s) — rafale de rattrapage")
            killAllRafale()
            task.wait(0.6)
            s = survivors()
        end
        if #s > 0 then killBrickAll(); task.wait(0.4); s = survivors() end
        if #s > 0 then voidAll(2); task.wait(0.5); s = survivors() end
        notify(#s == 0 and "Tout le monde est mort" or (#s .. " encore debout"), #s > 0)
    end)
end

makeTitle(pCombat, "Kill tout le monde")
local statusLbl = makeLabel(pCombat, "Remote : en attente")

makeButton(pCombat, "KILL TOUT LE MONDE (1 clic)", killEverybody, C.red)

makeToggle(pCombat, "Hook de dégâts (auto)", true, function(v) cap.on = v; notify(v and "Hook dégâts ON" or "Hook dégâts OFF") end)
makeSlider(pCombat, "Multiplicateur de dégâts", 1, 100000, 1000, function(v) cap.mult = v end)
makeButton(pCombat, "Capturer le remote maintenant", function()
    notify("Tire une fois sur un ennemi...")
    cap.on = true
end, C.accent)
makeButton(pCombat, "KILL ALL (remote capturé)", function()
    if killAllRemote() then notify("Remote envoyé sur tout le monde") end
end, C.accent)
makeButton(pCombat, "KILL ALL (rafale caméra)", function() killAllRafale(); notify("Rafale") end, C.accent)
makeButton(pCombat, "KILL ALL (kill bricks)", function()
    if killBrickAll() then notify("Kill bricks") else notify("Aucune kill brick", true) end
end, C.accent)
makeButton(pCombat, "KILL ALL (void)", function() voidAll(2.5); notify("Void") end, C.accent)

keep(task.spawn(function()
    while gui.Parent do
        task.wait(0.3)
        if cap.remote and cap.remote.Parent then
            statusLbl.Text = string.format("Remote : %s | %d arg(s) | dmgIdx %s | ×%d",
                cap.remote.Name, #(cap.args or {}), tostring(cap.dmgIdx), cap.mult)
        elseif cap.on then
            statusLbl.Text = "Remote : en attente — tire une fois"
        else
            statusLbl.Text = "Remote : hook désactivé"
        end
    end
end))

-- Kill aura : passe par le remote (vrai dégât serveur), pas par Health.
keep(task.spawn(function()
    while gui.Parent do
        task.wait(0.12)
        if state.killAura then
            local mine = hrp()
            if mine then
                for _, plr in ipairs(allPlayers()) do
                    local c = plr.Character
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    local hh = c and c:FindFirstChildOfClass("Humanoid")
                    if r and hh and hh.Health > 0 and (r.Position - mine.Position).Magnitude <= state.killAuraRadius then
                        if not (aim.team and sameTeam(plr)) then
                            if not fireAt(plr) then hh.Health = 0 end
                        end
                    end
                end
            end
        end
    end
end))

-- TP : pin continu pour que ça tienne plus d'une frame.
local pinUntil, pinActive = 0, false
local function pinPlayers(duration)
    pinUntil = os.clock() + (duration or 2)
    if pinActive then return end
    pinActive = true
    task.spawn(function()
        while os.clock() < pinUntil do
            local mine = hrp()
            if not mine then break end
            local i = 0
            for _, plr in ipairs(allPlayers()) do
                local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if r then
                    i += 1
                    local ang = i * (math.pi * 2 / math.max(#allPlayers(), 1))
                    r.CFrame = mine.CFrame + Vector3.new(math.cos(ang) * 6, 0, math.sin(ang) * 6)
                end
            end
            RunService.Heartbeat:Wait()
        end
        pinActive = false
    end)
end

makeTitle(pCombat, "Utilitaires")
makeButton(pCombat, "TP tout le monde sur moi (pin 2 s)", function()
    pinPlayers(2); notify("Pin 2 s")
end)
makeButton(pCombat, "TP tout le monde sur moi (pin 6 s)", function()
    pinPlayers(6); notify("Pin 6 s")
end)
makeButton(pCombat, "Geler tout le monde", function()
    for _, plr in ipairs(allPlayers()) do
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then r.Anchored = true end
    end
    notify("Gelés")
end)
makeButton(pCombat, "Dégeler tout le monde", function()
    for _, plr in ipairs(allPlayers()) do
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then r.Anchored = false end
    end
    notify("Dégelés")
end)
makeLabel(pCombat, "Le pin TP tient les joueurs à tes pieds en continu. Si le jeu est autoritaire côté serveur, ils reviennent à leur place dès l'arrêt : c'est le pin qui les tient, pas le serveur.")

--============================== GAME ===============================
local pGame = addTab("Game", 3)
makeButton(pGame, "Se TP à la base du staff", function()
    local r = hrp(); if not r then return end
    r.CFrame = CONFIG.StaffBaseCFrame + Vector3.new(0,3,0); notify("TP base staff")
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
    local animator = h:FindFirstChildOfClass("Animator"); if not animator then return end
    for _, id in ipairs(ids) do
        local a = Instance.new("Animation"); a.AnimationId = "rbxassetid://" .. id
        local ok, t = pcall(function() return animator:LoadAnimation(a) end)
        if ok and t then t.Looped = true; t:Play(); currentAnims[#currentAnims+1] = t end
    end
    notify("Pack : " .. name)
end
local animGrid = new("Frame", {Size = UDim2.new(1,0,0,190), BackgroundTransparency = 1}, pGame)
new("UIGridLayout", {CellSize = UDim2.fromOffset(98,26), CellPadding = UDim2.fromOffset(5,5),
    SortOrder = Enum.SortOrder.LayoutOrder}, animGrid)
for _, pack in ipairs(ANIM_PACKS) do makeButton(animGrid, pack[1], function() playPack(pack[1], pack[2]) end) end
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
    end
    local adi = LP:FindFirstChildOfClass("AudioDeviceInput")
    if not adi then
        local ok, o = pcall(function() return Instance.new("AudioDeviceInput") end)
        if ok and o then adi = o; adi.Parent = LP end
    end
    if adi then pcall(function()
        adi.Muted = false; adi.Volume = 1
        adi.VoiceActivityDetectionMode = Enum.VoiceActivityDetectionMode.AudioActivity
    end) end
end
local vcRunning = false
makeToggle(pVc, "Anti ban Voice Chat", false, function(v)
    state.antivc = v
    if v then
        vcFix()
        if not vcRunning then
            vcRunning = true
            task.spawn(function()
                while state.antivc do task.wait(1.5); if state.antivc then pcall(vcFix) end end
                vcRunning = false
            end)
        end
        notify("Anti VC ban ON")
    else notify("Anti VC ban OFF") end
end)
makeButton(pVc, "Fix Voice immédiat", function() vcFix(); notify("VoiceChat relancé") end)

--============================== TROLL ==============================
local pTroll = addTab("Troll", 5)
local function targetPlayer()
    if state.target and state.target.Parent then return state.target end
    notify("Sélectionne une cible dans Target", true)
    return nil
end
makeButton(pTroll, "Voler le skin de la cible", function()
    local t = targetPlayer(); if not t then return end
    local h = t.Character and t.Character:FindFirstChildOfClass("Humanoid")
    local myH = hum(); if not h or not myH then return end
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
    local m = hrp(); if r and m then r.CFrame = m.CFrame + Vector3.new(3,0,0) end
end)
makeButton(pTroll, "Propulser la cible dans le ciel", function()
    local t = targetPlayer(); if not t then return end
    local r = t.Character and t.Character:FindFirstChild("HumanoidRootPart")
    if r then r.CFrame = r.CFrame + Vector3.new(0,250,0) end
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
                        o.info.Text = (d >= 0 and (d .. " st") or "?") .. (hh and ("  " .. math.floor(hh.Health) .. "hp") or "")
                        if hh then o.bar.Size = UDim2.fromScale(math.clamp(hh.Health / math.max(hh.MaxHealth,1), 0, 1), 1) end
                        o.bb.Enabled = (d < CONFIG.EspMaxDist)
                    end
                end
            end
        end
    end)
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
    if c then beacon = new("Highlight", {FillColor = C.gold, FillTransparency = 0.7,
        OutlineColor = C.gold, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, c) end
    targLabel.Text = plr.Name .. " | " .. distTo(plr) .. " st"
    notify("Cible : " .. plr.Name)
end
local function refreshTarg()
    for _, c in ipairs(targList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
    for _, plr in ipairs(allPlayers()) do
        local b = new("TextButton", {Size = UDim2.new(1,-6,0,26), BackgroundColor3 = C.card, BorderSizePixel = 0,
            Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = C.txt, Text = plr.Name,
            TextXAlignment = Enum.TextXAlignment.Left}, targList)
        corner(b, 6); new("UIPadding", {PaddingLeft = UDim.new(0,8)}, b)
        b.MouseButton1Click:Connect(function() setTarget(plr) end)
    end
    targList.CanvasSize = UDim2.new(0,0,0, #allPlayers() * 30)
end
refreshTarg()
keep(Players.PlayerAdded:Connect(function() task.wait(0.5) refreshTarg() end))
keep(Players.PlayerRemoving:Connect(function() task.wait(0.5) refreshTarg() end))
makeButton(pTarg, "Retirer la cible", function()
    if beacon then pcall(function() beacon:Destroy() end); beacon = nil end
    state.target = nil; targLabel.Text = "Aucune cible sélectionnée."
end)

--============================== AUTRES =============================
local pOther = addTab("Autres", 8)
local function loadRemote(url, name)
    notify("Chargement " .. name)
    local ok = pcall(function() loadstring(game:HttpGet(url))() end)
    notify(ok and (name .. " chargé") or ("Échec " .. name), not ok)
end
makeButton(pOther, "Infinity Yield", function()
    loadRemote("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source", "IY")
end)
makeButton(pOther, "Nameless Admin", function()
    loadRemote("https://raw.githubusercontent.com/NotApro/nameless/main/nameless", "Nameless")
end)
makeButton(pOther, "Copier le JobId", function()
    pcall(function() setclipboard(tostring(game.JobId)) end); notify("JobId copié")
end)

--============================= STARTUP =============================
pPlayer.Visible = true
tabBtns["Player"].BackgroundColor3 = C.card
tabBtns["Player"].TextColor3 = C.txt

CAS:BindActionAtPriority("SQLToggle", function(_, st)
    if st == Enum.UserInputState.Begin then setMenu(not gui.Enabled); return Enum.ContextActionResult.Sink end
    return Enum.ContextActionResult.Pass
end, false, 3000, Enum.KeyCode.F1)

LP.CharacterAdded:Connect(function(c)
    c:WaitForChild("Humanoid")
    task.wait(0.6)
    scriptableActive = false
    if state.fly then stopFly(); task.wait(0.1); startFly() end
    if state.invisible then invSaved = {}; applyInvis() end
    if state.god then godApply() end
end)

notify("SQL Panel build 9 — F1 pour masquer")
print("[SQL Panel] build 9")
