-- ==========================================
-- TOM HUB | Block Spin (WindUI Dark + Clean Features)
-- Created by eld0305 & luis dev (Final Edition + Anti Kill + Anti Ragdoll + Auto Finish)
-- ==========================================
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Camera = Workspace.CurrentCamera
local CoreGui = game:GetService("CoreGui")

local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "TOM HUB | Block Spin",
    Icon = "rbxassetid://96237638822285",
    Size = UDim2.fromOffset(480, 360),
    Theme = "Dark",
    Acrylic = true,
    Transparent = false,
})

local TabGeneral = Window:Tab({ Title = "GENERAL", Icon = "house" })
local TabCombat = Window:Tab({ Title = "COMBAT", Icon = "crosshair" })
local TabPlayer = Window:Tab({ Title = "PLAYER", Icon = "user" })
local TabItems = Window:Tab({ Title = "ITEMS", Icon = "package" })
local TabSettings = Window:Tab({ Title = "SETTINGS", Icon = "settings" })

-- ==========================================
-- VARIABLES GLOBALES DE ESP
-- ==========================================
local ESPObjects = {}
local ESP_Name, ESP_Distance, ESP_Health, ESP_Highlight = false, false, false, false

-- Variables para ESP Items (Inventory Viewer)
local WeaponESPEnabled = false
local WeaponBillboardCache = {}
local WeaponCacheTokens = {}
local RegisteredWeaponDB = {}

-- Variables para Items Dropped
local ItemESPEnabled = false
local ItemDrawingsCache = {}
local DroppedItems = Workspace:WaitForChild("DroppedItems", 10)

-- Colores de rareza
local RarityColors = {
    Common = Color3.fromRGB(255, 255, 255),
    Uncommon = Color3.fromRGB(99, 255, 52),
    Rare = Color3.fromRGB(51, 170, 255),
    Epic = Color3.fromRGB(237, 44, 255),
    Legendary = Color3.fromRGB(255, 150, 0),
    Omega = Color3.fromRGB(255, 20, 51)
}

-- Variables para Anti Kill
local AntiKillEnabled = false
local AntiKillFlickering = false
local AntiKillUndergroundPos = nil
local AntiKillDepth = -55
local AntiKillRadius = 30
local AntiKillInterval = 0.1

-- Variables para Anti Ragdoll
local AntiRagdollActive = false

-- Variables para Auto Finish
local AutoFinishEnabled = false
local AutoFinishDuration = 0.4

-- ==========================================
-- BASE DE DATOS DE ARMAS (Para Weapon ESP)
-- ==========================================
local ItemsFolder = ReplicatedStorage:WaitForChild("Items", 10)

local function registerFolderItems(folder)
    if not folder then return end
    for _, item in ipairs(folder:GetChildren()) do
        if item:IsA("Tool") then
            local handle = item:FindFirstChild("Handle")
            local dName = item:GetAttribute("DisplayName") or item.Name
            local iId = item:GetAttribute("ItemId") or item:GetAttribute("Id") or item.Name
            local rarity = item:GetAttribute("RarityName") or "Common"
            local img = item:GetAttribute("ImageId") or "rbxassetid://7072725737"
            local key
            if handle then
                local mesh = handle:FindFirstChildOfClass("SpecialMesh")
                if mesh and mesh.MeshId ~= "" then
                    key = mesh.MeshId .. (mesh.TextureId or "") .. "_RARITY_" .. rarity
                elseif handle:IsA("MeshPart") and handle.MeshId ~= "" then
                    key = handle.MeshId .. (handle.TextureID or "") .. "_RARITY_" .. rarity
                end
            end
            if not key and iId ~= "" and iId ~= item.Name then key = "ITEMID_" .. iId .. "_RARITY_" .. rarity end
            if not key then key = "NAME_" .. dName .. "_" .. item.Name .. "_RARITY_" .. rarity end
            RegisteredWeaponDB[key] = {Name = dName, Rarity = rarity, ImageId = img, ToolName = item.Name}
        end
    end
end

if ItemsFolder then
    for _, sub in ipairs({"gun", "melee", "throwable", "consumable", "farming", "misc", "rod", "fish"}) do
        registerFolderItems(ItemsFolder:FindFirstChild(sub))
    end
end

local function getWeaponData(tool)
    if not tool or not tool:IsA("Tool") then return nil end
    local handle = tool:FindFirstChild("Handle")
    local dName = tool:GetAttribute("DisplayName") or tool.Name
    local iId = tool:GetAttribute("ItemId") or tool:GetAttribute("Id") or tool.Name
    local rarity = tool:GetAttribute("RarityName") or "Common"
    local key
    if handle then
        local mesh = handle:FindFirstChildOfClass("SpecialMesh")
        if mesh and mesh.MeshId ~= "" then key = mesh.MeshId .. (mesh.TextureId or "") .. "_RARITY_" .. rarity
        elseif handle:IsA("MeshPart") and handle.MeshId ~= "" then key = handle.MeshId .. (handle.TextureID or "") .. "_RARITY_" .. rarity end
    end
    if not key and iId ~= "" and iId ~= tool.Name then key = "ITEMID_" .. iId .. "_RARITY_" .. rarity end
    if not key then key = "NAME_" .. dName .. "_" .. tool.Name .. "_RARITY_" .. rarity end
    return RegisteredWeaponDB[key]
end

