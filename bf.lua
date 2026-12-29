-- ============================================
-- Delta X | Blox Fruits v3
-- Auto Spin + Auto Take + Auto Store
-- Dengan UI (draggable, toggles, start/stop)
-- ============================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local lp = Players.LocalPlayer

-- ═══════════════════════════════════════════
-- STATE
-- ═══════════════════════════════════════════
local STATE = {
    RUNNING   = false,
    SPIN      = true,
    TAKE      = true,
    STORE     = true,
    AUTO_TP   = true,
    CD        = 10,
    CYCLE     = 0,
    DEBUG     = false,
}

-- ═══════════════════════════════════════════
-- REMOTE SCANNER
-- ═══════════════════════════════════════════
local function getAllRemotes()
    local results = {}
    for _, child in ipairs(game.ReplicatedStorage:GetDescendants()) do
        if child:IsA("RemoteEvent") or child:IsA("RemoteFunction") then
            table.insert(results, child)
        end
    end
    return results
end

local cachedRemotes = getAllRemotes()

local function findRemote(keywords)
    for _, v in ipairs(cachedRemotes) do
        local name = v.Name:lower()
        for _, kw in ipairs(keywords) do
            if name:find(kw:lower(), 1, true) then
                return v
            end
        end
    end
    return nil
end

local function tryFire(keywordGroups, ...)
    for _, keywords in ipairs(keywordGroups) do
        local r = findRemote(keywords)
        if r then
            local ok, err = pcall(function()
                if r:IsA("RemoteFunction") then
                    r:InvokeServer(...)
                else
                    r:FireServer(...)
                end
            end)
            if ok then return true, r
            else warn("[DX] Fire gagal: " .. r.Name .. " → " .. tostring(err)) end
        end
    end
    return false, nil
end

-- ═══════════════════════════════════════════
-- GAME ACTIONS
-- ═══════════════════════════════════════════
local function doSpin()
    local ok, r = tryFire(
        {{"spin"},{"startspin"},{"dobspin"},{"dospin"},{"spinbutton"}},
        "Biasa"
    )
    if not ok then ok, r = tryFire({{"spin"},{"startspin"},{"dobspin"}}) end
    if ok then return true, r.Name
    else return false, nil end
end

local function findFruits()
    local fruits = {}
    -- Method 1: Attribute
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Part") or obj:IsA("Model") then
            if obj:GetAttribute("Fruit") or obj:GetAttribute("IsFruit")
               or obj:GetAttribute("FruitName") then
                table.insert(fruits, obj)
            end
        end
    end
    -- Method 2: Folder
    if #fruits == 0 then
        for _, fname in ipairs({"Fruits","FruitSpawns","Spawns","FruitSpawner"}) do
            local folder = workspace:FindFirstChild(fname)
            if folder then
                for _, c in ipairs(folder:GetChildren()) do
                    if c:IsA("Part") or c:IsA("Model") then
                        table.insert(fruits, c)
                    end
                end
            end
        end
    end
    -- Method 3: Name keyword
    if #fruits == 0 then
        local kws = {"fruit","bush","flame","dark","magma","rainbow","venom",
                     "ghost","yeti","elephant","rubber","smoke","blade","silk","chop"}
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Part") or obj:IsA("MeshPart") then
                local n = obj.Name:lower()
                for _, kw in ipairs(kws) do
                    if n:find(kw, 1, true) then
                        table.insert(fruits, obj)
                        break
                    end
                end
            end
        end
    end
    return fruits
end

local function teleportToFruit(fruit)
    local char = lp.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    local target
    if fruit:IsA("BasePart") then target = fruit.Position
    elseif fruit:IsA("Model") then
        local p = fruit:FindFirstChildWhichIsA("BasePart")
        if p then target = p.Position end
    end
    if target then
        pcall(function() root.CFrame = CFrame.new(target + Vector3.new(0, 3, 0)) end)
        return true
    end
    return false
end

local function doTake()
    local fruit = nil
    for _ = 1, 15 do
        local fruits = findFruits()
        if #fruits > 0 then fruit = fruits[1] break end
        task.wait(1)
    end
    if not fruit then return false end

    if STATE.AUTO_TP then
        teleportToFruit(fruit)
        task.wait(0.5)
    end

    local ok, r = tryFire(
        {{"fruittouched"},{"ontouched"},{"takefruit"},{"collectfruit"},{"take"},{"collect"}},
        fruit
    )
    if not ok then ok, r = tryFire({{"takefruit"},{"collect"},{"take"}}) end
    return ok
end

local function doStore()
    local ok, r = tryFire(
        {{"storefruit"},{"store"},{"bank"},{"deposit"},{"stash"}}
    )
    if not ok then ok, r = tryFire({{"store"},{"bank"},{"stash"}}) end
    return ok
