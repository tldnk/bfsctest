-- ============================================
-- Delta X | Blox Fruits
-- Auto Spin + Auto Take + Auto Store
-- v2.0 (complete)
-- ============================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer

-- ═══════════════════════════════════════════
-- CONFIG
-- ═══════════════════════════════════════════
local CONFIG = {
    SPIN    = true,          -- Auto spin
    TAKE    = true,          -- Auto collect fruit
    STORE   = true,          -- Auto store fruit
    CD      = 10,            -- Cooldown antar spin (detik)
    DEBUG   = false,         -- true = print semua remote yang tersedia
    AUTO_TP = true,          -- Auto teleport ke fruit
    BIASA   = true,          -- Spin biome biasa (false = bos)
    BIASA_SPIN = "Biasa",    -- Nama spin biasa
    BIASA_BOS  = "Bos",      -- Nama spin bos
}

-- ═══════════════════════════════════════════
-- REMOTE SCANNER
-- ═══════════════════════════════════════════
local function getAllRemotes()
    local results = {}
    local function scanContainer(container)
        for _, child in ipairs(container:GetDescendants()) do
            if child:IsA("RemoteEvent") or child:IsA("RemoteFunction") then
                table.insert(results, child)
            end
        end
    end
    -- HANYA ReplicatedStorage (bukan ServerScriptService!)
    scanContainer(game.ReplicatedStorage)
    return results
end