-- ==========================================
-- CREATOR INFO
-- ==========================================
TabGeneral:Section({ Title = "Hub Information" })
TabGeneral:Paragraph({
    Title = "Created by eld0305",
    Desc = "TOM HUB - Block Spin Edition",
})

-- ==========================================
-- COMBAT: SILENT AIM & FOV
-- ==========================================
local fovLines = {}
local fovEnabled = false
local fovRadius = 120
local numLines = 16

local SilentAimEnabled = false
local VisualLockEnabled = false
local CurrentLockedTarget = nil

local TargetTracerLine = Drawing.new("Line")
TargetTracerLine.Thickness = 1.5
TargetTracerLine.Color = Color3.fromRGB(255, 20, 50)
TargetTracerLine.Transparency = 0.8
TargetTracerLine.Visible = false

local BoxTracerLines = {}
pcall(function()
    if Drawing and Drawing.new then
        for i = 1, 4 do
            local line = Drawing.new("Line")
            line.Thickness = 1.2
            line.Color = Color3.fromRGB(255, 255, 255)
            line.Visible = false
            table.insert(BoxTracerLines, line)
        end
    end
end)

pcall(function()
    if Drawing and Drawing.new then
        for i = 1, numLines do
            local line = Drawing.new("Line")
            line.Visible = false
            line.Thickness = 2
            table.insert(fovLines, line)
        end
    end
end)

local RaycastParamsCache = RaycastParams.new()
RaycastParamsCache.FilterType = Enum.RaycastFilterType.Exclude
RaycastParamsCache.IgnoreWater = true

local function isInCarOrVehicle(char, targetPart)
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.SeatPart then return true end
    local parent = char.Parent
    while parent and parent ~= workspace do
        local pName = parent.Name:lower()
        if pName:find("vehicle") or pName:find("car") or pName:find("auto") or pName:find("moto") then
            return true
        end
        parent = parent.Parent
    end
    return false
end

local function isTargetVisibleOrInCar(targetPart)
    local char = LocalPlayer.Character
    local targetChar = targetPart and targetPart.Parent
    local head = char and char:FindFirstChild("Head")
    if not head or not targetPart or not targetChar then return false end

    if isInCarOrVehicle(targetChar, targetPart) then return true end

    local origin = head.Position
    local targetPos = targetPart.Position
    local direction = targetPos - origin

    RaycastParamsCache.FilterDescendantsInstances = {char, targetChar}
    local result = workspace:Raycast(origin, direction, RaycastParamsCache)

    if not result then
        return true
    else
        local hitPart = result.Instance
        if hitPart then
            local mat = hitPart.Material
            local name = hitPart.Name:lower()
            if mat == Enum.Material.Glass or name:find("glass") or name:find("window") or name:find("cristal") or name:find("vidrio") then
                RaycastParamsCache.FilterDescendantsInstances = {char, targetChar, hitPart}
                local secondResult = workspace:Raycast(result.Position + (direction.Unit * 0.5), targetPos - (result.Position + (direction.Unit * 0.5)), RaycastParamsCache)
                if not secondResult then return true end
            end
        end
        return false
    end
end

local VelocityCache = {}
RunService.Heartbeat:Connect(function()
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer and pl.Character then
            local root = pl.Character:FindFirstChild("HumanoidRootPart")
            local hum = pl.Character:FindFirstChild("Humanoid")
            if root and hum and hum.Health > 0 then
                VelocityCache[pl] = VelocityCache[pl] or {}
                table.insert(VelocityCache[pl], {time = os.clock(), pos = root.Position})
                if #VelocityCache[pl] > 8 then table.remove(VelocityCache[pl], 1) end
            else
                VelocityCache[pl] = nil
            end
        end
    end
end)

local function getCalculatedVelocity(pl, rootPart)
    if rootPart and rootPart.AssemblyLinearVelocity.Magnitude > 22 then
        return rootPart.AssemblyLinearVelocity
    end
    local data = VelocityCache[pl]
    if not data or #data < 2 then return Vector3.zero end
    local vel = Vector3.zero
    local count = 0
    for i = 2, #data do
        local dt = data[i].time - data[i - 1].time
        if dt > 0 then
            vel = vel + (data[i].pos - data[i - 1].pos) / dt
            count = count + 1
        end
    end
    return count > 0 and (vel / count) or Vector3.zero
end

local function getPing()
    local pGui = LocalPlayer:FindFirstChild("PlayerGui")
    if pGui and pGui:FindFirstChild("NetworkStats") and pGui.NetworkStats:FindFirstChild("PingLabel") then
        local ms = tonumber(pGui.NetworkStats.PingLabel.Text:match("%d+"))
        if ms then return math.clamp(ms / 1000, 0.04, 1.2) end
    end
    return 0.08
end

local function predictTargetPos(targetPart)
    if not targetPart then return Vector3.zero end
    local char = targetPart.Parent
    local pl = char and Players:GetPlayerFromCharacter(char)
    if not pl then return targetPart.Position end
    local vel = getCalculatedVelocity(pl, char:FindFirstChild("HumanoidRootPart"))
    local ping = getPing()
    return targetPart.Position + (vel * (ping + 0.15) * 1.5)
end

local function getClosestPlayerInFOV()
    local bestTarget = nil
    local shortestDist = fovRadius
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer and pl.Character then
            local char = pl.Character
            local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChild("Humanoid")
            if head and hum and hum.Health > 0 then
                if isTargetVisibleOrInCar(head) then
                    local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
                    if onScreen and screenPos.Z > 0 then
                        local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                        if screenDist <= fovRadius and screenDist < shortestDist then
                            shortestDist = screenDist
                            bestTarget = pl
                        end
                    end
                end
            end
        end
    end
    return bestTarget