end

-- ═══════════════════════════════════════════
-- MAIN LOOP
-- ═══════════════════════════════════════════
local function mainLoop()
    while STATE.RUNNING do
        STATE.CYCLE = STATE.CYCLE + 1

        if STATE.SPIN then doSpin() end
        task.wait(STATE.CD)

        if STATE.TAKE then doTake() end
        task.wait(1)

        if STATE.STORE then doStore() end
        task.wait(3)
    end
end

-- ═══════════════════════════════════════════
-- UI
-- ═══════════════════════════════════════════
local COLORS = {
    BG        = Color3.fromRGB(18, 18, 24),
    BG_LIGHT  = Color3.fromRGB(28, 28, 38),
    ACCENT    = Color3.fromRGB(100, 200, 255),
    ACCENT2   = Color3.fromRGB(160, 100, 255),
    TEXT      = Color3.fromRGB(220, 220, 230),
    TEXT_DIM  = Color3.fromRGB(140, 140, 160),
    GREEN     = Color3.fromRGB(80, 220, 120),
    RED       = Color3.fromRGB(240, 80, 80),
    BORDER    = Color3.fromRGB(50, 50, 70),
}

local function roundCorner(corner, radius)
    corner.CornerRadius = UDim.new(0, radius)
end

local function makeUI()
    -- SCREEN GUI
    local gui = Instance.new("ScreenGui")
    gui.Name = "DeltaX_UI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = lp:WaitForChild("PlayerGui")

    -- MAIN FRAME
    local frame = Instance.new("Frame")
    frame.Name = "Main"
    frame.Size = UDim2.fromOffset(320, 420)
    frame.Position = UDim2.new(0.02, 0, 0.05, 0)
    frame.BackgroundColor3 = COLORS.BG
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Parent = gui

    local frameCorner = Instance.new("UICorner", frame)
    roundCorner(frameCorner, 12)

    local frameStroke = Instance.new("UIStroke", frame)
    frameStroke.Color = COLORS.BORDER
    frameStroke.Thickness = 1

    -- TITLE BAR
    local titleBar = Instance.new("Frame")
    titleBar.Name = "TitleBar"
    titleBar.Size = UDim2.new(1, 0, 0, 36)
    titleBar.BackgroundColor3 = COLORS.BG_LIGHT
    titleBar.BorderSizePixel = 0
    titleBar.Parent = frame

    local titleCorner = Instance.new("UICorner", titleBar)
    roundCorner(titleCorner, 12)
    -- Flat bottom corners
    local tc2 = Instance.new("UICorner")
    tc2.CornerRadius = UDim.new(0, 0)
    -- (Roblox UICorner doesn't support per-corner, use 2 frames or accept slight roundness)

    local titleText = Instance.new("TextLabel")
    titleText.Name = "Title"
    titleText.Size = UDim2.new(1, -20, 0, 36)
    titleText.Position = UDim2.new(0, 12, 0, 0)
    titleText.BackgroundTransparency = 1
    titleText.Text = "  ⚡ Delta X  |  Blox Fruits"
    titleText.TextColor3 = COLORS.ACCENT
    titleText.Font = Enum.Font.GothamBold
    titleText.TextSize = 15
    titleText.TextXAlignment = Enum.TextXAlignment.Left
    titleText.Parent = titleBar

    -- CLOSE BUTTON
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "Close"
    closeBtn.Size = UDim2.fromOffset(24, 24)
    closeBtn.Position = UDim2.new(1, -28, 0, 6)
    closeBtn.BackgroundColor3 = COLORS.RED
    closeBtn.BorderSizePixel = 0
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = Color3.new(1,1,1)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 14
    closeBtn.Parent = titleBar

    local closeCorner = Instance.new("UICorner", closeBtn)
    roundCorner(closeCorner, 6)

    -- DRAGGABLE
    local dragging, dragInput, dragStart, startPos
    local function update(input)
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
                                   startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
    titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
           or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
        end
    end)
    titleBar.InputChanged:Connect(function(input)
        if dragging then
            if input.UserInputType == Enum.UserInputType.MouseMovement
               or input.UserInputType == Enum.UserInputType.Touch then
                update(input)
            end
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
           or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    closeBtn.MouseButton1Click:Connect(function()
        STATE.RUNNING = false
        task.spawn(function() gui:Destroy() end)
    end)

    -- ═══ CONTENT AREA ═══
    local content = Instance.new("ScrollingFrame")
    content.Name = "Content"
    content.Size = UDim2.new(1, -16, 1, -50)
    content.Position = UDim2.new(0, 8, 0, 44)
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.ScrollBarThickness = 4
    content.ScrollBarImageColor3 = COLORS.ACCENT
    content.CanvasSize = UDim2.new(0, 0, 0, 0)
    content.AutomaticCanvasSize = Enum.AutomaticSize.Y
    content.Parent = frame

    local layout = Instance.new("UIListLayout", content)
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder

    -- helper: make a toggle row
    local rowOrder = 0
    local function makeToggle(label, defaultVal, key)
        rowOrder = rowOrder + 1
        local row = Instance.new("Frame")
        row.LayoutOrder = rowOrder
        row.Size = UDim2.new(1, 0, 0, 36)
        row.BackgroundColor3 = COLORS.BG_LIGHT
        row.BorderSizePixel = 0
        row.Parent = content

        local rc = Instance.new("UICorner", row)
        roundCorner(rc, 8)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -44, 0, 36)
        lbl.BackgroundTransparency = 1
        lbl.Text = "  " .. label
        lbl.TextColor3 = COLORS.TEXT
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 13
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = row

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.fromOffset(28, 22)
        btn.Position = UDim2.new(1, -34, 0.5, -11)
        btn.BackgroundColor3 = defaultVal and COLORS.GREEN or COLORS.RED
        btn.BorderSizePixel = 0
        btn.Text = defaultVal and "ON" or "OFF"
        btn.TextColor3 = Color3.new(1,1,1)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.Parent = row

        local bc = Instance.new("UICorner", btn)
        roundCorner(bc, 6)

        btn.MouseButton1Click:Connect(function()
            STATE[key] = not STATE[key]
            btn.BackgroundColor3 = STATE[key] and COLORS.GREEN or COLORS.RED
            btn.Text = STATE[key] and "ON" or "OFF"
        end)

        return row
    end

    -- helper: make slider
    local function makeSlider(label, min, max, defaultVal, key)
        rowOrder = rowOrder + 1
        local row = Instance.new("Frame")
        row.LayoutOrder = rowOrder
        row.Size = UDim2.new(1, 0, 0, 44)
        row.BackgroundColor3 = COLORS.BG_LIGHT
        row.BorderSizePixel = 0
        row.Parent = content

        local rc = Instance.new("UICorner", row)
        roundCorner(rc, 8)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -60, 0, 20)
        lbl.Position = UDim2.new(0, 10, 0, 2)
        lbl.BackgroundTransparency = 1
        lbl.Text = label
        lbl.TextColor3 = COLORS.TEXT
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = row

        local valLabel = Instance.new("TextLabel")
        valLabel.Size = UDim2.new(0, 50, 0, 18)
        valLabel.Position = UDim2.new(1, -60, 0, 3)
        valLabel.BackgroundTransparency = 1
        valLabel.Text = tostring(defaultVal)
        valLabel.TextColor3 = COLORS.ACCENT
        valLabel.Font = Enum.Font.GothamBold
        valLabel.TextSize = 12
        valLabel.TextXAlignment = Enum.TextXAlignment.Right
        valLabel.Parent = row

        -- Track
        local track = Instance.new("Frame")
        track.Size = UDim2.new(1, -20, 0, 6)
        track.Position = UDim2.new(0, 10, 0, 28)
        track.BackgroundColor3 = COLORS.BG
        track.BorderSizePixel = 0
        track.Parent = row
        local tc = Instance.new("UICorner", track)
        roundCorner(tc, 3)

        local pct = (defaultVal - min) / (max - min)
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(pct, 0, 1, 0)
        fill.BackgroundColor3 = COLORS.ACCENT
        fill.BorderSizePixel = 0
        fill.Parent = track
        local fc = Instance.new("UICorner", fill)
        roundCorner(fc, 3)

        -- Invisible hit area
        local hit = Instance.new("TextButton")
        hit.Size = UDim2.new(1, -20, 0, 16)
        hit.Position = UDim2.new(0, 10, 0, 24)
        hit.BackgroundTransparency = 1
        hit.Text = ""
        hit.AutomaticSize = Enum.AutomaticSize.X
        hit.Parent = row

        local function setVal(x)
            local rel = math.clamp((x - (hit.AbsolutePosition.X)) / hit.AbsoluteSize.X, 0, 1)
            local v = math.round(min + rel * (max - min))
            STATE[key] = v
            fill.Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
            valLabel.Text = tostring(v)
        end

        hit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
               or input.UserInputType == Enum.UserInputType.Touch then
                setVal(input.Position.X)
                local conn
                conn = hit.InputChanged:Connect(function(i2)
                    if i2.UserInputType == Enum.UserInputType.MouseMovement
                       or i2.UserInputType == Enum.UserInputType.Touch then
                        setVal(i2.Position.X)
                    end
                end)
                UserInputService.InputEnded:Connect(function(i3)
                    if i3.UserInputType == Enum.UserInputType.MouseButton1
                       or i3.UserInputType == Enum.UserInputType.Touch then
                        conn:Disconnect()
                    end
                end)
            end
        end)

        return row
    end

    -- ═══ BUILD UI ROWS ═══
    -- Separator
    rowOrder = rowOrder + 1
    local sep1 = Instance.new("TextLabel")
    sep1.LayoutOrder = rowOrder
    sep1.Size = UDim2.new(1, 0, 0, 16)
    sep1.BackgroundTransparency = 1
    sep1.Text = "── ACTIONS ──"
    sep1.TextColor3 = COLORS.TEXT_DIM
    sep1.Font = Enum.Font.Gotham
    sep1.TextSize = 11
    sep1.Parent = content

    makeToggle("Auto Spin",     STATE.SPIN,  "SPIN")
    makeToggle("Auto Take",     STATE.TAKE,  "TAKE")
    makeToggle("Auto Store",    STATE.STORE, "STORE")
    makeToggle("Auto Teleport", STATE.AUTO_TP, "AUTO_TP")

    -- Separator
    rowOrder = rowOrder + 1
    local sep2 = Instance.new("TextLabel")
    sep2.LayoutOrder = rowOrder
    sep2.Size = UDim2.new(1, 0, 0, 16)
    sep2.BackgroundTransparency = 1
    sep2.Text = "── SETTINGS ──"
    sep2.TextColor3 = COLORS.TEXT_DIM
    sep2.Font = Enum.Font.Gotham
    sep2.TextSize = 11
    sep2.Parent = content

    makeSlider("Cooldown (sec)", 2, 30, STATE.CD, "CD")

    -- Separator
    rowOrder = rowOrder + 1
    local sep3 = Instance.new("TextLabel")
    sep3.LayoutOrder = rowOrder
    sep3.Size = UDim2.new(1, 0, 0, 16)
    sep3.BackgroundTransparency = 1
    sep3.Text = "── STATUS ──"
    sep3.TextColor3 = COLORS.TEXT_DIM
    sep3.Font = Enum.Font.Gotham
    sep3.TextSize = 11
    sep3.Parent = content

    -- Status label
    rowOrder = rowOrder + 1
    local statusLbl = Instance.new("TextLabel")
    statusLbl.LayoutOrder = rowOrder
    statusLbl.Size = UDim2.new(1, 0, 0, 24)
    statusLbl.BackgroundColor3 = COLORS.BG_LIGHT
    statusLbl.BorderSizePixel = 0
    statusLbl.Text = "  ●  Stopped  |  Cycle: 0"
    statusLbl.TextColor3 = COLORS.RED
    statusLbl.Font = Enum.Font.GothamMedium
    statusLbl.TextSize = 12
    statusLbl.TextXAlignment = Enum.TextXAlignment.Left
    statusLbl.Parent = content
    local stc = Instance.new("UICorner", statusLbl)
    roundCorner(stc, 6)

    -- ═══ START / STOP BUTTON ═══
    rowOrder = rowOrder + 1
    local runBtn = Instance.new("TextButton")
    runBtn.LayoutOrder = rowOrder
    runBtn.Size = UDim2.new(1, 0, 0, 40)
    runBtn.BackgroundColor3 = COLORS.ACCENT
    runBtn.BorderSizePixel = 0
    runBtn.Text = "▶  START"
    runBtn.TextColor3 = COLORS.BG
    runBtn.Font = Enum.Font.GothamBold
    runBtn.TextSize = 15
    runBtn.Parent = content

    local rbc = Instance.new("UICorner", runBtn)
    roundCorner(rbc, 8)

    runBtn.MouseButton1Click:Connect(function()
        if not STATE.RUNNING then
            STATE.RUNNING = true
            STATE.CYCLE = 0
            runBtn.Text = "⏸  STOP"
            runBtn.BackgroundColor3 = COLORS.ACCENT2
            statusLbl.TextColor3 = COLORS.GREEN
            statusLbl.Text = "  ●  Running  |  Cycle: 0"
            task.spawn(mainLoop)
        else
            STATE.RUNNING = false
            runBtn.Text = "▶  START"
            runBtn.BackgroundColor3 = COLORS.ACCENT
            statusLbl.TextColor3 = COLORS.RED
            statusLbl.Text = "  ●  Stopped  |  Cycle: " .. STATE.CYCLE
        end
    end)

    -- Update status label every cycle
    task.spawn(function()
        while true do
            task.wait(1)
            if STATE.RUNNING then
                statusLbl.Text = "  ●  Running  |  Cycle: " .. STATE.CYCLE
            end
        end
    end)

    return gui, runBtn, statusLbl
end

-- ═══════════════════════════════════════════
-- INIT
-- ═══════════════════════════════════════════
print("[Delta X] v3 loading...")
local ui = makeUI()
print("[Delta X] ✓ UI siap. Klik START untuk jalankan.")
