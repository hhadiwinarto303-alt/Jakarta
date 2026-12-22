-- JAKARTAHUB v1.0
-- Bos Kos-Kosan | Auto Gift Collector
-- Delta Executor Android

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local enabled = false
local selecting = false
local sampleSize = nil
local scanDelay = 1.5
local sizeTolerance = 0.01

local gui = Instance.new("ScreenGui")
gui.Name = "JakartaHub"
gui.ResetOnSpawn = false
gui.Parent = game:GetService("CoreGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 260, 0, 235)
main.Position = UDim2.new(0.5, -130, 0.4, 0)
main.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = main

local function makeLabel(text, y, height)
    local obj = Instance.new("TextLabel")
    obj.Size = UDim2.new(1, -20, 0, height)
    obj.Position = UDim2.new(0, 10, 0, y)
    obj.BackgroundTransparency = 1
    obj.Text = text
    obj.TextColor3 = Color3.new(1, 1, 1)
    obj.TextSize = 14
    obj.Font = Enum.Font.GothamBold
    obj.Parent = main
    return obj
end

local function makeButton(text, y, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -24, 0, 35)
    b.Position = UDim2.new(0, 12, 0, y)
    b.BackgroundColor3 = Color3.fromRGB(48, 48, 65)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Text = text
    b.TextSize = 13
    b.Font = Enum.Font.GothamBold
    b.Parent = main
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 7)
    c.Parent = b
    b.MouseButton1Click:Connect(callback)
    return b
end

makeLabel("JAKARTAHUB", 8, 28)
makeLabel("BOS KOS-KOSAN | AUTO GIFT", 34, 20)
local status = makeLabel("Status: Belum ada sampel", 60, 22)
status.TextColor3 = Color3.fromRGB(255, 210, 90)

makeButton("1. SET SAMPLE", 88, function()
    selecting = true
    status.Text = "Tap satu kado yang bisa diambil!"
    status.TextColor3 = Color3.fromRGB(255, 220, 80)
end)

local startButton
startButton = makeButton("2. START AUTO COLLECT", 130, function()
    if not sampleSize then
        status.Text = "Pilih sampel kado dahulu!"
        return
    end
    enabled = not enabled
    startButton.Text = enabled and "STOP AUTO COLLECT" or "2. START AUTO COLLECT"
    status.Text = enabled and "Status: SCANNING" or "Status: STOPPED"
end)

makeButton("CLOSE GUI", 172, function()
    enabled = false
    gui:Destroy()
end)
makeLabel("JakartaHub v1.0 | DIZX", 207, 20)

UIS.InputBegan:Connect(function(input, processed)
    if not selecting or processed then return end
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        local ray = camera:ViewportPointToRay(input.Position.X, input.Position.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {player.Character}
        local result = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
        if result and result.Instance:IsA("BasePart") then
            sampleSize = result.Instance.Size
            selecting = false
            status.Text = "Sample tersimpan: " .. tostring(sampleSize)
            status.TextColor3 = Color3.fromRGB(80, 255, 130)
        end
    end
end)

local function sameSize(part)
    if not sampleSize then return false end
    return math.abs(part.Size.X - sampleSize.X) <= sizeTolerance
       and math.abs(part.Size.Y - sampleSize.Y) <= sizeTolerance
       and math.abs(part.Size.Z - sampleSize.Z) <= sizeTolerance
end

local function findGift()
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local nearest, distance = nil, math.huge
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj ~= hrp and obj.Parent
        and obj.CanTouch and sameSize(obj) then
            local d = (obj.Position - hrp.Position).Magnitude
            if d < distance and d > 3 then
                nearest, distance = obj, d
            end
        end
    end
    return nearest
end

task.spawn(function()
    while task.wait(scanDelay) do
        if enabled then
            local char = player.Character
            local humanoid = char and char:FindFirstChildOfClass("Humanoid")
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if humanoid and hrp then
                local gift = findGift()
                if gift then
                    status.Text = "Menuju kado..."
                    humanoid:MoveTo(gift.Position)
                    local timeout = 0
                    repeat
                        task.wait(0.25)
                        timeout += 0.25
                    until not enabled or not gift.Parent
                       or (hrp.Position - gift.Position).Magnitude < 4
                       or timeout >= 12
                    if enabled then status.Text = "Memeriksa kado berikutnya..." end
                else
                    status.Text = "Mencari kado respawn..."
                end
            end
        end
    end
end)