end

-- Silent Aim Hook
local RemoteFolder = ReplicatedStorage:FindFirstChild("Remotes")
local SendRemote = RemoteFolder and RemoteFolder:FindFirstChild("Send")

if SendRemote and hookfunction then
    local originalFireServer
    originalFireServer = hookfunction(SendRemote.FireServer, function(self, ...)
        if self ~= SendRemote then return originalFireServer(self, ...) end
        local args = {...}
        
        if SilentAimEnabled and args[2] == "shoot_gun" and CurrentLockedTarget then
            local targetChar = CurrentLockedTarget.Character
            local hitPart = targetChar and (targetChar:FindFirstChild("Head") or targetChar:FindFirstChild("HumanoidRootPart"))
            local myHead = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")
            
            if hitPart and myHead and isTargetVisibleOrInCar(hitPart) then
                local predPos = predictTargetPos(hitPart)
                local startOrigin = myHead.Position
                
                args[4] = CFrame.new(startOrigin, predPos)
                args[5] = {
                    [1] = {
                        [1] = {
                            Instance = hitPart,
                            Normal = Vector3.new(0, 1, 0),
                            Position = predPos
                        }
                    }
                }
            end
        end
        return originalFireServer(self, unpack(args))
    end)
end

-- Render Step (FOV, Tracers, Box)
RunService.RenderStepped:Connect(function()
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    
    if fovEnabled and #fovLines > 0 then
        pcall(function()
            local timeVal = tick() * 0.6
            for i, line in ipairs(fovLines) do
                local angle1 = math.rad((i - 1) * (360 / numLines))
                local angle2 = math.rad(i * (360 / numLines))
                local p1 = center + Vector2.new(math.cos(angle1), math.sin(angle1)) * fovRadius
                local p2 = center + Vector2.new(math.cos(angle2), math.sin(angle2)) * fovRadius
                line.From = p1
                line.To = p2
                local hue = (timeVal + (i / numLines)) % 1
                line.Color = Color3.fromHSV(hue, 1, 1)
                line.Visible = true
            end
        end)
    else
        for _, line in ipairs(fovLines) do line.Visible = false end
    end

    CurrentLockedTarget = (SilentAimEnabled or VisualLockEnabled) and getClosestPlayerInFOV() or nil
    TargetTracerLine.Visible = false
    for _, line in ipairs(BoxTracerLines) do line.Visible = false end

    if CurrentLockedTarget and CurrentLockedTarget.Character then
        local targetChar = CurrentLockedTarget.Character
        local hrp = targetChar:FindFirstChild("HumanoidRootPart")
        local head = targetChar:FindFirstChild("Head")
        local targetPart = head or hrp
        
        if targetPart then
            local tPos, tOn = Camera:WorldToViewportPoint(targetPart.Position)
            if tOn and tPos.Z > 0 then
                TargetTracerLine.From = center
                TargetTracerLine.To = Vector2.new(tPos.X, tPos.Y)
                TargetTracerLine.Visible = true
                
                local headTop, _ = Camera:WorldToViewportPoint(targetPart.Position + Vector3.new(0, 0.5, 0))
                local headBottom, _ = Camera:WorldToViewportPoint(targetPart.Position - Vector3.new(0, 0.5, 0))
                local targetY = Vector2.new(tPos.X, tPos.Y)
                local halfHeight = math.abs(headTop.Y - headBottom.Y) / 2
                local boxWidth = math.clamp(halfHeight, 8, 25)
                local boxHeight = math.clamp(halfHeight, 8, 25)
                
                local topLeft = Vector2.new(targetY.X - boxWidth, targetY.Y - boxHeight)
                local bottomRight = Vector2.new(targetY.X + boxWidth, targetY.Y + boxHeight)
                local topRight = Vector2.new(targetY.X + boxWidth, targetY.Y - boxHeight)
                local bottomLeft = Vector2.new(targetY.X - boxWidth, targetY.Y + boxHeight)
                
                BoxTracerLines[1].From, BoxTracerLines[1].To = topLeft, topRight
                BoxTracerLines[2].From, BoxTracerLines[2].To = topRight, bottomRight
                BoxTracerLines[3].From, BoxTracerLines[3].To = bottomRight, bottomLeft
                BoxTracerLines[4].From, BoxTracerLines[4].To = bottomLeft, topLeft
                for i = 1, 4 do BoxTracerLines[i].Visible = true end
            end
        end
    end
end)

TabCombat:Section({ Title = "Silent Aim & FOV" })
TabCombat:Toggle({
    Title = "Silent Aim + Red Line & Box Tracer",
    Default = false,
    Callback = function(state)
        SilentAimEnabled = state
        VisualLockEnabled = state
        WindUI:Notify({ Title = "TOM HUB", Content = state and "Silent Aim & Tracers ENABLED" or "DISABLED", Duration = 1.5 })
    end
})
TabCombat:Toggle({ Title = "Enable Rainbow FOV", Default = false, Callback = function(state) fovEnabled = state end })
TabCombat:Slider({ Title = "FOV Radius", Step = 5, Value = { Min = 30, Max = 300, Default = 120 }, Callback = function(value) fovRadius = value end })

