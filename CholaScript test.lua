_G.AutoMine = true
_G.Delay = 0.1
_G.MaxDetect = 500
_G.MineDistance = 4.2
_G.MoveSpeed = 60

_G.CurrentPickaxe = "Starite"

local PickaxeDamage = {
    Starite = 15,
    Amethyst = 12,
    Slimite = 7,
}

local RockHP = {
    Pebble = 14,
    Rock = 30,
    Boulder = 60,
}

_G.RockPriority = {"Pebble","Boulder","Rock"}
_G.RockEnabled = {Pebble=true,Rock=true,Boulder=true}

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local VIM = game:GetService("VirtualInputManager")
local RunService = game:GetService("RunService")

local LP = Players.LocalPlayer
local Char, HRP
local bv, bg
local lockedRock = nil
local mining = false
local mineStart = 0
local holding = false

local function setupChar()
    Char = LP.Character or LP.CharacterAdded:Wait()
    HRP = Char:WaitForChild("HumanoidRootPart")
end
setupChar()
LP.CharacterAdded:Connect(setupChar)

RunService.Stepped:Connect(function()
    if not _G.AutoMine or not Char then return end
    for _,v in pairs(Char:GetDescendants()) do
        if v:IsA("BasePart") then
            v.CanCollide = false
        end
    end
end)

local function enableFly()
    if not bv then
        bv = Instance.new("BodyVelocity", HRP)
        bv.MaxForce = Vector3.new(1e9,1e9,1e9)
    end
    if not bg then
        bg = Instance.new("BodyGyro", HRP)
        bg.MaxTorque = Vector3.new(1e9,1e9,1e9)
        bg.P = 1e6
    end
end

local function flyTo(pos)
    enableFly()
    local dir = (pos - HRP.Position)
    bv.Velocity = dir.Unit * _G.MoveSpeed
    bg.CFrame = CFrame.Angles(math.rad(180),0,0)
end

local function stopFly()
    if bv then bv.Velocity = Vector3.zero end
end

local function rockTop(part)
    return part.Position + Vector3.new(0,(part.Size.Y/2)+0.9,0)
end

local function holdMouse()
    if holding then return end
    holding = true
    VIM:SendMouseButtonEvent(0,0,0,true,game,0)
end

local function releaseMouse()
    if not holding then return end
    holding = false
    VIM:SendMouseButtonEvent(0,0,0,false,game,0)
end

local function mineDuration(rockName)
    local dmg = PickaxeDamage[_G.CurrentPickaxe] or 10
    local hp = RockHP[rockName] or 20
    local hits = math.ceil(hp / dmg)
    return hits * 0.35
end

local function getNearestRock()
    local best, dist
    for _,name in ipairs(_G.RockPriority) do
        if _G.RockEnabled[name] then
            for _,m in pairs(Workspace:GetDescendants()) do
                if m:IsA("Model") and m.Name == name then
                    local p = m:FindFirstChildWhichIsA("BasePart")
                    if p then
                        local d = (p.Position - HRP.Position).Magnitude
                        if d <= _G.MaxDetect and (not dist or d < dist) then
                            best, dist = p, d
                        end
                    end
                end
            end
            if best then return best end
        end
    end
end

task.spawn(function()
    while task.wait(_G.Delay) do
        if not _G.AutoMine or not HRP then
            releaseMouse()
            continue
        end

        if lockedRock and not lockedRock.Parent then
            lockedRock = nil
            mining = false
            releaseMouse()
        end

        if not lockedRock then
            lockedRock = getNearestRock()
            mining = false
        end

        if lockedRock then
            local dist = (lockedRock.Position - HRP.Position).Magnitude

            if dist > _G.MineDistance then
                releaseMouse()
                flyTo(rockTop(lockedRock))
            else
                stopFly()
                if not mining then
                    mining = true
                    mineStart = os.clock()
                    holdMouse()
                end

                if os.clock() - mineStart >= mineDuration(lockedRock.Name) then
                    releaseMouse()
                    lockedRock = nil
                    mining = false
                end
            end
        else
            releaseMouse()
        end
    end
end)