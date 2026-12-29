-- ============================================
-- Delta X | Blox Fruits
-- Auto Spin + Auto Take Spawn + Auto Store
-- ============================================

local lp = game.Players.LocalPlayer
local function root()
    return lp.Character and lp.Character.HumanoidRootPart
end

-- ===== CONFIG =====
local SPIN  = true
local TAKE  = true
local STORE = true
local CD    = 5

-- ===== HELPER: cari semua remote =====
local function getAllRemotes()
    local results = {}
    local function scan(obj)
        for _, child in ipairs(obj:GetDescendants()) do
            if child:IsA("RemoteEvent") or child:IsA("RemoteFunction") then
                table.insert(results, child)
            end
        end
    end
    scan(game.ReplicatedStorage)
    scan(game.ServerScriptService)
    return results
end

local function fireRemote(keywords, ...)
    for _, v in ipairs(getAllRemotes()) do
        local name = v.Name:lower()
        for _, kw in ipairs(keywords) do
            if name:find(kw:lower()) then
                pcall(function()
                    if v:IsA("RemoteFunction") then
                        v:InvokeServer(...)
                    else
                        v:FireServer(...)
                    end
                end)
                return true
            end
        end
    end
    return false
end

-- ===== HELPER: cari folder fruit spawn =====
local function findFruitFolder()
    local names = {"Fruits", "FruitSpawns", "SpawnFruits", "FruitLocations"}
    for _, n in ipairs(names) do
        local f = workspace:FindFirstChild(n)
        if f then return f end
    end
    for _, m in ipairs(workspace:GetChildren()) do
        for _, n in ipairs(names) do
            local f = m:FindFirstChild(n)
            if f then return f end
        end
        for _, sub in ipairs(m:GetChildren()) do
            for _, n in ipairs(names) do
                local f = sub:FindFirstChild(n)
                if f then return f end
            end
        end