TabCombat:Section({ Title = "Gun Options" })
local noRecoilEnabled = false
TabCombat:Toggle({
    Title = "No Recoil / Spread",
    Default = false,
    Callback = function(state)
        noRecoilEnabled = state
        WindUI:Notify({ Title = "TOM HUB", Content = state and "No Recoil ENABLED" or "DISABLED", Duration = 1.5 })
    end
})
task.spawn(function()
    while true do
        if noRecoilEnabled then
            pcall(function()
                for _, container in ipairs({LocalPlayer.Character, LocalPlayer:FindFirstChild("Backpack")}) do
                    if container then
                        for _, tool in ipairs(container:GetChildren()) do
                            if tool:IsA("Tool") then
                                for _, v in ipairs(tool:GetDescendants()) do
                                    if (v:IsA("NumberValue") or v:IsA("IntValue")) and (v.Name:lower():find("recoil") or v.Name:lower():find("spread") or v.Name:lower():find("shake")) then
                                        v.Value = 0
                                    end
                                end
                            end
                        end
                    end
                end
            end)
        end
        task.wait(0.5)
    end
end)

-- ==========================================
-- GENERAL: SNAP SYSTEM (Menu + Flotante)
-- ==========================================
local SnapActive = false
local SnapConnection = nil
local SnapDepth = 15
local lockedY = nil

local SnapGui = Instance.new("ScreenGui")
SnapGui.Name = "SnapButtonGui"
SnapGui.ResetOnSpawn = false
SnapGui.Parent = CoreGui

local SnapButton = Instance.new("TextButton")
SnapButton.Size = UDim2.new(0, 110, 0, 35)
SnapButton.Position = UDim2.new(0, 10, 0, 10)
SnapButton.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
SnapButton.TextColor3 = Color3.fromRGB(255, 255, 255)
SnapButton.Text = "Snap: OFF"
SnapButton.Font = Enum.Font.GothamBold
SnapButton.TextSize = 15
SnapButton.Parent = SnapGui
Instance.new("UICorner", SnapButton).CornerRadius = UDim.new(0, 8)
local snapStroke = Instance.new("UIStroke", SnapButton)
snapStroke.Color = Color3.fromRGB(100, 100, 255)
snapStroke.Thickness = 2

local function setSnapState(state)
    SnapActive = state
    if SnapActive then
        SnapButton.Text = "Snap: ON"
        SnapButton.BackgroundColor3 = Color3.fromRGB(45, 180, 80)
        snapStroke.Color = Color3.fromRGB(45, 180, 80)
        lockedY = nil
        if SnapConnection then SnapConnection:Disconnect() end
        SnapConnection = RunService.RenderStepped:Connect(function()
            if not SnapActive then return end
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                if not lockedY then lockedY = hrp.Position.Y - SnapDepth end
                for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
                local vel = hrp.AssemblyLinearVelocity
                hrp.AssemblyLinearVelocity = Vector3.new(vel.X, 0, vel.Z)
                local cf = hrp.CFrame
                hrp.CFrame = CFrame.new(cf.X, lockedY, cf.Z) * (cf - cf.Position)
            end
        end)
    else
        SnapButton.Text = "Snap: OFF"
        SnapButton.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
        snapStroke.Color = Color3.fromRGB(100, 100, 255)
        if SnapConnection then SnapConnection:Disconnect() SnapConnection = nil end
        pcall(function()
            for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = true end
            end
        end)
        lockedY = nil
    end
end

SnapButton.MouseButton1Click:Connect(function() setSnapState(not SnapActive) end)

TabGeneral:Section({ Title = "Under-Ground Snap System" })
TabGeneral:Toggle({
    Title = "Enable Snap (Menu)",
    Default = false,
    Callback = function(state)
        setSnapState(state)
        WindUI:Notify({ Title = "TOM HUB", Content = state and "Snap ENABLED" or "Snap DISABLED", Duration = 1.5 })
    end
})
TabGeneral:Slider({
    Title = "Snap Depth (Studs)",
    Step = 1,
    Value = { Min = 5, Max = 100, Default = 15 },
    Callback = function(value) SnapDepth = value; lockedY = nil end
})

-- ==========================================
-- GENERAL: ANTI KILL (Under Map Defense)
-- ==========================================
TabGeneral:Section({ Title = "Protection" })

local function antiKillIsDowned()
    local char = LocalPlayer.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    if hum.Health <= 0 then return false end
    return hum:GetAttribute("HasBeenDowned") or hum:GetAttribute("IsDead")
end

local function antiKillGetHRP()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end

local function antiKillTeleportUnderground()
    local hrp = antiKillGetHRP()
    if not hrp then return end
    AntiKillUndergroundPos = hrp.CFrame + Vector3.new(0, AntiKillDepth, 0)
    hrp.CFrame = AntiKillUndergroundPos
end

local function antiKillFlickerAndMove()
    if AntiKillFlickering then return end
    AntiKillFlickering = true
    
    task.spawn(function()
        while AntiKillFlickering and AntiKillEnabled and antiKillIsDowned() do
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health <= 0 then break end
            
            local hrp = antiKillGetHRP()
            if hrp and AntiKillUndergroundPos then
                local angle = math.random() * math.pi * 2
                local randomOffset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * AntiKillRadius
                local targetPosition = AntiKillUndergroundPos.Position + randomOffset
                hrp.CFrame = CFrame.new(targetPosition)
                task.wait(0.05)
                hrp.CFrame = AntiKillUndergroundPos
            end
            task.wait(AntiKillInterval)
        end
        AntiKillFlickering = false
    end)
end

