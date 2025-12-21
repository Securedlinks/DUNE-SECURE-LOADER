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
    if not Window then
        return
    end

    if not Window.InitTab then
        return
    end

    if not game then
        return
    end

    -- Check place ID for game-specific modifications
    local placeId = game.PlaceId
    local isForgeWorld2 = (placeId == 129009554587176)

    local RunService = game:GetService("RunService")
    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local player = Players.LocalPlayer
    
    local ToolActivatedRemote = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ToolService"):WaitForChild("RF"):WaitForChild("ToolActivated")

    local AutoFarmTab = Window:InitTab({ Title = 'Auto Farm' })

    -- Farming variables
    local movementSpeed = 50
    local distanceOffset = 5
    local heightOffset = 0
    local farmingMode = 'Tween'
    local lookAtMobEnabled = false
    local lookAtRockEnabled = false
    local avoidPlayerEnabled = false
    local avoidPlayerRange = 20

    -- ======================================================
    -- ALWAYS ON ANTI TELEPORT (Uses PropertyChangedSignal)
    -- ======================================================

    -- Cache zero vector to avoid repeated allocations
    local zeroVec = Vector3.new(0, 0, 0)
    
    local lastSafeCFrame = nil
    local allowUntil = 0
    local stopAntiTeleport = false
    local heartbeatConnection = nil
    local propertyConnection = nil

    local function allowMovement(seconds)
        allowUntil = tick() + seconds
    end
    
    -- Expose allowMovement globally for other scripts
    getgenv().allowMovement = allowMovement

    local function startAntiTeleport()
        local character = player.Character
        if not character then return end
        
        -- Disconnect old connections first
        if heartbeatConnection then 
            heartbeatConnection:Disconnect()
            heartbeatConnection = nil
        end
        if propertyConnection then 
            propertyConnection:Disconnect()
            propertyConnection = nil
        end
        
        repeat 
            RunService.Heartbeat:Wait() 
        until character:FindFirstChildOfClass('Humanoid')
        repeat 
            RunService.Heartbeat:Wait() 
        until character:FindFirstChildOfClass('Humanoid').RootPart
        
        local hrp = character:FindFirstChildOfClass('Humanoid').RootPart
        if not hrp then return end
        
        lastSafeCFrame = hrp.CFrame
        stopAntiTeleport = false
        
        -- Continuously update lastSafeCFrame
        heartbeatConnection = RunService.Heartbeat:Connect(function()
            if stopAntiTeleport then return end
            if not hrp or not hrp.Parent then return end
            
            -- Cache CFrame to avoid multiple property accesses
            local currentCF = hrp.CFrame
            local currentTime = tick()
            -- Only update safe position if within allowed window OR small movement
            if currentTime <= allowUntil then
                -- Whitelisted movement - update safe position
                lastSafeCFrame = currentCF
            else
                -- Check if movement is small (legitimate walking)
                if lastSafeCFrame then
                    local distance = (currentCF.Position - lastSafeCFrame.Position).Magnitude
                    if distance < 10 then -- Small movements are ok
                        lastSafeCFrame = currentCF
                    end
                else
                    -- Fallback: always update if lastSafeCFrame is nil
                    lastSafeCFrame = currentCF
                end
            end
        end)
        
        -- Detect and block CFrame changes
        propertyConnection = hrp:GetPropertyChangedSignal('CFrame'):Connect(function()
            if stopAntiTeleport then return end
            if not hrp or not hrp.Parent then return end
            if not lastSafeCFrame then return end
            
            local currentTime = tick()
            -- Allow whitelisted movement
            if currentTime <= allowUntil then return end
            
            -- Cache CFrame to avoid multiple property accesses
            local currentCF = hrp.CFrame
            -- Check if this is a large teleport
            local distance = (currentCF.Position - lastSafeCFrame.Position).Magnitude
            if distance > 50 then -- Teleport threshold
                stopAntiTeleport = true
                hrp.CFrame = lastSafeCFrame
                hrp.AssemblyLinearVelocity = zeroVec
                hrp.AssemblyAngularVelocity = zeroVec
                hrp.Velocity = zeroVec
                hrp.RotVelocity = zeroVec
                RunService.Heartbeat:Wait()
                stopAntiTeleport = false
            end
        end)
        
        -- Disconnect on death - STOP EVERYTHING so game can respawn properly
        local hum = character:FindFirstChildOfClass('Humanoid')
        if hum then
            hum.Died:Connect(function()
                -- Stop anti-teleport completely
                stopAntiTeleport = true
                if heartbeatConnection then heartbeatConnection:Disconnect() end
                if propertyConnection then propertyConnection:Disconnect() end
            end)
        end
    end

    -- Start on current character
    if player.Character then
        startAntiTeleport()
    end

    -- Handle respawns
    player.CharacterAdded:Connect(function(character)
        -- Disconnect old connections
        if heartbeatConnection then heartbeatConnection:Disconnect() end
        if propertyConnection then propertyConnection:Disconnect() end
        
        -- Clear stop flag and allow game to respawn properly
        stopAntiTeleport = true
        
        -- Wait 2 seconds after respawn as requested (let game respawn first)
        task.wait(2)
        
        -- Re-enable anti-teleport
        stopAntiTeleport = false
        startAntiTeleport()
        
        -- Give 1 second allowance for initial positioning
        allowMovement(1)
    end)

    -- Cleanup on character removing
    player.CharacterRemoving:Connect(function()
        if heartbeatConnection then heartbeatConnection:Disconnect() end
        if propertyConnection then propertyConnection:Disconnect() end
        -- Note: backupMonitor stays connected (it's always active)
    end)

    -- Backup monitor: Continuously check and revert teleports (runs even if property connection fails)
    local backupMonitor = RunService.RenderStepped:Connect(function()
        -- Stop completely if anti-teleport is disabled (e.g., on death)
        if stopAntiTeleport then return end
        
        local character = player.Character
        if not character then return end
        
        local hrp = character:FindFirstChild("HumanoidRootPart")
        if not hrp or not hrp.Parent then return end
        
        local hum = character:FindFirstChildOfClass("Humanoid")
        -- Stop if player is dead - let game handle respawn
        if not hum or hum.Health <= 0 then 
            stopAntiTeleport = true
            return 
        end
        
        -- Cache CFrame to avoid multiple property accesses
        local currentCF = hrp.CFrame
        
        if not lastSafeCFrame then
            lastSafeCFrame = currentCF
            return
        end
        
        local currentTime = tick()
        -- Skip if within allowed window
        if currentTime <= allowUntil then
            lastSafeCFrame = currentCF
            return
        end
        
        -- Check for large teleports
        local distance = (currentCF.Position - lastSafeCFrame.Position).Magnitude
        if distance > 50 then
            -- Block teleport
            hrp.CFrame = lastSafeCFrame
            hrp.AssemblyLinearVelocity = zeroVec
            hrp.AssemblyAngularVelocity = zeroVec
            hrp.Velocity = zeroVec
            hrp.RotVelocity = zeroVec
            return
        end
        
        -- Update safe position for small movements
        if distance < 10 then
            lastSafeCFrame = currentCF
        end
    end)

    -- Watchdog: Check if anti-teleport is still active and restart if needed
    task.spawn(function()
        while true do
            task.wait(3) -- Check every 3 seconds
            
            -- Only check if player has character
            local character = player.Character
            if character then
                local hrp = character:FindFirstChild("HumanoidRootPart")
                local hum = character:FindFirstChildOfClass("Humanoid")
                
                -- If player is alive but connections are missing, restart
                if hrp and hum and hum.Health > 0 then
                    local needsRestart = false
                    
                    -- Check if heartbeat connection is missing or disconnected
                    if not heartbeatConnection or not heartbeatConnection.Connected then
                        needsRestart = true
                    end
                    
                    -- Check if property connection is missing or disconnected
                    if not propertyConnection or not propertyConnection.Connected then
                        needsRestart = true
                    end
                    
                    -- Restart if needed
                    if needsRestart then
                        startAntiTeleport()
                    end
                    
                    -- Also ensure lastSafeCFrame is set
                    if not lastSafeCFrame then
                        lastSafeCFrame = hrp.CFrame
                    end
                end
            end
        end
    end)

    -- Anti-teleport is ALWAYS ON (independent of farming features)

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

    -- Mob selection variables
    local priorityMobs1 = {}
    local priorityMobs2 = {}
    local priorityMobs3 = {}
    local otherMobs = {}

    -- Auto Kill variable
    local autoKillEnabled = false
    getgenv().autoKillEnabled = false

    -- Respawn pause variables
    local farmingRespawnPaused = false
    local miningRespawnPaused = false

    -- Mining connections
    local miningDeathConnection = nil
    local miningDiedConnection = nil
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

    -- Rock selection variables
    local selectedRocks = {}

    -- Abandoned rocks tracking (rocks abandoned due to wrong ores, with timestamps)
    local abandonedRocks = {}
    local ABANDONED_ROCK_TIMEOUT = 60

    -- Periodic cleanup of abandoned rocks (every 30 seconds)
    task.spawn(function()
        while true do
            task.wait(30)
            local now = tick()
            for rock, timestamp in pairs(abandonedRocks) do
                if not rock or not rock.Parent or (now - timestamp) > ABANDONED_ROCK_TIMEOUT then
                    abandonedRocks[rock] = nil
                end
            end
        end
    end)

    -- Auto Mine variable
    local autoMineEnabled = false
    getgenv().autoMineEnabled = false

    -- Kill If In Danger variable
    local killIfInDangerEnabled = false
    local DANGER_RANGE = 8 -- studs
    local isKillingDangerMob = false
    local dangerMobTarget = nil

    -- Avoid Player Mining variable
    local avoidPlayerMiningEnabled = false

    -- Farm zone variables
    local farmZoneEnabled = false
    local centerX = 0
    local centerY = 0
    local centerZ = 0
    local zoneRadius = 50
    local zoneHeight = 20
    local zoneVisualization = nil

    -- Mine Cave variables
    local pickaxeCaveEnabled = false
    local selectedCaveLocation = isForgeWorld2 and "Island2CaveDeep" or "Island1CaveDeep"

    -- Pickaxe priorities
    local pickaxePriorities = {"Demonic Pickaxe", "Magma Pickaxe", "Arcane Pickaxe", "Lightite Pickaxe", "Mythril Pickaxe", "Uranium Pickaxe", "Titanium Pickaxe", "Cobalt Pickaxe", "Stonewake's Pickaxe", "Platinum Pickaxe", "Gold Pickaxe", "Iron Pickaxe", "Bronze Pickaxe", "Stone Pickaxe"}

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

    -- Can Mine variable
    local canMineOnlyEnabled = false

    -- Rock filtering variables
    local ignoreRockIfEnabled = false
    local applyFilterToRocks = false
    local targetOresKeep = false
    local selectedRocksFilter = {}
    local selectedOresFilter = {}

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

    -- Pickaxe variable
    local equippedPickaxe = nil

    -- Auto Kill connections and tweens
    local autoKillConnection = nil
    local currentMobTween = nil
    local currentMiningTween = nil
    local miningEquipConnection = nil
    local noclipConnection = nil
    local followLockConnection = nil
    local followLockTween = nil
    local followLockPrevWalkSpeed = nil
    local followLockPrevPlatformStand = nil
    local deathConnection = nil
    local rockLockConnection = nil
    local mobLockConnection = nil

    -- Positioning control
    local lastPositionedMob = nil
    local lastPositionedRock = nil
    local lastUsedDistanceOffset = 0
    local lastUsedHeightOffset = 0
    -- Captured offsets for mob lock (can be updated via sliders during lock)
    local lockedMobDistanceOffset = 0
    local lockedMobHeightOffset = 0
    
    -- Captured offsets for rock lock (can be updated via sliders during lock)
    local lockedRockDistanceOffset = 0
    local lockedRockHeightOffset = 0

    -- Weapon variables
    local equippedWeapon = nil

    -- Auto Parry variables
    local maxRange = 12
    local parryCooldown = 0
    local running = false
    local conn = nil
    local lastParryTime = 0
    local blockScheduled = 0
    local activeBlock = false

    -- Services already declared at top (lines 38-41), reuse them
    local Equipments = require(ReplicatedStorage.Shared.Data.Equipments)
    local Knit = require(ReplicatedStorage.Shared.Packages.Knit)
    local CharacterService = Knit.GetService("CharacterService")
    local parryDelay = 0.5  -- Default delay
    local blockDuration = 0.3

    -- Auto Dodge variables
    local autoDodgeEnabled = false
    local dodgeConnection = nil
    local lastDodgeTime = 0
    local dodgeDelay = 0.5  -- Default delay

    -- Auto Claim Index variables
    local autoClaimIndexEnabled = false
    local autoClaimConnection = nil

    -- Sky platform for teleport mode
    local skyPlatform = nil
    local isLockedOnMob = false
    local isTweeningToMob = false
    local isTweeningToRock = false

    -- Helper: Start rock lock connection
    local function startRockLock(rock)
        if rockLockConnection then
            rockLockConnection:Disconnect()
            rockLockConnection = nil
        end
        
        -- Store the rock we're locking to for validation
        local lockedRock = rock
        
        -- Capture offset values at lock start (can be updated via sliders)
        lockedRockDistanceOffset = distanceOffset
        lockedRockHeightOffset = heightOffset
        
        rockLockConnection = RunService.RenderStepped:Connect(function()
            -- Skip if respawn is paused (prevents shaking during respawn)
            if miningRespawnPaused then return end
            
            -- Validate rock still exists and matches
            if not lockedRock or not lockedRock.Parent then
                if rockLockConnection then rockLockConnection:Disconnect(); rockLockConnection = nil end
                lastPositionedRock = nil
                isTweeningToRock = false
                return
            end
            local hp = lockedRock:GetAttribute("Health")
            if not hp or hp <= 0 then
                if rockLockConnection then rockLockConnection:Disconnect(); rockLockConnection = nil end
                lastPositionedRock = nil
                isTweeningToRock = false
                return
            end
            local char = player.Character
            if not char then return end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            
            -- Skip if character is dead
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            if not humanoid or humanoid.Health <= 0 then return end
            
            local rockPivot = lockedRock:GetPivot()
            local rockPos = rockPivot.Position
            -- Use locked offset values (updated in real-time by sliders)
            local desiredPos = rockPos - (rockPivot.LookVector * lockedRockDistanceOffset) + Vector3.new(0, lockedRockHeightOffset, 0)
            -- Don't call allowMovement here - small adjustments are within threshold
            hrp.CFrame = CFrame.new(desiredPos, rockPos)
            
            -- Clear velocities to prevent drifting/shaking
            hrp.Velocity = zeroVec
            hrp.RotVelocity = zeroVec
            hrp.AssemblyLinearVelocity = zeroVec
            hrp.AssemblyAngularVelocity = zeroVec
        end)
    end

    -- Helper: Teleport player up (for Teleport mode)
    local MAX_HEIGHT = 180
    local TELEPORT_UP_AMOUNT = 130
    local function teleportUp(hrp)
        if not hrp then return hrp and hrp.Position.Y or 0 end
        local currentHeight = hrp.Position.Y
        local desiredHeight = math.min(currentHeight + TELEPORT_UP_AMOUNT, MAX_HEIGHT)
        if desiredHeight > currentHeight then
            -- Give extra time for large vertical teleports
            allowMovement(0.5)
            hrp.CFrame = CFrame.new(hrp.Position.X, desiredHeight, hrp.Position.Z)
            hrp.Velocity = zeroVec
            hrp.RotVelocity = zeroVec
            hrp.AssemblyLinearVelocity = zeroVec
            hrp.AssemblyAngularVelocity = zeroVec
        end
        return desiredHeight  -- Return the new height directly
    end

    -- Equip weapon function
    local function equipWeaponFromHotbar()
        pcall(function()
            local player = Players.LocalPlayer
            if not player or not player.Backpack or not player.Character then return end
            local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
            if not humanoid then return end
            for _, tool in pairs(player.Backpack:GetChildren()) do
                if tool:IsA("Tool") and tool.Name == "Weapon" then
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

    -- Equip pickaxe function
    local function equipPickaxeFromHotbar()
        pcall(function()
            local player = Players.LocalPlayer
            if not player or not player.Backpack or not player.Character then return end
            local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
            if not humanoid then return end
            -- If already holding a pickaxe, prefer keeping it
            local currentTool = player.Character:FindFirstChildWhichIsA("Tool")
            if currentTool and currentTool.Name:find("Pickaxe") then
                equippedPickaxe = currentTool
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

    -- Sky platform functions
    local function createSkyPlatform()
        if skyPlatform then return end
        
        pcall(function()
            local part = Instance.new("Part")
            part.Size = Vector3.new(10, 1, 10)
            part.Position = isForgeWorld2 and Vector3.new(-211.05, 270.64, -47.23) or Vector3.new(-220.62, 31.53, 173.57)
            part.Anchored = true
            part.CanCollide = false
            part.Transparency = 1
            part.Name = "SkyPlatform"
            part.Parent = workspace
            
            skyPlatform = part
        end)
    end

    local function removeSkyPlatform()
        if skyPlatform then
            pcall(function()
                skyPlatform:Destroy()
            end)
            skyPlatform = nil
        end
    end

    -- Farm zone helper functions
    local function isPositionInZone(position)
        if not farmZoneEnabled then return true end
        local center = Vector3.new(centerX, centerY, centerZ)
        local distance = (position - center).Magnitude
        local heightDiff = math.abs(position.Y - centerY)
        return distance <= zoneRadius and heightDiff <= (zoneHeight / 2)
    end

    local function createZoneVisualization()
        if zoneVisualization then
            zoneVisualization:Destroy()
            zoneVisualization = nil
        end

        local center = Vector3.new(centerX, centerY, centerZ)
        local color = Color3.fromRGB(0, 120, 255)
        local segments = 32

        zoneVisualization = Instance.new("Part")
        zoneVisualization.Size = Vector3.new(1, 1, 1)
        zoneVisualization.Transparency = 1
        zoneVisualization.CanCollide = false
        zoneVisualization.Anchored = true
        zoneVisualization.Position = center
        zoneVisualization.Parent = workspace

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
            beam.ZOffset = 10
            beam.Parent = zoneVisualization
        end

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

        for i = 1, #bottomAttachments do
            local current = bottomAttachments[i]
            local nextAttach = bottomAttachments[i % #bottomAttachments + 1]
            createBeam(current, nextAttach)
        end

        for i = 1, #topAttachments do
            local current = topAttachments[i]
            local nextAttach = topAttachments[i % #topAttachments + 1]
            createBeam(current, nextAttach)
        end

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

    -- Function to check if local player should move away from other players
    local function shouldAvoidPlayers()
        if not avoidPlayerEnabled then return false end
        
        local localPlayer = Players.LocalPlayer
        local character = localPlayer.Character
        if not character then return false end
        
        local hrp = character:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end
        
        for _, player in pairs(Players:GetPlayers()) do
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
        local localPlayer = Players.LocalPlayer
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
        allowMovement(0.3) -- whitelist movement with buffer
        hrp.CFrame = CFrame.new(targetPosition)
    end



    -- Cache PlayerController to avoid repeated requires
    local cachedPlayerController = nil
    local function getPlayerController()
        if not cachedPlayerController then
            local success, result = pcall(function()
                return require(ReplicatedStorage:WaitForChild("Controllers"):WaitForChild("PlayerController"))
            end)
            if success then
                cachedPlayerController = result
            end
        end
        return cachedPlayerController
    end

    -- Get player inventory from PlayerController
    local function getPlayerInventory()
        local PlayerController = getPlayerController()
        if not PlayerController then
            return nil
        end
        
        local replica = PlayerController.Replica
        if not replica or not replica.Data or not replica.Data.Inventory then
            return nil
        end
        
        return replica.Data.Inventory
    end

    -- Get current pickaxe power level
    local function getCurrentPickaxePower()
        -- First check replica.Data.Equipped for the equipped pickaxe
        local PlayerController = getPlayerController()
        if PlayerController and PlayerController.Replica and PlayerController.Replica.Data and PlayerController.Replica.Data.Equipped then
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
        local character = player.Character
        if character then
            local tool = character:FindFirstChildWhichIsA("Tool")
            if tool and tool.Name:find("Pickaxe") and pickaxePowerLevels[tool.Name] then
                return pickaxePowerLevels[tool.Name]
            end
        end
        
        -- Fallback to inventory
        local inventory = getPlayerInventory()
        if not inventory or not inventory.Equipments then return 4 end
        
        for _, item in pairs(inventory.Equipments) do
            if item and item.Name and pickaxePowerLevels[item.Name] then
                return pickaxePowerLevels[item.Name]
            end
        end
        
        return 4 -- Default to stone pickaxe power if no pickaxe found
    end

    -- Check if player can mine a rock based on pickaxe power
    local function canMineRock(rockModel)
        if not canMineOnlyEnabled then return true end
        
        local playerPower = getCurrentPickaxePower()
        local requiredDamage = rockModel:GetAttribute("RequiredDamage")
        
        -- If no RequiredDamage attribute, assume it can be mined
        if not requiredDamage then return true end
        
        return playerPower >= requiredDamage
    end

    -- Cache remotes to avoid repeated WaitForChild calls
    local cachedRemotes = {}
    local function getRemote(name)
        if not cachedRemotes[name] then
            local success, result = pcall(function()
                return ReplicatedStorage:WaitForChild("Shared", 2)
                    :WaitForChild("Packages", 2)
                    :WaitForChild("Knit", 2)
                    :WaitForChild("Services", 2)
                    :WaitForChild("ToolService", 2)
                    :WaitForChild("RF", 2)
                    :WaitForChild(name, 2)
            end)
            if success then
                cachedRemotes[name] = result
            end
        end
        return cachedRemotes[name]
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

    local function invokeDodge(direction, sign)
        local args = {
            direction,
            sign
        }
        pcall(function()
            game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("CharacterService"):WaitForChild("RF"):WaitForChild("Dash"):InvokeServer(unpack(args))
        end)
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

    local pickaxePriorities = {"Demonic Pickaxe", "Magma Pickaxe", "Arcane Pickaxe", "Lightite Pickaxe", "Mythril Pickaxe", "Uranium Pickaxe", "Titanium Pickaxe", "Cobalt Pickaxe", "Stonewake's Pickaxe", "Platinum Pickaxe", "Gold Pickaxe", "Iron Pickaxe", "Bronze Pickaxe", "Stone Pickaxe"}

    -- getPlayerInventory already defined above (line 813), reuse it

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

    -- Cache workspace folders to avoid repeated FindFirstChild calls
    local cachedLiving = workspace:FindFirstChild("Living")
    local cachedRocks = workspace:FindFirstChild("Rocks")
    
    -- Update cached references periodically (every 5 seconds)
    task.spawn(function()
        while true do
            task.wait(5)
            cachedLiving = workspace:FindFirstChild("Living")
            cachedRocks = workspace:FindFirstChild("Rocks")
        end
    end)

    local function findClosestAttackingNPC()
        local living = cachedLiving or workspace:FindFirstChild("Living")
        if not living then return nil end
        
        local character = player.Character
        if not character then return nil end
        
        local hrp = character:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        
        -- Cache player position
        local playerPos = hrp.Position

        local closest, bestDist = nil, math.huge
        
        for _, model in pairs(living:GetChildren()) do
            if model:IsA("Model") and model:GetAttribute("IsNpc") then
                local hum = model:FindFirstChildOfClass("Humanoid")
                if not hum or hum.Health <= 0 then continue end
                
                local status = model:FindFirstChild("Status")
                local attacking = status and status:FindFirstChild("Attacking")
                
                if attacking and attacking:IsA("BoolValue") and attacking.Value then
                    local npcHRP = model:FindFirstChild("HumanoidRootPart")
                    if npcHRP then
                        local dist = (npcHRP.Position - playerPos).Magnitude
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
        
        -- Disable auto dodge if enabled
        if autoDodgeEnabled then
            stopAutoDodge()
        end
        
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

    local function startAutoDodge()
        if autoDodgeEnabled then return end
        autoDodgeEnabled = true
        
        -- Disable auto parry if enabled
        if running then
            stopAutoParry()
        end
        
        dodgeConnection = RunService.Heartbeat:Connect(function()
            if not autoDodgeEnabled then return end
            
            local currentTime = tick()
            if currentTime - lastDodgeTime < dodgeDelay then return end
            
            local mob = findClosestAttackingNPC()
            if mob then
                local player = Players.LocalPlayer
                local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                
                local mobHRP = mob:FindFirstChild("HumanoidRootPart")
                if not mobHRP then return end
                
                local direction, sign
                
                -- If auto kill is enabled, always dodge backwards (away from mob) while staying locked on
                if autoKillEnabled and isLockedOnMob then
                    -- We're facing the mob, so dodge backwards
                    direction = "LookVector"
                    sign = "-"
                else
                    -- Normal dodge logic based on mob position
                    local toMob = (mobHRP.Position - hrp.Position).Unit
                    local lookDir = hrp.CFrame.LookVector
                    local rightDir = hrp.CFrame.RightVector
                    
                    local forwardDot = toMob:Dot(lookDir)
                    local rightDot = toMob:Dot(rightDir)
                    
                    if math.abs(forwardDot) > math.abs(rightDot) then
                        -- Front or back
                        if forwardDot > 0 then
                            -- Front, dodge back
                            direction = "LookVector"
                            sign = "-"
                        else
                            -- Back, dodge forward
                            direction = "LookVector"
                            sign = "+"
                        end
                    else
                        -- Left or right
                        if rightDot > 0 then
                            -- Right, dodge left
                            direction = "RightVector"
                            sign = "-"
                        else
                            -- Left, dodge right
                            direction = "RightVector"
                            sign = "+"
                        end
                    end
                end
                
                -- Cancel any active mob tween before dodging
                if currentMobTween then
                    currentMobTween:Cancel()
                    currentMobTween = nil
                end
                
                invokeDodge(direction, sign)
                lastDodgeTime = currentTime
                
                -- If auto kill is enabled, briefly unlock to allow dodge movement then re-lock
                if autoKillEnabled and isLockedOnMob then
                    isTweeningToMob = false  -- Allow position update after dodge
                end
            end
        end)
    end

    local function stopAutoDodge()
        autoDodgeEnabled = false
        if dodgeConnection then
            dodgeConnection:Disconnect()
            dodgeConnection = nil
        end
    end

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
            end)
        end)
    end

    local function stopAutoClaimIndex()
        autoClaimIndexEnabled = false
        if autoClaimConnection then
            autoClaimConnection:Disconnect()
            autoClaimConnection = nil
        end
    end

    -- Mob detection function
    local function findClosestMobInZone(selectedMobs, distanceMode)
        local living = cachedLiving or workspace:FindFirstChild("Living")
        if not living then return nil end

        local character = player.Character
        if not character then return nil end

        local hrp = character:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        
        -- Cache player position
        local playerPos = hrp.Position

        local closestMob = nil
        local closestDistance = math.huge

        -- If farm zone is enabled, ignore mob selection and target all mobs in zone
        if farmZoneEnabled then
            for _, mobModel in pairs(living:GetChildren()) do
                if mobModel:IsA("Model") and mobModel:GetAttribute("IsNpc") then
                    local mobHumanoid = mobModel:FindFirstChildOfClass("Humanoid")
                    if not mobHumanoid or mobHumanoid.Health <= 0 then
                        continue
                    end

                    local mobPivot = mobModel:GetPivot()
                    if mobPivot then
                        -- Check if mob is within farm zone
                        if not isPositionInZone(mobPivot.Position) then
                            continue
                        end

                        local distance = math.huge
                        if distanceMode == 'XZ' then
                            local mobXZ = Vector3.new(mobPivot.Position.X, 0, mobPivot.Position.Z)
                            local hrpXZ = Vector3.new(hrp.Position.X, 0, hrp.Position.Z)
                            distance = (mobXZ - hrpXZ).Magnitude
                        else
                            distance = (mobPivot.Position - hrp.Position).Magnitude
                        end
                        if distance < closestDistance then
                            closestDistance = distance
                            closestMob = mobModel
                        end
                    end
                end
            end
            return closestMob
        end

        -- First, check if we have selected mobs and prioritize them
        if #selectedMobs > 0 then
            for _, selectedName in ipairs(selectedMobs) do
                local cleanSelected = string.lower(selectedName:gsub("%s+", ""))
                for _, mobModel in pairs(living:GetChildren()) do
                    if mobModel:IsA("Model") and mobModel:GetAttribute("IsNpc") then
                        local mobHumanoid = mobModel:FindFirstChildOfClass("Humanoid")
                        if not mobHumanoid or mobHumanoid.Health <= 0 then
                            continue
                        end

                        local mobName = mobModel.Name
                        local baseName = string.lower((mobName:match("^(.-)%d*$") or mobName):gsub("%s+", ""))

                        if baseName == cleanSelected then
                            local mobPivot = mobModel:GetPivot()
                            if mobPivot then
                                local distance = math.huge
                                if distanceMode == 'XZ' then
                                    local mobXZ = Vector3.new(mobPivot.Position.X, 0, mobPivot.Position.Z)
                                    local hrpXZ = Vector3.new(hrp.Position.X, 0, hrp.Position.Z)
                                    distance = (mobXZ - hrpXZ).Magnitude
                                else
                                    distance = (mobPivot.Position - hrp.Position).Magnitude
                                end
                                if distance < closestDistance then
                                    closestDistance = distance
                                    closestMob = mobModel
                                end
                            end
                        end
                    end
                end
                -- If we found a mob from selected list, return it immediately
                if closestMob then
                    return closestMob
                end
            end
        else
            -- If no selected mobs, check all mobs
            for _, mobModel in pairs(living:GetChildren()) do
                if mobModel:IsA("Model") and mobModel:GetAttribute("IsNpc") then
                    local mobHumanoid = mobModel:FindFirstChildOfClass("Humanoid")
                    if not mobHumanoid or mobHumanoid.Health <= 0 then
                        continue
                    end

                    local mobPivot = mobModel:GetPivot()
                    if mobPivot then
                        local distance = math.huge
                        if distanceMode == 'XZ' then
                            local mobXZ = Vector3.new(mobPivot.Position.X, 0, mobPivot.Position.Z)
                            local hrpXZ = Vector3.new(hrp.Position.X, 0, hrp.Position.Z)
                            distance = (mobXZ - hrpXZ).Magnitude
                        else
                            distance = (mobPivot.Position - hrp.Position).Magnitude
                        end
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

    -- Find closest mob within a specific range (for Kill If In Danger)
    local function findClosestMobInRange(maxRange)
        local living = cachedLiving or workspace:FindFirstChild("Living")
        if not living then return nil end

        local character = player.Character
        if not character then return nil end

        local hrp = character:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        
        -- Cache player position
        local playerPos = hrp.Position

        local closestMob = nil
        local closestDistance = math.huge

        for _, mobModel in pairs(living:GetChildren()) do
            if mobModel:IsA("Model") and mobModel:GetAttribute("IsNpc") then
                local mobHumanoid = mobModel:FindFirstChildOfClass("Humanoid")
                if not mobHumanoid or mobHumanoid.Health <= 0 then
                    continue
                end

                local mobPivot = mobModel:GetPivot()
                if mobPivot then
                    local distance = (mobPivot.Position - hrp.Position).Magnitude
                    if distance <= maxRange and distance < closestDistance then
                        closestDistance = distance
                        closestMob = mobModel
                    end
                end
            end
        end

        return closestMob, closestDistance
    end

    -- Rock detection function
    local function findClosestRockInZone(selectedRocks, specificCave)
        local character = player.Character
        if not character then return nil end

        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then return nil end

        local rocksFolder = cachedRocks or workspace:FindFirstChild("Rocks")
        if not rocksFolder then return nil end

        local closestRock = nil
        local closestDistance = math.huge
        
        -- Cache player position to avoid repeated property access
        local playerPos = humanoidRootPart.Position
        local localPlayerName = player.Name

        -- Pre-calculate effective selected rocks (same logic used in all three branches)
        local effectiveSelectedRocks = selectedRocks
        if applyFilterToRocks and next(selectedRocksFilter) then
            effectiveSelectedRocks = {}
            for rName, _ in pairs(selectedRocksFilter) do
                table.insert(effectiveSelectedRocks, rName)
            end
        end
        local hasSelectedRocks = #effectiveSelectedRocks > 0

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

                                    -- Unified rock matching logic (same for all modes)
                                    if not hasSelectedRocks then
                                        -- Mine all rocks with health > 0
                                        rockMatches = (rockHealth and rockHealth > 0)
                                    else
                                        -- Mine only selected rocks with health > 0
                                        if rockHealth and rockHealth > 0 then
                                            for _, selectedName in ipairs(effectiveSelectedRocks) do
                                                if rockName == selectedName then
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
                                        if lastHitPlayer and lastHitPlayer ~= localPlayerName then
                                            local lastHitTime = child:GetAttribute("LastHitTime") or 0
                                            if (tick() - lastHitTime) <= 10 then
                                                rockMatches = false
                                            end
                                        end
                                    end
                                end -- End of abandoned rocks check

                                if rockMatches then
                                    -- Check if spawn location is within farm zone
                                    if not farmZoneEnabled or isPositionInZone(spawnLocation.Position) then
                                        local distance = (spawnLocation.Position - playerPos).Magnitude
                                        if distance < closestDistance then
                                            closestDistance = distance
                                            closestRock = child
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        return closestRock
    end

    -- Noclip helper function forward declarations
    local enableNoclip, disableNoclip
    local enableNoclipCam, disableNoclipCam
    
    local function stopAutoKill()
        if autoKillConnection then
            autoKillConnection:Disconnect()
            autoKillConnection = nil
        end
        if currentMobTween then
            currentMobTween:Cancel()
            currentMobTween = nil
        end
        if followLockTween then
            followLockTween:Cancel()
            followLockTween = nil
        end
        disableNoclip()
        
        local camera = workspace.CurrentCamera
        camera.CameraType = Enum.CameraType.Custom
        camera.CameraSubject = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        
        lastPositionedMob = nil
        isLockedOnMob = false
        isTweeningToMob = false
        
        if followLockConnection then
            followLockConnection:Disconnect()
            followLockConnection = nil
        end
        
        if mobLockConnection then
            mobLockConnection:Disconnect()
            mobLockConnection = nil
        end
        
        if deathConnection then
            deathConnection:Disconnect()
            deathConnection = nil
        end
        
        pcall(function()
            local pl = Players.LocalPlayer
            if pl and pl.Character then
                local humanoid = pl.Character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    humanoid.WalkSpeed = followLockPrevWalkSpeed or humanoid.WalkSpeed
                    humanoid.PlatformStand = followLockPrevPlatformStand or humanoid.PlatformStand
                    followLockPrevWalkSpeed = nil
                    followLockPrevPlatformStand = nil
                end
            end
        end)
    end

    -- Mining functions
    local autoMineConnection = nil
    local currentMiningRock = nil

    local function stopAutoMine()
        if autoMineConnection then
            autoMineConnection:Disconnect()
            autoMineConnection = nil
        end
        if miningEquipConnection then
            miningEquipConnection:Disconnect()
            miningEquipConnection = nil
        end
        if currentMiningTween then
            currentMiningTween:Cancel()
            currentMiningTween = nil
        end
        if rockLockConnection then
            rockLockConnection:Disconnect()
            rockLockConnection = nil
        end
        if miningDeathConnection then
            miningDeathConnection:Disconnect()
            miningDeathConnection = nil
        end
        if miningDiedConnection then
            miningDiedConnection:Disconnect()
            miningDiedConnection = nil
        end
        miningRespawnPaused = false
        isTweeningToRock = false
        disableNoclip()
        currentMiningRock = nil
        lastPositionedRock = nil
        lastUsedDistanceOffset = 0
        lastUsedHeightOffset = 0
    end

    local function startAutoMine()
        stopAutoMine()

        enableNoclip()
        enableNoclipCam()
        equipPickaxeFromHotbar()

        -- Death handler (matches Auto Kill structure)
        if miningDeathConnection then
            miningDeathConnection:Disconnect()
            miningDeathConnection = nil
        end
        if miningDiedConnection then
            miningDiedConnection:Disconnect()
            miningDiedConnection = nil
        end
        
        do
            local pl = Players.LocalPlayer
            if pl and pl.Character then
                local hum = pl.Character:FindFirstChildOfClass("Humanoid")
                if hum then
                    miningDiedConnection = hum.Died:Connect(function()
                        -- STOP EVERYTHING - Let game respawn properly
                        stopAntiTeleport = true
                        
                        -- Complete cleanup
                        if currentMiningTween then
                            currentMiningTween:Cancel()
                            currentMiningTween = nil
                        end
                        if rockLockConnection then
                            rockLockConnection:Disconnect()
                            rockLockConnection = nil
                        end
                        
                        -- Clear all rock tracking
                        lastPositionedRock = nil
                        isTweeningToRock = false
                        lastUsedDistanceOffset = 0
                        lastUsedHeightOffset = 0
                        
                        -- Reset Kill If In Danger state
                        isKillingDangerMob = false
                        dangerMobTarget = nil
                        
                        equippedPickaxe = nil
                        
                        -- Pause mining during respawn
                        miningRespawnPaused = true

                        -- Wait for respawn
                        local newCharacter = pl.CharacterAdded:Wait()
                        
                        if newCharacter then
                            local newHumanoid = newCharacter:WaitForChild("Humanoid", 5)
                            local newHRP = newCharacter:WaitForChild("HumanoidRootPart", 5)
                            
                            if newHumanoid and newHRP then
                                -- Reset camera to follow new humanoid
                                local camera = workspace.CurrentCamera
                                camera.CameraType = Enum.CameraType.Custom
                                camera.CameraSubject = newHumanoid
                                
                                -- Reset all state IMMEDIATELY to allow new tweens
                                lastPositionedRock = nil
                                isTweeningToRock = false
                                lastUsedDistanceOffset = 0
                                lastUsedHeightOffset = 0
                                isKillingDangerMob = false
                                dangerMobTarget = nil
                                equippedPickaxe = nil
                                
                                equipPickaxeFromHotbar()
                                
                                -- Wait for respawn to settle (let game respawn first)
                                local waitTime = (farmingMode == 'Teleport') and 2 or 1
                                task.wait(waitTime)
                                
                                -- Re-enable anti-teleport after respawn
                                stopAntiTeleport = false
                                
                                -- Resume mining
                                miningRespawnPaused = false
                                
                                -- Restart mining (will handle teleporting up if needed)
                                if autoMineEnabled then
                                    startAutoMine()
                                end
                            end
                        end
                    end)
                end
            end
        end

        -- Ensure pickaxe stays equipped (check every 0.5s)
        if miningEquipConnection then miningEquipConnection:Disconnect(); miningEquipConnection = nil end
        local miningEquipAcc = 0
        miningEquipConnection = RunService.Heartbeat:Connect(function(dt)
            miningEquipAcc = miningEquipAcc + dt
            if miningEquipAcc < 0.5 then return end
            miningEquipAcc = 0
            if not autoMineEnabled then return end
            local char = player.Character
            if not char then return end
            local currentTool = char:FindFirstChildWhichIsA("Tool")
            if not currentTool or not currentTool.Name:find("Pickaxe") then
                equipPickaxeFromHotbar()
            end
        end)

        autoMineConnection = RunService.Heartbeat:Connect(function()
            if not autoMineEnabled then return end
            
            -- Skip farming if respawn pause is active (Tween mode death handling)
            if miningRespawnPaused then return end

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
                    lastPositionedRock = nil
                    return -- Don't do normal farming while avoiding players
                end

                -- Kill If In Danger: Check for mobs within range
                if killIfInDangerEnabled then
                    local dangerMob, dangerDistance = findClosestMobInRange(DANGER_RANGE)
                    
                    if dangerMob then
                        -- First time entering danger mode - setup
                        if not isKillingDangerMob then
                            isKillingDangerMob = true
                            dangerMobTarget = dangerMob
                            
                            -- Cancel mining tween if active
                            if currentMiningTween then
                                currentMiningTween:Cancel()
                                currentMiningTween = nil
                            end
                            isTweeningToRock = false
                            
                            -- Disconnect rock lock
                            if rockLockConnection then
                                rockLockConnection:Disconnect()
                                rockLockConnection = nil
                            end
                            lastPositionedRock = nil
                            
                            -- Equip weapon for combat
                            equipWeaponFromHotbar()
                        end
                        
                        -- Update target if current one died
                        dangerMobTarget = dangerMob
                        
                        -- Get mob info
                        local mobHumanoid = dangerMob:FindFirstChildOfClass("Humanoid")
                        if mobHumanoid and mobHumanoid.Health > 0 then
                            local mobPivot = dangerMob:GetPivot()
                            local mobPos = mobPivot.Position
                            local mobLookVector = mobPivot.LookVector
                            
                            -- Position behind mob (like auto kill does)
                            local targetPos = mobPos + (mobLookVector * distanceOffset) + Vector3.new(0, heightOffset, 0)
                            
                            -- Lock onto mob and face it
                            allowMovement(0.2)
                            humanoidRootPart.CFrame = CFrame.new(targetPos, mobPos)
                            
                            -- Clear velocities
                            humanoidRootPart.Velocity = zeroVec
                            humanoidRootPart.RotVelocity = zeroVec
                            humanoidRootPart.AssemblyLinearVelocity = zeroVec
                            humanoidRootPart.AssemblyAngularVelocity = zeroVec
                            
                            -- Look at mob with camera
                            local camera = workspace.CurrentCamera
                            camera.CameraType = Enum.CameraType.Follow
                            camera.CameraSubject = mobHumanoid
                            
                            -- Attack the mob
                            pcall(function()
                                local args = {"Weapon"}
                                ToolActivatedRemote:InvokeServer(unpack(args))
                            end)
                            
                            return -- Don't mine while killing danger mob
                        end
                    else
                        -- No danger mob found, reset kill state
                        if isKillingDangerMob then
                            isKillingDangerMob = false
                            dangerMobTarget = nil
                            
                            -- Re-equip pickaxe for mining
                            equipPickaxeFromHotbar()
                            
                            -- Reset camera to normal
                            local camera = workspace.CurrentCamera
                            camera.CameraType = Enum.CameraType.Custom
                            camera.CameraSubject = humanoid
                        end
                    end
                end

                local camera = workspace.CurrentCamera
                if lookAtRockEnabled and autoMineEnabled then
                    camera.CameraType = Enum.CameraType.Follow
                    if lastPositionedRock and not isTweeningToRock then
                        -- Follow the rock when positioned and not moving
                        camera.CameraSubject = lastPositionedRock
                    else
                        -- Follow the player when moving or not positioned
                        camera.CameraSubject = humanoid
                    end
                else
                    camera.CameraType = Enum.CameraType.Custom
                    camera.CameraSubject = humanoid
                end

                local targetRock = findClosestRockInZone(selectedRocks, pickaxeCaveEnabled and selectedCaveLocation or nil)

                if targetRock then
                    local rockPivot = targetRock:GetPivot()
                    local rockPosition = rockPivot.Position
                    local rockLookVector = rockPivot.LookVector

                    -- Calculate target position (behind rock relative to look direction)
                    local targetPosition = rockPosition - (rockLookVector * distanceOffset) + Vector3.new(0, heightOffset, 0)
                    
                    -- Update tracking variables
                    lastUsedDistanceOffset = distanceOffset
                    lastUsedHeightOffset = heightOffset

                    -- Check if we're at the correct mining distance from rock
                    local distanceToRock = (rockPosition - humanoidRootPart.Position).Magnitude
                    local isAtMiningDistance = math.abs(distanceToRock - math.abs(distanceOffset)) <= 3

                    -- Only move to rock if not already positioned at one and not currently tweening
                    if targetRock ~= lastPositionedRock and not isTweeningToRock then
                        if currentMiningTween then
                            currentMiningTween:Cancel()
                            currentMiningTween = nil
                        end
                        isTweeningToRock = false
                        
                        -- Disconnect rock lock when moving to new rock
                        if rockLockConnection then
                            rockLockConnection:Disconnect()
                            rockLockConnection = nil
                        end

                        local distance = (targetPosition - humanoidRootPart.Position).Magnitude

                        if farmingMode == 'Tween' then
                            if distanceToRock < 30 then
                                -- Teleport to target position if rock is close, respecting offsets
                                humanoidRootPart.CFrame = CFrame.new(targetPosition, rockPosition)
                                lastPositionedRock = targetRock
                                
                                -- Clear velocities
                                humanoidRootPart.Velocity = zeroVec
                                humanoidRootPart.RotVelocity = zeroVec
                                humanoidRootPart.AssemblyLinearVelocity = zeroVec
                                humanoidRootPart.AssemblyAngularVelocity = zeroVec
                                
                                startRockLock(targetRock)
                            elseif distance > 20 then
                                local tweenTime = math.max(distance / movementSpeed, 0.1)
                                
                                -- Allow movement for entire tween duration + buffer
                                allowMovement(tweenTime + 1)
                                
                                currentMiningTween = TweenService:Create(humanoidRootPart, TweenInfo.new(tweenTime, Enum.EasingStyle.Linear), {CFrame = CFrame.new(targetPosition, rockPosition)})
                                isTweeningToRock = true
                                currentMiningTween:Play()
                                
                                -- When over rock, start locking onto rock
                                currentMiningTween.Completed:Connect(function(playbackState)
                                    isTweeningToRock = false
                                    if playbackState ~= Enum.PlaybackState.Completed then return end
                                    if farmingMode ~= 'Tween' then return end
                                    if not autoMineEnabled then return end
                                    
                                    if targetRock and targetRock.Parent then
                                        -- Verify player and character still exist
                                        local pl = Players.LocalPlayer
                                        if not pl or not pl.Character then return end
                                        local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
                                        if not hrp then return end
                                        
                                        lastPositionedRock = targetRock
                                        
                                        -- Clear velocities
                                        hrp.Velocity = zeroVec
                                        hrp.RotVelocity = zeroVec
                                        hrp.AssemblyLinearVelocity = zeroVec
                                        hrp.AssemblyAngularVelocity = zeroVec
                                        
                                        startRockLock(targetRock)
                                    end
                                end)
                            else
                                allowMovement(0.3) -- whitelist movement with buffer
                                humanoidRootPart.CFrame = CFrame.new(targetPosition, rockPosition)
                                -- Clear velocities
                                humanoidRootPart.Velocity = zeroVec
                                humanoidRootPart.RotVelocity = zeroVec
                                humanoidRootPart.AssemblyLinearVelocity = zeroVec
                                humanoidRootPart.AssemblyAngularVelocity = zeroVec
                                
                                lastPositionedRock = targetRock
                                startRockLock(targetRock)
                            end
                        elseif farmingMode == 'Teleport' then
                            -- Teleport up and get the new height immediately
                            local currentHeight = teleportUp(humanoidRootPart)
                            
                            -- Clear velocities immediately to prevent falling
                            humanoidRootPart.Velocity = zeroVec
                            humanoidRootPart.RotVelocity = zeroVec
                            humanoidRootPart.AssemblyLinearVelocity = zeroVec
                            humanoidRootPart.AssemblyAngularVelocity = zeroVec

                            -- Get target height
                            local targetHeight = targetPosition.Y
                            
                            -- Determine movement height - can tween up, but not down
                            local movementHeight = currentHeight
                            if targetHeight > currentHeight then
                                movementHeight = targetHeight
                            end
                            
                            -- Tween horizontally (and up if needed) to rock
                            local targetXZ = Vector3.new(targetPosition.X, movementHeight, targetPosition.Z)
                            local rockXZ = Vector3.new(rockPosition.X, movementHeight, rockPosition.Z)
                            
                            local horizontalDist = (Vector2.new(rockPosition.X, rockPosition.Z) - Vector2.new(humanoidRootPart.Position.X, humanoidRootPart.Position.Z)).Magnitude
                            local tweenTime = math.max(horizontalDist / movementSpeed, 0.1)
                            
                            -- Allow movement for entire tween duration + buffer
                            allowMovement(tweenTime + 1)
                            
                            -- Clear velocities one more time right before tween starts
                            humanoidRootPart.Velocity = zeroVec
                            humanoidRootPart.RotVelocity = zeroVec
                            humanoidRootPart.AssemblyLinearVelocity = zeroVec
                            humanoidRootPart.AssemblyAngularVelocity = zeroVec
                            
                            currentMiningTween = TweenService:Create(humanoidRootPart, TweenInfo.new(tweenTime, Enum.EasingStyle.Linear), {CFrame = CFrame.new(targetXZ, rockXZ)})
                            currentMiningTween:Play()
                            isTweeningToRock = true
                            
                            -- When over rock, teleport down and start mining
                            currentMiningTween.Completed:Connect(function(playbackState)
                                isTweeningToRock = false
                                if playbackState ~= Enum.PlaybackState.Completed then return end
                                if farmingMode ~= 'Teleport' then return end
                                if not autoMineEnabled then return end
                                
                                if targetRock and targetRock.Parent then
                                    local pl = Players.LocalPlayer
                                    if not pl or not pl.Character then return end
                                    local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
                                    if not hrp then return end
                                    
                                    -- Re-get rock position fresh
                                    local freshPivot = targetRock:GetPivot()
                                    local freshRockPos = freshPivot.Position
                                    local freshTargetPos = freshRockPos - (freshPivot.LookVector * distanceOffset) + Vector3.new(0, heightOffset, 0)
                                    
                                    -- Teleport down to rock (robust: raycast to find safe Y)
                                    allowMovement(0.5)

                                    local rayOrigin = freshTargetPos + Vector3.new(0, 50, 0)
                                    local rayDir = Vector3.new(0, -200, 0)
                                    local rayParams = RaycastParams.new()
                                    rayParams.FilterType = Enum.RaycastFilterType.Blacklist
                                    rayParams.FilterDescendantsInstances = {character}
                                    local rr = workspace:Raycast(rayOrigin, rayDir, rayParams)
                                    local desiredY = freshTargetPos.Y
                                    if rr and rr.Position then
                                        desiredY = rr.Position.Y + 2
                                    end

                                    local teleportPos = Vector3.new(freshTargetPos.X, desiredY, freshTargetPos.Z)
                                    hrp.CFrame = CFrame.new(teleportPos, freshRockPos)
                                    lastPositionedRock = targetRock

                                    hrp.Velocity = zeroVec
                                    hrp.RotVelocity = zeroVec
                                    hrp.AssemblyLinearVelocity = zeroVec
                                    hrp.AssemblyAngularVelocity = zeroVec
                                    
                                    startRockLock(targetRock)
                                end
                            end)
                        end

                        lastPositionedRock = targetRock
                    end

                    -- Check if offsets changed and reposition if needed
                    if lastPositionedRock and (distanceOffset ~= lastUsedDistanceOffset or heightOffset ~= lastUsedHeightOffset) then
                        local rockPivot = lastPositionedRock:GetPivot()
                        local rockPosition = rockPivot.Position
                        local rockLookVector = rockPivot.LookVector
                        local newTargetPosition = rockPosition - (rockLookVector * distanceOffset) + Vector3.new(0, heightOffset, 0)
                        
                        -- Update tracking
                        lastUsedDistanceOffset = distanceOffset
                        lastUsedHeightOffset = heightOffset
                        
                        -- Reposition instantly
                        humanoidRootPart.CFrame = CFrame.new(newTargetPosition, rockPosition)
                        -- Clear velocities
                        humanoidRootPart.Velocity = zeroVec
                        humanoidRootPart.RotVelocity = zeroVec
                        humanoidRootPart.AssemblyLinearVelocity = zeroVec
                        humanoidRootPart.AssemblyAngularVelocity = zeroVec
                        
                        -- Recalculate mining distance after repositioning
                        distanceToRock = (rockPosition - humanoidRootPart.Position).Magnitude
                        isAtMiningDistance = math.abs(distanceToRock - math.abs(distanceOffset)) <= 3
                    end

                    -- Mine using horizontal distance check (same as auto kill)
                    local rockPivotNow = targetRock:GetPivot()
                    if rockPivotNow then
                        local desiredMinePos = rockPivotNow.Position - (rockPivotNow.LookVector * distanceOffset) + Vector3.new(0, heightOffset, 0)
                        local horizontalDistance = (Vector3.new(desiredMinePos.X, 0, desiredMinePos.Z) - Vector3.new(humanoidRootPart.Position.X, 0, humanoidRootPart.Position.Z)).Magnitude
                        if horizontalDistance < 10 then
                            -- Check rock health before mining (no yield like auto kill)
                            local rockHealth = targetRock:GetAttribute("Health")
                            if rockHealth and rockHealth > 0 then
                                local args = {"Pickaxe"}
                                ToolActivatedRemote:InvokeServer(unpack(args))
                            else
                                -- Rock depleted, clear tracking
                                lastPositionedRock = nil
                                isTweeningToRock = false
                                if rockLockConnection then
                                    rockLockConnection:Disconnect()
                                    rockLockConnection = nil
                                end
                            end
                        end
                    end
                else
                    -- No rock found, teleport down in teleport mode if at high altitude
                    if farmingMode == 'Teleport' and humanoidRootPart.Position.Y > 50 then
                        pcall(function()
                            local groundHeight = isForgeWorld2 and 0 or 31.53 -- Default ground level
                            -- Try to find actual ground height
                            local raycastParams = RaycastParams.new()
                            raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
                            raycastParams.FilterDescendantsInstances = {character}
                            
                            local raycastResult = workspace:Raycast(humanoidRootPart.Position, Vector3.new(0, -200, 0), raycastParams)
                            if raycastResult then
                                groundHeight = raycastResult.Position.Y + 5 -- 5 studs above ground
                            end
                            
                            humanoidRootPart.CFrame = CFrame.new(humanoidRootPart.Position.X, groundHeight, humanoidRootPart.Position.Z)
                        end)
                    end
                end
            end)
        end)
    end

    local noclipParts = {}
    
    local function cacheNoclipParts()
        noclipParts = {}
        local char = player.Character
        if not char then return end
        for _, part in pairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                table.insert(noclipParts, part)
            end
        end
    end

    enableNoclip = function()
        if noclipConnection then return end
        cacheNoclipParts()
        noclipConnection = RunService.Stepped:Connect(function()
            local char = player.Character
            if not char then return end
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            if humanoid then humanoid.PlatformStand = false end
            for i = 1, #noclipParts do
                local part = noclipParts[i]
                if part and part.Parent then
                    part.CanCollide = false
                    part.Velocity = zeroVec
                    part.RotVelocity = zeroVec
                    part.AssemblyLinearVelocity = zeroVec
                    part.AssemblyAngularVelocity = zeroVec
                end
            end
        end)
    end

    disableNoclip = function()
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
        for i = 1, #noclipParts do
            local part = noclipParts[i]
            if part and part.Parent then
                part.CanCollide = true
            end
        end
        noclipParts = {}
    end

    -- Camera noclip functions (allows camera to go through walls)
    enableNoclipCam = function()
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

    disableNoclipCam = function()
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

    local function startAutoKill()
        stopAutoKill()

        enableNoclip()
        enableNoclipCam()
        equipWeaponFromHotbar()

        -- If teleport mode, teleport player up 130 studs (max 180)
        if farmingMode == 'Teleport' then
            local char = player.Character
            if char then
                teleportUp(char:FindFirstChild("HumanoidRootPart"))
            end
        end

        -- Death handler
        if deathConnection then
            deathConnection:Disconnect()
            deathConnection = nil
        end
        do
            local pl = Players.LocalPlayer
            if pl and pl.Character then
                local hum = pl.Character:FindFirstChildOfClass("Humanoid")
                if hum then
                    deathConnection = hum.Died:Connect(function()
                        -- STOP EVERYTHING - Let game respawn properly
                        stopAntiTeleport = true
                        
                        -- Complete cleanup
                        stopAutoKill()
                        stopAutoMine()
                        
                        -- Clear all mob tracking
                        lastPositionedMob = nil
                        isLockedOnMob = false
                        isTweeningToMob = false
                        lastPositionedRock = nil
                        lastUsedDistanceOffset = 0
                        lastUsedHeightOffset = 0
                        
                        -- Cancel and clear all tweens
                        if currentMobTween then
                            currentMobTween:Cancel()
                            currentMobTween = nil
                        end
                        if currentMiningTween then
                            currentMiningTween:Cancel()
                            currentMiningTween = nil
                        end
                        
                        equippedWeapon = nil
                        equippedPickaxe = nil
                        
                        -- Pause farming during respawn
                        farmingRespawnPaused = true

                        -- Wait for respawn
                        local newCharacter = pl.CharacterAdded:Wait()
                        
                        if newCharacter then
                            local newHumanoid = newCharacter:WaitForChild("Humanoid", 5)
                            local newHRP = newCharacter:WaitForChild("HumanoidRootPart", 5)
                            
                            if newHumanoid and newHRP then
                                -- Reset camera to follow new humanoid
                                local camera = workspace.CurrentCamera
                                camera.CameraType = Enum.CameraType.Custom
                                camera.CameraSubject = newHumanoid
                                
                                -- Reset all state IMMEDIATELY to allow new tweens
                                lastPositionedMob = nil
                                isLockedOnMob = false
                                isTweeningToMob = false
                                isTweeningToRock = false
                                lastPositionedRock = nil
                                lastUsedDistanceOffset = 0
                                lastUsedHeightOffset = 0
                                equippedWeapon = nil
                                equippedPickaxe = nil
                                
                                equipWeaponFromHotbar()
                                if autoMineEnabled then
                                    equipPickaxeFromHotbar()
                                end
                                -- Wait for respawn to settle (let game respawn first)
                                local waitTime = (farmingMode == 'Teleport') and 2 or 1
                                task.wait(waitTime)
                                
                                -- Re-enable anti-teleport after respawn
                                stopAntiTeleport = false
                                
                                -- Resume farming
                                farmingRespawnPaused = false
                                
                                -- Restart farming systems (they will handle teleporting up if needed)
                                if autoKillEnabled then
                                    startAutoKill()
                                end
                                if autoMineEnabled then
                                    startAutoMine()
                                end
                            end
                        end
                    end)
                end
            end
        end

        autoKillConnection = RunService.Heartbeat:Connect(function()
            if not autoKillEnabled then return end
            if farmingRespawnPaused then return end
            
            -- Pause Auto Kill briefly after dodging to allow dodge to complete
            -- Uses dodgeDelay + 0.3s buffer for dodge animation
            if autoDodgeEnabled and tick() - lastDodgeTime < dodgeDelay + 0.3 then return end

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
                    lastPositionedMob = nil
                    isLockedOnMob = false
                    isTweeningToMob = false
                    return -- Don't do normal farming while avoiding players
                end

                local camera = workspace.CurrentCamera
                if lookAtMobEnabled and autoKillEnabled and not isTweeningToMob then
                    camera.CameraType = Enum.CameraType.Follow
                    local searchMode = nil
                    local closestMob = findClosestMobInZone(priorityMobs1, searchMode) or findClosestMobInZone(priorityMobs2, searchMode) or findClosestMobInZone(priorityMobs3, searchMode) or findClosestMobInZone(otherMobs, searchMode)
                    if closestMob then
                        local mobHumanoid = closestMob:FindFirstChildOfClass("Humanoid")
                        if mobHumanoid then
                            camera.CameraSubject = mobHumanoid
                        end
                    end
                else
                    camera.CameraType = Enum.CameraType.Custom
                    camera.CameraSubject = humanoid
                end

                -- Check if lastPositionedMob is still valid (exists and has health)
                if lastPositionedMob then
                    local stillValid = false
                    pcall(function()
                        if lastPositionedMob.Parent and lastPositionedMob:FindFirstChildOfClass("Humanoid") then
                            local h = lastPositionedMob:FindFirstChildOfClass("Humanoid")
                            if h and h.Health > 0 then
                                stillValid = true
                            end
                        end
                    end)
                    if not stillValid then
                        lastPositionedMob = nil
                        isLockedOnMob = false
                        isTweeningToMob = false
                        if currentMobTween then
                            currentMobTween:Cancel()
                            currentMobTween = nil
                        end
                        if mobLockConnection then
                            mobLockConnection:Disconnect()
                            mobLockConnection = nil
                        end
                    end
                end

                -- TWEEN MODE: Handle locked state - stay locked on mob and follow it
                if farmingMode == 'Tween' and isLockedOnMob and lastPositionedMob then
                    if lastPositionedMob.Parent then
                        local lockedMobHum = lastPositionedMob:FindFirstChildOfClass("Humanoid")
                        if lockedMobHum and lockedMobHum.Health > 0 then
                            -- Mob still alive, stay locked and follow (use captured offsets)
                            local lockedPivot = lastPositionedMob:GetPivot()
                            local lockedMobPos = lockedPivot.Position
                            local lockedTargetPos = lockedMobPos + (lockedPivot.LookVector * lockedMobDistanceOffset) + Vector3.new(0, lockedMobHeightOffset, 0)
                            
                            -- Don't call allowMovement here - small adjustments are within threshold
                            humanoidRootPart.CFrame = CFrame.new(lockedTargetPos, lockedMobPos)
                            
                            -- Clear velocities
                            humanoidRootPart.Velocity = zeroVec
                            humanoidRootPart.RotVelocity = zeroVec
                            humanoidRootPart.AssemblyLinearVelocity = zeroVec
                            humanoidRootPart.AssemblyAngularVelocity = zeroVec
                            
                            -- Attack while locked
                            if not (running and findClosestAttackingNPC()) then
                                pcall(function()
                                    local args = {"Weapon"}
                                    ToolActivatedRemote:InvokeServer(unpack(args))
                                end)
                            end
                            return -- Don't process anything else while locked
                        end
                    end
                    
                    -- Locked mob is dead or gone, unlock
                    isLockedOnMob = false
                    lastPositionedMob = nil
                    if mobLockConnection then
                        mobLockConnection:Disconnect()
                        mobLockConnection = nil
                    end
                    if currentMobTween then
                        currentMobTween:Cancel()
                        currentMobTween = nil
                        isTweeningToMob = false
                    end
                end

                -- TELEPORT MODE: Handle locked state - stay locked on mob and follow it
                if farmingMode == 'Teleport' and isLockedOnMob and lastPositionedMob then
                    if lastPositionedMob.Parent then
                        local lockedMobHum = lastPositionedMob:FindFirstChildOfClass("Humanoid")
                        if lockedMobHum and lockedMobHum.Health > 0 then
                            -- Mob still alive, stay locked and follow (use captured offsets)
                            local lockedPivot = lastPositionedMob:GetPivot()
                            local lockedMobPos = lockedPivot.Position
                            local lockedTargetPos = lockedMobPos + (lockedPivot.LookVector * lockedMobDistanceOffset) + Vector3.new(0, lockedMobHeightOffset, 0)
                            
                            -- Don't call allowMovement here - small adjustments are within threshold
                            humanoidRootPart.CFrame = CFrame.new(lockedTargetPos, lockedMobPos)
                            
                            -- Clear velocities
                            humanoidRootPart.Velocity = zeroVec
                            humanoidRootPart.RotVelocity = zeroVec
                            humanoidRootPart.AssemblyLinearVelocity = zeroVec
                            humanoidRootPart.AssemblyAngularVelocity = zeroVec
                            
                            -- Attack while locked
                            if not (running and findClosestAttackingNPC()) then
                                pcall(function()
                                    local args = {"Weapon"}
                                    ToolActivatedRemote:InvokeServer(unpack(args))
                                end)
                            end
                            return -- Don't process anything else while locked
                        end
                    end
                    
                    -- Locked mob is dead or gone, unlock and teleport up
                    isLockedOnMob = false
                    lastPositionedMob = nil
                    if currentMobTween then
                        currentMobTween:Cancel()
                        currentMobTween = nil
                        isTweeningToMob = false
                    end
                    
                    teleportUp(humanoidRootPart)
                end

                local searchMode = nil
                local closestMob = findClosestMobInZone(priorityMobs1, searchMode)
                if not closestMob then
                    closestMob = findClosestMobInZone(priorityMobs2, searchMode)
                end
                if not closestMob then
                    closestMob = findClosestMobInZone(priorityMobs3, searchMode)
                end
                if not closestMob then
                    closestMob = findClosestMobInZone(otherMobs, searchMode)
                end

                if closestMob then
                    local mobHumanoid = closestMob:FindFirstChildOfClass("Humanoid")
                    if not mobHumanoid or mobHumanoid.Health <= 0 then
                        -- Mob is dead, clear tracking
                        lastPositionedMob = nil
                        isLockedOnMob = false
                        
                        -- Cancel any active tweens
                        if currentMobTween then
                            currentMobTween:Cancel()
                            currentMobTween = nil
                            isTweeningToMob = false
                        end
                        
                        -- In Teleport mode, go back up before finding next mob
                        if farmingMode == 'Teleport' then
                            teleportUp(humanoidRootPart)
                        end
                        -- Re-find mob after clearing
                        closestMob = findClosestMobInZone(priorityMobs1, searchMode)
                        if not closestMob then
                            closestMob = findClosestMobInZone(priorityMobs2, searchMode)
                        end
                        if not closestMob then
                            closestMob = findClosestMobInZone(priorityMobs3, searchMode)
                        end
                        if not closestMob then
                            closestMob = findClosestMobInZone(otherMobs, searchMode)
                        end
                        -- If still no mob, continue to the else clause
                        if not closestMob then
                            -- No mob found, teleport down in teleport mode if at high altitude
                            if farmingMode == 'Teleport' and humanoidRootPart.Position.Y > 50 then
                                pcall(function()
                                    local groundHeight = isForgeWorld2 and 0 or 31.53 -- Default ground level
                                    -- Try to find actual ground height
                                    local raycastParams = RaycastParams.new()
                                    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
                                    raycastParams.FilterDescendantsInstances = {character}
                                    
                                    local raycastResult = workspace:Raycast(humanoidRootPart.Position, Vector3.new(0, -200, 0), raycastParams)
                                    if raycastResult then
                                        groundHeight = raycastResult.Position.Y + 5 -- 5 studs above ground
                                    end
                                    
                                    humanoidRootPart.CFrame = CFrame.new(humanoidRootPart.Position.X, groundHeight, humanoidRootPart.Position.Z)
                                end)
                            end
                            return
                        end
                    end

                    -- Check if mob teleported away while locked on
                    if isLockedOnMob then
                        local mobPivot = closestMob:GetPivot()
                        local horizontalDist = (Vector2.new(mobPivot.Position.X, mobPivot.Position.Z) - Vector2.new(humanoidRootPart.Position.X, humanoidRootPart.Position.Z)).Magnitude
                        
                        if horizontalDist > 15 then
                            -- Mob teleported away, unlock
                            lastPositionedMob = nil
                            isLockedOnMob = false
                            
                            -- Cancel any active tweens
                            if currentMobTween then
                                currentMobTween:Cancel()
                                currentMobTween = nil
                            end
                            
                            if farmingMode == 'Teleport' then
                                teleportUp(humanoidRootPart)
                            end
                            return
                        end
                    end

                    local targetPosition = nil

                    -- Only move to mob if not already locked on one
                    if closestMob ~= lastPositionedMob and not isLockedOnMob and not isTweeningToMob then
                        if currentMobTween then
                            currentMobTween:Cancel()
                            currentMobTween = nil
                            isTweeningToMob = false
                        end

                        local mobPivot = closestMob:GetPivot()
                        local mobPosition = mobPivot.Position
                        local mobLookVector = mobPivot.LookVector

                        targetPosition = mobPosition + (mobLookVector * distanceOffset) + Vector3.new(0, heightOffset, 0)

                        -- In teleport mode, teleport up before moving to new mob
                        local currentHeight = humanoidRootPart.Position.Y
                        if farmingMode == 'Teleport' then
                            currentHeight = teleportUp(humanoidRootPart)
                            
                            -- Clear velocities immediately to prevent falling
                            humanoidRootPart.Velocity = zeroVec
                            humanoidRootPart.RotVelocity = zeroVec
                            humanoidRootPart.AssemblyLinearVelocity = zeroVec
                            humanoidRootPart.AssemblyAngularVelocity = zeroVec
                        end

                        local distance = (targetPosition - humanoidRootPart.Position).Magnitude

                        if farmingMode == 'Tween' then
                            if distance > 20 then
                                local tweenTime = math.max(distance / movementSpeed, 0.1)
                                
                                -- Allow movement for entire tween duration + buffer
                                allowMovement(tweenTime + 1)
                                
                                currentMobTween = TweenService:Create(humanoidRootPart, TweenInfo.new(tweenTime, Enum.EasingStyle.Linear), {CFrame = CFrame.new(targetPosition, mobPosition)})
                                currentMobTween:Play()
                                isTweeningToMob = true
                                
                                -- When tween completes, set lock state
                                currentMobTween.Completed:Connect(function(playbackState)
                                    isTweeningToMob = false
                                    if playbackState ~= Enum.PlaybackState.Completed then return end
                                    if farmingMode ~= 'Tween' then return end
                                    if not autoKillEnabled then return end
                                    
                                    lastPositionedMob = closestMob
                                    isLockedOnMob = true
                                    -- Capture offsets at lock time
                                    lockedMobDistanceOffset = distanceOffset
                                    lockedMobHeightOffset = heightOffset
                                end)
                            else
                                -- Close enough, teleport and lock on immediately
                                allowMovement(0.3) -- whitelist movement with buffer
                                humanoidRootPart.CFrame = CFrame.new(targetPosition, mobPosition)
                                humanoidRootPart.Velocity = zeroVec
                                humanoidRootPart.RotVelocity = zeroVec
                                humanoidRootPart.AssemblyLinearVelocity = zeroVec
                                humanoidRootPart.AssemblyAngularVelocity = zeroVec
                                lastPositionedMob = closestMob
                                isLockedOnMob = true
                                -- Capture offsets at lock time
                                lockedMobDistanceOffset = distanceOffset
                                lockedMobHeightOffset = heightOffset
                            end
                        elseif farmingMode == 'Teleport' then
                            -- Use the height we got from teleportUp (already at high altitude)
                            -- currentHeight is already set from the teleportUp call above
                            
                            -- Tween horizontally at current height (staying high)
                            local targetXZ = Vector3.new(mobPosition.X + (mobLookVector.X * distanceOffset), currentHeight, mobPosition.Z + (mobLookVector.Z * distanceOffset))
                            local mobXZ = Vector3.new(mobPosition.X, currentHeight, mobPosition.Z)
                            
                            local horizontalDist = (Vector2.new(mobPosition.X, mobPosition.Z) - Vector2.new(humanoidRootPart.Position.X, humanoidRootPart.Position.Z)).Magnitude
                            local tweenTime = math.max(horizontalDist / movementSpeed, 0.1)
                            
                            -- Allow movement for entire tween duration + buffer
                            allowMovement(tweenTime + 1)
                            
                            -- Clear velocities one more time right before tween starts
                            humanoidRootPart.Velocity = zeroVec
                            humanoidRootPart.RotVelocity = zeroVec
                            humanoidRootPart.AssemblyLinearVelocity = zeroVec
                            humanoidRootPart.AssemblyAngularVelocity = zeroVec
                            
                            currentMobTween = TweenService:Create(humanoidRootPart, TweenInfo.new(tweenTime, Enum.EasingStyle.Linear), {CFrame = CFrame.new(targetXZ, mobXZ)})
                            currentMobTween:Play()
                            isTweeningToMob = true
                            
                            -- When over mob, teleport down and lock on
                            currentMobTween.Completed:Connect(function(playbackState)
                                isTweeningToMob = false
                                if playbackState ~= Enum.PlaybackState.Completed then return end
                                if farmingMode ~= 'Teleport' then return end
                                if not autoKillEnabled then return end
                                
                                if closestMob and closestMob.Parent then
                                    local mobHumanoid = closestMob:FindFirstChildOfClass("Humanoid")
                                    if mobHumanoid and mobHumanoid.Health > 0 then
                                        local pl = Players.LocalPlayer
                                        if not pl or not pl.Character then return end
                                        local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
                                        if not hrp then return end
                                        
                                        -- Teleport down to the mob position (robust: raycast for ground if needed)
                                        local finalPivot = closestMob:GetPivot()
                                        local finalPosition = finalPivot.Position + (finalPivot.LookVector * distanceOffset) + Vector3.new(0, heightOffset, 0)

                                        -- Allow short bypass for anti-teleport protection
                                        allowMovement(0.5)

                                        -- Raycast down from above target to find safe Y near mob
                                        local rayOrigin = finalPosition + Vector3.new(0, 50, 0)
                                        local rayDir = Vector3.new(0, -200, 0)
                                        local rayParams = RaycastParams.new()
                                        rayParams.FilterType = Enum.RaycastFilterType.Blacklist
                                        rayParams.FilterDescendantsInstances = {character}
                                        local rr = workspace:Raycast(rayOrigin, rayDir, rayParams)
                                        local desiredY = finalPosition.Y
                                        if rr and rr.Position then
                                            desiredY = rr.Position.Y + 2 -- small offset above hit
                                        end

                                        local teleportPos = Vector3.new(finalPosition.X, desiredY, finalPosition.Z)
                                        hrp.CFrame = CFrame.new(teleportPos, finalPivot.Position)
                                        hrp.Velocity = zeroVec
                                        hrp.RotVelocity = zeroVec
                                        hrp.AssemblyLinearVelocity = zeroVec
                                        hrp.AssemblyAngularVelocity = zeroVec
                                        
                                        lastPositionedMob = closestMob
                                        isLockedOnMob = true
                                        -- Capture offsets at lock time
                                        lockedMobDistanceOffset = distanceOffset
                                        lockedMobHeightOffset = heightOffset
                                        
                                        -- Start lock-on loop to follow mob (uses captured offsets)
                                        task.spawn(function()
                                            while isLockedOnMob and closestMob and closestMob.Parent and autoKillEnabled and farmingMode == 'Teleport' do
                                                local pl = Players.LocalPlayer
                                                if not pl or not pl.Character then break end
                                                local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
                                                if not hrp then break end
                                                
                                                local mobHum = closestMob:FindFirstChildOfClass("Humanoid")
                                                if not mobHum or mobHum.Health <= 0 then
                                                    isLockedOnMob = false
                                                    lastPositionedMob = nil
                                                    break
                                                end
                                                
                                                local mobPiv = closestMob:GetPivot()
                                                local mobPos = mobPiv.Position
                                                local mobLook = mobPiv.LookVector
                                                
                                                local followPos = mobPos + (mobLook * lockedMobDistanceOffset) + Vector3.new(0, lockedMobHeightOffset, 0)
                                                local followDist = (followPos - hrp.Position).Magnitude
                                                
                                                -- Check if mob teleported away
                                                local horizontalDist = (Vector2.new(mobPos.X, mobPos.Z) - Vector2.new(hrp.Position.X, hrp.Position.Z)).Magnitude
                                                if horizontalDist > 15 then
                                                    isLockedOnMob = false
                                                    lastPositionedMob = nil
                                                    -- Teleport up
                                                    pcall(function()
                                                        local currentHeight = hrp.Position.Y
                                                        local maxHeight = 200
                                                        local teleportUpAmount = 160
                                                        
                                                        local desiredHeight = currentHeight + teleportUpAmount
                                                        if desiredHeight > maxHeight then
                                                            desiredHeight = maxHeight
                                                        end
                                                        
                                                        if desiredHeight > currentHeight then
                                                            hrp.CFrame = CFrame.new(hrp.Position.X, desiredHeight, hrp.Position.Z)
                                                        end
                                                    end)
                                                    break
                                                end
                                                
                                                task.wait(0.1)
                                            end
                                            -- Ensure lock-on is cleared when loop ends
                                            isLockedOnMob = false
                                            lastPositionedMob = nil
                                        end)
                                    end
                                end
                            end)
                        end

                        lastPositionedMob = closestMob
                    end

                    -- Attack
                    local desiredTarget = targetPosition or humanoidRootPart.Position
                    if closestMob and closestMob.Parent then
                        local mobPivotNow = closestMob:GetPivot()
                        if mobPivotNow then
                            desiredTarget = mobPivotNow.Position + (mobPivotNow.LookVector * distanceOffset) + Vector3.new(0, heightOffset, 0)
                        end
                    end
                    local horizontalDistance = (Vector3.new(desiredTarget.X, 0, desiredTarget.Z) - Vector3.new(humanoidRootPart.Position.X, 0, humanoidRootPart.Position.Z)).Magnitude
                    if horizontalDistance < 10 then
                        if not (running and findClosestAttackingNPC()) then
                            pcall(function()
                                local args = {"Weapon"}
                                ToolActivatedRemote:InvokeServer(unpack(args))
                            end)
                        end
                    end
                else
                    -- No mob found, teleport down in teleport mode if at high altitude
                    if farmingMode == 'Teleport' and humanoidRootPart.Position.Y > 50 then
                        pcall(function()
                            local groundHeight = isForgeWorld2 and 0 or 31.53 -- Default ground level
                            -- Try to find actual ground height
                            local raycastParams = RaycastParams.new()
                            raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
                            raycastParams.FilterDescendantsInstances = {character}
                            
                            local raycastResult = workspace:Raycast(humanoidRootPart.Position, Vector3.new(0, -200, 0), raycastParams)
                            if raycastResult then
                                groundHeight = raycastResult.Position.Y + 5 -- 5 studs above ground
                            end
                            
                            humanoidRootPart.CFrame = CFrame.new(humanoidRootPart.Position.X, groundHeight, humanoidRootPart.Position.Z)
                        end)
                    end
                end
            end)
        end)
    end

    -- UI SECTIONS
    AutoFarmTab:Section({ Title = 'Farming Configurations', Collapsible = true })

    AutoFarmTab:CreateSlider({
        Title = 'Farming Configurations',
        Description = 'Adjust farming parameters',
        Sliders = {
            {
                Title = 'Distance Offset',
                Range = {-10, 20},
                Increment = 1,
                StarterValue = 5,
                CallBack = function(value)
                    distanceOffset = value
                    
                    -- Update locked mob offsets if currently locked on a mob
                    if isLockedOnMob then
                        lockedMobDistanceOffset = value
                    end
                    
                    -- Update locked rock offsets if currently locked on a rock
                    if rockLockConnection then
                        lockedRockDistanceOffset = value
                    end
                end,
            },
            {
                Title = 'Height Offset',
                Range = {-10, 20},
                Increment = 1,
                StarterValue = 0,
                CallBack = function(value)
                    heightOffset = value
                    
                    -- Update locked mob offsets if currently locked on a mob
                    if isLockedOnMob then
                        lockedMobHeightOffset = value
                    end
                    
                    -- Update locked rock offsets if currently locked on a rock
                    if rockLockConnection then
                        lockedRockHeightOffset = value
                    end
                end,
            },
            {
                Title = 'Movement Speed',
                Range = {1, 300},
                Increment = 1,
                StarterValue = 50,
                CallBack = function(value)
                    movementSpeed = value
                    
                    -- Cancel active tweens when speed changes to allow farming to restart with new speed
                    if currentMobTween then
                        currentMobTween:Cancel()
                        currentMobTween = nil
                        isTweeningToMob = false
                        lastPositionedMob = nil
                        isLockedOnMob = false
                    end
                    
                    if currentMiningTween then
                        currentMiningTween:Cancel()
                        currentMiningTween = nil
                        isTweeningToRock = false
                        lastPositionedRock = nil
                    end
                    
                    -- Disconnect lock connections to allow re-targeting
                    if mobLockConnection then
                        mobLockConnection:Disconnect()
                        mobLockConnection = nil
                    end
                    
                    if rockLockConnection then
                        rockLockConnection:Disconnect()
                        rockLockConnection = nil
                    end
                end,
            }
        }
    })

    AutoFarmTab:Dropdown({
        Title = 'Farming Mode',
        Options = {'Tween', 'Teleport'},
        Default = 'Tween',
        CallBack = function(value)
            farmingMode = value
            
            if value == 'Teleport' then
                createSkyPlatform()
                enableNoclipCam()
            else
                removeSkyPlatform()
                enableNoclipCam()
            end
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Look At Mob',
        Value = false,
        CallBack = function(v)
            lookAtMobEnabled = v
            if not v then
                local camera = workspace.CurrentCamera
                camera.CameraType = Enum.CameraType.Custom
                camera.CameraSubject = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            end
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Look At Rock',
        Value = false,
        CallBack = function(v)
            lookAtRockEnabled = v
            if not v then
                local camera = workspace.CurrentCamera
                camera.CameraType = Enum.CameraType.Custom
                camera.CameraSubject = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            end
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Avoid Player',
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

    AutoFarmTab:Section({ Title = 'Auto Farm Features', Collapsible = true })

    -- Auto Parry Toggle
    AutoFarmTab:Toggle({
        Title = 'Auto Parry',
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

    -- Auto Dodge Toggle
    AutoFarmTab:Toggle({
        Title = 'Auto Dodge',
        Value = false,
        CallBack = function(Value)
            if Value then
                startAutoDodge()
            else
                stopAutoDodge()
            end
        end,
    })

    AutoFarmTab:TextInput({
        Title = 'Dodge Delay',
        PlaceHolder = 'Enter delay in seconds (default: 0.5)',
        ClearOnLost = false,
        CallBack = function(text)
            local num = tonumber(text)
            if num and num >= 0 then
                dodgeDelay = num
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
        Description = 'Automatically claims unclaimed ores and equipment from the codex',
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

    AutoFarmTab:Section({ Title = 'Mob Farming', Collapsible = true })

    AutoFarmTab:Paragraph({
        Title = 'Mob Priority Info',
        Content = 'Pick mobs for each priority level. The system targets Priority 1 mobs first, then Priority 2, then 3, and finally Other mobs if none from higher levels are around.'
    })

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
        Title = 'Auto Kill Mob',
        Value = false,
        CallBack = function(v)
            autoKillEnabled = v
            getgenv().autoKillEnabled = v
            if v then
                startAutoKill()
            else
                stopAutoKill()
                if lookAtMobEnabled then
                    local camera = workspace.CurrentCamera
                    camera.CameraType = Enum.CameraType.Custom
                    camera.CameraSubject = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                end
            end
        end,
    })

    -- Farm Zone Settings Section
    AutoFarmTab:Section({ Title = 'Farm Zone Settings', Collapsible = true })

    AutoFarmTab:Paragraph({
        Title = 'Farm Zone Info',
        Content = 'Set a center point and radius to create a farming zone. Only mobs or rocks inside this zone will be targeted.'
    })

    AutoFarmTab:TextInput({
        Title = 'Center X',
        PlaceHolder = 'Enter X coordinate',
        NumberOnly = true,
        ClearOnLost = false,
        CallBack = function(text)
            local num = tonumber(text)
            if num then
                centerX = num
                updateZoneVisualization()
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
                updateZoneVisualization()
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
                updateZoneVisualization()
            end
        end,
    })

    AutoFarmTab:Button({
        Title = 'Set Current Position as Center',
        CallBack = function()
            local player = Players.LocalPlayer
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
                        if gui:IsA("ScreenGui") and (gui.Name:find("syde") or gui:FindFirstChild("lib")) then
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
                if syde and syde.Notify then
                    syde:Notify({
                        Title = 'Center Set',
                        Content = string.format('Center set to: %.2f, %.2f, %.2f', centerX, centerY, centerZ),
                        Duration = 3
                    })
                end
                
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

    -- Mining Farm Section
    AutoFarmTab:Section({ Title = 'Mining Farm', Collapsible = true })

    AutoFarmTab:Paragraph({
        Title = 'Mining Info',
        Content = 'Select rocks to mine and enable Auto Mine. Use filters to skip rocks without your desired ores. Kill If In Danger will pause mining to kill nearby mobs.'
    })

    AutoFarmTab:Dropdown({
        Title = 'Select Rock',
        Options = isForgeWorld2 and world2Rocks or world1Rocks,
        PlaceHolder = 'Select rocks to mine...',
        Multi = true,
        CallBack = function(selected)
            selectedRocks = selected
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Mine Cave',
        Value = false,
        CallBack = function(v)
            pickaxeCaveEnabled = v
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Select Cave',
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
    })

    AutoFarmTab:Toggle({
        Title = 'Avoid Player Mining',
        Value = false,
        CallBack = function(v)
            avoidPlayerMiningEnabled = v
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Can Mine',
        Description = 'Only mine rocks your current pickaxe can break',
        Value = false,
        CallBack = function(v)
            canMineOnlyEnabled = v
        end,
    })

    AutoFarmTab:Paragraph({
        Title = 'Ore Filter Info',
        Content = 'Use these options to filter rocks by ore content. Select ores in Filter Ores dropdown, then enable one of the filters to skip rocks without your desired ores.'
    })

    AutoFarmTab:Toggle({
        Title = 'Ignore Rock If',
        Value = false,
        CallBack = function(v)
            ignoreRockIfEnabled = v
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Apply Filter to Rocks',
        Value = false,
        CallBack = function(v)
            applyFilterToRocks = v
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Target Ores (Keep)',
        Value = false,
        CallBack = function(v)
            targetOresKeep = v
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Filter Rocks',
        Options = isForgeWorld2 and world2Rocks or world1Rocks,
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

    AutoFarmTab:Toggle({
        Title = 'Auto Mine',
        Value = false,
        CallBack = function(v)
            autoMineEnabled = v
            getgenv().autoMineEnabled = v
            if v then
                startAutoMine()
            else
                stopAutoMine()
                if lookAtRockEnabled then
                    local camera = workspace.CurrentCamera
                    camera.CameraType = Enum.CameraType.Custom
                    camera.CameraSubject = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                end
            end
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Kill If In Danger',
        Description = 'Stops mining to kill nearby mobs, then resumes',
        Value = false,
        CallBack = function(v)
            killIfInDangerEnabled = v
            if not v then
                isKillingDangerMob = false
                dangerMobTarget = nil
            end
        end,
    })

    -- ======================================================
    -- FORGING SECTION
    -- ======================================================
    
    local Knit = require(ReplicatedStorage.Shared.Packages.Knit)
    
    -- Forge variables
    local autoForgeEnabled = false
    local forgeConnections = {}
    local autoStartForgeEnabled = false
    local forgeAutomationConnection = nil
    
    -- Global forge settings
    _G.selectedOres = _G.selectedOres or {"", "", "", ""}
    _G.oreAmounts = _G.oreAmounts or {"3", "0", "0", "0"}
    _G.selectedItemType = _G.selectedItemType or "Weapon"

    local function startAutoForge()
        if autoForgeEnabled then return end
        autoForgeEnabled = true

        for _, conn in pairs(forgeConnections) do
            if conn then conn:Disconnect() end
        end
        forgeConnections = {}

        task.spawn(function()
            local LocalPlayer = Players.LocalPlayer
            local PlayerGui = LocalPlayer and LocalPlayer:WaitForChild("PlayerGui")

            repeat task.wait() until LocalPlayer.Character

            local Controllers = ReplicatedStorage:WaitForChild("Controllers")
            local ForgeCtrl = require(Controllers:WaitForChild("ForgeController"))

            repeat task.wait(0.1) until ForgeCtrl and ForgeCtrl.Minigames

            local ForgeService = Knit.GetService("ForgeService")

            -- Hook MeltMinigame to skip and advance to Pour immediately
            if ForgeCtrl.Minigames.MeltMinigame then
                local origMelt = ForgeCtrl.Minigames.MeltMinigame.Start
                ForgeCtrl.Minigames.MeltMinigame.Start = function(s, d)
                    if not autoForgeEnabled then return origMelt(s, d) end
                    return d.StartTime
                end
            end

            -- Hook PourMinigame to skip and advance to Hammer immediately
            if ForgeCtrl.Minigames.PourMinigame then
                local origPour = ForgeCtrl.Minigames.PourMinigame.Start
                ForgeCtrl.Minigames.PourMinigame.Start = function(s, d)
                    if not autoForgeEnabled then return origPour(s, d) end
                    return d.StartTime
                end
            end

            -- Hook ChangeSequence to skip Melt/Pour and go directly to Hammer
            local origChangeSequence = ForgeCtrl.ChangeSequence
            local skipSequenceHooked = false
            if not skipSequenceHooked then
                skipSequenceHooked = true
                ForgeCtrl.ChangeSequence = function(self, sequenceName, data)
                    if not autoForgeEnabled then 
                        return origChangeSequence(self, sequenceName, data) 
                    end

                    self.Sequence = sequenceName

                    if sequenceName == "Melt" then
                        task.spawn(function()
                            pcall(function()
                                PlayerGui.Forge.OreSelect.Visible = false
                            end)

                            local _, serverData = ForgeService:ChangeSequence("Melt", {
                                Ores = self.Ores,
                                ItemType = self.ItemType,
                                FastForge = true
                            }):await()

                            if serverData then
                                if serverData.FastForge then
                                    origChangeSequence(self, "Hammer", nil)
                                else
                                    local meltTime = serverData.MinigameData.StartTime
                                    local _, pourData = ForgeService:ChangeSequence("Pour", {
                                        ClientTime = meltTime,
                                        InContact = true
                                    }):await()

                                    if pourData then
                                        local pourTime = pourData.MinigameData.StartTime
                                        origChangeSequence(self, "Hammer", { ClientTime = pourTime })
                                    end
                                end
                            end
                        end)
                        return true
                    elseif sequenceName == "Pour" then
                        return true
                    end

                    return origChangeSequence(self, sequenceName, data)
                end
            end

            -- Auto Hammer setup
            local trackedNotes, pendingNotes = {}, {}

            local HammerMinigameModule = Controllers:WaitForChild("ForgeController"):FindFirstChild("HammerMinigame")
            if HammerMinigameModule then
                local originalModule = require(HammerMinigameModule)
                local originalCreateNote = originalModule.CreateNote

                local forgeGui = PlayerGui:WaitForChild("Forge")
                local hammerMinigame = forgeGui:WaitForChild("HammerMinigame")

                local childAddedConnection = hammerMinigame.ChildAdded:Connect(function(child)
                    if not autoForgeEnabled then return end

                    task.defer(function()
                        local frame = child:FindFirstChild("Frame")
                        if not frame or not frame:FindFirstChild("Circle") or not frame:FindFirstChild("Border") then return end

                        local noteData = table.remove(pendingNotes, 1)
                        if not noteData or noteData.clicked then return end

                        noteData.frame = child
                        trackedNotes[child] = noteData

                        local delayTime = noteData.target - workspace:GetServerTimeNow()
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
                            noteData.clicked = true
                            pcall(function()
                                for _, conn in pairs(getconnections(child.MouseButton1Click)) do
                                    conn:Fire()
                                end
                            end)
                            trackedNotes[child] = nil
                        end
                    end)
                end)
                table.insert(forgeConnections, childAddedConnection)

                originalModule.CreateNote = function(self, arg2, arg3, arg4)
                    if not autoForgeEnabled then return originalCreateNote(self, arg2, arg3, arg4) end

                    local lifetime = arg2.Lifetime
                    local targetTime = workspace:GetServerTimeNow() + lifetime * 25 / 44
                    local timingIntervals = arg2.TimingIntervals or {}
                    local perfectInterval = nil

                    for _, interval in ipairs(timingIntervals) do
                        if interval.Interval and (not perfectInterval or interval.Interval < perfectInterval) then
                            perfectInterval = interval.Interval
                        end
                    end

                    table.insert(pendingNotes, {
                        target = targetTime,
                        intervals = timingIntervals,
                        perfectInterval = perfectInterval or 0.05,
                        lifetime = lifetime,
                        frame = nil,
                        clicked = false,
                    })

                    task.delay(lifetime + 1, function()
                        for i, note in ipairs(pendingNotes) do
                            if note.lifetime == lifetime then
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
                    for _, obj in pairs(workspace.Debris:GetChildren()) do
                        if obj:IsA("Model") and obj.Name == "Mold" and obj:GetAttribute("IsDestroyed") ~= true then
                            local clickDetector = obj:FindFirstChild("ClickDetector", true)
                            if clickDetector then fireclickdetector(clickDetector) end
                        end
                    end

                    for frame, _ in pairs(trackedNotes) do
                        if not frame.Parent then trackedNotes[frame] = nil end
                    end
                end)
            end)
            table.insert(forgeConnections, forgeConnection)

            -- Auto-accept EndScreen
            local EndScreen = PlayerGui:WaitForChild("Forge"):WaitForChild("EndScreen")
            local endScreenConnection = EndScreen:GetPropertyChangedSignal("Visible"):Connect(function()
                if not autoForgeEnabled or not EndScreen.Visible then return end
                task.wait(0.5)
                if EndScreen.Stats and EndScreen.Stats.Visible then
                    pcall(function()
                        local acceptButton = EndScreen.Stats.Frame.AcceptButton
                        if acceptButton and acceptButton.Visible then
                            for _, connection in pairs(getconnections(acceptButton.MouseButton1Up)) do
                                connection:Fire()
                            end
                            for _, connection in pairs(getconnections(acceptButton.MouseButton1Click)) do
                                connection:Fire()
                            end
                        end
                    end)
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

    local function performForgeAction()
        local oresTable = {}
        for i = 1, 4 do
            local oreName = _G.selectedOres[i]
            local amount = tonumber(_G.oreAmounts[i]) or 0
            if oreName and oreName ~= "" and amount > 0 then
                oresTable[oreName] = amount
            end
        end

        local totalOres = 0
        for _, amount in pairs(oresTable) do
            totalOres = totalOres + amount
        end

        if totalOres < 3 then return false end

        local forgeGui = Players.LocalPlayer.PlayerGui:FindFirstChild("Forge")
        if not forgeGui or not forgeGui.Enabled then
            pcall(function()
                local ProximityService = Knit.GetService("ProximityService")
                ProximityService:Forge(workspace.Proximity.Forge)
            end)
            task.wait(2)
        end

        local success, UIController = pcall(function()
            return Knit.GetController("UIController")
        end)
        if not success or not UIController then return false end

        local ForgeModule = UIController.Modules.Forge
        if not ForgeModule then return false end

        local inventory = getPlayerInventory()
        if not inventory then return false end

        for oreName, requiredAmount in pairs(oresTable) do
            local available = inventory[oreName] or 0
            if available < requiredAmount then
                oresTable[oreName] = nil
            end
        end

        totalOres = 0
        for _, amount in pairs(oresTable) do
            totalOres = totalOres + amount
        end
        if totalOres < 3 then return false end

        ForgeModule.addedOres = {}
        forgeGui = Players.LocalPlayer.PlayerGui:FindFirstChild("Forge")
        if forgeGui and forgeGui.OreSelect and forgeGui.OreSelect.Forge and forgeGui.OreSelect.Forge.Ores then
            for _, frame in pairs(forgeGui.OreSelect.Forge.Ores:GetChildren()) do
                if frame:IsA("GuiObject") then frame:Destroy() end
            end
        end

        local itemType = _G.selectedItemType or "Weapon"
        ForgeModule:SelectItemType(itemType)

        for oreName, amount in pairs(oresTable) do
            for i = 1, amount do
                ForgeModule:AddOre(oreName)
                task.wait(0.1)
            end
        end

        local actualTotal = 0
        for _, count in pairs(ForgeModule.addedOres) do
            actualTotal = actualTotal + count
        end
        if actualTotal < 3 then return false end

        task.wait(0.5)
        pcall(function()
            local forgeButton = Players.LocalPlayer.PlayerGui:WaitForChild("Forge").OreSelect.Forge
            for _, connection in pairs(getconnections(forgeButton.MouseButton1Click)) do
                connection:Fire()
            end
        end)

        return true
    end

    local function startForgeAutomation()
        if forgeAutomationConnection then
            pcall(function() task.cancel(forgeAutomationConnection) end)
        end

        forgeAutomationConnection = task.spawn(function()
            while autoStartForgeEnabled do
                local success, ForgeCtrl = pcall(function()
                    return require(ReplicatedStorage:WaitForChild("Controllers"):WaitForChild("ForgeController"))
                end)

                if not success or not ForgeCtrl or not ForgeCtrl.Station then
                    task.wait(1)
                elseif not Players.LocalPlayer.PlayerGui:FindFirstChild("Forge") or not Players.LocalPlayer.PlayerGui.Forge.Enabled then
                    pcall(function()
                        local ProximityService = Knit.GetService("ProximityService")
                        ProximityService:Forge(workspace.Proximity.Forge)
                    end)
                    task.wait(2)
                else
                    local forgeGui = Players.LocalPlayer.PlayerGui:FindFirstChild("Forge")
                    local forgeInProgress = forgeGui and forgeGui.Enabled and not forgeGui.EndScreen.Visible

                    if forgeInProgress then
                        local startTime = tick()
                        while (tick() - startTime) < 300 do
                            if forgeGui and forgeGui.EndScreen.Visible then break end
                            task.wait(0.5)
                        end
                        task.wait(2)
                    end

                    performForgeAction()
                    task.wait(1)
                end
            end
        end)
    end

    local function stopForgeAutomation()
        if forgeAutomationConnection then
            pcall(function() task.cancel(forgeAutomationConnection) end)
            forgeAutomationConnection = nil
        end
    end

    -- Forging UI Section
    AutoFarmTab:Section({ Title = 'Forging', Collapsible = true })

    AutoFarmTab:Toggle({
        Title = 'Auto Minigames',
        Description = 'Automatically completes forge minigames (pump, pour, hammer)',
        Value = false,
        CallBack = function(v)
            if v then startAutoForge() else stopAutoForge() end
        end,
    })

    AutoFarmTab:Button({
        Title = 'Open Forge',
        Description = 'Opens the forge interface',
        CallBack = function()
            pcall(function()
                local ProximityService = Knit.GetService("ProximityService")
                ProximityService:Forge(workspace.Proximity.Forge)
            end)
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Select Item Type',
        Options = {"Weapon", "Armor"},
        PlaceHolder = 'Select item type...',
        CallBack = function(selected)
            _G.selectedItemType = selected
        end,
    })

    for i = 1, 4 do
        AutoFarmTab:Row({
            {
                Type = "Dropdown",
                Title = 'Select Item ' .. i,
                Options = allOres,
                PlaceHolder = 'Select ore ' .. i .. '...',
                CallBack = function(selected)
                    _G.selectedOres[i] = selected or ""
                end,
            },
            {
                Type = "TextInput",
                Title = 'Amount ' .. i,
                PlaceHolder = 'Enter amount...',
                ClearOnLost = false,
                NumbersOnly = true,
                CallBack = function(value)
                    _G.oreAmounts[i] = value or "0"
                end,
            }
        })
    end

    AutoFarmTab:Button({
        Title = 'Start Quick Forge',
        Description = 'Forge once with selected ores',
        CallBack = function()
            local success = performForgeAction()
            if success and syde then
                syde:Notify({
                    Title = 'Forge Started',
                    Content = 'Forging ' .. (_G.selectedItemType or "Weapon") .. ' with selected ores',
                    Duration = 3
                })
            end
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Auto Start Forge',
        Description = 'Continuously forge with selected ores',
        Value = false,
        CallBack = function(v)
            autoStartForgeEnabled = v
            if v then
                performForgeAction()
                startForgeAutomation()
            else
                stopForgeAutomation()
            end
        end,
    })

end

return initAutoFarmTab
