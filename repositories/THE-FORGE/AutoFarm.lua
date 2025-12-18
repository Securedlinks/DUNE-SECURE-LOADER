local function antiIdleKick()
    local speaker = game.Players.LocalPlayer
    if getconnections then
        for _, connection in pairs(getconnections(speaker.Idled)) do
            if connection["Disable"] then
                connection["Disable"](connection)
            elseif connection["Disconnect"] then
                connection["Disconnect"](connection)
            end
        end
    else
        speaker.Idled:Connect(function()
            game:GetService("VirtualUser"):CaptureController()
            game:GetService("VirtualUser"):ClickButton2(Vector2.new())
        end)
    end
end

antiIdleKick()

local function initAutoFarmTab(Window, syde)
    -- Check place ID for game-specific modifications
    local placeId = game.PlaceId
    local isForgeWorld2 = (placeId == 129009554587176)

local AutoFarmTab = Window:InitTab({ Title = 'Auto Farm' })

    -- Auto Parry variables
    local maxRange = 12
    local parryCooldown = 0
    local running = false
    local conn = nil
    local lastParryTime = 0
    local blockScheduled = 0
    local activeBlock = false

    local RunService = game:GetService("RunService")
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local TweenService = game:GetService("TweenService")
    local Equipments = require(ReplicatedStorage.Shared.Data.Equipments)
    local Knit = require(ReplicatedStorage.Shared.Packages.Knit)
    local CharacterService = Knit.GetService("CharacterService")
    local parryDelay = 0.5  -- Default delay
    local blockDuration = 0.3

    local function getRemote(name)
        local success, result = pcall(function()
            return ReplicatedStorage:WaitForChild("Shared", 2)
                :WaitForChild("Packages", 2)
                :WaitForChild("Knit", 2)
                :WaitForChild("Services", 2)
                :WaitForChild("ToolService", 2)
                :WaitForChild("RF", 2)
                :WaitForChild(name, 2)
        end)
        return success and result or nil
    end

    local function invokeRemote(name)
        local remote = getRemote(name)
        if remote then
            pcall(function()
                remote:InvokeServer()
            end)
            return true
        end
        return false
    end

    local function hasWeaponEquipped()
        local player = Players.LocalPlayer
        if not player or not player.Character then return false end
        return player.Character:FindFirstChildWhichIsA("Tool") ~= nil
    end

    local function equipBestWeapon()
        local player = Players.LocalPlayer
        if not player or not player.Character then return false end
        
        if hasWeaponEquipped() then return true end
        
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        local backpack = player:FindFirstChild("Backpack")
        if not humanoid or not backpack then return false end

        local priorities = {"weapon", "sword", "katana", "blade", "axe"}
        
        for _, priority in ipairs(priorities) do
            for _, item in pairs(backpack:GetChildren()) do
                if item:IsA("Tool") and item.Name:lower():find(priority) then
                    humanoid:EquipTool(item)
                    task.wait(0.1)
                    return true
                end
            end
        end

        for _, item in pairs(backpack:GetChildren()) do
            if item:IsA("Tool") then
                humanoid:EquipTool(item)
                task.wait(0.1)
                return true
            end
        end
        
        return false
    end

    local function findClosestAttackingNPC()
        local living = workspace:FindFirstChild("Living")
        if not living then return nil end
        
        local player = Players.LocalPlayer
        if not player or not player.Character then return nil end
        
        local hrp = player.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end

        local closest, bestDist = nil, math.huge
        
        for _, model in pairs(living:GetChildren()) do
            if model:IsA("Model") and model:GetAttribute("IsNpc") then
                local hum = model:FindFirstChildOfClass("Humanoid")
                local status = model:FindFirstChild("Status")
                local attacking = status and status:FindFirstChild("Attacking")
                
                if hum and hum.Health > 0 and attacking and attacking:IsA("BoolValue") and attacking.Value then
                    local npcHRP = model:FindFirstChild("HumanoidRootPart")
                    if npcHRP then
                        local dist = (npcHRP.Position - hrp.Position).Magnitude
                        if dist <= maxRange and dist < bestDist then
                            bestDist = dist
                            closest = model
                        end
                    end
                end
            end
        end
        
        return closest
    end

    local function startAutoParry()
        if running then return end
        running = true
        activeBlock = false
        blockScheduled = 0
        
        conn = RunService.Heartbeat:Connect(function()
            if not running then return end
            
            local currentTime = tick()
            local mob = findClosestAttackingNPC()
            
            if mob then
                if not activeBlock and (currentTime - lastParryTime) >= parryCooldown then
                    if not hasWeaponEquipped() then
                        equipBestWeapon()
                    end
                    
                    if blockScheduled == 0 then
                        blockScheduled = currentTime + parryDelay
                    end
                    
                    if currentTime >= blockScheduled then
                        invokeRemote("StartBlock")
                        activeBlock = true
                        lastParryTime = currentTime
                        blockScheduled = 0
                        
                        task.delay(blockDuration, function()
                            if activeBlock then
                                invokeRemote("StopBlock")
                                activeBlock = false
                            end
                        end)
                    end
                end
            else
                blockScheduled = 0
                if activeBlock then
                    invokeRemote("StopBlock")
                    activeBlock = false
                end
            end
        end)
    end

    local function stopAutoParry()
        running = false
        if conn then
            conn:Disconnect()
            conn = nil
        end
        if activeBlock then
            invokeRemote("StopBlock")
            activeBlock = false
        end
        blockScheduled = 0
    end



    local pickaxePriorities = {"Demonic Pickaxe", "Magma Pickaxe", "Arcane Pickaxe", "Lightite Pickaxe", "Mythril Pickaxe", "Uranium Pickaxe", "Titanium Pickaxe", "Cobalt Pickaxe", "Stonewake's Pickaxe", "Platinum Pickaxe", "Gold Pickaxe", "Iron Pickaxe", "Bronze Pickaxe", "Stone Pickaxe"}

    local function getPlayerInventory()
        local success, PlayerController = pcall(function()
            return require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
        end)
        if not success or not PlayerController then
            print("[AutoFarm] Failed to get PlayerController")
            return nil
        end
        
        local replica = PlayerController.Replica
        if not replica or not replica.Data or not replica.Data.Inventory then
            print("[AutoFarm] Failed to get replica or inventory")
            return nil
        end
        
        return replica.Data.Inventory
    end

    local function findBestPickaxe()
        local inventory = getPlayerInventory()
        if not inventory or not inventory.Equipments then return nil end
        
        for _, pickaxe in ipairs(pickaxePriorities) do
            for _, item in pairs(inventory.Equipments) do
                if item and item.Name == pickaxe then
                    return pickaxe
                end
            end
        end
        
        return nil
    end

    local function equipPickaxe(pickaxeName)
        local args = {
            {
                Runes = {
                    {
                        IsEmpty = true
                    }
                },
                Name = pickaxeName
            }
        }
        pcall(function()
            game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("CharacterService"):WaitForChild("RF"):WaitForChild("EquipItem"):InvokeServer(table.unpack(args))
        end)
    end

    -- Auto Claim Index variables
    local autoClaimIndexEnabled = false
    local autoClaimConnection = nil
    local autoSwingConnection = nil

    local function startAutoClaimIndex()
        if autoClaimConnection then autoClaimConnection:Disconnect() end
        
        autoClaimConnection = RunService.Heartbeat:Connect(function()
            if not autoClaimIndexEnabled then return end
            
            pcall(function()
                local Players = game:GetService("Players")
                local LocalPlayer = Players.LocalPlayer
                
                if not LocalPlayer then return end
                
                -- Get player's replica data
                local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                local replica = PlayerController.Replica
                
                if not replica or not replica.Data or not replica.Data.Codex then return end
                
                local codex = replica.Data.Codex
                local CodexService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("CodexService"):WaitForChild("RF")
                
                -- Check and claim Ores
                if codex.Ores then
                    for oreName, oreData in pairs(codex.Ores) do
                        if oreData and not oreData.IsClaimed then
                            -- Claim this ore
                            local success = pcall(function()
                                local args = {oreName}
                                CodexService:WaitForChild("ClaimOre"):InvokeServer(unpack(args))
                            end)
                            
                            task.wait(0.5) -- Small delay between claims
                        end
                    end
                end
                
                -- Check and claim Equipments
                if codex.Equipments then
                    for equipmentName, equipmentData in pairs(codex.Equipments) do
                        if equipmentData and not equipmentData.IsClaimed then
                            -- Claim this equipment
                            local success = pcall(function()
                                local args = {equipmentName}
                                CodexService:WaitForChild("ClaimEquipment"):InvokeServer(unpack(args))
                            end)
                            
                            task.wait(0.5) -- Small delay between claims
                        end
                    end
                end
                
                -- Check and claim Enemies
                if codex.Enemies then
                    for enemyName, enemyData in pairs(codex.Enemies) do
                        if enemyData and not enemyData.IsClaimed then
                            -- Claim this enemy
                            local success = pcall(function()
                                local args = {enemyName}
                                CodexService:WaitForChild("ClaimEnemy"):InvokeServer(unpack(args))
                            end)
                            
                            task.wait(0.5) -- Small delay between claims
                        end
                    end
                end
            end)
            
            -- Only check every 2 seconds to avoid spam
            task.wait(2)
        end)
    end

    local function stopAutoClaimIndex()
        if autoClaimConnection then
            autoClaimConnection:Disconnect()
            autoClaimConnection = nil
        end
    end