TabGeneral:Toggle({
    Title = "Anti Kill (Under Map Defense)",
    Default = false,
    Callback = function(state)
        AntiKillEnabled = state
        if not state then
            AntiKillFlickering = false
            AntiKillUndergroundPos = nil
            pcall(function()
                local char = LocalPlayer.Character
                if char then
                    for _, part in ipairs(char:GetDescendants()) do
                        if part:IsA("BasePart") then part.CanCollide = true end
                    end
                end
            end)
        end
        WindUI:Notify({ Title = "TOM HUB", Content = state and "Anti Kill ENABLED" or "Anti Kill DISABLED", Duration = 1.5 })
    end
})

-- Bucle principal del Anti-Kill
RunService.Heartbeat:Connect(function()
    if not AntiKillEnabled then return end
    
    if antiKillIsDowned() then
        local hrp = antiKillGetHRP()
        if hrp and not AntiKillUndergroundPos then
            antiKillTeleportUnderground()
        end
        antiKillFlickerAndMove()
        pcall(function()
            local char = LocalPlayer.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
            end
        end)
    else
        if AntiKillUndergroundPos then
            local hrp = antiKillGetHRP()
            if hrp then
                hrp.CFrame = AntiKillUndergroundPos + Vector3.new(0, -AntiKillDepth, 0)
            end
        end
        AntiKillUndergroundPos = nil
        AntiKillFlickering = false
        pcall(function()
            local char = LocalPlayer.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = true end
                end
            end
        end)
    end
end)

-- ==========================================
-- GENERAL: ANTI RAGDOLL (Directo al Servidor)
-- ==========================================
local function findRemoteCounter()
    local ok, result = pcall(function()
        for _, obj in ipairs(getgc and getgc(true) or {}) do
            if typeof(obj) == "table" and rawget(obj, "event") and rawget(obj, "func") then
                return obj
            end
        end
        return nil
    end)
    return ok and result or nil
end

local remoteCounter = findRemoteCounter()

local function sendRagdollAction(actionName)
    if not remoteCounter then return end
    pcall(function()
        remoteCounter.event = (remoteCounter.event or 0) + 1
        local send = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Send")
        send:FireServer(remoteCounter.event, actionName)
    end)
end

TabGeneral:Toggle({
    Title = "Anti Ragdoll",
    Default = false,
    Callback = function(state)
        AntiRagdollActive = state
        if state then
            remoteCounter = findRemoteCounter()
        end
        WindUI:Notify({ Title = "TOM HUB", Content = state and "Anti Ragdoll ENABLED" or "Anti Ragdoll DISABLED", Duration = 1.5 })
    end
})

task.spawn(function()
    while true do
        if AntiRagdollActive then
            sendRagdollAction("end_ragdoll_early")
            task.wait(0.3)
            if not AntiRagdollActive then continue end
            sendRagdollAction("clear_ragdoll")
            task.wait(0.3)
        else
            task.wait(1)
        end
    end
end)

-- ==========================================
-- ITEMS: CRATE SKIP
-- ==========================================
TabItems:Section({ Title = "Utilities" })
local enabledSkip = false
TabItems:Toggle({
    Title = "Crate Skip",
    Default = false,
    Callback = function(state)
        enabledSkip = state
        WindUI:Notify({ Title = "TOM HUB", Content = state and "Crate Skip ENABLED" or "DISABLED", Duration = 1.5 })
    end
})
task.spawn(function()
    while true do
        if enabledSkip then
            pcall(function()
                local crateMod = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Game") and ReplicatedStorage.Modules.Game:FindFirstChild("CrateSystem") and ReplicatedStorage.Modules.Game.CrateSystem:FindFirstChild("Crate")
                if crateMod then
                    local CrateController = require(crateMod)
                    if CrateController and CrateController.class and CrateController.class.objects then
                        for _, crate in pairs(CrateController.class.objects) do
                            if crate.states and crate.states.open then crate.states.open.set(true) end
                            if CrateController.skipping and CrateController.skipping.set then CrateController.skipping.set(true) end
                        end
                    end
                end
            end)
            task.wait(0.1)
        else
            task.wait(1)
        end
    end
end)

-- ==========================================
-- ITEMS: AUTO FINISH (Automatización de Remates)
-- ==========================================
TabItems:Toggle({
    Title = "Auto Finish",
    Default = false,
    Callback = function(state)
        AutoFinishEnabled = state
        WindUI:Notify({ Title = "TOM HUB", Content = state and "Auto Finish ENABLED" or "Auto Finish DISABLED", Duration = 1.5 })
    end
})

local function setFinishPrompt(prompt)
    if prompt and prompt:IsA("ProximityPrompt") then
        prompt.HoldDuration = AutoFinishDuration
        prompt.MaxActivationDistance = 20
    end
end

local function tryHoldPrompt(prompt, duration)
    if not prompt or prompt:GetAttribute("__AutoFinishBusy") then return end
    prompt:SetAttribute("__AutoFinishBusy", true)
    pcall(function() if prompt.InputHoldBegin then prompt:InputHoldBegin() end end)
    pcall(function() if prompt.HoldBegin then prompt:HoldBegin() end end)
    pcall(function() if prompt.Trigger then prompt:Trigger() end end)
    task.wait(duration)
    pcall(function() if prompt.InputHoldEnd then prompt:InputHoldEnd() end end)
    pcall(function() if prompt.HoldEnd then prompt:HoldEnd() end end)
    prompt:SetAttribute("__AutoFinishBusy", nil)