local cachedRemotes = getAllRemotes()
print(("[Delta X] Ditemukan %d remotes di ReplicatedStorage"):format(#cachedRemotes))

-- ===== DEBUG: Print semua remote =====
if CONFIG.DEBUG then
    print("\n========== REMOTE LIST ==========")
    for i, r in ipairs(cachedRemotes) do
        print(string.format("  %d. %-30s | %s | Path: %s",
            i, r.Name, r.ClassName, r:GetFullName()))
    end
    print("==============================\n")
end

-- ═══════════════════════════════════════════
-- REMOTE HELPERS
-- ═══════════════════════════════════════════

--- Cari remote berdasarkan daftar keyword (plain search, case-insensitive)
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

--- Fire remote dengan parameter. Coba beberapa kemungkinan nama.
--- @param keywordGroups table  array of arrays of keywords
--- @vararg ...  parameter(s) untuk fire
--- @return boolean ok, RemoteBase|nil remote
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
            if ok then
                return true, r
            else
                warn("[Delta X] Fire gagal di " .. r.Name .. ": " .. tostring(err))
            end
        end
    end
    return false, nil
end

-- ═══════════════════════════════════════════
-- FRUIT DETECTION
-- ═══════════════════════════════════════════

--- Cari fruit yang baru spawn di workspace
local function findFruits()
    local fruits = {}

    -- Method 1: Cek attribute "Fruit" / "IsFruit" / "FruitName"
    for _, obj in ipairs(workspace:GetDescendants()) do
        if (obj:IsA("Part") or obj:IsA("MeshPart") or obj:IsA("Model")) then
            local fruitAttr =
                obj:GetAttribute("Fruit") or
                obj:GetAttribute("IsFruit") or
                obj:GetAttribute("FruitName") or
                obj:GetAttribute("fruit")
            if fruitAttr then
                table.insert(fruits, obj)
            end
        end
    end

    -- Method 2: Cek folder bernama "Fruits" / "Spawns" di workspace
    if #fruits == 0 then
        local spawnFolders = {"Fruits", "FruitSpawns", "Spawns", "FruitSpawner"}
        for _, fname in ipairs(spawnFolders) do
            local folder = workspace:FindFirstChild(fname)
            if folder then
                for _, child in ipairs(folder:GetChildren()) do
                    if child:IsA("Part") or child:IsA("Model") then
                        table.insert(fruits, child)
                    end
                end
            end
        end
    end

    -- Method 3: Scan part yang punya CanTouch + nama mengandung fruit keyword
    if #fruits == 0 then
        local keywords = {
            "fruit", "spawn", "bush", "ice_fruit", "flame",
            "dark", "light", "magma", "rainbow", "shadow",
            "venom", "spirit", "ghost", "yeti", "elephant",
            "rubber", "smoke", "blade", "silk", "chop",
            "sword", "double", "triple", "yeti"
        }
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Part") or obj:IsA("MeshPart") then
                local n = obj.Name:lower()
                for _, kw in ipairs(keywords) do
                    if n:find(kw, 1, true) and obj.CanTouch then
                        table.insert(fruits, obj)
                        break
                    end
                end
            end
        end
    end

    return fruits
end

-- ═══════════════════════════════════════════
-- TELEPORT HELPER
-- ═══════════════════════════════════════════
local function teleportToFruit(fruit)
    local character = lp.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return false end

    local target
    if fruit:IsA("BasePart") then
        target = fruit.Position
    elseif fruit:IsA("Model") then
        local hrp = fruit:FindFirstChild("HumanoidRootPart")
        if hrp then
            target = hrp.Position
        else
            local part = fruit:FindFirstChildWhichIsA("BasePart")
            if part then target = part.Position end
        end
    end

    if target then
        pcall(function()
            root.AssemblyLinearVelocity = CFrame.new(target + Vector3.new(0, 3, 0))
        end)
        return true
    end
    return false
end

-- ═══════════════════════════════════════════
-- MAIN ACTIONS
-- ═══════════════════════════════════════════

--- 1. SPIN
local function doSpin()
    local spinType = CONFIG.BIASA and CONFIG.BIASA_SPIN or CONFIG.BIASA_BOS

    -- Coba berbagai kemungkinan remote & parameter
    local ok, r = tryFire(
        {
            {"spin"},
            {"startspin"},
            {"dobspin"},
            {"dospin"},
            {"spinbutton"},
            {"beginspin"},
        },
        spinType  -- parameter: nama spin / biome
    )

    -- Kalau gagal tanpa parameter, coba kosong
    if not ok then
        ok, r = tryFire({{"spin"}, {"startspin"}, {"dobspin"}})
    end

    if ok then
        print("[Delta X] ✓ Spin fired → " .. r.Name .. " (" .. spinType .. ")")
    else
        warn("[Delta X] ✗ Spin: remote tidak ditemukan. Aktifkan DEBUG=true untuk melihat list.")
    end
    return ok
end

--- 2. TAKE / COLLECT FRUIT
local function doTake()
    -- Tunggu fruit muncul (max 15 detik)
    local fruit = nil
    local waited = 0
    while waited < 15 do
        local fruits = findFruits()
        if #fruits > 0 then
            fruit = fruits[1]
            break
        end
        task.wait(1)
        waited = waited + 1
    end

    if not fruit then
        print("[Delta X] Take: tidak ada fruit yang muncul. Skip.")
        return false
    end

    print("[Delta X] Fruit ditemukan: " .. fruit.Name)

    -- Teleport ke fruit
    if CONFIG.AUTO_TP then
        teleportToFruit(fruit)
        task.wait(0.5)
    end

    -- Fire take/collect remote (pass fruit reference)
    local ok, r = tryFire(
        {
            {"fruittouched"},
            {"ontouched"},
            {"onfruittouched"},
            {"takefruit"},
            {"collectfruit"},
            {"take"},
            {"collect"},
            {"oncollect"},
        },
        fruit  -- pass fruit object
    )

    -- Kalau belum ketemu, coba tanpa parameter
    if not ok then
        ok, r = tryFire({{"takefruit"}, {"collect"}, {"take"}})
    end

    if ok then
        print("[Delta X] ✓ Take → " .. r.Name)
    else
        warn("[Delta X] Take: remote tidak ditemukan. Coba sentuh fruit manual.")
    end
    return ok
end

--- 3. STORE FRUIT
local function doStore()
    local ok, r = tryFire(
        {
            {"storefruit"},
            {"store"},
            {"bank"},
            {"storeinbank"},
            {"deposit"},
            {"stash"},
        },
        -- parameter: kadang butuh nama fruit, kadang kosong
        lp  -- kadang pass player
    )

    if not ok then
        ok, r = tryFire({{"store"}, {"storefruit"}, {"bank"}, {"stash"}})
    end

    if ok then
        print("[Delta X] ✓ Store → " .. r.Name)
    else
        print("[Delta X] Store: remote tidak ditemukan (mungkin auto-store sudah aktif)")
    end
    return ok
end

-- ═══════════════════════════════════════════
-- MAIN LOOP
-- ═══════════════════════════════════════════
print("\n════════════════════════════════════")
print("  Delta X | Blox Fruits v2.0")
print("  Spin: " .. tostring(CONFIG.SPIN))
print("  Take: " .. tostring(CONFIG.TAKE))
print("  Store:" .. tostring(CONFIG.STORE))
print("  CD:   " .. CONFIG.CD .. " detik")
print("════════════════════════════════════\n")

local cycle = 0

while true do
    cycle = cycle + 1
    print("\n──── Cycle #" .. cycle .. " ────")

    -- STEP 1: SPIN
    if CONFIG.SPIN then
        doSpin()
    end

    -- Tunggu fruit spawn
    task.wait(CONFIG.CD)

    -- STEP 2: TAKE
    if CONFIG.TAKE then
        doTake()
    end

    -- STEP 3: STORE
    if CONFIG.STORE then
        task.wait(1)
        doStore()
    end

    -- Cooldown antar cycle
    task.wait(3)
end
