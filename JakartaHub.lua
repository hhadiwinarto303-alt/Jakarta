-- JAKARTAHUB v1.2 | Bos Kos-Kosan
-- Auto Gift Farm prototype for Delta Executor
-- Uses client-side PathfindingService; no anti-ban/bypass features.
-- First collect one valid gift normally, then tap one of its visible parts
-- with SAMPLE mode enabled to record its size.

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local CFG = {
    ScanInterval = 2,
    ReachDistance = 4,
    SizeTolerance = 0.01,
    BlockedCooldown = 8,
    AgentRadius = 2,
    AgentHeight = 5,
    AgentCanJump = true,
    WaypointSpacing = 4,
}

local running, sampling = false, false
local sampleSize
local blockedTargets = {}

local gui = Instance.new("ScreenGui")
gui.Name = "JakartaHub"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(270, 245)
panel.Position = UDim2.new(0.5, -135, 0.35, 0)
panel.BackgroundColor3 = Color3.fromRGB(23, 24, 32)
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = true
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local function makeLabel(text, y, h, size)
    local x = Instance.new("TextLabel")
    x.Size = UDim2.new(1, -20, 0, h)
    x.Position = UDim2.fromOffset(10, y)
    x.BackgroundTransparency = 1
    x.Text = text
    x.TextColor3 = Color3.fromRGB(240, 240, 245)
    x.TextSize = size or 12
    x.Font = Enum.Font.GothamSemibold
    x.TextWrapped = true
    x.Parent = panel
    return x
end

local function makeButton(text, y, fn)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -24, 0, 36)
    b.Position = UDim2.fromOffset(12, y)
    b.BackgroundColor3 = Color3.fromRGB(55, 58, 76)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Text = text
    b.TextSize = 13
    b.Font = Enum.Font.GothamBold
    b.Parent = panel
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    b.MouseButton1Click:Connect(fn)
    return b
end

makeLabel("JAKARTAHUB v1.2", 8, 28, 19)
makeLabel("BOS KOS-KOSAN | SMART GIFT FARM", 36, 20, 10)
local status = makeLabel("Status: ambil satu kado valid dahulu", 61, 34, 12)
status.TextColor3 = Color3.fromRGB(255, 210, 100)

makeButton("1. SAMPLE GIFT (TAP KADO)", 104, function()
    sampling = true
    status.Text = "Tap satu bagian dari kado yang bisa dikumpulkan."
end)

local startButton
startButton = makeButton("2. START AUTO FARM", 147, function()
    if not sampleSize then
        status.Text = "Sampel belum tersimpan. Tap SAMPLE GIFT dahulu."
        return
    end
    running = not running
    startButton.Text = running and "STOP AUTO FARM" or "2. START AUTO FARM"
    status.Text = running and "Mencari kado..." or "Berhenti."
end)

makeButton("CLOSE", 190, function()
    running = false
    gui:Destroy()
end)
makeLabel("Pathfinding • Skip target buntu • Scan respawn", 224, 18, 9)

local function characterParts()
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and root then return char, hum, root end
end

local function getTappedPart(input)
    local ray = camera:ViewportPointToRay(input.Position.X, input.Position.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local char = player.Character
    params.FilterDescendantsInstances = char and {char} or {}
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
    return hit and hit.Instance
end

UserInputService.InputBegan:Connect(function(input, processed)
    if not sampling or processed then return end
    if input.UserInputType ~= Enum.UserInputType.Touch
        and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end

    local part = getTappedPart(input)
    if part and part:IsA("BasePart") then
        sampleSize = part.Size
        sampling = false
        status.Text = string.format("Sampel: %.2f × %.2f × %.2f",
            sampleSize.X, sampleSize.Y, sampleSize.Z)
        status.TextColor3 = Color3.fromRGB(100, 240, 140)
    else
        status.Text = "Bagian kado tidak terbaca. Coba tap lagi."
    end
end)

local function matches(part)
    return sampleSize
        and math.abs(part.Size.X - sampleSize.X) <= CFG.SizeTolerance
        and math.abs(part.Size.Y - sampleSize.Y) <= CFG.SizeTolerance
        and math.abs(part.Size.Z - sampleSize.Z) <= CFG.SizeTolerance
end

local function findNearest()
    local char, _, root = characterParts()
    if not root then return end

    local best, bestDist
    local now = os.clock()

    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Parent
            and not obj:IsDescendantOf(char)
            and matches(obj)
            and (not blockedTargets[obj] or blockedTargets[obj] <= now) then

            local d = (obj.Position - root.Position).Magnitude
            if d > CFG.ReachDistance and (not bestDist or d < bestDist) then
                best, bestDist = obj, d
            end
        end
    end
    return best
end

local function followPath(target)
    local char, hum, root = characterParts()
    if not char or not target or not target.Parent then
        return false, "Target tidak tersedia"
    end

    local path = PathfindingService:CreatePath({
        AgentRadius = CFG.AgentRadius,
        AgentHeight = CFG.AgentHeight,
        AgentCanJump = CFG.AgentCanJump,
        WaypointSpacing = CFG.WaypointSpacing,
    })

    local ok, err = pcall(function()
        path:ComputeAsync(root.Position, target.Position)
    end)
    if not ok or path.Status ~= Enum.PathStatus.Success then
        return false, "Jalur tidak ditemukan"
    end

    local waypoints = path:GetWaypoints()
    local blockedAhead = false
    local connection = path.Blocked:Connect(function(index)
        if index >= 1 then blockedAhead = true end
    end)

    for _, waypoint in ipairs(waypoints) do
        if not running or not target.Parent or blockedAhead then
            connection:Disconnect()
            return false, "Jalur terhalang/dibatalkan"
        end
        if waypoint.Action == Enum.PathWaypointAction.Jump then
            hum.Jump = true
        end

        hum:MoveTo(waypoint.Position)
        local reached = false
        local done = false
        local moveConnection = hum.MoveToFinished:Connect(function(result)
            reached, done = result, true
        end)

        local started = os.clock()
        while running and not done and os.clock() - started < 5 do
            task.wait(0.1)
        end
        moveConnection:Disconnect()

        if not reached then
            connection:Disconnect()
            return false, "Waypoint gagal dicapai"
        end
        if (root.Position - target.Position).Magnitude <= CFG.ReachDistance then
            connection:Disconnect()
            return true
        end
    end

    connection:Disconnect()
    return (root.Position - target.Position).Magnitude <= CFG.ReachDistance,
        "Tidak mencapai kado"
end

task.spawn(function()
    while gui.Parent do
        task.wait(CFG.ScanInterval)
        if running then
            local target = findNearest()
            if not target then
                status.Text = "Tidak ada kado cocok; menunggu respawn..."
            else
                status.Text = "Mencoba jalur ke kado..."
                local reached, reason = followPath(target)
                if reached then
                    status.Text = "Dekat kado; menunggu game mendaftarkan sentuhan..."
                    task.wait(1)
                else
                    blockedTargets[target] = os.clock() + CFG.BlockedCooldown
                    status.Text = "Lewati target: " .. tostring(reason)
                end
            end
        end
    end
end)