end

local function findFinishPrompts()
    local activePrompts = {}
    for _, character in ipairs(Workspace:GetChildren()) do
        local targetPlayer = Players:GetPlayerFromCharacter(character)
        if targetPlayer and targetPlayer ~= LocalPlayer then
            local hrp = character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local prompt = hrp:FindFirstChild("FinishPrompt")
                if prompt then
                    setFinishPrompt(prompt)
                    table.insert(activePrompts, prompt)
                end
            end
        end
    end
    return activePrompts
end

task.spawn(function()
    while true do
        task.wait(AutoFinishDuration)
        if AutoFinishEnabled then
            for _, prompt in ipairs(findFinishPrompts()) do
                task.spawn(function()
                    tryHoldPrompt(prompt, AutoFinishDuration)
                end)
            end
        end
    end
end)

-- ==========================================
-- PLAYER: FUNCTIONS & ESP
-- ==========================================
TabPlayer:Section({ Title = "Player Functions" })

-- Infinite Stamina
local InfStaminaEnabled = false
local OriginalSprintUpdate = nil
TabPlayer:Toggle({
    Title = "Infinite Stamina",
    Default = false,
    Callback = function(enable)
        InfStaminaEnabled = enable
        pcall(function()
            local success, sprintModule = pcall(function() return require(ReplicatedStorage.Modules.Game.Sprint) end)
            if success and sprintModule then
                local consumeFunc = sprintModule.consume_stamina
                local upvalues = getupvalues(consumeFunc)
                local sprintBar
                for _, uv in ipairs(upvalues) do
                    if type(uv) == "table" and rawget(uv, "sprint_bar") then
                        sprintBar = uv.sprint_bar
                        break
                    end
                end
                if sprintBar then
                    if enable then
                        local originalUpdate = sprintBar.update
                        sprintBar.update = function(...) return originalUpdate(function() return 1 end) end
                        OriginalSprintUpdate = originalUpdate
                    else
                        if OriginalSprintUpdate and sprintBar then
                            sprintBar.update = OriginalSprintUpdate
                            OriginalSprintUpdate = nil
                        end
                    end
                end
            end
        end)
        WindUI:Notify({ Title = "TOM HUB", Content = enable and "Infinite Stamina ENABLED" or "DISABLED", Duration = 1.5 })
    end
})

-- Player ESP
TabPlayer:Section({ Title = "Visual ESP" })
TabPlayer:Toggle({ Title = "Player Name", Default = false, Callback = function(state) ESP_Name = state; if state then for _, pl in ipairs(Players:GetPlayers()) do if pl ~= LocalPlayer then CreatePlayerESP(pl) end end end end })
TabPlayer:Toggle({ Title = "Distance", Default = false, Callback = function(state) ESP_Distance = state end })
TabPlayer:Toggle({ Title = "Health Bar", Default = false, Callback = function(state) ESP_Health = state end })
TabPlayer:Toggle({ Title = "Highlight (Chams)", Default = false, Callback = function(state)
    ESP_Highlight = state
    if not state then for _, data in pairs(ESPObjects) do if data.Highlight then data.Highlight:Destroy() data.Highlight = nil end end end
end })

-- ESP Items (Inventory Viewer de armas)
TabPlayer:Toggle({
    Title = "ESP Items",
    Default = false,
    Callback = function(state)
        WeaponESPEnabled = state
        if not state then
            for _, bg in pairs(WeaponBillboardCache) do bg:Destroy() end
            WeaponBillboardCache = {}
            WeaponCacheTokens = {}
        end
        WindUI:Notify({ Title = "TOM HUB", Content = state and "ESP Items ENABLED" or "ESP Items DISABLED", Duration = 1.5 })
    end
})

-- Items Dropped (ESP de items en el suelo)
TabPlayer:Toggle({
    Title = "Items Dropped",
    Default = false,
    Callback = function(state)
        ItemESPEnabled = state
        if not state then
            for _, v in pairs(ItemDrawingsCache) do
                if v.Billboard then v.Billboard.Enabled = false end
                if v.Highlight then v.Highlight.Enabled = false end
            end
        end
        WindUI:Notify({ Title = "TOM HUB", Content = state and "Items Dropped ENABLED" or "Items Dropped DISABLED", Duration = 1.5 })
    end
})

-- ==========================================
-- SETTINGS: OPTIMIZATION
-- ==========================================
TabSettings:Section({ Title = "Optimization & FPS" })
TabSettings:Toggle({
    Title = "Auto Player Optimization (FPS Boost)",
    Default = false,
    Callback = function(state)
        pcall(function()
            local lighting = game:GetService("Lighting")
            if state then
                lighting.GlobalShadows = false
                lighting.FogEnd = 9e9
                for _, v in ipairs(Workspace:GetDescendants()) do
                    if v:IsA("BasePart") then v.Material = Enum.Material.SmoothPlastic; v.Reflectance = 0 end
                end
            else
                lighting.GlobalShadows = true
            end
        end)
        WindUI:Notify({ Title = "TOM HUB", Content = state and "Optimization ENABLED" or "DISABLED", Duration = 1.5 })
    end
})

-- ==========================================
-- PLAYER ESP SYSTEM LOGIC
-- ==========================================
local function RemovePlayerESP(player)
    pcall(function()
        local data = ESPObjects[player]
        if data then
            if data.NameText then data.NameText:Remove() end
            if data.DistText then data.DistText:Remove() end
            if data.HealthBg then data.HealthBg:Remove() end
            if data.HealthFill then data.HealthFill:Remove() end
            if data.Highlight then data.Highlight:Destroy() end
            ESPObjects[player] = nil
        end
    end)
