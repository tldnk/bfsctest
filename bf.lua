-- Delta X | Blox Fruits
-- Auto Spin + Auto Take Spawn + Auto Store
local lp = game.Players.LocalPlayer
local root = function() return lp.Character and lp.Character.HumanoidRootPart end
local remotes = function()
    local r = game.ReplicatedStorage:FindFirstChild("Remotes")
    return r and r:GetChildren() or {}
end

-- ===== CONFIG =====
local SPIN  = true
local TAKE  = true
local STORE = true
local CD    = 5  -- detik cooldown spin

-- ===== HELPER: cari remote by keyword =====
local function fireRemote(keywords, ...)
    for _, v in ipairs(remotes()) do
        local n = v.Name:lower()
        for _, kw in ipairs(keywords) do
            if n:find(kw) then
                pcall(function()
                    if v:IsA("RemoteFunction") then v:InvokeServer(...)
                    else v:FireServer(...) end
                end)
                return
            end
        end
    end
end

-- ===== AUTO SPIN =====
task.spawn(function()
    while SPIN do
        task.wait(CD)
        fireRemote({"spin","gacha","roll"}, "Fruit")
    end
end)

-- ===== AUTO TAKE FRUIT SPAWN =====
task.spawn(function()
    while TAKE do
        task.wait(1)
        local F = workspace:FindFirstChild("Fruits")
            or workspace:FindFirstChild("FruitSpawns")
            or workspace:FindFirstChild("SpawnFruits")
        if not F then continue end
        for _, f in ipairs(F:GetChildren()) do
            if f:IsA("BasePart") and root() then
                root().CFrame = f.CFrame + Vector3.new(0, 3, 0)
                task.wait(0.4)
                fireRemote({"take","collect","pick"}, f)
                if STORE then
                    task.wait(0.2)
                    fireRemote({"store","inventory","save"}, f)
                end
            end
        end
    end
end)

-- ===== SPIN → AUTO STORE (gacha hasil) =====
task.spawn(function()
    while (SPIN and STORE) do
        task.wait(CD + 1)
        fireRemote({"store","inventory","keep"}, "Store")
    end
end)

-- ===== RESPAWN GUARD =====
lp.CharacterAdded:Connect(function() task.wait(1) end)

print("[DeltaX] BF | Spin✓ Take✓ Store✓ loaded")