-- Auto Farm Features Section
AutoFarmTab:Section({ Title = 'Auto Farm Features', Collapsible = true })

    -- Auto Parry Toggle
    AutoFarmTab:Toggle({
        Title = 'Auto Parry',
        Description = 'Automatically parries attacking NPCs',
        Value = false,
        CallBack = function(Value)
            if Value then
                startAutoParry()
            else
                stopAutoParry()
            end
        end,
    })

    AutoFarmTab:TextInput({
        Title = 'Parry Delay',
        PlaceHolder = 'Enter delay in seconds (default: 0.5)',
        ClearOnLost = false,
        CallBack = function(text)
            local num = tonumber(text)
            if num and num >= 0 then
                parryDelay = num
            end
        end,
    })

    -- Auto Equip Best Pickaxe Toggle
    AutoFarmTab:Toggle({
        Title = 'Auto Equip Best Pickaxe',
        Value = false,
        CallBack = function(Value)
            if Value then
                local bestPickaxe = findBestPickaxe()
                if bestPickaxe then
                    equipPickaxe(bestPickaxe)
                end
            end
        end,
    })

    -- Auto Claim Index Toggle
    AutoFarmTab:Toggle({
        Title = 'Auto Claim Index',
        Description = 'Automatically claims unclaimed codex entries',
        Value = false,
        CallBack = function(Value)
            autoClaimIndexEnabled = Value
            if Value then
                startAutoClaimIndex()
            else
                stopAutoClaimIndex()
            end
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Auto Swing',
        Description = 'Swings Pickaxe & Weapons',
        Value = false,
        CallBack = function(Value)
            if Value then
                -- Start auto swing loop
                autoSwingConnection = task.spawn(function()
                    while true do
                        local player = game.Players.LocalPlayer
                        local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
                        if tool then
                            local args
                            if tool.Name:find("Pickaxe") then
                                args = {"Pickaxe"}
                            else
                                args = {"Weapon"}
                            end
                            pcall(function()
                                game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ToolService"):WaitForChild("RF"):WaitForChild("ToolActivated"):InvokeServer(unpack(args))
                            end)
                        end
                        task.wait(0.1)
                    end
                end)
            else
                if autoSwingConnection then
                    pcall(function()
                        task.cancel(autoSwingConnection)
                    end)
                    autoSwingConnection = nil
                end
            end
        end,
    })

    -- Auto Forge variables
    local autoForgeEnabled = false
    local forgeConnections = {}
    local forgeHooked = false

    local function startAutoForge()
        if autoForgeEnabled then return end
        autoForgeEnabled = true

        -- Clean up any existing connections
        for _, conn in pairs(forgeConnections) do
            if conn then conn:Disconnect() end
        end
        forgeConnections = {}

        task.spawn(function()
            local Players = game:GetService("Players")
            local LocalPlayer = Players.LocalPlayer
            local PlayerGui = LocalPlayer and LocalPlayer:WaitForChild("PlayerGui")
            local RunService = game:GetService("RunService")
            local ReplicatedStorage = game:GetService("ReplicatedStorage")

            repeat task.wait() until LocalPlayer.Character

            local Controllers = ReplicatedStorage:WaitForChild("Controllers")
            local ForgeCtrl = require(Controllers:WaitForChild("ForgeController"))

            repeat task.wait(0.1) until ForgeCtrl and ForgeCtrl.Minigames

            -- Hook MeltMinigame (Auto Pump)
            if ForgeCtrl.Minigames.MeltMinigame then
                local origMelt = ForgeCtrl.Minigames.MeltMinigame.Start
                ForgeCtrl.Minigames.MeltMinigame.Start = function(s, d)
                    if not autoForgeEnabled then return origMelt(s, d) end

                    local v1 = workspace:GetServerTimeNow() - d.StartTime
                    local startWait = workspace:GetServerTimeNow()
                    task.wait(d.RequiredTime)
                    local totalWait = workspace:GetServerTimeNow() - startWait
                    return workspace:GetServerTimeNow() - v1 - totalWait
                end
            end

            -- Hook PourMinigame (Auto Pour)
            if ForgeCtrl.Minigames.PourMinigame then
                local origPour = ForgeCtrl.Minigames.PourMinigame.Start
                ForgeCtrl.Minigames.PourMinigame.Start = function(s, d)
                    if not autoForgeEnabled then return origPour(s, d) end

                    local v1 = workspace:GetServerTimeNow() - d.StartTime
                    local startWait = workspace:GetServerTimeNow()
                    task.wait(d.RequiredTime)
                    local totalWait = workspace:GetServerTimeNow() - startWait
                    return workspace:GetServerTimeNow() - v1 - totalWait
                end
            end

            -- Auto Hammer setup
            local trackedNotes = {}
            local pendingNotes = {}
            local childAddedConnection = nil

            -- Hook HammerMinigame module
            local HammerMinigameModule = Controllers:WaitForChild("ForgeController"):FindFirstChild("HammerMinigame")
            if HammerMinigameModule then
                local originalModule = require(HammerMinigameModule)
                local originalCreateNote = originalModule.CreateNote

                -- Setup ChildAdded listener on HammerMinigame GUI
                local forgeGui = PlayerGui:WaitForChild("Forge")
                local hammerMinigame = forgeGui:WaitForChild("HammerMinigame")

                childAddedConnection = hammerMinigame.ChildAdded:Connect(function(child)
                    if not autoForgeEnabled then return end

                    task.defer(function()
                        local frame = child:FindFirstChild("Frame")
                        if not frame then return end

                        local hasCircle = frame:FindFirstChild("Circle")
                        local hasBorder = frame:FindFirstChild("Border")

                        if hasCircle and hasBorder then
                            -- Find matching pending note (oldest one)
                            local noteData = table.remove(pendingNotes, 1)

                            if noteData and not noteData.clicked then
                                noteData.frame = child
                                trackedNotes[child] = noteData

                                -- Calculate exact delay until perfect moment
                                local now = workspace:GetServerTimeNow()
                                local delayTime = noteData.target - now

                                if delayTime > 0 then
                                    task.delay(delayTime, function()
                                        if noteData.clicked or not autoForgeEnabled then return end

                                        noteData.clicked = true

                                        pcall(function()
                                            for _, conn in pairs(getconnections(child.MouseButton1Click)) do
                                                conn:Fire()
                                            end
                                        end)

                                        trackedNotes[child] = nil
                                    end)
                                else
                                    -- Already past target, click immediately
                                    noteData.clicked = true

                                    pcall(function()
                                        for _, conn in pairs(getconnections(child.MouseButton1Click)) do
                                            conn:Fire()
                                        end
                                    end)

                                    trackedNotes[child] = nil
                                end
                            end
                        end
                    end)
                end)

                table.insert(forgeConnections, childAddedConnection)

                -- Hook CreateNote to capture timing data
                originalModule.CreateNote = function(self, arg2, arg3, arg4)
                    if not autoForgeEnabled then
                        return originalCreateNote(self, arg2, arg3, arg4)
                    end

                    local lifetime = arg2.Lifetime
                    local spawnServerTime = workspace:GetServerTimeNow()
                    local targetTime = spawnServerTime + lifetime * 25 / 44
                    local timingIntervals = arg2.TimingIntervals or {}
                    local perfectInterval = nil

                    for _, interval in ipairs(timingIntervals) do
                        if interval.Interval and (not perfectInterval or interval.Interval < perfectInterval) then
                            perfectInterval = interval.Interval
                        end
                    end

                    perfectInterval = perfectInterval or 0.05

                    -- Queue the timing data
                    local noteData = {
                        target = targetTime,
                        intervals = timingIntervals,
                        perfectInterval = perfectInterval,
                        lifetime = lifetime,
                        frame = nil,
                        clicked = false,
                    }

                    table.insert(pendingNotes, noteData)

                    -- Cleanup old pending notes after lifetime
                    task.delay(lifetime + 1, function()
                        for i, note in ipairs(pendingNotes) do
                            if note == noteData then
                                table.remove(pendingNotes, i)
                                break
                            end
                        end
                    end)

                    return originalCreateNote(self, arg2, arg3, arg4)
                end
            end

            -- Main forge loop for auto-hammering molds
            local forgeConnection = RunService.Heartbeat:Connect(function()
                if not autoForgeEnabled then return end

                local forgeGui = PlayerGui:FindFirstChild("Forge")
                if not forgeGui then return end

                local hammerMinigame = forgeGui:FindFirstChild("HammerMinigame")
                if not hammerMinigame or not hammerMinigame.Visible then
                    trackedNotes = {}
                    return
                end

                pcall(function()
                    -- Auto-hammer the mold
                    for _, obj in pairs(workspace.Debris:GetChildren()) do
                        if obj:IsA("Model") and obj.Name == "Mold" and obj:GetAttribute("IsDestroyed") ~= true then
                            local clickDetector = obj:FindFirstChild("ClickDetector", true)
                            if clickDetector then
                                fireclickdetector(clickDetector)
                            end
                        end
                    end

                    -- Clean up old tracked notes
                    for frame, _ in pairs(trackedNotes) do
                        if not frame.Parent then
                            trackedNotes[frame] = nil
                        end
                    end
                end)
            end)

            local EndScreen = PlayerGui:WaitForChild("Forge"):WaitForChild("EndScreen")
            
            table.insert(forgeConnections, forgeConnection)
            
            -- Add monitoring for EndScreen to auto-accept
            local endScreenConnection = EndScreen:GetPropertyChangedSignal("Visible"):Connect(function()
                if not autoForgeEnabled then return end
                if EndScreen.Visible then
                    task.wait(0.5) -- Small delay
                    if EndScreen.Stats and EndScreen.Stats.Visible then
                        pcall(function()
                            local acceptButton = EndScreen.Stats.Frame.AcceptButton
                            if acceptButton and acceptButton.Visible then
                                print("EndScreen monitoring: Found accept button, clicking...")
                                for _, connection in pairs(getconnections(acceptButton.MouseButton1Up)) do
                                    connection:Fire()
                                end
                                for _, connection in pairs(getconnections(acceptButton.MouseButton1Click)) do
                                    connection:Fire()
                                end
                            end
                        end)
                    end
                end
            end)
            
            table.insert(forgeConnections, endScreenConnection)
        end)
    end

    local function stopAutoForge()
        autoForgeEnabled = false
        for _, conn in pairs(forgeConnections) do
            if conn then conn:Disconnect() end
        end
        forgeConnections = {}
    end

AutoFarmTab:Section({ Title = 'Forging', Collapsible = true })