end

local function CreatePlayerESP(player)
    if player == LocalPlayer or ESPObjects[player] then return end
    local data = { NameText = Drawing.new("Text"), DistText = Drawing.new("Text"), HealthBg = Drawing.new("Square"), HealthFill = Drawing.new("Square"), Highlight = nil }
    data.NameText.Center = true; data.NameText.Outline = true; data.NameText.OutlineColor = Color3.fromRGB(0, 0, 0); data.NameText.Color = Color3.fromRGB(255, 255, 255); data.NameText.Font = 4
    data.DistText.Size = 14; data.DistText.Center = true; data.DistText.Outline = true; data.DistText.OutlineColor = Color3.fromRGB(0, 0, 0); data.DistText.Color = Color3.fromRGB(200, 200, 200); data.DistText.Font = 4
    data.HealthBg.Filled = false; data.HealthBg.Thickness = 1; data.HealthBg.Color = Color3.fromRGB(50, 50, 50); data.HealthBg.Transparency = 0.8
    data.HealthFill.Filled = true; data.HealthFill.Transparency = 0.8
    ESPObjects[player] = data
end

-- Main Player ESP Render Loop
RunService.RenderStepped:Connect(function()
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local myPos = myRoot and myRoot.Position or Vector3.zero

    for player, data in pairs(ESPObjects) do
        local char = player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hrp and hum and hum.Health > 0 then
            local screenPos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
            if not onScreen or screenPos.Z <= 0 then
                data.NameText.Visible = false; data.DistText.Visible = false; data.HealthBg.Visible = false; data.HealthFill.Visible = false
                if data.Highlight then data.Highlight.Enabled = false end
                continue
            end
            local x, y = screenPos.X, screenPos.Y
            local distance = (hrp.Position - myPos).Magnitude
            local healthPercent = math.clamp(hum.Health / (hum.MaxHealth > 0 and hum.MaxHealth or 1), 0, 1)
            local barWidth, barHeight = 60, 4
            local startX, startY = x - (barWidth / 2), y - 35

            if ESP_Highlight then
                if not data.Highlight or not data.Highlight.Parent then
                    local highlight = Instance.new("Highlight")
                    highlight.Name = "TomHubHighlight"; highlight.Adornee = char; highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    highlight.FillTransparency = 0.7; highlight.OutlineTransparency = 0
                    highlight.FillColor = Color3.fromRGB(0, 170, 255); highlight.OutlineColor = Color3.fromRGB(255, 255, 255); highlight.Parent = char
                    data.Highlight = highlight
                end
                data.Highlight.Enabled = true
            elseif data.Highlight then data.Highlight.Enabled = false end

            if ESP_Health then
                data.HealthBg.Position = Vector2.new(startX, startY - 2); data.HealthBg.Size = Vector2.new(barWidth, barHeight); data.HealthBg.Visible = true
                data.HealthFill.Position = Vector2.new(startX, startY - 2); data.HealthFill.Size = Vector2.new(barWidth * healthPercent, barHeight)
                data.HealthFill.Color = Color3.fromHSV(healthPercent * 0.333, 0.8, 0.9); data.HealthFill.Visible = true
            else data.HealthBg.Visible = false; data.HealthFill.Visible = false end

            if ESP_Name then
                local scale = math.clamp(distance / 50, 0, 1)
                data.NameText.Size = math.floor(42 - (42 - 14) * scale); data.NameText.Text = player.Name
                data.NameText.Position = Vector2.new(x, startY - 18); data.NameText.Visible = true
            else data.NameText.Visible = false end

            if ESP_Distance then
                data.DistText.Text = string.format("%.0f studs", distance); data.DistText.Position = Vector2.new(x, y + 20); data.DistText.Visible = true
            else data.DistText.Visible = false end
        else
            data.NameText.Visible = false; data.DistText.Visible = false; data.HealthBg.Visible = false; data.HealthFill.Visible = false
            if data.Highlight then data.Highlight.Enabled = false end
        end
    end
end)

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        task.wait(0.2)
        if ESP_Name or ESP_Distance or ESP_Health or ESP_Highlight then CreatePlayerESP(player) end
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    RemovePlayerESP(player)
end)

