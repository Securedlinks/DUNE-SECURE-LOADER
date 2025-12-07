local function initAutoFarmTab(Window)
    -- Check place ID for game-specific modifications
    local placeId = game.PlaceId
    local isForgeWorld2 = (placeId == 129009554587176)

    local AutoFarmTab = Window:InitTab({ Title = 'Auto Farm' })

    AutoFarmTab:Section({ Title = 'Auto Farm Features', Collapsible = true })

    -- Auto Parry variables
    local RunService = game:GetService("RunService")
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local TweenService = game:GetService("TweenService")
    local Equipments = require(ReplicatedStorage.Shared.Data.Equipments)
    local Knit = require(ReplicatedStorage.Shared.Packages.Knit)
    local CharacterService = Knit.GetService("CharacterService")
    local parryDelay = 0.5  -- Default delay
    local blockDuration = 0.5

    -- Farming settings variables
    local movementSpeed = 16
    local distanceOffset = 5
    local heightOffset = 0
    local avoidPlayerEnabled = false
    local avoidPlayerRange = 10
    local avoidPlayerMiningEnabled = false
    local selectedMobs = {}
    local priorityRocks = {}
    local otherRocks = {}
    local pickaxeCaveEnabled = false
    local selectedCaveLocation = nil
    local currentMobTween = nil
    local currentMiningTween = nil

    local maxRange = 12
    local parryCooldown = 0
    local running = false
    local conn = nil
    local lastParryTime = 0
    local blockScheduled = 0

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

    -- Auto Parry functions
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
        
        -- Clear velocities
        hrp.Velocity = Vector3.new(0, 0, 0)
        hrp.RotVelocity = Vector3.new(0, 0, 0)
        hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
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

    -- Auto Equip Best Pickaxe functions
    local pickaxePriorities = {"Demonic Pickaxe", "Magma Pickaxe", "Arcane Pickaxe", "Lightite Pickaxe", "Mythril Pickaxe", "Uranium Pickaxe", "Titanium Pickaxe", "Cobalt Pickaxe", "Stonewake's Pickaxe", "Platinum Pickaxe", "Gold Pickaxe", "Iron Pickaxe", "Bronze Pickaxe", "Stone Pickaxe"}

    local function getPlayerInventory()
        local success, PlayerController = pcall(function()
            return require(game.ReplicatedStorage:WaitForChild("Controllers"):WaitForChild("PlayerController"))
        end)
        if not success or not PlayerController or not PlayerController.Replica or not PlayerController.Replica.Data then
            return nil
        end
        return PlayerController.Replica.Data.Inventory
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
            game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("CharacterService"):WaitForChild("RF"):WaitForChild("EquipItem"):InvokeServer(unpack(args))
        end)
    end

    -- Auto Kill variables
    local autoKillConnection = nil
    local noclipConnection = nil
    local autoEquipConnection = nil
    local equippedWeapon = nil

    local function startAutoKill()
        print("[AutoFarm][startAutoKill] Starting auto kill")
        if autoKillConnection then autoKillConnection:Disconnect() end
        if noclipConnection then noclipConnection:Disconnect() end
        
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
                            print("[AutoFarm][equipWeaponFromHotbar] Equipped weapon tool:", equippedTool.Name)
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
                if not living then
                    print("[AutoFarm][AutoKill] No workspace.Living found")
                    return
                end
                print("[AutoFarm][AutoKill] Living count:", #living:GetChildren())
                
                -- Find closest mob that matches selected names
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
                        local baseName = mobName:match("^(.-)%d*$") or mobName
                        
                        for _, selectedName in ipairs(selectedMobs) do
                            if baseName == selectedName then
                                local mobPivot = mobModel:GetPivot()
                                if mobPivot then
                                    local distance = (mobPivot.Position - humanoidRootPart.Position).Magnitude
                                    print("[AutoFarm][AutoKill] Candidate mob:", mobModel.Name, "baseName:", baseName, "distance:", distance)
                                    if distance < closestDistance then
                                        closestDistance = distance
                                        closestMob = mobModel
                                        print("[AutoFarm][AutoKill] New closest mob:", mobModel.Name, "dist:", distance)
                                    end
                                end
                                break
                            end
                        end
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
                    
                    print(string.format("[AutoFarm][AutoKill] Mob positions: mobPos=%.2f,%.2f,%.2f targetPos=%.2f,%.2f,%.2f currentPos=%.2f,%.2f,%.2f distance=%.2f closestDistance=%.2f", mobPosition.X, mobPosition.Y, mobPosition.Z, targetPosition.X, targetPosition.Y, targetPosition.Z, humanoidRootPart.Position.X, humanoidRootPart.Position.Y, humanoidRootPart.Position.Z, distance, closestDistance))
                    
                    if distance > 1 then
                        if closestDistance < 30 then
                            -- Teleport to target position if mob is close, respecting offsets
                            print("[AutoFarm][AutoKill] Teleporting to mob")
                            humanoidRootPart.CFrame = CFrame.new(targetPosition, mobPosition)
                            
                            -- Clear all velocities to prevent physics interference
                            humanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.RotVelocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                            
                            -- Attack immediately
                            pcall(function()
                                local args = {"Weapon"}
                                game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ToolService"):WaitForChild("RF"):WaitForChild("ToolActivated"):InvokeServer(unpack(args))
                            end)
                            
                            return
                        else
                            -- Tween to target position using farming movement speed
                            local tweenTime = math.max(distance / movementSpeed, 0.1) -- Use farming movement speed
                            local tweenInfo = TweenInfo.new(tweenTime, Enum.EasingStyle.Linear)
                            currentMobTween = TweenService:Create(humanoidRootPart, tweenInfo, {CFrame = CFrame.new(targetPosition, mobPosition)})
                            currentMobTween:Play()
                            print("[AutoFarm][AutoKill] Tween started for mob")
                        end
                    else
                        -- At target position, face mob
                        humanoidRootPart.CFrame = CFrame.new(targetPosition, mobPosition)
                        
                        -- Clear all velocities to prevent physics interference
                        humanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.RotVelocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                        
                        -- Attack when close
                        if not activeBlock then
                            pcall(function()
                                local args = {"Weapon"}
                                game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ToolService"):WaitForChild("RF"):WaitForChild("ToolActivated"):InvokeServer(unpack(args))
                            end)
                        end
                    end
                end
                
                -- Control camera to remove shake
                local camera = workspace.CurrentCamera
                if closestMob then
                    local mobPosition = closestMob:GetPivot().Position
                    camera.CFrame = CFrame.new(humanoidRootPart.Position + Vector3.new(0, 5, -10), mobPosition)
                else
                    camera.CFrame = CFrame.new(humanoidRootPart.Position + Vector3.new(0, 5, -10), humanoidRootPart.Position + humanoidRootPart.CFrame.LookVector * 10)
                end
            end)
        end)
    end
    
    local function stopAutoKill()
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

    -- Auto Claim Index variables
    local autoClaimIndexEnabled = false
    local autoClaimConnection = nil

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

    -- Text Input for Parry Delay
    AutoFarmTab:TextInput({
        Title = 'Parry Delay',
        PlaceHolder = 'Put "0.5" for default',
        NumberOnly = true,
        ClearOnLost = false,
        CallBack = function(delay)
            local delayNum = tonumber(delay)
            if delayNum and delayNum >= 0.1 and delayNum <= 1.0 then
                parryDelay = delayNum
            end
        end,
    })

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

    local autoSwingConnection = nil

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
                        task.wait(0.1) -- Adjust delay as needed
                    end
                end)
            else
                -- Stop auto swing
                if autoSwingConnection then
                    task.cancel(autoSwingConnection)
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

            table.insert(forgeConnections, forgeConnection)
        end)
    end

    local function stopAutoForge()
        autoForgeEnabled = false
        for _, conn in pairs(forgeConnections) do
            if conn then conn:Disconnect() end
        end
        forgeConnections = {}
    end

    -- Auto Forge Toggle
    AutoFarmTab:Toggle({
        Title = 'Auto Forge',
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

    -- Mob Farming Section
    AutoFarmTab:Section({ Title = 'Mob Farming', Collapsible = true })

    AutoFarmTab:Dropdown({
        Title = 'Target Mobs',
        Options = isForgeWorld2 and world2Mobs or world1Mobs,
        PlaceHolder = 'Select mobs to target...',
        Multi = true,
        CallBack = function(selected)
            selectedMobs = selected
        end,
    })

    AutoFarmTab:Toggle({
        Title = 'Auto Kill',
        Description = 'Automatically kill selected mobs',
        Value = false,
        CallBack = function(v)
            autoKillEnabled = v
            if v then
                startAutoKill()
            else
                stopAutoKill()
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

    local priorityRocks = {}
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
        Title = 'Priority Rock',
        Options = allRocks,
        PlaceHolder = 'Select priority rocks...',
        Multi = true,
        CallBack = function(selected)
            priorityRocks = selected
        end,
    })

    AutoFarmTab:Dropdown({
        Title = 'Select Other Rock',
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
        -- Debug: list areas being searched
        pcall(function()
            local ok, concat = pcall(function()
                return table.concat(rockAreas, ", ")
            end)
            print("[AutoFarm][findClosestRock] Searching areas:", ok and concat or "(unable to concat)")
        end)

        for _, areaName in pairs(rockAreas) do
            local area = rocksFolder:FindFirstChild(areaName)
            if area then
                print("[AutoFarm][findClosestRock] Checking area:", areaName)
                for _, spawnLocation in pairs(area:GetChildren()) do
                    if spawnLocation:IsA("BasePart") and spawnLocation.Name == "SpawnLocation" then
                        -- Check if this spawn location has rocks with health > 0
                        local hasValidRock = false
                        for _, child in pairs(spawnLocation:GetChildren()) do
                            if child:IsA("Model") then
                                local rockName = child.Name
                                local rockHealth = child:GetAttribute("Health")
                                print(string.format("[AutoFarm][findClosestRock]   Found rock model='%s' Health=%s", tostring(rockName), tostring(rockHealth)))
                                
                                -- Check if this rock matches our selection criteria
                                local rockMatches = false
                                
                                if pickaxeCaveEnabled and specificCave then
                                    -- In cave mode: if no rocks selected, mine all rocks with health; if rocks selected, mine only those
                                    if #selectedRocks == 0 then
                                        -- Mine all rocks with health > 0
                                        rockMatches = (rockHealth and rockHealth > 0)
                                    else
                                        -- Mine only selected rocks with health > 0
                                        for _, selectedName in ipairs(selectedRocks) do
                                            if rockName == selectedName and rockHealth and rockHealth > 0 then
                                                rockMatches = true
                                                break
                                            end
                                        end
                                    end
                                else
                                    -- Normal mode: mine only selected rocks with health > 0
                                    for _, selectedName in ipairs(selectedRocks) do
                                        if rockName == selectedName and rockHealth and rockHealth > 0 then
                                            rockMatches = true
                                            break
                                        end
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
                                        print("[AutoFarm][findClosestRock]   Skipping rock due to recent hit by", lastHitPlayer)
                                    end
                                end
                                
                                if rockMatches then
                                    hasValidRock = true
                                    print("[AutoFarm][findClosestRock]   Rock matches criteria and is valid: ", rockName)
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

    local function startAutoMine()
        print("[AutoFarm][startAutoMine] Starting auto mine")
        if autoMineConnection then autoMineConnection:Disconnect() end
        if miningNoclipConnection then miningNoclipConnection:Disconnect() end
        if miningEquipConnection then miningEquipConnection:Disconnect() end
        
        -- Equip pickaxe immediately when starting
        local function equipPickaxeFromInventory()
            pcall(function()
                local player = Players.LocalPlayer
                if not player or not player.Backpack or not player.Character then return end
                local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                if not humanoid then return end
                -- Find pickaxe tool in backpack
                for _, tool in pairs(player.Backpack:GetChildren()) do
                    if tool:IsA("Tool") and tool.Name:find("Pickaxe") then
                        humanoid:EquipTool(tool)
                        task.wait(0.1)
                        local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                        if equippedTool and equippedTool.Name:find("Pickaxe") then
                            equippedPickaxe = equippedTool
                            print("[AutoFarm][equipPickaxeFromInventory] Equipped pickaxe tool:", equippedTool.Name)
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
                        -- Find pickaxe tool in backpack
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
                            -- Try to re-equip the pickaxe from backpack
                            for _, tool in pairs(player.Backpack:GetChildren()) do
                                if tool:IsA("Tool") and tool.Name:find("Pickaxe") then
                                    humanoid:EquipTool(tool)
                                    task.wait(0.1)
                                    local equippedTool = player.Character:FindFirstChildWhichIsA("Tool")
                                    if equippedTool and equippedTool.Name:find("Pickaxe") then
                                        equippedPickaxe = equippedTool
                                        print("[AutoFarm][MiningEquipMonitor] Re-equipped pickaxe:", equippedTool.Name)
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
            
            pcall(function()
                local player = game:GetService("Players").LocalPlayer
                local character = player.Character
                if not character then return end
                
                local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                if not humanoidRootPart then return nil end
                
                -- Check if we need to avoid other players
                local threatPosition = shouldAvoidPlayers()
                if threatPosition then
                    moveAwayFromPlayer(threatPosition)
                    return -- Don't do normal farming while avoiding players
                end
                
                local actualRock = nil
                local rockPosition = nil
                
                -- First try priority rocks
                print("[AutoFarm][AutoMineLoop] Searching for priority rocks. priority count:", #priorityRocks, "other count:", #otherRocks, "pickaxeCaveEnabled:", tostring(pickaxeCaveEnabled))
                local targetRock = findClosestRock(priorityRocks, pickaxeCaveEnabled and selectedCaveLocation or nil)

                -- If no priority rocks, try other rocks
                if not targetRock then
                    print("[AutoFarm][AutoMineLoop] No priority rock found, searching other rocks")
                    targetRock = findClosestRock(otherRocks, pickaxeCaveEnabled and selectedCaveLocation or nil)
                else
                    print("[AutoFarm][AutoMineLoop] Found priority target rock at:", tostring(targetRock.Name), "pos:", tostring(targetRock.Position))
                end

                if targetRock then
                    print("[AutoFarm][AutoMineLoop] Selected targetRock:", targetRock.Name, "Children:", #targetRock:GetChildren())
                else
                    print("[AutoFarm][AutoMineLoop] No target rock found")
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
                        print("[AutoFarm][AutoMineLoop] No valid actualRock found inside spawnLocation, skipping")
                        return
                    else
                        print("[AutoFarm][AutoMineLoop] actualRock selected:", actualRock.Name)
                    end
                    
                    -- Check player mining avoidance if enabled
                    if avoidPlayerMiningEnabled then
                        local lastHitPlayer = actualRock:GetAttribute("LastHitPlayer")
                        local lastHitTime = actualRock:GetAttribute("LastHitTime") or 0
                        local currentTime = tick()
                        
                        -- Skip rock if another player mined it recently (within 10 seconds)
                        if lastHitPlayer and lastHitPlayer ~= game:GetService("Players").LocalPlayer.Name and (currentTime - lastHitTime) <= 10 then
                            return -- Skip this rock and find another one
                        end
                    end
                    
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
                    
                    print(string.format("[AutoFarm][AutoMineLoop] Positions: rockPos=%.2f,%.2f,%.2f targetPos=%.2f,%.2f,%.2f currentPos=%.2f,%.2f,%.2f distance=%.2f distanceToRock=%.2f isAtMiningDistance=%s", rockPosition.X, rockPosition.Y, rockPosition.Z, targetPosition.X, targetPosition.Y, targetPosition.Z, currentPosition.X, currentPosition.Y, currentPosition.Z, distance, distanceToRock, tostring(isAtMiningDistance)))
                    
                    if distance > 1 then
                            if distanceToRock < 30 then
                            -- Teleport to target position if rock is close, respecting offsets
                            print("[AutoFarm][AutoMineLoop] Teleporting to rock")
                            humanoidRootPart.CFrame = CFrame.new(targetPosition, rockPosition)
                            
                            -- Clear velocities
                            humanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.RotVelocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                            
                            -- Mine immediately
                            print("[AutoFarm][AutoMineLoop] Invoking ToolActivated for Pickaxe (teleport mining)")
                            pcall(function()
                                local args = {"Pickaxe"}
                                game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ToolService"):WaitForChild("RF"):WaitForChild("ToolActivated"):InvokeServer(unpack(args))
                            end)
                            
                            return
                        else
                            -- Tween to target position using farming movement speed
                            local tweenTime = math.max(distance / movementSpeed, 0.1) -- Use farming movement speed
                            print("[AutoFarm][AutoMineLoop] Tweening to targetPosition. distance:", distance, "tweenTime:", tweenTime, "movementSpeed:", movementSpeed)
                            local tweenInfo = TweenInfo.new(tweenTime, Enum.EasingStyle.Linear)
                            currentMiningTween = TweenService:Create(humanoidRootPart, tweenInfo, {CFrame = CFrame.new(targetPosition, rockPosition)})
                            currentMiningTween:Play()
                            print("[AutoFarm][AutoMineLoop] Tween started")
                        end
                    else
                        -- At target position, face rock
                        humanoidRootPart.CFrame = CFrame.new(currentPosition, rockPosition)
                        
                        -- Clear velocities
                        humanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.RotVelocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                        
                        -- Only mine if we're at the correct distance offset from the rock
                        if isAtMiningDistance then
                            print("[AutoFarm][AutoMineLoop] At mining distance, invoking ToolActivated Pickaxe")
                            pcall(function()
                                local args = {"Pickaxe"}
                                game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ToolService"):WaitForChild("RF"):WaitForChild("ToolActivated"):InvokeServer(unpack(args))
                            end)
                        else
                            print("[AutoFarm][AutoMineLoop] Not at mining distance (distanceToRock, offset):", distanceToRock, distanceOffset)
                        end
                    end
                end
                
                -- Control camera to remove shake
                local camera = workspace.CurrentCamera
                if actualRock then
                    camera.CFrame = CFrame.new(humanoidRootPart.Position + Vector3.new(0, 5, -10), rockPosition)
                else
                    camera.CFrame = CFrame.new(humanoidRootPart.Position + Vector3.new(0, 5, -10), humanoidRootPart.Position + humanoidRootPart.CFrame.LookVector * 10)
                end
            end)
        end)
    end

    local function stopAutoMine()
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
            if v then
                startAutoMine()
            else
                stopAutoMine()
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