-- Auto Minigames Toggle
AutoFarmTab:Toggle({
    Title = 'Auto Minigames',
    Description = 'Automatically completes forge minigames (pump, pour, hammer)',
    Value = false,
    CallBack = function(Value)
        if Value then
            startAutoForge()
        else
            stopAutoForge()
        end
    end,
})



    -- Farming settings variables
    local movementSpeed = 16
    local distanceOffset = 5
    local heightOffset = 0
    local avoidPlayerEnabled = false
    local avoidPlayerRange = 10
    local avoidPlayerMiningEnabled = false
    local selectedMobs = {}
    local priorityMobs1 = {}
    local priorityMobs2 = {}
    local priorityMobs3 = {}
    local otherMobs = {}
    local priorityRocks1 = {}
    local priorityRocks2 = {}
    local priorityRocks3 = {}
    local otherRocks = {}
    local pickaxeCaveEnabled = false
    local selectedCaveLocation = nil
    local currentMobTween = nil
    local currentMiningRock = nil -- Current rock being mined for ore monitoring
    local oreFoundInCurrentRock = false -- Whether selected ore was found in current rock
    local abandonedRocks = {} -- Rocks abandoned due to wrong ores, with timestamps
    
    -- Farm zone variables
    local farmZoneEnabled = false
    local centerX = 0
    local centerY = 0
    local centerZ = 0
    local zoneRadius = 50
    local zoneHeight = 20
    local zoneVisualization = nil

    -- Anti-teleport variables
    local antiTeleportEnabled = false
    local lastCF, heartbeatConnection
    local movementResumeTime = 0

    -- Ensure we delay movement for a short time after respawn to allow the game's respawn to settle
    local player = Players.LocalPlayer
    if player then
        player.CharacterAdded:Connect(function(char)
            -- Give the game 1 second to finish respawning before our movement resumes
            movementResumeTime = tick() + 1
            -- reset lastCF so anti-teleport won't try to revert to old positions
            lastCF = nil
        end)
    end

    local function startAntiTeleport()
        lastCF = nil
        respawnTime = 0
        heartbeatConnection = RunService.Heartbeat:Connect(function()
            local player = Players.LocalPlayer
            local character = player.Character
            if not character then
                lastCF = nil
                respawnTime = 0
                return
            end
            local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
            if not humanoidRootPart then return end
            
            local currentCF = humanoidRootPart.CFrame
            if not lastCF then
                lastCF = currentCF
                -- mark movement resume time in case CharacterAdded wasn't fired before loop ran
                movementResumeTime = tick() + 1
                return
            end
            
            -- Wait until movementResumeTime (set on respawn) before enforcing anti-teleport
            if tick() < movementResumeTime then return end
            
            local distance = (currentCF.Position - lastCF.Position).Magnitude
            if distance > 50 then
                humanoidRootPart.CFrame = lastCF
            elseif distance > 0 then
                lastCF = currentCF
            end
        end)
    end

    local function stopAntiTeleport()
        if heartbeatConnection then
            heartbeatConnection:Disconnect()
            heartbeatConnection = nil
        end
    end

    local function enableNoclipCam()
        local sc = (debug and debug.setconstant) or setconstant
        local gc = (debug and debug.getconstants) or getconstants
        if not sc or not getgc or not gc then
            return
        end
        local speaker = Players.LocalPlayer
        local pop = speaker.PlayerScripts.PlayerModule.CameraModule.ZoomController.Popper
        for _, v in pairs(getgc()) do
            if type(v) == 'function' and getfenv(v).script == pop then
                for i, v1 in pairs(gc(v)) do
                    if tonumber(v1) == .25 then
                        sc(v, i, 0)
                    end
                end
            end
        end
    end

    local function disableNoclipCam()
        local sc = (debug and debug.setconstant) or setconstant
        local gc = (debug and debug.getconstants) or getconstants
        if not sc or not getgc or not gc then
            return
        end
        local speaker = Players.LocalPlayer
        local pop = speaker.PlayerScripts.PlayerModule.CameraModule.ZoomController.Popper
        for _, v in pairs(getgc()) do
            if type(v) == 'function' and getfenv(v).script == pop then
                for i, v1 in pairs(gc(v)) do
                    if tonumber(v1) == 0 then
                        sc(v, i, .25)
                    end
                end
            end
        end
    end

    -- Auto Kill variables
    local autoKillEnabled = false

    -- Mob lists for different worlds
    local world1Mobs = {
        "Zombie",
        "Elite Zombie",
        "Delver Zombie",
        "Brute Zombie"
    }

    local world2Mobs = {
        "Bomber",
        "Skeleton Rogue",
        "Axe Skeleton",
        "Deathaxe Skeleton",
        "Elite Rogue Skeleton",
        "Elite Deathaxe Skeleton",
        "Reaper",
        "Slime",
        "Blazing Slime"
    }

    -- Shared parry variable
    local activeBlock = false

    -- Farm zone helper functions
    local function isPositionInZone(position)
        if not farmZoneEnabled then return true end
        local center = Vector3.new(centerX, centerY, centerZ)
        local distance = (position - center).Magnitude
        local heightDiff = math.abs(position.Y - centerY)
        return distance <= zoneRadius and heightDiff <= (zoneHeight / 2)
    end

    local function createZoneVisualization()
        if zoneVisualization then destroyZoneVisualization() end

        local center = Vector3.new(centerX, centerY, centerZ)
        local color = Color3.fromRGB(0, 120, 255)
        local segments = 32

        -- Create holder part at center
        zoneVisualization = Instance.new("Part")
        zoneVisualization.Size = Vector3.new(1, 1, 1)
        zoneVisualization.Transparency = 1
        zoneVisualization.CanCollide = false
        zoneVisualization.Anchored = true
        zoneVisualization.Position = center
        zoneVisualization.Parent = workspace

        -- Function to create beam
        local function createBeam(a0, a1)
            local beam = Instance.new("Beam")
            beam.Attachment0 = a0
            beam.Attachment1 = a1
            beam.FaceCamera = true
            beam.Width0 = 0.25
            beam.Width1 = 0.25
            beam.Color = ColorSequence.new(color)
            beam.LightEmission = 1
            beam.LightInfluence = 0
            beam.Transparency = NumberSequence.new(0)
            beam.ZOffset = 10 -- Increased to render more on top
            beam.Parent = zoneVisualization
        end

        -- Create bottom ring
        local bottomAttachments = {}
        for i = 1, segments do
            local angle = (i / segments) * math.pi * 2
            local x = math.cos(angle) * zoneRadius
            local z = math.sin(angle) * zoneRadius
            local y = -zoneHeight / 2

            local attach = Instance.new("Attachment")
            attach.Position = Vector3.new(x, y, z)
            attach.Parent = zoneVisualization
            table.insert(bottomAttachments, attach)
        end

        -- Create top ring
        local topAttachments = {}
        for i = 1, segments do
            local angle = (i / segments) * math.pi * 2
            local x = math.cos(angle) * zoneRadius
            local z = math.sin(angle) * zoneRadius
            local y = zoneHeight / 2

            local attach = Instance.new("Attachment")
            attach.Position = Vector3.new(x, y, z)
            attach.Parent = zoneVisualization
            table.insert(topAttachments, attach)
        end

        -- Connect bottom ring
        for i = 1, #bottomAttachments do
            local current = bottomAttachments[i]
            local nextAttach = bottomAttachments[i % #bottomAttachments + 1]
            createBeam(current, nextAttach)
        end

        -- Connect top ring
        for i = 1, #topAttachments do
            local current = topAttachments[i]
            local nextAttach = topAttachments[i % #topAttachments + 1]
            createBeam(current, nextAttach)
        end

        -- Connect top and bottom rings with vertical beams
        for i = 1, segments do
            createBeam(bottomAttachments[i], topAttachments[i])
        end
    end

    local function destroyZoneVisualization()
        if zoneVisualization then
            zoneVisualization:Destroy()
            zoneVisualization = nil
        end
    end

    local function updateZoneVisualization()
        if farmZoneEnabled then
            destroyZoneVisualization()
            createZoneVisualization()
        end
    end

    -- Function to check if a position is too close to other players
    local function isNearOtherPlayers(position)
        if not avoidPlayerEnabled then 
            return false 
        end
        
        local players = game:GetService("Players")
        local localPlayer = players.LocalPlayer
        local playerCount = 0
        
        for _, player in pairs(players:GetPlayers()) do
            if player ~= localPlayer and player.Character then
                local hrp = player.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    playerCount = playerCount + 1
                    local distance = (position - hrp.Position).Magnitude
                    if distance <= avoidPlayerRange then
                        return true
                    end
                end
            end
        end
        return false
    end

    -- Function to check if local player should move away from other players
    local function shouldAvoidPlayers()
        if not avoidPlayerEnabled then return false end
        
        local players = game:GetService("Players")
        local localPlayer = players.LocalPlayer
        local character = localPlayer.Character
        if not character then return false end
        
        local hrp = character:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end
        
        for _, player in pairs(players:GetPlayers()) do
            if player ~= localPlayer and player.Character then
                local otherHrp = player.Character:FindFirstChild("HumanoidRootPart")
                if otherHrp then
                    local distance = (hrp.Position - otherHrp.Position).Magnitude
                    if distance <= avoidPlayerRange then
                        return otherHrp.Position -- Return the position to move away from
                    end
                end
            end
        end
        return false
    end

    -- Function to move away from a threatening player
    local function moveAwayFromPlayer(threatPosition)
        local players = game:GetService("Players")
        local localPlayer = players.LocalPlayer
        local character = localPlayer.Character
        if not character then return end
        
        local hrp = character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        
        -- Calculate direction away from the threat
        local awayDirection = (hrp.Position - threatPosition).Unit
        local targetPosition = hrp.Position + (awayDirection * (avoidPlayerRange + 10)) -- Move well beyond the range
        
        -- Cancel any existing tweens
        if currentMobTween then
            currentMobTween:Cancel()
            currentMobTween = nil
        end
        if currentMiningTween then
            currentMiningTween:Cancel()
            currentMiningTween = nil
        end
        
        -- Move away instantly
        hrp.CFrame = CFrame.new(targetPosition)
        lastCF = hrp.CFrame
        
        -- Clear velocities
        hrp.Velocity = Vector3.new(0, 0, 0)
        hrp.RotVelocity = Vector3.new(0, 0, 0)
        hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    end

    local function findClosestMobInZone(selectedMobs)
        local living = workspace:FindFirstChild("Living")
        if not living then return nil end

        local player = Players.LocalPlayer
        if not player or not player.Character then return nil end

        local hrp = player.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end

        local closestMob = nil
        local closestDistance = math.huge

        for _, mobModel in pairs(living:GetChildren()) do
            if mobModel:IsA("Model") and mobModel:GetAttribute("IsNpc") then
                -- Check if mob is alive
                local mobHumanoid = mobModel:FindFirstChildOfClass("Humanoid")
                if not mobHumanoid or mobHumanoid.Health <= 0 then
                    continue
                end

                local mobName = mobModel.Name
                -- Strip numbers from end of name (e.g., "Zombie12345" -> "Zombie")
                -- Also remove spaces and make lowercase for better matching
                local baseName = string.lower( (mobName:match("^(.-)%d*$") or mobName):gsub("%s+", "") )

                -- Check if mob matches selection criteria
                local mobMatches = false
                if #selectedMobs == 0 then
                    -- No specific mobs selected, accept any mob
                    mobMatches = true
                else
                    -- Check if this mob is in the selected list
                    for _, selectedName in ipairs(selectedMobs) do
                        local cleanSelected = string.lower(selectedName:gsub("%s+", ""))
                        if baseName == cleanSelected then
                            mobMatches = true
                            break
                        end
                    end
                end

                if mobMatches then
                    local mobPivot = mobModel:GetPivot()
                    if mobPivot then
                        -- Check if mob is within farm zone
                        if farmZoneEnabled and not isPositionInZone(mobPivot.Position) then
                            continue -- Skip mobs outside zone
                        end

                        local distance = (mobPivot.Position - hrp.Position).Magnitude
                        if distance < closestDistance then
                            closestDistance = distance
                            closestMob = mobModel
                        end
                    end
                end
            end
        end

        return closestMob
    end

    local function equipPickaxe(pickaxeName)
        local args = {
            {
                Runes = {
                    {
                        IsEmpty = true
                    }
                },
                Name = pickaxeName
            }
        }
        pcall(function()
            game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("CharacterService"):WaitForChild("RF"):WaitForChild("EquipItem"):InvokeServer(table.unpack(args))
        end)
    end

    -- Auto Kill variables
    local autoKillConnection = nil
    local noclipConnection = nil
    local autoEquipConnection = nil
    local equippedWeapon = nil

    local function startAutoKill()
        if autoKillConnection then autoKillConnection:Disconnect() end
        if noclipConnection then noclipConnection:Disconnect() end
        
        enableNoclipCam()
        
        -- Equip weapon immediately when starting
        local function equipWeaponFromHotbar()
            pcall(function()
                local player = Players.LocalPlayer
                if not player or not player.Backpack or not player.Character then return end
                local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                if not humanoid then return end
                -- Find weapon tool in backpack
                for _, tool in pairs(player.Backpack:GetChildren()) do
                    if tool:IsA("Tool") and (tool.Name == "Weapon" or Equipments.Items.Weapon[tool.Name]) then
                        humanoid:EquipTool(tool)
                        task.wait(0.1)
                        local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                        if equippedTool then
                            equippedWeapon = equippedTool
                        end
                        return
                    end
                end
            end)
        end
        
        equipWeaponFromHotbar()
        
        -- Enable full noclip
        noclipConnection = RunService.Stepped:Connect(function()
            if not autoKillEnabled then return end
            
            pcall(function()
                local player = Players.LocalPlayer
                local character = player.Character
                if not character then return end
                
                local humanoid = character:FindFirstChild("Humanoid")
                if humanoid then
                    humanoid.PlatformStand = false
                end
                
                -- Ensure weapon is equipped when Auto Kill starts
                local function equipWeaponFromHotbar()
                    pcall(function()
                        local player = Players.LocalPlayer
                        if not player or not player.Backpack or not player.Character then return end
                        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                        if not humanoid then return end
                        -- If already holding a tool, prefer keeping it
                        local currentTool = player.Character:FindFirstChildWhichIsA("Tool")
                        if currentTool then
                            return
                        end
                        -- Find weapon tool in backpack
                        for _, tool in pairs(player.Backpack:GetChildren()) do
                            if tool:IsA("Tool") and (tool.Name == "Weapon" or Equipments.Items.Weapon[tool.Name]) then
                                humanoid:EquipTool(tool)
                                task.wait(0.1)
                                local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                                if equippedTool then
                                    equippedWeapon = equippedTool
                                end
                                return
                            end
                        end
                    end)
                end

                -- equip now and monitor to re-equip if unequipped
                equipWeaponFromHotbar()
                if autoEquipConnection then autoEquipConnection:Disconnect(); autoEquipConnection = nil end
                local autoEquipAcc = 0
                autoEquipConnection = RunService.Heartbeat:Connect(function(dt)
                    -- check only once per 0.1 second to be more responsive
                    autoEquipAcc = autoEquipAcc + dt
                    if autoEquipAcc < 0.1 then return end
                    autoEquipAcc = 0
                    pcall(function()
                        if not autoKillEnabled then return end
                        local player = Players.LocalPlayer
                        if not player or not player.Character then return end
                        local currentTool = player.Character:FindFirstChildWhichIsA("Tool")
                        if not currentTool then
                            -- Try to re-equip the last equipped weapon if still in backpack
                            if equippedWeapon and equippedWeapon.Parent == player.Backpack then
                                player.Character.Humanoid:EquipTool(equippedWeapon)
                            else
                                -- Find weapon tool in backpack
                                for _, tool in pairs(player.Backpack:GetChildren()) do
                                    if tool:IsA("Tool") and (tool.Name == "Weapon" or Equipments.Items.Weapon[tool.Name]) then
                                        player.Character.Humanoid:EquipTool(tool)
                                        task.wait(0.1)
                                        local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                                        if equippedTool then
                                            equippedWeapon = equippedTool
                                        end
                                        return
                                    end
                                end
                            end
                        end
                    end)
                end)
                -- Disable collision on ALL parts including legs, arms, torso, head, etc.
                for _, part in pairs(character:GetDescendants()) do
                    if part:IsA("BasePart") or part:IsA("Part") or part:IsA("MeshPart") then
                        part.CanCollide = false
                        part.Velocity = Vector3.new(0, 0, 0)
                        part.RotVelocity = Vector3.new(0, 0, 0)
                    end
                end
                
                -- Also disable collision on accessories
                for _, accessory in pairs(character:GetChildren()) do
                    if accessory:IsA("Accessory") then
                        local handle = accessory:FindFirstChild("Handle")
                        if handle and handle:IsA("BasePart") then
                            handle.CanCollide = false
                        end
                    end
                end
            end)
        end)
        
        autoKillConnection = RunService.Heartbeat:Connect(function()
            if not autoKillEnabled then return end
            
            -- Wait until movementResumeTime (set on respawn) before starting movement
            if tick() < movementResumeTime then return end
            
            pcall(function()
                local player = Players.LocalPlayer
                local character = player.Character
                if not character then return end
                
                local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                local humanoid = character:FindFirstChild("Humanoid")
                if not humanoid or not humanoidRootPart then return end
                
                -- Check if we need to avoid other players
                local threatPosition = shouldAvoidPlayers()
                if threatPosition then
                    moveAwayFromPlayer(threatPosition)
                    return -- Don't do normal farming while avoiding players
                end
                
                local living = workspace:FindFirstChild("Living")
                if not living then return end
                
                -- Find closest mob within zone (prioritizing selected mobs)
                local closestMob = findClosestMobInZone(priorityMobs1)
                if not closestMob then
                    closestMob = findClosestMobInZone(priorityMobs2)
                end
                if not closestMob then
                    closestMob = findClosestMobInZone(priorityMobs3)
                end
                if not closestMob then
                    closestMob = findClosestMobInZone(otherMobs)
                end

                -- Check if current target mob is still in zone
                if closestMob and farmZoneEnabled then
                    local mobPos = closestMob:GetPivot().Position
                    if not isPositionInZone(mobPos) then
                        closestMob = nil
                    end
                end

                if closestMob then
                    -- Re-check if mob is still alive
                    local mobHumanoid = closestMob:FindFirstChildOfClass("Humanoid")
                    if not mobHumanoid or mobHumanoid.Health <= 0 then
                        return
                    end
                    
                    -- Cancel any existing tween
                    if currentMobTween then
                        currentMobTween:Cancel()
                        currentMobTween = nil
                    end
                    
                    local mobPivot = closestMob:GetPivot()
                    local mobPosition = mobPivot.Position
                    local mobLookVector = mobPivot.LookVector
                    
                    -- Lock position to mob: stay at distance offset in FRONT of mob's facing direction, with height offset
                    local targetPosition = mobPosition + (mobLookVector * distanceOffset) + Vector3.new(0, heightOffset, 0)
                    
                    -- Calculate distance to target
                    local distance = (targetPosition - humanoidRootPart.Position).Magnitude
                    
                    local closestDistance = (mobPosition - humanoidRootPart.Position).Magnitude
                    
                    if distance > 1 then
                        if closestDistance < 30 and tick() >= movementResumeTime then
                            -- Teleport to target position if mob is close and we're allowed to move after respawn
                            humanoidRootPart.CFrame = CFrame.new(targetPosition, mobPosition)
                            lastCF = humanoidRootPart.CFrame
                            
                            -- Clear all velocities to prevent physics interference
                            humanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.RotVelocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                            
                            -- Attack immediately
                            pcall(function()
                                local args = {"Weapon"}
                                game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ToolService"):WaitForChild("RF"):WaitForChild("ToolActivated"):InvokeServer(table.unpack(args))
                            end)
                            
                            return
                        else
                            -- If we just respawned or teleport not allowed, tween to target instead
                            local tweenTime = math.max(distance / movementSpeed, 0.1) -- Use farming movement speed
                            local tweenInfo = TweenInfo.new(tweenTime, Enum.EasingStyle.Linear)
                            currentMobTween = TweenService:Create(humanoidRootPart, tweenInfo, {CFrame = CFrame.new(targetPosition, mobPosition)})
                            currentMobTween:Play()
                        end
                    else
                        -- At target position, face mob
                        humanoidRootPart.CFrame = CFrame.new(targetPosition, mobPosition)
                        lastCF = humanoidRootPart.CFrame
                        
                        -- Clear all velocities to prevent physics interference
                        humanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.RotVelocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                        
                        -- Attack when close
                        if not activeBlock then
                            pcall(function()
                                local args = {"Weapon"}
                                game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ToolService"):WaitForChild("RF"):WaitForChild("ToolActivated"):InvokeServer(table.unpack(args))
                            end)
                        end
                    end
                end
            end)
        end)
    end
    
    local function stopAutoKill()
        disableNoclipCam()
        
        if autoKillConnection then
            autoKillConnection:Disconnect()
            autoKillConnection = nil
        end
        
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
        if autoEquipConnection then
            autoEquipConnection:Disconnect()
            autoEquipConnection = nil
        end
        
        -- Cancel any active tween
        if currentMobTween then
            currentMobTween:Cancel()
            currentMobTween = nil
        end
        
        -- Reset camera
        local camera = workspace.CurrentCamera
        camera.CameraType = Enum.CameraType.Custom
        
        -- Reset movement speed and collision
        pcall(function()
            local player = Players.LocalPlayer
            if player.Character then
                local humanoid = player.Character:FindFirstChild("Humanoid")
                if humanoid then
                    humanoid.WalkSpeed = 16
                    humanoid.PlatformStand = false
                end
                
                -- Re-enable collision
                for _, part in pairs(player.Character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = true
                    end
                end
            end
        end)
    end


    _G.selectedOres = _G.selectedOres or {}
    _G.oreAmounts = _G.oreAmounts or {}
    _G.selectedItemType = _G.selectedItemType or "Weapon"

    -- Forge Automation Controls (global for Forge module access)
    _G.selectedItemType = "Weapon"
    _G.selectedOres = {"", "", "", ""} -- 4 ore selections
    _G.oreAmounts = {"3", "0", "0", "0"} -- Default amounts
    local function startForgeAutomation()
        if forgeAutomationConnection then 
            forgeAutomationConnection:Disconnect()
        end
        
        forgeAutomationConnection = task.spawn(function()
            while autoStartForgeEnabled do
                -- Check if forge is open and ready
                local success, ForgeCtrl = pcall(function()
                    local Controllers = game.ReplicatedStorage:WaitForChild("Controllers")
                    return require(Controllers:WaitForChild("ForgeController"))
                end)
                
                if not success then
                    task.wait(1)
                elseif not ForgeCtrl then
                    task.wait(1)
                elseif not ForgeCtrl.Station then
                    task.wait(1)
                elseif not game.Players.LocalPlayer.PlayerGui:FindFirstChild("Forge") or not game.Players.LocalPlayer.PlayerGui.Forge.Enabled then
                    pcall(function()
                        local ProximityService = Knit.GetService("ProximityService")
                        ProximityService:Forge(workspace.Proximity.Forge)
                    end)
                    task.wait(2) -- Wait for forge to open
                else
                    -- Check if a forge is currently in progress
                    local forgeGui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Forge")
                    local forgeInProgress = forgeGui and forgeGui.Enabled and not forgeGui.EndScreen.Visible
                    
                    if forgeInProgress then
                        
                        -- Wait for current forge to complete or timeout
                        local startTime = tick()
                        local maxWaitTime = 300 -- 5 minutes max wait
                        
                        while (tick() - startTime) < maxWaitTime do
                            -- Check if EndScreen is visible (forge completed)
                            if forgeGui and forgeGui.EndScreen.Visible then
                                break
                            end
                            
                            task.wait(0.5)
                        end
                        
                        if (tick() - startTime) >= maxWaitTime then
                        else
                            -- Wait a bit after completion before starting new forge
                            task.wait(2)
                        end
                    end
                    
                    -- Build ores table
                    print("Building ores table...")
                    local oresTable = {}
                    for i = 1, 4 do
                        local oreName = _G.selectedOres[i]
                        local amount = tonumber(_G.oreAmounts[i]) or 0
                        print("Ore " .. i .. ": " .. (oreName or "nil") .. " x " .. amount)
                        if oreName and oreName ~= "" and amount > 0 then
                            oresTable[oreName] = amount
                        end
                    end
                    
                    -- Check inventory and filter to available ores
                    local inventory = getPlayerInventory()
                    if not inventory then
                        print("[AutoFarm] inventory unavailable, retrying...")
                        task.wait(1)
                    else
                        -- Filter to only available ores
                        for oreName, requiredAmount in pairs(oresTable) do
                            local available = inventory[oreName] or 0
                            if available < requiredAmount then
                                print("Not enough " .. oreName .. " (have " .. available .. ", need " .. requiredAmount .. ") - skipping")
                                oresTable[oreName] = nil
                            end
                        end
                        
                        -- Recalculate total ores
                        local totalOres = 0
                        for _, amount in pairs(oresTable) do
                            totalOres = totalOres + amount
                        end
                        
                        if totalOres >= 3 then
                            print("Using available ores: " .. totalOres .. " total")
                            
                            -- Get the Forge UI module to properly select ores
                            local success, ForgeModule = pcall(function()
                                local UIController = Knit.GetController("UIController")
                                return UIController.Modules.Forge
                            end)
                            
                            if success and ForgeModule then
                                print("ForgeModule loaded successfully")
                                
                                -- Clear existing ores
                                print("Clearing existing ores...")
                                ForgeModule.addedOres = {}
                                local forgeGui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Forge")
                                if forgeGui and forgeGui.OreSelect and forgeGui.OreSelect.Forge and forgeGui.OreSelect.Forge.Ores then
                                    for _, frame in pairs(forgeGui.OreSelect.Forge.Ores:GetChildren()) do
                                        if frame:IsA("GuiObject") then
                                            frame:Destroy()
                                        end
                                    end
                                end
                                
                                -- Set item type
                                local itemType = _G.selectedItemType or "Weapon"
                                print("Setting item type to: " .. itemType)
                                ForgeModule:SelectItemType(itemType)
                                
                                -- Add ores
                                print("Adding ores...")
                                for oreName, amount in pairs(oresTable) do
                                    print("Adding " .. amount .. "x " .. oreName)
                                    for i = 1, amount do
                                        ForgeModule:AddOre(oreName)
                                        task.wait(0.1)
                                    end
                                end
                                
                                -- Verify ores were added
                                local actualTotal = 0
                                for oreName, count in pairs(ForgeModule.addedOres) do
                                    actualTotal = actualTotal + count
                                    print("Added: " .. oreName .. " x" .. count)
                                end
                                print("Total ores added: " .. actualTotal)
                                
                                if actualTotal >= 3 then
                                    -- Start forge
                                    print("Starting forge...")
                                    task.wait(0.5)
                                    
                                    local success, err = pcall(function()
                                        local forgeButton = game.Players.LocalPlayer.PlayerGui:WaitForChild("Forge").OreSelect.Forge
                                        for _, connection in pairs(getconnections(forgeButton.MouseButton1Click)) do
                                            connection:Fire()
                                        end
                                    end)
                                    
                                    if success then
                                        print("✅ Forge started successfully!")
                                        
                                        -- Wait for forge to complete - check for EndScreen or timeout
                                        local startTime = tick()
                                        local maxWaitTime = 300 -- 5 minutes max wait
                                        
                                        while (tick() - startTime) < maxWaitTime do
                                            -- Check if EndScreen is visible (forge completed)
                                            local forgeGui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Forge")
                                            if forgeGui and forgeGui.EndScreen.Visible then
                                                print("Forge completed, auto-accepting...")
                                                -- Try to click the accept button automatically
                                                pcall(function()
                                                    local acceptButton = forgeGui.EndScreen.Stats.Frame.AcceptButton
                                                    if acceptButton and acceptButton.Visible then
                                                        print("Found accept button, clicking...")
                                                        
                                                        -- Method 1: Fire MouseButton1Up connections
                                                        for _, connection in pairs(getconnections(acceptButton.MouseButton1Up)) do
                                                            connection:Fire()
                                                        end
                                                        
                                                        -- Method 2: Fire MouseButton1Click connections (backup)
                                                        for _, connection in pairs(getconnections(acceptButton.MouseButton1Click)) do
                                                            connection:Fire()
                                                        end
                                                        
                                                        -- Method 3: Simulate input (additional backup)
                                                        task.spawn(function()
                                                            local VirtualInputManager = game:GetService("VirtualInputManager")
                                                            local buttonPos = acceptButton.AbsolutePosition
                                                            local buttonSize = acceptButton.AbsoluteSize
                                                            local clickX = buttonPos.X + buttonSize.X / 2
                                                            local clickY = buttonPos.Y + buttonSize.Y / 2
                                                            
                                                            VirtualInputManager:SendMouseButtonEvent(clickX, clickY, 0, true, game, 0)
                                                            task.wait(0.1)
                                                            VirtualInputManager:SendMouseButtonEvent(clickX, clickY, 0, false, game, 0)
                                                        end)
                                                        
                                                        print("✓ Auto-accepted forged item!")
                                                    else
                                                        print("Accept button not found or not visible, using EndForge...")
                                                        local ForgeService = Knit.GetService("ForgeService")
                                                        ForgeService.RF.EndForge:InvokeServer()
                                                    end
                                                end)
                                                break
                                            end
                                            
                                            task.wait(0.5)
                                        end
                                        
                                        if (tick() - startTime) >= maxWaitTime then
                                            warn("Forge timed out after 5 minutes")
                                        end
                                        
                                        -- Wait a bit before checking again
                                        task.wait(1)
                                    else
                                        warn("❌ Failed to start forge:", err)
                                        task.wait(1)
                                    end
                                else
                                    print("Not enough ores added: " .. actualTotal)
                                    task.wait(1)
                                end
                            else
                                print("Failed to load ForgeModule")
                                task.wait(1)
                            end
                        else
                            print("Not enough available ores selected (need at least 3)")
                            task.wait(5)
                        end
                    end
                end
            end
        end)
    end

    local function stopForgeAutomation()
        if forgeAutomationConnection then
            task.cancel(forgeAutomationConnection)
            forgeAutomationConnection = nil
        end
    end

    -- Open Forge Button
    AutoFarmTab:Button({
        Title = 'Open Forge',
        Description = 'Opens the forge interface',
        CallBack = function()
            local ProximityService = Knit.GetService("ProximityService")
            ProximityService:Forge(workspace.Proximity.Forge)
        end,
    })

    -- All ores in the game
    local allOres = {
        -- General
        "Stone", "Sand Stone", "Copper", "Iron", "Tin", "Silver", "Gold", "Platinum",
        "Starite", "Galaxite", "Fichillium", "Fichilliumorite",
        -- Island 1
        "Poopite", "Bananite", "Cardboardite", "Mushroomite", "Aite", "Grass",
        -- Island 2
        "Cobalt", "Titanium", "Lapis Lazuli", "Quartz", "Amethyst", "Topaz",
        "Diamond", "Sapphire", "Cuprite", "Emerald", "Ruby", "Rivalite",
        "Uranium", "Mythril", "Eye Ore", "Lightite", "Volcanic Rock",
        "Obsidian", "Fireite", "Magmaite", "Demonite", "Darkryte",
        "Boneite", "Dark Boneite", "Slimite",
        -- Crystals
        "Crimson Crystal", "Blue Crystal", "Green Crystal", "Orange Crystal",
        "Magenta Crystal", "Arcane Crystal", "Rainbow Crystal"
    }

    AutoFarmTab:Dropdown({
        Title = 'Select Type Item',
        Options = {"Weapon", "Armor"},
        PlaceHolder = 'Select item type...',
        CallBack = function(selected)
            _G.selectedItemType = selected
            print("Selected item type: " .. (selected or "nil"))
        end,
    })

    -- Ore selection dropdowns
    for i = 1, 4 do
        AutoFarmTab:Row({
            {
                Type = "Dropdown",
                Title = 'Select Item ' .. i,
                Options = allOres,
                PlaceHolder = 'Select ore ' .. i .. '...',
                CallBack = function(selected)
                    _G.selectedOres[i] = selected or ""
                    print("Selected ore " .. i .. ": " .. (selected or "nil"))
                end,
            },
            {
                Type = "TextInput",
                Title = 'Amount ' .. i,
                PlaceHolder = 'Enter amount...',
                ClearOnLost = false,
                NumbersOnly = true,
                CallBack = function(value)
                    _G.oreAmounts[i] = value
                    print("Amount " .. i .. ": " .. (value or "nil"))
                end,
            }
        })
    end

    AutoFarmTab:Button({
        Title = 'Start Quick Forge',
        Description = 'Forge with selected ores',
        CallBack = function()
            print("=== Quick Forge Starting ===")
            print("Item Type: " .. (_G.selectedItemType or "Weapon"))
            
            -- Build ores table
            local oresTable = {}
            for i = 1, 4 do
                local oreName = _G.selectedOres[i]
                local amount = tonumber(_G.oreAmounts[i]) or 0
                print("Ore " .. i .. ": " .. (oreName or "nil") .. " x " .. amount)
                if oreName and oreName ~= "" and amount > 0 then
                    oresTable[oreName] = amount
                end
            end
            
            -- Check if we have enough ores
            local totalOres = 0
            for _, amount in pairs(oresTable) do
                totalOres = totalOres + amount
            end
            
            if totalOres < 3 then
                print("Not enough ores selected (need at least 3)")
                return
            end
            
            -- Open forge if not already open
            local forgeGui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Forge")
            if not forgeGui or not forgeGui.Enabled then
                print("Opening forge...")
                local success, err = pcall(function()
                    local ProximityService = Knit.GetService("ProximityService")
                    ProximityService:Forge(workspace.Proximity.Forge)
                end)
                
                if not success then
                    warn("Failed to open forge:", err)
                    return
                end
                
                task.wait(2)
            end
            
            -- Get controllers
            local success, UIController = pcall(function()
                return Knit.GetController("UIController")
            end)
            
            if not success or not UIController then
                warn("Failed to get UIController")
                return
            end
            
            local ForgeModule = UIController.Modules.Forge
            if not ForgeModule then
                warn("Forge module not loaded")
                return
            end
            
            -- Check inventory
            local inventory = getPlayerInventory()
            if not inventory then
                warn("Failed to get inventory")
                return
            end
            
            -- Filter to only available ores
            for oreName, requiredAmount in pairs(oresTable) do
                local available = inventory[oreName] or 0
                if available < requiredAmount then
                    print("Not enough " .. oreName .. " (have " .. available .. ", need " .. requiredAmount .. ") - skipping")
                    oresTable[oreName] = nil
                end
            end
            
            -- Recalculate total ores
            local totalOres = 0
            for _, amount in pairs(oresTable) do
                totalOres = totalOres + amount
            end
            
            if totalOres < 3 then
                print("Not enough available ores selected (need at least 3)")
                return
            end
            
            print("Using available ores: " .. totalOres .. " total")
            
            -- Clear existing ores
            print("Clearing existing ores...")
            ForgeModule.addedOres = {}
            local forgeGui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Forge")
            if forgeGui and forgeGui.OreSelect and forgeGui.OreSelect.Forge and forgeGui.OreSelect.Forge.Ores then
                for _, frame in pairs(forgeGui.OreSelect.Forge.Ores:GetChildren()) do
                    if frame:IsA("GuiObject") then
                        frame:Destroy()
                    end
                end
            end
            
            -- Set item type
            local itemType = _G.selectedItemType or "Weapon"
            print("Setting item type to: " .. itemType)
            ForgeModule:SelectItemType(itemType)
            
            -- Add ores
            print("Adding ores...")
            for oreName, amount in pairs(oresTable) do
                print("Adding " .. amount .. "x " .. oreName)
                for i = 1, amount do
                    ForgeModule:AddOre(oreName)
                    task.wait(0.1)
                end
            end
            
            -- Verify ores were added
            local actualTotal = 0
            for oreName, count in pairs(ForgeModule.addedOres) do
                actualTotal = actualTotal + count
                print("Added: " .. oreName .. " x" .. count)
            end
            print("Total ores added: " .. actualTotal)
            
            if actualTotal < 3 then
                warn("Failed to add enough ores! Only added: " .. actualTotal)
                return
            end
            
            -- Start forge
            print("Starting forge...")
            task.wait(0.5)
            
            local success, err = pcall(function()
                local forgeButton = game.Players.LocalPlayer.PlayerGui:WaitForChild("Forge").OreSelect.Forge
                for _, connection in pairs(getconnections(forgeButton.MouseButton1Click)) do
                    connection:Fire()
                end
            end)
            
            if success then
                print("✅ Forge started successfully!")
                syde:Notify({
                    Title = 'Forge Started',
                    Content = 'Forging ' .. itemType .. ' with selected ores',
                    Duration = 3
                })
            else
                warn("❌ Failed to start forge:", err)
            end
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Auto Start Forge',
        Description = 'Automatically start forging with selected ores',
        Value = false,
        CallBack = function(v)
            autoStartForgeEnabled = v
            if v then
                print("[AutoFarm] Auto Forge Toggle enabled - performing initial forge...")
                
                -- Perform immediate forge action like the button does
                local function performForge()
                    print("=== Auto Forge Starting ===")
                    print("Item Type: " .. (_G.selectedItemType or "Weapon"))
                    
                    -- Build ores table
                    local oresTable = {}
                    for i = 1, 4 do
                        local oreName = _G.selectedOres[i]
                        local amount = tonumber(_G.oreAmounts[i]) or 0
                        print("Ore " .. i .. ": " .. (oreName or "nil") .. " x " .. amount)
                        if oreName and oreName ~= "" and amount > 0 then
                            oresTable[oreName] = amount
                        end
                    end
                    
                    -- Check if we have enough ores
                    local totalOres = 0
                    for _, amount in pairs(oresTable) do
                        totalOres = totalOres + amount
                    end
                    
                    if totalOres < 3 then
                        print("Not enough ores selected (need at least 3)")
                        return
                    end
                    
                    -- Open forge if not already open
                    local forgeGui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Forge")
                    if not forgeGui or not forgeGui.Enabled then
                        print("Opening forge...")
                        local success, err = pcall(function()
                            local ProximityService = Knit.GetService("ProximityService")
                            ProximityService:Forge(workspace.Proximity.Forge)
                        end)
                        
                        if not success then
                            warn("Failed to open forge:", err)
                            return
                        end
                        
                        task.wait(2)
                    end
                    
                    -- Get controllers
                    local success, UIController = pcall(function()
                        return Knit.GetController("UIController")
                    end)
                    
                    if not success or not UIController then
                        warn("Failed to get UIController")
                        return
                    end
                    
                    local ForgeModule = UIController.Modules.Forge
                    if not ForgeModule then
                        warn("Forge module not loaded")
                        return
                    end
                    
                    -- Check inventory
                    local inventory = getPlayerInventory()
                    if not inventory then
                        warn("Failed to get inventory")
                        return
                    end
                    
                    -- Filter to only available ores
                    for oreName, requiredAmount in pairs(oresTable) do
                        local available = inventory[oreName] or 0
                        if available < requiredAmount then
                            print("Not enough " .. oreName .. " (have " .. available .. ", need " .. requiredAmount .. ") - skipping")
                            oresTable[oreName] = nil
                        end
                    end
                    
                    -- Recalculate total ores
                    local totalOres = 0
                    for _, amount in pairs(oresTable) do
                        totalOres = totalOres + amount
                    end
                    
                    if totalOres < 3 then
                        print("Not enough available ores selected (need at least 3)")
                        return
                    end
                    
                    print("Using available ores: " .. totalOres .. " total")
                    
                    -- Clear existing ores
                    print("Clearing existing ores...")
                    ForgeModule.addedOres = {}
                    local forgeGui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Forge")
                    if forgeGui and forgeGui.OreSelect and forgeGui.OreSelect.Forge and forgeGui.OreSelect.Forge.Ores then
                        for _, frame in pairs(forgeGui.OreSelect.Forge.Ores:GetChildren()) do
                            if frame:IsA("GuiObject") then
                                frame:Destroy()
                            end
                        end
                    end
                    
                    -- Set item type
                    local itemType = _G.selectedItemType or "Weapon"
                    print("Setting item type to: " .. itemType)
                    ForgeModule:SelectItemType(itemType)
                    
                    -- Add ores
                    print("Adding ores...")
                    for oreName, amount in pairs(oresTable) do
                        print("Adding " .. amount .. "x " .. oreName)
                        for i = 1, amount do
                            ForgeModule:AddOre(oreName)
                            task.wait(0.1)
                        end
                    end
                    
                    -- Verify ores were added
                    local actualTotal = 0
                    for oreName, count in pairs(ForgeModule.addedOres) do
                        actualTotal = actualTotal + count
                        print("Added: " .. oreName .. " x" .. count)
                    end
                    print("Total ores added: " .. actualTotal)
                    
                    if actualTotal < 3 then
                        warn("Failed to add enough ores! Only added: " .. actualTotal)
                        return
                    end
                    
                    -- Start forge
                    print("Starting forge...")
                    task.wait(0.5)
                    
                    local success, err = pcall(function()
                        local forgeButton = game.Players.LocalPlayer.PlayerGui:WaitForChild("Forge").OreSelect.Forge
                        for _, connection in pairs(getconnections(forgeButton.MouseButton1Click)) do
                            connection:Fire()
                        end
                    end)
                    
                    if success then
                        print("✅ Initial forge started successfully!")
                        syde:Notify({
                            Title = 'Auto Forge Started',
                            Content = 'Forging ' .. itemType .. ' with selected ores',
                            Duration = 3
                        })
                    else
                        warn("❌ Failed to start initial forge:", err)
                    end
                end
                
                -- Perform initial forge
                performForge()
                
                -- Then start the automation loop
                print("[AutoFarm] Starting continuous automation loop...")
                startForgeAutomation()
            else
                print("[AutoFarm] Auto Forge Toggle disabled - stopping automation...")
                stopForgeAutomation()
            end
        end,
    })

    -- Mob Farming Section
    AutoFarmTab:Section({ Title = 'Mob Farming', Collapsible = true })

    AutoFarmTab:Dropdown({
        Title = 'Priority 1 Mobs',
        Options = isForgeWorld2 and world2Mobs or world1Mobs,
        PlaceHolder = 'Select highest priority mobs...',
        Multi = true,
        CallBack = function(selected)
            priorityMobs1 = selected
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Priority 2 Mobs',
        Options = isForgeWorld2 and world2Mobs or world1Mobs,
        PlaceHolder = 'Select medium priority mobs...',
        Multi = true,
        CallBack = function(selected)
            priorityMobs2 = selected
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Priority 3 Mobs',
        Options = isForgeWorld2 and world2Mobs or world1Mobs,
        PlaceHolder = 'Select low priority mobs...',
        Multi = true,
        CallBack = function(selected)
            priorityMobs3 = selected
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Other Mobs',
        Options = isForgeWorld2 and world2Mobs or world1Mobs,
        PlaceHolder = 'Select other mobs to target...',
        Multi = true,
        CallBack = function(selected)
            otherMobs = selected
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Auto Kill',
        Description = 'Automatically kill selected mobs',
        Value = false,
        CallBack = function(v)
            autoKillEnabled = v
            antiTeleportEnabled = v
            if v then
                startAutoKill()
                startAntiTeleport()
            else
                stopAutoKill()
                stopAntiTeleport()
            end
        end
    })

    -- Farming Settings Section
    AutoFarmTab:Section({ Title = 'Farming Settings', Collapsible = true })

    AutoFarmTab:CreateSlider({
        Title = 'Farming Settings',
        Description = 'Adjust farming parameters',
        Sliders = {
            {
                Title = 'Movement Speed',
                Range = {1, 300},
                Increment = 1,
                StarterValue = 16,
                CallBack = function(value)
                    movementSpeed = value
                end,
            },
            {
                Title = 'Distance Offset',
                Range = {-10, 20},
                Increment = 1,
                StarterValue = 5,
                CallBack = function(value)
                    distanceOffset = value
                end,
            },
            {
                Title = 'Height Offset',
                Range = {-10, 10},
                Increment = 1,
                StarterValue = 0,
                CallBack = function(value)
                    heightOffset = value
                end,
            }
        }
    })

    AutoFarmTab:Toggle({
        Title = 'Avoid Player',
        Description = 'Avoid players within range when farming',
        Value = false,
        CallBack = function(v)
            avoidPlayerEnabled = v
        end,
    })

    AutoFarmTab:TextInput({
        Title = 'Avoid Range',
        PlaceHolder = 'Enter range (default: 20)',
        ClearOnLost = false,
        CallBack = function(text)
            local num = tonumber(text)
            if num and num > 0 then
                avoidPlayerRange = num
            end
        end,
    })

    -- Farm Zone Settings Section
    AutoFarmTab:Section({ Title = 'Farm Zone Settings', Collapsible = true })

    AutoFarmTab:TextInput({
        Title = 'Center X',
        PlaceHolder = 'Enter X coordinate',
        NumberOnly = true,
        ClearOnLost = false,
        CallBack = function(text)
            local num = tonumber(text)
            if num then
                centerX = num
            end
        end,
    })

    AutoFarmTab:TextInput({
        Title = 'Center Y',
        PlaceHolder = 'Enter Y coordinate',
        NumberOnly = true,
        ClearOnLost = false,
        CallBack = function(text)
            local num = tonumber(text)
            if num then
                centerY = num
            end
        end,
    })

    AutoFarmTab:TextInput({
        Title = 'Center Z',
        PlaceHolder = 'Enter Z coordinate',
        NumberOnly = true,
        ClearOnLost = false,
        CallBack = function(text)
            local num = tonumber(text)
            if num then
                centerZ = num
            end
        end,
    })

    AutoFarmTab:Button({
        Title = 'Set Current Position as Center',
        CallBack = function()
            local player = game.Players.LocalPlayer
            if player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                local pos = player.Character.HumanoidRootPart.Position
                centerX = pos.X
                centerY = pos.Y
                centerZ = pos.Z
                
                -- Find and update the TextBoxes by searching through CoreGui
                pcall(function()
                    local coreGui = game:GetService("CoreGui")
                    
                    -- Find the Syde UI
                    for _, gui in pairs(coreGui:GetChildren()) do
                        if gui:IsA("ScreenGui") and gui.Name:find("syde") or gui:FindFirstChild("lib") then
                            -- Search through all TextBoxes in the GUI
                            for _, descendant in pairs(gui:GetDescendants()) do
                                if descendant:IsA("TextBox") then
                                    -- Navigate up to find the parent frame with Title
                                    local parent = descendant.Parent
                                    if parent then
                                        parent = parent.Parent
                                        if parent and parent:FindFirstChild("Title") then
                                            local titleText = parent.Title.Text
                                            
                                            if titleText == "Center X" then
                                                descendant.Text = string.format("%.2f", centerX)
                                            elseif titleText == "Center Y" then
                                                descendant.Text = string.format("%.2f", centerY)
                                            elseif titleText == "Center Z" then
                                                descendant.Text = string.format("%.2f", centerZ)
                                            end
                                        end
                                    end
                                end
                            end
                            break
                        end
                    end
                end)
                
                -- Show notification
                syde:Notify({
                    Title = 'Center Set',
                    Content = string.format('Center set to: %.2f, %.2f, %.2f', centerX, centerY, centerZ),
                    Duration = 3
                })
                
                -- Update visualization if enabled
                updateZoneVisualization()
            end
        end,
    })

    AutoFarmTab:CreateSlider({
        Title = 'Zone Parameters',
        Description = 'Adjust zone radius and height',
        Sliders = {
            {
                Title = 'Radius',
                Range = {10, 500},
                Increment = 5,
                StarterValue = 50,
                CallBack = function(value)
                    zoneRadius = value
                    updateZoneVisualization()
                end,
            },
            {
                Title = 'Height Limit',
                Range = {10, 200},
                Increment = 1,
                StarterValue = 20,
                CallBack = function(value)
                    zoneHeight = value
                    updateZoneVisualization()
                end,
            }
        }
    })

    AutoFarmTab:Toggle({
        Title = 'Farm Zone',
        Description = 'Restrict farming to the defined zone',
        Value = false,
        CallBack = function(v)
            farmZoneEnabled = v
            if v then
                createZoneVisualization()
            else
                destroyZoneVisualization()
            end
        end,
    })

    -- Mining Section
    AutoFarmTab:Section({ Title = 'Mining', Collapsible = true })

    -- Rock lists for different worlds
    local world1Rocks = {
        "Pebble",
        "Rock",
        "Boulder",
        "Lucky Block"
    }

    local world2Rocks = {
        "Basalt Rock",
        "Basalt Core",
        "Basalt Vein",
        "Volcanic Rock",
        "Light Crystal",
        "Earth Crystal",
        "Violet Crystal",
        "Crimson Crystal",
        "Cyan Crystal"
    }

    -- All rocks in the game (for dynamic detection)
    local allRocks = isForgeWorld2 and world2Rocks or world1Rocks    -- Check for additional rocks in Forge World 2
    if isForgeWorld2 then
        -- Check workspace for any additional rock types
        pcall(function()
            local rocksFolder = workspace:FindFirstChild("Rocks")
            if rocksFolder then
                local foundRocks = {}
                for _, area in pairs(rocksFolder:GetChildren()) do
                    if area:IsA("Folder") then
                        for _, spawnLocation in pairs(area:GetChildren()) do
                            if spawnLocation:IsA("BasePart") and spawnLocation.Name == "SpawnLocation" then
                                for _, rockModel in pairs(spawnLocation:GetChildren()) do
                                    if rockModel:IsA("Model") and not table.find(allRocks, rockModel.Name) then
                                        table.insert(foundRocks, rockModel.Name)
                                    end
                                end
                            end
                        end
                    end
                end
                -- Add any new rocks found
                for _, rockName in ipairs(foundRocks) do
                    if not table.find(allRocks, rockName) then
                        table.insert(allRocks, rockName)
                    end
                end
            end
        end)
    end

    local priorityRocks1 = {}
    local priorityRocks2 = {}
    local priorityRocks3 = {}
    local otherRocks = {}
    local autoMineEnabled = false
    local pickaxeCaveEnabled = false
    local selectedCaveLocation = "Island1CaveDeep"
    local autoMineConnection = nil
    local miningNoclipConnection = nil
    local miningEquipConnection = nil
    local equippedPickaxe = nil

    AutoFarmTab:Toggle({
        Title = 'Pickaxe Cave',
        Description = 'Mine only in selected cave location',
        Value = false,
        CallBack = function(v)
            pickaxeCaveEnabled = v
        end,
    })

    local avoidPlayerMiningEnabled = false
    AutoFarmTab:Toggle({
        Title = 'Avoid Player Mining',
        Value = false,
        CallBack = function(v)
            avoidPlayerMiningEnabled = v
        end,
    })

    local finishMiningIfDanger = false
    AutoFarmTab:Toggle({
        Title = 'Finish Mining If Danger',
        Description = 'Complete current rock before avoiding players',
        Value = false,
        CallBack = function(v)
            finishMiningIfDanger = v
        end,
    })

    -- Rock filtering variables
    local ignoreRockIfEnabled = false
    local applyFilterToRocks = false
    local targetOresKeep = false
    local selectedRocksFilter = {}
    local selectedOresFilter = {}

    AutoFarmTab:Toggle({
        Title = 'Ignore Rock If',
        Description = 'Ignore rocks that don\'t contain selected ores',
        Value = false,
        CallBack = function(v)
            ignoreRockIfEnabled = v
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Apply Filter to Rocks',
        Description = 'Apply ore filtering to rock selection',
        Value = false,
        CallBack = function(v)
            applyFilterToRocks = v
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Target Ores (Keep)',
        Description = 'Only mine rocks containing selected ores',
        Value = false,
        CallBack = function(v)
            targetOresKeep = v
        end,
    })

    -- Pickaxe power levels (based on actual Mine Power from game data)
    local pickaxePowerLevels = {
        ["Stone Pickaxe"] = 4,
        ["Bronze Pickaxe"] = 7,
        ["Iron Pickaxe"] = 10,
        ["Gold Pickaxe"] = 16,
        ["Platinum Pickaxe"] = 24,
        ["Stonewake's Pickaxe"] = 33,
        ["Cobalt Pickaxe"] = 40,
        ["Titanium Pickaxe"] = 55,
        ["Uranium Pickaxe"] = 67,
        ["Mythril Pickaxe"] = 80,
        ["Lightite Pickaxe"] = 100,
        ["Arcane Pickaxe"] = 115,
        ["Magma Pickaxe"] = 135,
        ["Demonic Pickaxe"] = 175
    }

    local canMineOnlyEnabled = false

    local function getCurrentPickaxePower()
        -- First check replica.Data.Equipped for the equipped pickaxe
        local success, PlayerController = pcall(function()
            return require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
        end)
        if success and PlayerController and PlayerController.Replica and PlayerController.Replica.Data and PlayerController.Replica.Data.Equipped then
            local equipped = PlayerController.Replica.Data.Equipped
            -- Check for equipped pickaxe
            if equipped.Pickaxe and equipped.Pickaxe.Name and pickaxePowerLevels[equipped.Pickaxe.Name] then
                return pickaxePowerLevels[equipped.Pickaxe.Name]
            end
            -- Also check weapon in case pickaxes are stored there
            if equipped.Weapon and equipped.Weapon.Name and pickaxePowerLevels[equipped.Weapon.Name] then
                return pickaxePowerLevels[equipped.Weapon.Name]
            end
        end
        
        -- Fallback: check currently equipped tool
        local player = Players.LocalPlayer
        if player and player.Character then
            local tool = player.Character:FindFirstChildWhichIsA("Tool")
            if tool and tool.Name:find("Pickaxe") and pickaxePowerLevels[tool.Name] then
                return pickaxePowerLevels[tool.Name]
            end
        end
        
        -- Fallback to inventory
        local inventory = getPlayerInventory()
        if not inventory or not inventory.Equipments then return 4 end -- Default to stone pickaxe power
        
        for _, item in pairs(inventory.Equipments) do
            if item and item.Name and pickaxePowerLevels[item.Name] then
                return pickaxePowerLevels[item.Name]
            end
        end
        
        return 4 -- Default to stone pickaxe power if no pickaxe found
    end

    local function canMineRock(rockModel)
        if not canMineOnlyEnabled then return true end
        
        local playerPower = getCurrentPickaxePower()
        local requiredDamage = rockModel:GetAttribute("RequiredDamage")
        
        -- If no RequiredDamage attribute, assume it can be mined
        if not requiredDamage then return true end
        
        return playerPower >= requiredDamage
    end

    AutoFarmTab:Toggle({
        Title = 'Can Mine',
        Description = 'Only mine rocks your current pickaxe can break',
        Value = false,
        CallBack = function(v)
            canMineOnlyEnabled = v
        end,
    })

    -- All ores in the game
    local allOres = {
        -- General
        "Stone", "Sand Stone", "Copper", "Iron", "Tin", "Silver", "Gold", "Platinum",
        "Starite", "Galaxite", "Fichillium", "Fichilliumorite",
        -- Island 1
        "Poopite", "Bananite", "Cardboardite", "Mushroomite", "Aite", "Grass",
        -- Island 2
        "Cobalt", "Titanium", "Lapis Lazuli", "Quartz", "Amethyst", "Topaz",
        "Diamond", "Sapphire", "Cuprite", "Emerald", "Ruby", "Rivalite",
        "Uranium", "Mythril", "Eye Ore", "Lightite", "Volcanic Rock",
        "Obsidian", "Fireite", "Magmaite", "Demonite", "Darkryte",
        "Boneite", "Dark Boneite", "Slimite",
        -- Crystals
        "Crimson Crystal", "Blue Crystal", "Green Crystal", "Orange Crystal",
        "Magenta Crystal", "Arcane Crystal", "Rainbow Crystal"
    }

    AutoFarmTab:Dropdown({
        Title = 'Filter Rocks',
        Options = allRocks,
        PlaceHolder = 'Select rocks to filter...',
        Multi = true,
        CallBack = function(selected)
            selectedRocksFilter = {}
            if type(selected) == "table" then
                for _, rock in ipairs(selected) do
                    selectedRocksFilter[rock] = true
                end
            end
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Filter Ores',
        Options = allOres,
        PlaceHolder = 'Select ores to target...',
        Multi = true,
        CallBack = function(selected)
            selectedOresFilter = {}
            if type(selected) == "table" then
                for _, ore in ipairs(selected) do
                    selectedOresFilter[ore] = true
                end
            end
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Cave Location',
        Options = isForgeWorld2 and {
            "Island2CaveDanger1",
            "Island2CaveDanger2",
            "Island2CaveDanger3",
            "Island2CaveDanger4",
            "Island2CaveDangerClosed",
            "Island2CaveDeep",
            "Island2CaveLavaClosed",
            "Island2CaveMid",
            "Island2CaveStart",
            "Island2GoblinCave",
            "Island2VolcanicDepths"
        } or {
            "Island1CaveDeep",
            "Island1CaveMid",
            "Island1CaveStart",
            "Roof"
        },
        PlaceHolder = 'Select cave location...',
        CallBack = function(selected)
            selectedCaveLocation = selected
        end,
    })    AutoFarmTab:Dropdown({
        Title = 'Priority 1 Rocks',
        Options = allRocks,
        PlaceHolder = 'Select highest priority rocks...',
        Multi = true,
        CallBack = function(selected)
            priorityRocks1 = selected
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Priority 2 Rocks',
        Options = allRocks,
        PlaceHolder = 'Select medium priority rocks...',
        Multi = true,
        CallBack = function(selected)
            priorityRocks2 = selected
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Priority 3 Rocks',
        Options = allRocks,
        PlaceHolder = 'Select low priority rocks...',
        Multi = true,
        CallBack = function(selected)
            priorityRocks3 = selected
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Other Rocks',
        Options = allRocks,
        PlaceHolder = 'Select other rocks...',
        Multi = true,
        CallBack = function(selected)
            otherRocks = selected
        end,
    })

    local function findClosestRock(selectedRocks, specificCave)
        local player = game:GetService("Players").LocalPlayer
        local character = player.Character
        if not character then return nil end
        
        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then return nil end
        
        local rocksFolder = workspace:FindFirstChild("Rocks")
        if not rocksFolder then return nil end
        
        local closestRock = nil
        local closestDistance = math.huge
        local closestSpawnLocation = nil
        
        -- Determine which rock areas to search
        local rockAreas = {}
        if pickaxeCaveEnabled and specificCave then
            -- Only search the selected cave
            rockAreas = {specificCave}
        else
            -- Search all areas for the current world
            if isForgeWorld2 then
                rockAreas = {
                    "Island2CaveDanger1", "Island2CaveDanger2", "Island2CaveDanger3", "Island2CaveDanger4",
                    "Island2CaveDangerClosed", "Island2CaveDeep", "Island2CaveLavaClosed", "Island2CaveMid",
                    "Island2CaveStart", "Island2GoblinCave", "Island2VolcanicDepths"
                }
            else
                rockAreas = {"Island1CaveDeep", "Island1CaveMid", "Island1CaveStart", "Roof"}
            end
        end

        for _, areaName in pairs(rockAreas) do
            local area = rocksFolder:FindFirstChild(areaName)
            if area then
                for _, spawnLocation in pairs(area:GetChildren()) do
                    if spawnLocation:IsA("BasePart") and spawnLocation.Name == "SpawnLocation" then
                        -- Check if this spawn location has rocks with health > 0
                        local hasValidRock = false
                        for _, child in pairs(spawnLocation:GetChildren()) do
                            if child:IsA("Model") then
                                local rockName = child.Name
                                local rockHealth = child:GetAttribute("Health")
                                
                                -- Check if this rock matches our selection criteria
                                local rockMatches = false
                                
                                -- Skip rocks that were abandoned due to wrong ores (until they respawn with full health)
                                if abandonedRocks[child] and rockHealth and rockHealth <= 0 then
                                    rockMatches = false
                                else
                                    -- Remove from abandoned list if rock has respawned with health
                                    if abandonedRocks[child] and rockHealth and rockHealth > 0 then
                                        abandonedRocks[child] = nil
                                    end
                                
                                -- First check basic rock selection
                                local basicRockMatch = false
                                local rocksToCheck = selectedRocks
                                
                                -- Check if filtered rocks are selected in dropdown
                                if next(selectedRocksFilter) then
                                    -- Use filtered rocks from dropdown
                                    rocksToCheck = {}
                                    for rockName, _ in pairs(selectedRocksFilter) do
                                        table.insert(rocksToCheck, rockName)
                                    end
                                elseif applyFilterToRocks and next(selectedRocksFilter) then
                                    -- Use filtered rocks if apply filter is enabled
                                    rocksToCheck = {}
                                    for rockName, _ in pairs(selectedRocksFilter) do
                                        table.insert(rocksToCheck, rockName)
                                    end
                                end
                                
                                if pickaxeCaveEnabled and specificCave then
                                    -- In cave mode: if no rocks selected, mine all rocks with health; if rocks selected, mine only those
                                    if #rocksToCheck == 0 then
                                        -- Mine all rocks with health > 0
                                        basicRockMatch = (rockHealth and rockHealth > 0)
                                    else
                                        -- Mine only selected rocks with health > 0
                                        for _, selectedName in ipairs(rocksToCheck) do
                                            if rockName == selectedName and rockHealth and rockHealth > 0 then
                                                basicRockMatch = true
                                                break
                                            end
                                        end
                                    end
                                else
                                    -- Normal mode: mine only selected rocks with health > 0
                                    for _, selectedName in ipairs(rocksToCheck) do
                                        if rockName == selectedName and rockHealth and rockHealth > 0 then
                                            basicRockMatch = true
                                            break
                                        end
                                    end
                                end
                                
                                -- Check if player can mine this rock when "Can Mine" is enabled
                                if basicRockMatch and canMineOnlyEnabled then
                                    basicRockMatch = canMineRock(child)
                                end
                                
                                -- Apply ore filtering if enabled
                                if ignoreRockIfEnabled or applyFilterToRocks or targetOresKeep then
                                    -- Check if rock contains selected ores (only ore models with "Ore" attribute)
                                    local rockHasSelectedOre = false
                                    
                                    -- Check for ore models that have appeared in the rock
                                    for _, oreModel in pairs(child:GetChildren()) do
                                        if oreModel:IsA("Model") and oreModel:GetAttribute("Ore") then
                                            local oreName = oreModel:GetAttribute("Ore")
                                            if selectedOresFilter[oreName] then
                                                rockHasSelectedOre = true
                                                break
                                            end
                                        end
                                    end
                                    
                                    -- Apply filtering logic
                                    if ignoreRockIfEnabled then
                                        -- Ignore rocks that don't contain selected ores
                                        rockMatches = rockHasSelectedOre and basicRockMatch
                                    elseif applyFilterToRocks then
                                        -- Apply filter to rock selection (only mine rocks with selected ores)
                                        rockMatches = rockHasSelectedOre and basicRockMatch
                                    elseif targetOresKeep then
                                        -- Target ores (keep) - only mine rocks with selected ores
                                        rockMatches = rockHasSelectedOre and basicRockMatch
                                    else
                                        rockMatches = basicRockMatch
                                    end
                                else
                                    rockMatches = basicRockMatch
                                end
                                
                                -- Check player mining avoidance if enabled
                                if rockMatches and avoidPlayerMiningEnabled then
                                    local lastHitPlayer = child:GetAttribute("LastHitPlayer")
                                    local lastHitTime = child:GetAttribute("LastHitTime") or 0
                                    local currentTime = tick()
                                    
                                    -- Skip rock if another player mined it recently (within 10 seconds)
                                    if lastHitPlayer and lastHitPlayer ~= game:GetService("Players").LocalPlayer.Name and (currentTime - lastHitTime) <= 10 then
                                        rockMatches = false
                                    end
                                end
                                end -- End of abandoned rocks check
                                
                                if rockMatches then
                                    hasValidRock = true
                                    break
                                end
                            end
                        end
                        
                        if hasValidRock then
                            local distance = (spawnLocation.Position - humanoidRootPart.Position).Magnitude
                            if distance < closestDistance then
                                closestDistance = distance
                                closestRock = spawnLocation
                                closestSpawnLocation = spawnLocation
                            end
                        end
                    end
                end
            end
        end
        
        return closestSpawnLocation
    end

    local function findClosestRockInZone(selectedRocks, specificCave)
        local player = game:GetService("Players").LocalPlayer
        local character = player.Character
        if not character then return nil end

        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then return nil end

        local rocksFolder = workspace:FindFirstChild("Rocks")
        if not rocksFolder then return nil end

        local closestRock = nil
        local closestDistance = math.huge
        local closestSpawnLocation = nil

        -- Determine which rock areas to search
        local rockAreas = {}
        if pickaxeCaveEnabled and specificCave then
            -- Only search the selected cave
            rockAreas = {specificCave}
        else
            -- Search all areas for the current world
            if isForgeWorld2 then
                rockAreas = {
                    "Island2CaveDanger1", "Island2CaveDanger2", "Island2CaveDanger3", "Island2CaveDanger4",
                    "Island2CaveDangerClosed", "Island2CaveDeep", "Island2CaveLavaClosed", "Island2CaveMid",
                    "Island2CaveStart", "Island2GoblinCave", "Island2VolcanicDepths"
                }
            else
                rockAreas = {"Island1CaveDeep", "Island1CaveMid", "Island1CaveStart", "Roof"}
            end
        end

        for _, areaName in pairs(rockAreas) do
            local area = rocksFolder:FindFirstChild(areaName)
            if area then
                for _, spawnLocation in pairs(area:GetChildren()) do
                    if spawnLocation:IsA("BasePart") and spawnLocation.Name == "SpawnLocation" then
                        -- Check if this spawn location has rocks with health > 0
                        local hasValidRock = false
                        for _, child in pairs(spawnLocation:GetChildren()) do
                            if child:IsA("Model") then
                                local rockName = child.Name
                                local rockHealth = child:GetAttribute("Health")

                                -- Check if this rock matches our selection criteria
                                local rockMatches = false

                                -- Skip rocks that were abandoned due to wrong ores (until they respawn with full health)
                                if abandonedRocks[child] and rockHealth and rockHealth <= 0 then
                                    rockMatches = false
                                else
                                    -- Remove from abandoned list if rock has respawned with health
                                    if abandonedRocks[child] and rockHealth and rockHealth > 0 then
                                        abandonedRocks[child] = nil
                                    end

                                if pickaxeCaveEnabled and specificCave then
                                    -- In cave mode: if no rocks selected, mine all rocks with health; if rocks selected, mine only those
                                    local effectiveSelectedRocks = selectedRocks
                                    if next(selectedRocksFilter) then
                                        -- Use filtered rocks if any are selected in the dropdown
                                        effectiveSelectedRocks = {}
                                        for rockName, _ in pairs(selectedRocksFilter) do
                                            table.insert(effectiveSelectedRocks, rockName)
                                        end
                                    end
                                    
                                    if #effectiveSelectedRocks == 0 then
                                        -- Mine all rocks with health > 0
                                        rockMatches = (rockHealth and rockHealth > 0)
                                    else
                                        -- Mine only selected rocks with health > 0
                                        for _, selectedName in ipairs(effectiveSelectedRocks) do
                                            if rockName == selectedName and rockHealth and rockHealth > 0 then
                                                rockMatches = true
                                                break
                                            end
                                        end
                                    end
                                else
                                    -- Normal mode: if no rocks selected, mine all rocks with health; if rocks selected, mine only those
                                    local effectiveSelectedRocks = selectedRocks
                                    if next(selectedRocksFilter) then
                                        -- Use filtered rocks if any are selected in the dropdown
                                        effectiveSelectedRocks = {}
                                        for rockName, _ in pairs(selectedRocksFilter) do
                                            table.insert(effectiveSelectedRocks, rockName)
                                        end
                                    end
                                    
                                    if #effectiveSelectedRocks == 0 then
                                        -- Mine all rocks with health > 0
                                        rockMatches = (rockHealth and rockHealth > 0)
                                    else
                                        -- Mine only selected rocks with health > 0
                                        for _, selectedName in ipairs(effectiveSelectedRocks) do
                                            if rockName == selectedName and rockHealth and rockHealth > 0 then
                                                rockMatches = true
                                                break
                                            end
                                        end
                                    end
                                end

                                -- Check if player can mine this rock when "Can Mine" is enabled
                                if rockMatches and canMineOnlyEnabled then
                                    rockMatches = canMineRock(child)
                                end

                                -- Apply ore filtering if enabled
                                if rockMatches and (ignoreRockIfEnabled or applyFilterToRocks or targetOresKeep) then
                                    -- Check if rock contains selected ores
                                    local hasSelectedOre = false
                                    local hasAnyOre = false
                                    
                                    for _, oreModel in pairs(child:GetChildren()) do
                                        if oreModel:IsA("Model") and oreModel:GetAttribute("Ore") then
                                            hasAnyOre = true
                                            local oreName = oreModel:GetAttribute("Ore")
                                            if selectedOresFilter[oreName] then
                                                hasSelectedOre = true
                                                break
                                            end
                                        end
                                    end
                                    
                                    -- If rock has ores but none match selected ores, abandon it
                                    if hasAnyOre and not hasSelectedOre then
                                        abandonedRocks[child] = tick()
                                        rockMatches = false
                                    end
                                end

                                -- Check player mining avoidance if enabled
                                if rockMatches and avoidPlayerMiningEnabled then
                                    local lastHitPlayer = child:GetAttribute("LastHitPlayer")
                                    local lastHitTime = child:GetAttribute("LastHitTime") or 0
                                    local currentTime = tick()

                                    -- Skip rock if another player mined it recently (within 10 seconds)
                                    if lastHitPlayer and lastHitPlayer ~= game:GetService("Players").LocalPlayer.Name and (currentTime - lastHitTime) <= 10 then
                                        rockMatches = false
                                    end
                                end
                                end -- End of abandoned rocks check

                                if rockMatches then
                                    hasValidRock = true
                                    break
                                end
                            end
                        end

                        if hasValidRock then
                            -- Check if spawn location is within farm zone
                            if farmZoneEnabled and not isPositionInZone(spawnLocation.Position) then
                                continue -- Skip rocks outside zone
                            end

                            local distance = (spawnLocation.Position - humanoidRootPart.Position).Magnitude
                            if distance < closestDistance then
                                closestDistance = distance
                                closestRock = spawnLocation
                                closestSpawnLocation = spawnLocation
                            end
                        end
                    end
                end
            end
        end

        return closestSpawnLocation
    end

    local function startAutoMine()
        if autoMineConnection then autoMineConnection:Disconnect() end
        if miningNoclipConnection then miningNoclipConnection:Disconnect() end
        if miningEquipConnection then miningEquipConnection:Disconnect() end
        
        enableNoclipCam()
        
        -- Equip pickaxe immediately when starting
        local function equipPickaxeFromInventory()
            pcall(function()
                local player = Players.LocalPlayer
                if not player or not player.Backpack or not player.Character then return end
                local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                if not humanoid then return end
                
                -- Find best pickaxe in backpack using priority list
                for _, pickaxeName in ipairs(pickaxePriorities) do
                    for _, tool in pairs(player.Backpack:GetChildren()) do
                        if tool:IsA("Tool") and tool.Name == pickaxeName then
                            humanoid:EquipTool(tool)
                            task.wait(0.1)
                            local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                            if equippedTool and equippedTool.Name == pickaxeName then
                                equippedPickaxe = equippedTool
                            end
                            return
                        end
                    end
                end
                
                -- If no prioritized pickaxe found, equip any pickaxe
                for _, tool in pairs(player.Backpack:GetChildren()) do
                    if tool:IsA("Tool") and tool.Name:find("Pickaxe") then
                        humanoid:EquipTool(tool)
                        task.wait(0.1)
                        local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                        if equippedTool and equippedTool.Name:find("Pickaxe") then
                            equippedPickaxe = equippedTool
                        end
                        return
                    end
                end
            end)
        end
        
        equipPickaxeFromInventory()
        
        -- Enable noclip
        miningNoclipConnection = RunService.Stepped:Connect(function()
            if not autoMineEnabled then return end
            
            pcall(function()
                local player = game:GetService("Players").LocalPlayer
                local character = player.Character
                if not character then return end
                
                local humanoid = character:FindFirstChild("Humanoid")
                if humanoid then
                    humanoid.PlatformStand = false
                end
                
                -- Ensure pickaxe is equipped when Auto Mine starts
                local function equipPickaxeFromInventory()
                    pcall(function()
                        local player = Players.LocalPlayer
                        if not player or not player.Backpack or not player.Character then return end
                        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                        if not humanoid then return end
                        -- If already holding a pickaxe, prefer keeping it
                        local currentTool = player.Character:FindFirstChildWhichIsA("Tool")
                        if currentTool and currentTool.Name:find("Pickaxe") then
                            return
                        end
                        
                        -- Find best pickaxe in backpack using priority list
                        for _, pickaxeName in ipairs(pickaxePriorities) do
                            for _, tool in pairs(player.Backpack:GetChildren()) do
                                if tool:IsA("Tool") and tool.Name == pickaxeName then
                                    humanoid:EquipTool(tool)
                                    task.wait(0.1)
                                    local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                                    if equippedTool and equippedTool.Name == pickaxeName then
                                        equippedPickaxe = equippedTool
                                    end
                                    return
                                end
                            end
                        end
                        
                        -- If no prioritized pickaxe found, equip any pickaxe
                        for _, tool in pairs(player.Backpack:GetChildren()) do
                            if tool:IsA("Tool") and tool.Name:find("Pickaxe") then
                                humanoid:EquipTool(tool)
                                task.wait(0.1)
                                local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                                if equippedTool and equippedTool.Name:find("Pickaxe") then
                                    equippedPickaxe = equippedTool
                                end
                                return
                            end
                        end
                    end)
                end

                -- equip now and monitor to re-equip if unequipped
                equipPickaxeFromInventory()
                if miningEquipConnection then miningEquipConnection:Disconnect(); miningEquipConnection = nil end
                local miningEquipAcc = 0
                miningEquipConnection = RunService.Heartbeat:Connect(function(dt)
                    -- check only once per 0.1 second to be more responsive
                    miningEquipAcc = miningEquipAcc + dt
                    if miningEquipAcc < 0.1 then return end
                    miningEquipAcc = 0
                    pcall(function()
                        if not autoMineEnabled then return end
                        local player = Players.LocalPlayer
                        if not player or not player.Backpack or not player.Character then return end
                        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                        if not humanoid then return end
                        local currentTool = player.Character:FindFirstChildWhichIsA("Tool")
                        if not currentTool or not currentTool.Name:find("Pickaxe") then
                            -- Try to re-equip the best pickaxe from backpack
                            for _, pickaxeName in ipairs(pickaxePriorities) do
                                for _, tool in pairs(player.Backpack:GetChildren()) do
                                    if tool:IsA("Tool") and tool.Name == pickaxeName then
                                        humanoid:EquipTool(tool)
                                        task.wait(0.1)
                                        local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                                        if equippedTool and equippedTool.Name == pickaxeName then
                                            equippedPickaxe = equippedTool
                                        end
                                        return
                                    end
                                end
                            end
                            
                            -- If no prioritized pickaxe found, equip any pickaxe
                            for _, tool in pairs(player.Backpack:GetChildren()) do
                                if tool:IsA("Tool") and tool.Name:find("Pickaxe") then
                                    humanoid:EquipTool(tool)
                                    task.wait(0.1)
                                    local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                                    if equippedTool and equippedTool.Name:find("Pickaxe") then
                                        equippedPickaxe = equippedTool
                                    end
                                    return
                                end
                            end
                        end
                    end)
                end)
                
                -- Disable collision on ALL parts
                for _, part in pairs(character:GetDescendants()) do
                    if part:IsA("BasePart") or part:IsA("Part") or part:IsA("MeshPart") then
                        part.CanCollide = false
                        part.Velocity = Vector3.new(0, 0, 0)
                        part.RotVelocity = Vector3.new(0, 0, 0)
                    end
                end
                
                -- Disable collision on accessories
                for _, accessory in pairs(character:GetChildren()) do
                    if accessory:IsA("Accessory") then
                        local handle = accessory:FindFirstChild("Handle")
                        if handle and handle:IsA("BasePart") then
                            handle.CanCollide = false
                        end
                    end
                end
            end)
        end)
        
        autoMineConnection = RunService.Heartbeat:Connect(function()
            if not autoMineEnabled then return end
            
            -- Wait until movementResumeTime (set on respawn) before starting movement
            if tick() < movementResumeTime then return end
            
            pcall(function()
                local player = game:GetService("Players").LocalPlayer
                local character = player.Character
                if not character then return end
                
                local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                if not humanoidRootPart then return nil end
                
                -- Check if we need to avoid other players
                local threatPosition = shouldAvoidPlayers()
                local finishingCurrentRock = false
                local targetRock = nil
                
                if threatPosition then
                    if finishMiningIfDanger and currentFinishingRock then
                        -- Finish mining current rock before avoiding
                        finishingCurrentRock = true
                        targetRock = currentFinishingRock
                    else
                        moveAwayFromPlayer(threatPosition)
                        currentFinishingRock = nil -- Reset
                        return -- Don't do normal farming while avoiding players
                    end
                end
                
                local actualRock = nil
                local rockPosition = nil
                
                -- Find closest rock within zone (prioritizing selected rocks)
                if not finishingCurrentRock then
                    targetRock = findClosestRockInZone(priorityRocks1, pickaxeCaveEnabled and selectedCaveLocation or nil)

                    -- If no priority 1 rocks, try priority 2 rocks
                    if not targetRock then
                        targetRock = findClosestRockInZone(priorityRocks2, pickaxeCaveEnabled and selectedCaveLocation or nil)
                    end

                    -- If no priority 2 rocks, try priority 3 rocks
                    if not targetRock then
                        targetRock = findClosestRockInZone(priorityRocks3, pickaxeCaveEnabled and selectedCaveLocation or nil)
                    end

                    -- If no priority rocks, try other rocks
                    if not targetRock then
                        targetRock = findClosestRockInZone(otherRocks, pickaxeCaveEnabled and selectedCaveLocation or nil)
                    end                    -- Store current rock for finishing if danger comes
                    currentFinishingRock = targetRock
                end

                -- Check if current target rock is still in zone
                if targetRock and farmZoneEnabled and not isPositionInZone(targetRock.Position) then
                    targetRock = nil
                    currentFinishingRock = nil
                end

                if targetRock then
                    -- Cancel any existing tween
                    if currentMiningTween then
                        currentMiningTween:Cancel()
                        currentMiningTween = nil
                    end
                    
                    -- Get the actual rock model (first Model child)
                    for _, child in pairs(targetRock:GetChildren()) do
                        if child:IsA("Model") then
                            -- Check if rock has health attribute and if it's greater than 0
                            local rockHealth = child:GetAttribute("Health")
                            if rockHealth and rockHealth > 0 then
                                actualRock = child
                                break
                            end
                        end
                    end
                    
                    -- If no valid rock found (all destroyed or no health), skip to next one
                    if not actualRock then
                        if finishingCurrentRock then
                            currentFinishingRock = nil -- Rock is finished/destroyed
                        end
                        currentMiningRock = nil
                        oreFoundInCurrentRock = false
                        return
                    end
                    
                    -- Check if this is a new rock we're starting to mine
                    if currentMiningRock ~= actualRock then
                        currentMiningRock = actualRock
                        oreFoundInCurrentRock = false
                        
                        -- Check if ore filtering is enabled and if rock already has selected ores
                        if ignoreRockIfEnabled or applyFilterToRocks or targetOresKeep then
                            for _, oreModel in pairs(actualRock:GetChildren()) do
                                if oreModel:IsA("Model") and oreModel:GetAttribute("Ore") then
                                    local oreName = oreModel:GetAttribute("Ore")
                                    if selectedOresFilter[oreName] then
                                        oreFoundInCurrentRock = true
                                        break
                                    end
                                end
                            end
                        end
                    end
                    
                    -- Check player mining avoidance if enabled (this should happen regardless of ore filtering)
                    if avoidPlayerMiningEnabled then
                        local lastHitPlayer = actualRock:GetAttribute("LastHitPlayer")
                        local lastHitTime = actualRock:GetAttribute("LastHitTime") or 0
                        local currentTime = tick()
                        
                        -- Skip rock if another player mined it recently (within 10 seconds)
                        if lastHitPlayer and lastHitPlayer ~= game:GetService("Players").LocalPlayer.Name and (currentTime - lastHitTime) <= 10 then
                            return -- Skip this rock and find another one
                        end
                    end
                    
                    -- Monitor for ore models appearing during mining
                    local shouldAbandonRock = false
                    if ignoreRockIfEnabled or applyFilterToRocks or targetOresKeep then
                        -- Check for ore models in the rock
                        local hasAnyOreModels = false
                        local hasSelectedOre = false
                        
                        for _, oreModel in pairs(actualRock:GetChildren()) do
                            if oreModel:IsA("Model") and oreModel:GetAttribute("Ore") then
                                hasAnyOreModels = true
                                local oreName = oreModel:GetAttribute("Ore")
                                if selectedOresFilter[oreName] then
                                    hasSelectedOre = true
                                    oreFoundInCurrentRock = true
                                    break
                                end
                            end
                        end
                        
                        -- If ore models have appeared but none match selected ores, abandon rock
                        if hasAnyOreModels and not hasSelectedOre then
                            shouldAbandonRock = true
                        end
                    end
                    
                    -- If we should abandon this rock, reset variables and exit to find next rock
                    if shouldAbandonRock then
                        -- Mark this rock as abandoned to avoid checking it again
                        abandonedRocks[actualRock] = tick()
                        
                        -- Reset all tracking variables
                        currentMiningRock = nil
                        currentFinishingRock = nil
                        oreFoundInCurrentRock = false
                        
                        -- Cancel any active tween
                        if currentMiningTween then
                            currentMiningTween:Cancel()
                            currentMiningTween = nil
                        end
                        
                        return -- Exit this heartbeat and find a new rock on next heartbeat
                    end
                    
                    -- Only proceed with mining if we're not abandoning the rock
                    
                    local rockPivot = actualRock:GetPivot()
                    rockPosition = rockPivot.Position
                    local rockLookVector = rockPivot.LookVector
                    
                    -- Calculate target position with distance and height offset
                    local targetPosition = rockPosition - (rockLookVector * distanceOffset) + Vector3.new(0, heightOffset, 0)
                    
                    local currentPosition = humanoidRootPart.Position
                    local distance = (targetPosition - currentPosition).Magnitude
                    
                    -- Use movement speed from Farming Settings
                    local frameSpeed = movementSpeed / 60
                    
                    -- Check if we're within the distance offset range
                    local distanceToRock = (rockPosition - currentPosition).Magnitude
                    local isAtMiningDistance = math.abs(distanceToRock - math.abs(distanceOffset)) <= 3
                    
                    if distance > 1 then
                        if distanceToRock < 30 then
                            -- Teleport to target position if rock is close, respecting offsets
                            humanoidRootPart.CFrame = CFrame.new(targetPosition, rockPosition)
                            
                            -- Clear velocities
                            humanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.RotVelocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                            
                            -- Mine immediately
                            pcall(function()
                                local args = {"Pickaxe"}
                                game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ToolService"):WaitForChild("RF"):WaitForChild("ToolActivated"):InvokeServer(table.unpack(args))
                            end)
                            
                            return
                        else
                            -- Tween to target position using farming movement speed
                            local tweenTime = math.max(distance / movementSpeed, 0.1) -- Use farming movement speed
                            local tweenInfo = TweenInfo.new(tweenTime, Enum.EasingStyle.Linear)
                            currentMiningTween = TweenService:Create(humanoidRootPart, tweenInfo, {CFrame = CFrame.new(targetPosition, rockPosition)})
                            currentMiningTween:Play()
                        end
                    else
                        -- At target position, face rock
                        humanoidRootPart.CFrame = CFrame.new(currentPosition, rockPosition)
                        lastCF = humanoidRootPart.CFrame
                        
                        -- Clear velocities
                        humanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.RotVelocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                        
                        -- Only mine if we're at the correct distance offset from the rock
                        if isAtMiningDistance then
                            pcall(function()
                                local args = {"Pickaxe"}
                                game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ToolService"):WaitForChild("RF"):WaitForChild("ToolActivated"):InvokeServer(table.unpack(args))
                            end)
                            
                            -- Check if rock is finished after mining
                            task.wait(0.1) -- Small delay to let health update
                            local currentHealth = actualRock:GetAttribute("Health")
                            if currentHealth and currentHealth <= 0 then
                                currentFinishingRock = nil -- Rock is finished
                                currentMiningRock = nil
                                oreFoundInCurrentRock = false
                            end
                        end
                    end
                end
            end)
        end)
    end

    local function stopAutoMine()
        disableNoclipCam()
        
        if autoMineConnection then
            autoMineConnection:Disconnect()
            autoMineConnection = nil
        end
        
        if miningNoclipConnection then
            miningNoclipConnection:Disconnect()
            miningNoclipConnection = nil
        end
        
        if miningEquipConnection then
            miningEquipConnection:Disconnect()
            miningEquipConnection = nil
        end
        
        -- Cancel any active tween
        if currentMiningTween then
            currentMiningTween:Cancel()
            currentMiningTween = nil
        end
        
        -- Reset camera
        local camera = workspace.CurrentCamera
        camera.CameraType = Enum.CameraType.Custom
        
        -- Re-enable collision
        pcall(function()
            local player = game:GetService("Players").LocalPlayer
            if player.Character then
                for _, part in pairs(player.Character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = true
                    end
                end
            end
        end)
    end

    AutoFarmTab:Toggle({
        Title = 'Auto Mine',
        Description = 'Automatically mine selected rocks',
        Value = false,
        CallBack = function(v)
            autoMineEnabled = v
            antiTeleportEnabled = v
            if v then
                startAutoMine()
                startAntiTeleport()
            else
                stopAutoMine()
                stopAntiTeleport()
            end
        end
    })

end

-- Automatic sell NPC visit when script executes (like Basic.lua)
local function visitSellNPC()
    local player = game:GetService("Players").LocalPlayer
    local character = player.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local originalPosition = hrp.CFrame
    -- Simple world detection: check place ID directly
    local sellCFrame
    if game.PlaceId == 129009554587176 then
        -- World 2: Forgotten Kingdom
        sellCFrame = CFrame.new(-140.06, 21.30, -26.24)
    else
        -- World 1: Stonewake's Cross
        sellCFrame = CFrame.new(-112.75, 37.52, -37.29)
    end
    local sellPosition = sellCFrame.Position
    
    local function noclipMoveTo(targetCFrame, onArrived)
        local TweenService = game:GetService("TweenService")
        local currentPosition = hrp.Position
        local targetPosition = targetCFrame.Position
        local distance = (targetPosition - currentPosition).Magnitude
        
        -- Calculate duration to not exceed 50 studs/second
        local maxSpeed = 50 -- studs per second
        local duration = math.max(distance / maxSpeed, 0.5) -- minimum 0.5 seconds
        
        local tweenInfo = TweenInfo.new(
            duration,
            Enum.EasingStyle.Linear,
            Enum.EasingDirection.InOut
        )

        -- Enable noclip during movement
        local noclipConn = game:GetService("RunService").Stepped:Connect(function()
            pcall(function()
                local char = player.Character
                if not char then return end

                local humanoid = char:FindFirstChild("Humanoid")
                if humanoid then
                    humanoid.PlatformStand = false
                end

                for _, part in pairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = false
                    end
                end
            end)
        end)

        -- Create and play tween
        local tween = TweenService:Create(hrp, tweenInfo, {CFrame = targetCFrame})
        tween:Play()
        tween.Completed:Wait()

        -- Disable noclip
        if noclipConn then
            noclipConn:Disconnect()
        end

        -- Re-enable collision
        pcall(function()
            local char = player.Character
            if char then
                for _, part in pairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = true
                    end
                end
            end
        end)

        -- Call callback
        if onArrived then
            onArrived()
        end
    end
    
    -- Use TweenService for smooth movement to sell location with speed limit
    local TweenService = game:GetService("TweenService")
    local currentPosition = hrp.Position
    local targetPosition = sellCFrame.Position
    local distance = (targetPosition - currentPosition).Magnitude
    
    -- Calculate duration to not exceed 50 studs/second
    local maxSpeed = 50 -- studs per second
    local duration = math.max(distance / maxSpeed, 0.5) -- minimum 0.5 seconds
    
    local tweenInfo = TweenInfo.new(
        duration,
        Enum.EasingStyle.Linear,
        Enum.EasingDirection.InOut
    )

    -- Enable noclip during movement
    noclipConnection = game:GetService("RunService").Stepped:Connect(function()
        pcall(function()
            local char = player.Character
            if not char then return end
            local humanoid = char:FindFirstChild("Humanoid")
            if humanoid then humanoid.PlatformStand = false end
            for _, part in pairs(char:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end)
    end)

    -- Create and play tween to sell location
    local tween = TweenService:Create(hrp, tweenInfo, {CFrame = sellCFrame})
    tween:Play()
    tween.Completed:Wait()

    -- Disable noclip
    if noclipConnection then
        noclipConnection:Disconnect()
        noclipConnection = nil
    end

    -- Re-enable collision
    for _, part in pairs(character:GetDescendants()) do
        if part:IsA("BasePart") then part.CanCollide = true end
    end

    -- Start dialogue
    task.wait(0.3)
    pcall(function()
        local greedyCey = workspace:FindFirstChild("Proximity"):FindFirstChild("Greedy Cey")
        if greedyCey then
            local prompt = greedyCey:FindFirstChildOfClass("ProximityPrompt")
            if prompt then
                prompt:InputHoldBegin()
                task.wait(0.1)
                prompt:InputHoldEnd()
            end
        end
    end)

    task.wait(3) -- Wait for dialogue

    -- Close dialogue
    pcall(function()
        local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
        DialogueService:WaitForChild("RE"):WaitForChild("DialogueEvent"):FireServer("Closed")
    end)

    task.wait(0.5)

    -- Go back to original position
    noclipMoveTo(originalPosition, function()
        -- Done
    end)
end

-- Execute the sell NPC visit automatically when script runs (like Basic.lua)
if game:GetService("Players").LocalPlayer then
    -- Server-wide guard: prevent the sell visit routine from running more than once per server
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local flagName = "AutoFarmSellRoutineRan"
    local sellFlag = ReplicatedStorage:FindFirstChild(flagName)
    if not sellFlag then
        -- Create a BoolValue in ReplicatedStorage to mark the routine as run
        sellFlag = Instance.new("BoolValue")
        sellFlag.Name = flagName
        sellFlag.Value = false
        sellFlag.Parent = ReplicatedStorage
    end

    if not sellFlag.Value then
        -- Mark as run and execute the visit once for this server
        sellFlag.Value = true
        pcall(function()
            visitSellNPC()
        end)
    else
        -- Already executed on this server; skip running again
    end
end

return initAutoFarmTab