--========================================================--
-- ESP ITEMS (INVENTORY VIEWER DE ARMAS - CHINOINFIERNO)
--========================================================--
task.spawn(function()
    while true do
        task.wait(0.3)
        if WeaponESPEnabled then
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= LocalPlayer and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") then
                    local char = pl.Character
                    local root = char.HumanoidRootPart
                    local tools = {}
                    local token = ""
                    
                    local bp = pl:FindFirstChild("Backpack")
                    if bp then
                        for _, t in ipairs(bp:GetChildren()) do 
                            if t:IsA("Tool") and t.Name ~= "Fists" then 
                                table.insert(tools, t) 
                                token = token .. t.Name .. "_"
                            end 
                        end
                    end
                    
                    for _, t in ipairs(char:GetChildren()) do 
                        if t:IsA("Tool") and t.Name ~= "Fists" then 
                            table.insert(tools, t) 
                            token = token .. t.Name .. "_E_"
                        end 
                    end
                    
                    local bg = WeaponBillboardCache[pl]
                    if not bg or not bg.Parent or bg.Adornee ~= root then
                        if bg then pcall(function() bg:Destroy() end) end
                        bg = Instance.new("BillboardGui")
                        bg.Name = "WeaponESP_" .. pl.Name
                        bg.Adornee = root
                        bg.Size = UDim2.new(0, 140, 0, 24)
                        bg.StudsOffset = Vector3.new(0, -4, 0)
                        bg.AlwaysOnTop = true
                        bg.Parent = CoreGui
                        
                        local layout = Instance.new("UIListLayout", bg)
                        layout.FillDirection = Enum.FillDirection.Horizontal
                        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
                        layout.Padding = UDim.new(0, 4)
                        
                        WeaponBillboardCache[pl] = bg
                        WeaponCacheTokens[pl] = nil
                    end

                    if WeaponCacheTokens[pl] ~= token then
                        WeaponCacheTokens[pl] = token
                        bg:ClearAllChildren()
                        
                        local layout = Instance.new("UIListLayout", bg)
                        layout.FillDirection = Enum.FillDirection.Horizontal
                        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
                        layout.Padding = UDim.new(0, 4)
                        
                        for _, t in ipairs(tools) do
                            local info = getWeaponData(t)
                            if info then
                                local icon = Instance.new("ImageLabel", bg)
                                icon.Size = UDim2.new(0, 22, 0, 22)
                                icon.BackgroundTransparency = 0.2
                                icon.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
                                icon.Image = info.ImageId
                                Instance.new("UICorner", icon).CornerRadius = UDim.new(0, 6)
                                
                                local stroke = Instance.new("UIStroke", icon)
                                stroke.Color = RarityColors[info.Rarity] or Color3.fromRGB(255, 255, 255)
                                stroke.Thickness = 1.5
                            end
                        end
                    end
                end
            end
        else
            for _, bg in pairs(WeaponBillboardCache) do bg:Destroy() end
            WeaponBillboardCache = {}
            WeaponCacheTokens = {}
        end
    end
end)

--========================================================--
-- ITEMS DROPPED (ESP DE ITEMS EN EL SUELO - CHINOINFIERNO)
--========================================================--
RunService.RenderStepped:Connect(function()
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    
    if ItemESPEnabled and DroppedItems and myRoot then
        local closestPerName = {}
        
        for _, model in ipairs(DroppedItems:GetChildren()) do
            if model:IsA("Model") and model:FindFirstChild("PickUpZone") then
                local zone = model.PickUpZone
                local dist = (zone.Position - myRoot.Position).Magnitude
                local itemName = model.Name
                if not closestPerName[itemName] or dist < closestPerName[itemName].dist then
                    closestPerName[itemName] = {model = model, dist = dist, zone = zone}
                end
            end
        end

        for _, data in pairs(ItemDrawingsCache) do
            if data.Billboard then data.Billboard.Enabled = false end
            if data.Highlight then data.Highlight.Enabled = false end
        end

        for name, info in pairs(closestPerName) do
            local model = info.model
            local zone = info.zone
            local dist = info.dist
            local itemData = ItemDrawingsCache[model]
            
            if not itemData then
                local bb = Instance.new("BillboardGui")
                bb.Name = "ItemESP_" .. name
                bb.Adornee = zone
                bb.Size = UDim2.new(0, 120, 0, 35)
                bb.StudsOffset = Vector3.new(0, 1.5, 0)
                bb.AlwaysOnTop = true
                bb.Parent = CoreGui

                local label = Instance.new("TextLabel", bb)
                label.Size = UDim2.new(1, 0, 0, 18)
                label.BackgroundTransparency = 1
                label.Text = name
                label.TextColor3 = RarityColors[model:GetAttribute("RarityName")] or Color3.fromRGB(255, 255, 255)
                label.TextStrokeTransparency = 0.2
                label.TextSize = 12
                label.Font = Enum.Font.GothamMedium

                local distLbl = Instance.new("TextLabel", bb)
                distLbl.Name = "DistLbl"
                distLbl.Size = UDim2.new(1, 0, 0, 16)
                distLbl.Position = UDim2.new(0, 0, 0, 16)
                distLbl.BackgroundTransparency = 1
                distLbl.TextColor3 = Color3.fromRGB(230, 230, 240)
                distLbl.TextSize = 11
                distLbl.Font = Enum.Font.GothamMedium

                local hl = Instance.new("Highlight")
                hl.Adornee = model
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.FillTransparency = 0.6
                hl.OutlineTransparency = 0.2
                hl.FillColor = label.TextColor3
                hl.Parent = CoreGui
                
                itemData = {Billboard = bb, DistLabel = distLbl, Highlight = hl}
                ItemDrawingsCache[model] = itemData
            end
            
            if dist <= 300 then
                itemData.Billboard.Enabled = true
                itemData.Highlight.Enabled = true
                if itemData.DistLabel then
                    itemData.DistLabel.Text = string.format("%.0f m", dist * 0.28)
                end
            end
        end
    else
        for _, v in pairs(ItemDrawingsCache) do
            if v.Billboard then v.Billboard.Enabled = false end
            if v.Highlight then v.Highlight.Enabled = false end
        end
    end
end)

print("✓ TOM HUB LOADED!")
print("✓ Anti Kill (Under Map Defense) agregado en GENERAL")
print("✓ Anti Ragdoll (Directo al Servidor) agregado en GENERAL")
print("✓ Auto Finish (Automatización de Remates) agregado en ITEMS")
print("✓ ESP Items + Items Dropped funcionando en PLAYER")
