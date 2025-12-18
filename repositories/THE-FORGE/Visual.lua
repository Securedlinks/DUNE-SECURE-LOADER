local function initVisualTab(Window)
    local VisualTab = Window:InitTab({ Title = 'Visual' })

    -- ESP Section
    VisualTab:Section({ Title = 'ESP', Collapsible = true })
    
    -- Define Notifier for compatibility
    local Notifier = {new = function(data) 
        if Window and Window.Notify then
            Window:Notify({Title = data.Title, Content = data.Content, Duration = data.Duration})
        end
    end}
    
    -- Rock lists for different worlds
    local world1Rocks = {
        "Pebble",
        "Rock",
        "Boulder"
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
    
    -- All rocks in the game (world-specific)
    local allRocks
    local rockAreas
    local rocksFolderName = "Rocks"
    if game.PlaceId == 129009554587176 then
        -- World 2: Forgotten Kingdom
        allRocks = world2Rocks
        rockAreas = {"Island2CaveDanger1", "Island2CaveDanger2", "Island2CaveDanger3", "Island2CaveDanger4", "Island2CaveDangerClosed", "Island2CaveDeep", "Island2CaveLavaClosed", "Island2CaveMid", "Island2CaveStart", "Island2GoblinCave", "Island2VolcanicDepths"}
    else
        -- World 1: Stonewake's Cross
        allRocks = world1Rocks
        rockAreas = {"Island1CaveDeep", "Island1CaveMid", "Island1CaveStart", "Roof"}
    end
    
    local selectedRocksForEsp = {}
    local rockEspEnabled = false
    local rockEspConnections = {}
    local rockEspLabels = {}
    
    VisualTab:Dropdown({
        Title = "Select Rocks",
        Options = allRocks,
        Multi = true,
        CallBack = function(selected)
            selectedRocksForEsp = {}
            if type(selected) == "table" then
                for _, rock in ipairs(selected) do
                    selectedRocksForEsp[rock] = true
                end
            end
        end
    })
    
    local function createEspLabel(rock)
        -- Create BillboardGui for ESP
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "RockESP"
        billboard.Adornee = rock:FindFirstChild("PrimaryPart") or rock:FindFirstChildWhichIsA("BasePart")
        billboard.Size = UDim2.new(0, 100, 0, 50)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = rock
        
        local textLabel = Instance.new("TextLabel")
        textLabel.Size = UDim2.new(1, 0, 1, 0)
        textLabel.BackgroundTransparency = 1
        textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        textLabel.TextStrokeTransparency = 0.5
        textLabel.TextScaled = true
        textLabel.Font = Enum.Font.SourceSansBold
        textLabel.Parent = billboard
        
        return billboard, textLabel
    end
    
    local function startRockEsp()
        if rockEspConnections.update then
            rockEspConnections.update:Disconnect()
        end
        
        -- Clear existing ESP labels
        for _, label in pairs(rockEspLabels) do
            if label and label.Parent then
                label:Destroy()
            end
        end
        rockEspLabels = {}
        
        rockEspConnections.update = game:GetService("RunService").Heartbeat:Connect(function()
            if not rockEspEnabled then return end
            
            pcall(function()
                local player = game:GetService("Players").LocalPlayer
                local character = player.Character
                if not character then return end
                
                local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                if not humanoidRootPart then return end
                
                local rocksFolder = workspace:FindFirstChild(rocksFolderName)
                if not rocksFolder then return end
                
                -- Track which rocks are currently valid
                local currentRocks = {}
                
                -- Search through all rock area folders
                for _, areaName in pairs(rockAreas) do
                    local area = rocksFolder:FindFirstChild(areaName)
                    if area then
                        for _, spawnLocation in pairs(area:GetChildren()) do
                            if spawnLocation:IsA("BasePart") and spawnLocation.Name == "SpawnLocation" then
                                for _, rock in pairs(spawnLocation:GetChildren()) do
                                    if rock:IsA("Model") then
                                        local rockName = rock.Name
                                        local rockHealth = rock:GetAttribute("Health")
                                        
                                        -- Check if this rock is in selected list AND has health > 0
                                        for selectedName, isSelected in pairs(selectedRocksForEsp) do
                                            if isSelected and rockName == selectedName and rockHealth and rockHealth > 0 then
                                                currentRocks[rock] = true
                                                
                                                -- Create or update ESP label
                                                if not rockEspLabels[rock] or not rockEspLabels[rock].Parent then
                                                    local billboard, textLabel = createEspLabel(rock)
                                                    rockEspLabels[rock] = billboard
                                                end
                                                
                                                -- Update distance
                                                local rockPivot = rock:GetPivot()
                                                if rockPivot then
                                                    local distance = (rockPivot.Position - humanoidRootPart.Position).Magnitude
                                                    local textLabel = rockEspLabels[rock]:FindFirstChildWhichIsA("TextLabel")
                                                    if textLabel then
                                                        textLabel.Text = string.format("%s\n%.1f studs", rockName, distance)
                                                    end
                                                end
                                                
                                                break
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
                
                -- Remove ESP labels for rocks that no longer exist or don't have health
                for rock, label in pairs(rockEspLabels) do
                    if not currentRocks[rock] or not rock.Parent then
                        if label and label.Parent then
                            label:Destroy()
                        end
                        rockEspLabels[rock] = nil
                    end
                end
            end)
        end)
    end
    
    local function stopRockEsp()
        if rockEspConnections.update then
            rockEspConnections.update:Disconnect()
            rockEspConnections.update = nil
        end
        
        -- Remove all ESP labels
        for _, label in pairs(rockEspLabels) do
            if label and label.Parent then
                label:Destroy()
            end
        end
        rockEspLabels = {}
    end
    
    VisualTab:Toggle({
        Title = "Rock ESP",
        Value = false,
        CallBack = function(v)
            rockEspEnabled = v
            if v then
                startRockEsp()
            else
                stopRockEsp()
            end
        end
    })
    
    -- Player ESP
    local playerEspEnabled = false
    local playerEspConnections = {}
    local playerEspLabels = {}
    
    local function createPlayerEspLabel(player)
        local character = player.Character
        if not character then return nil, nil end
        
        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then return nil, nil end
        
        -- Create BillboardGui for ESP
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "PlayerESP"
        billboard.Adornee = humanoidRootPart
        billboard.Size = UDim2.new(0, 100, 0, 50)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = humanoidRootPart
        
        local textLabel = Instance.new("TextLabel")
        textLabel.Size = UDim2.new(1, 0, 1, 0)
        textLabel.BackgroundTransparency = 1
        textLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
        textLabel.TextStrokeTransparency = 0.5
        textLabel.TextScaled = true
        textLabel.Font = Enum.Font.SourceSansBold
        textLabel.Parent = billboard
        
        return billboard, textLabel
    end
    
    local function startPlayerEsp()
        if playerEspConnections.update then
            playerEspConnections.update:Disconnect()
        end
        
        -- Clear existing ESP labels
        for _, label in pairs(playerEspLabels) do
            if label and label.Parent then
                label:Destroy()
            end
        end
        playerEspLabels = {}
        
        playerEspConnections.update = game:GetService("RunService").Heartbeat:Connect(function()
            if not playerEspEnabled then return end
            
            pcall(function()
                local localPlayer = game:GetService("Players").LocalPlayer
                local localCharacter = localPlayer.Character
                if not localCharacter then return end
                
                local localHumanoidRootPart = localCharacter:FindFirstChild("HumanoidRootPart")
                if not localHumanoidRootPart then return end
                
                -- Track which players are currently valid
                local currentPlayers = {}
                
                for _, player in pairs(game:GetService("Players"):GetPlayers()) do
                    if player ~= localPlayer then
                        local character = player.Character
                        if character then
                            local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                            local humanoid = character:FindFirstChild("Humanoid")
                            
                            if humanoidRootPart and humanoid and humanoid.Health > 0 then
                                currentPlayers[player] = true
                                
                                -- Create or update ESP label
                                if not playerEspLabels[player] or not playerEspLabels[player].Parent then
                                    local billboard, textLabel = createPlayerEspLabel(player)
                                    if billboard then
                                        playerEspLabels[player] = billboard
                                    end
                                end
                                
                                -- Update distance
                                if playerEspLabels[player] and playerEspLabels[player].Parent then
                                    local distance = (humanoidRootPart.Position - localHumanoidRootPart.Position).Magnitude
                                    local textLabel = playerEspLabels[player]:FindFirstChildWhichIsA("TextLabel")
                                    if textLabel then
                                        textLabel.Text = string.format("%s\n%.1f studs", player.Name, distance)
                                    end
                                end
                            end
                        end
                    end
                end
                
                -- Remove ESP labels for players that left or died
                for player, label in pairs(playerEspLabels) do
                    if not currentPlayers[player] or not player.Parent then
                        if label and label.Parent then
                            label:Destroy()
                        end
                        playerEspLabels[player] = nil
                    end
                end
            end)
        end)
        
        -- Handle new players joining
        playerEspConnections.playerAdded = game:GetService("Players").PlayerAdded:Connect(function(player)
            if not playerEspEnabled then return end
            player.CharacterAdded:Connect(function()
                task.wait(0.5) -- Wait for character to load
            end)
        end)
        
        -- Handle players leaving
        playerEspConnections.playerRemoving = game:GetService("Players").PlayerRemoving:Connect(function(player)
            if playerEspLabels[player] then
                if playerEspLabels[player].Parent then
                    playerEspLabels[player]:Destroy()
                end
                playerEspLabels[player] = nil
            end
        end)
    end
    
    local function stopPlayerEsp()
        if playerEspConnections.update then
            playerEspConnections.update:Disconnect()
            playerEspConnections.update = nil
        end
        
        if playerEspConnections.playerAdded then
            playerEspConnections.playerAdded:Disconnect()
            playerEspConnections.playerAdded = nil
        end
        
        if playerEspConnections.playerRemoving then
            playerEspConnections.playerRemoving:Disconnect()
            playerEspConnections.playerRemoving = nil
        end
        
        -- Remove all ESP labels
        for _, label in pairs(playerEspLabels) do
            if label and label.Parent then
                label:Destroy()
            end
        end
        playerEspLabels = {}
    end
    
    VisualTab:Toggle({
        Title = "Player ESP",
        Value = false,
        CallBack = function(v)
            playerEspEnabled = v
            if v then
                startPlayerEsp()
            else
                stopPlayerEsp()
            end
        end
    })
    
    -- NPC ESP
    local npcEspEnabled = false
    local npcEspConnection = nil
    local npcEspLabels = {}
    
    local function createNpcEspLabel(npc)
        -- Create BillboardGui for ESP
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "NpcESP"
        billboard.Adornee = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChild("PrimaryPart") or npc:FindFirstChildWhichIsA("BasePart")
        billboard.Size = UDim2.new(0, 100, 0, 50)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = npc
        
        local textLabel = Instance.new("TextLabel")
        textLabel.Size = UDim2.new(1, 0, 1, 0)
        textLabel.BackgroundTransparency = 1
        textLabel.TextColor3 = Color3.fromRGB(255, 255, 0)
        textLabel.TextStrokeTransparency = 0.5
        textLabel.TextScaled = true
        textLabel.Font = Enum.Font.SourceSansBold
        textLabel.Parent = billboard
        
        return billboard, textLabel
    end
    
    local function startNpcEsp()
        if npcEspConnection then
            npcEspConnection:Disconnect()
        end
        
        -- Clear existing ESP labels
        for _, label in pairs(npcEspLabels) do
            if label and label.Parent then
                label:Destroy()
            end
        end
        npcEspLabels = {}
        
        npcEspConnection = game:GetService("RunService").Heartbeat:Connect(function()
            if not npcEspEnabled then return end
            
            pcall(function()
                local player = game:GetService("Players").LocalPlayer
                local character = player.Character
                if not character then return end
                
                local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                if not humanoidRootPart then return end
                
                local proximityFolder = workspace:FindFirstChild("Proximity")
                if not proximityFolder then return end
                
                -- Track which NPCs are currently valid
                local currentNpcs = {}
                
                for _, npc in pairs(proximityFolder:GetChildren()) do
                    if npc:IsA("Model") then
                        local npcPart = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChild("PrimaryPart") or npc:FindFirstChildWhichIsA("BasePart")
                        
                        if npcPart then
                            currentNpcs[npc] = true
                            
                            -- Create or update ESP label
                            if not npcEspLabels[npc] or not npcEspLabels[npc].Parent then
                                local billboard, textLabel = createNpcEspLabel(npc)
                                npcEspLabels[npc] = billboard
                            end
                            
                            -- Update distance
                            if npcEspLabels[npc] and npcEspLabels[npc].Parent then
                                local distance = (npcPart.Position - humanoidRootPart.Position).Magnitude
                                local textLabel = npcEspLabels[npc]:FindFirstChildWhichIsA("TextLabel")
                                if textLabel then
                                    textLabel.Text = string.format("%s\n%.1f studs", npc.Name, distance)
                                end
                            end
                        end
                    end
                end
                
                -- Remove ESP labels for NPCs that no longer exist
                for npc, label in pairs(npcEspLabels) do
                    if not currentNpcs[npc] or not npc.Parent then
                        if label and label.Parent then
                            label:Destroy()
                        end
                        npcEspLabels[npc] = nil
                    end
                end
            end)
        end)
    end
    
    local function stopNpcEsp()
        if npcEspConnection then
            npcEspConnection:Disconnect()
            npcEspConnection = nil
        end
        
        -- Remove all ESP labels
        for _, label in pairs(npcEspLabels) do
            if label and label.Parent then
                label:Destroy()
            end
        end
        npcEspLabels = {}
    end
    
    VisualTab:Toggle({
        Title = "NPC ESP",
        Value = false,
        CallBack = function(v)
            npcEspEnabled = v
            if v then
                startNpcEsp()
            else
                stopNpcEsp()
            end
        end
    })
    
    -- Living Mobs ESP
    local mobEspEnabled = false
    local mobEspConnection = nil
    local mobEspLabels = {}
    
    local function createMobEspLabel(mob)
        -- Create BillboardGui for ESP
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "MobESP"
        billboard.Adornee = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("PrimaryPart") or mob:FindFirstChildWhichIsA("BasePart")
        billboard.Size = UDim2.new(0, 100, 0, 50)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = mob
        
        local textLabel = Instance.new("TextLabel")
        textLabel.Size = UDim2.new(1, 0, 1, 0)
        textLabel.BackgroundTransparency = 1
        textLabel.TextColor3 = Color3.fromRGB(255, 0, 0)
        textLabel.TextStrokeTransparency = 0.5
        textLabel.TextScaled = true
        textLabel.Font = Enum.Font.SourceSansBold
        textLabel.Parent = billboard
        
        return billboard, textLabel
    end
    
    local function startMobEsp()
        if mobEspConnection then
            mobEspConnection:Disconnect()
        end
        
        -- Clear existing ESP labels
        for _, label in pairs(mobEspLabels) do
            if label and label.Parent then
                label:Destroy()
            end
        end
        mobEspLabels = {}
        
        mobEspConnection = game:GetService("RunService").Heartbeat:Connect(function()
            if not mobEspEnabled then return end
            
            pcall(function()
                local player = game:GetService("Players").LocalPlayer
                local character = player.Character
                if not character then return end
                
                local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                if not humanoidRootPart then return end
                
                local living = workspace:FindFirstChild("Living")
                if not living then return end
                
                -- Track which mobs are currently valid
                local currentMobs = {}
                
                for _, mobModel in pairs(living:GetChildren()) do
                    if mobModel:IsA("Model") and mobModel:GetAttribute("IsNpc") then
                        -- Check if mob is alive
                        local mobHumanoid = mobModel:FindFirstChildOfClass("Humanoid")
                        if mobHumanoid and mobHumanoid.Health > 0 then
                            local mobPart = mobModel:FindFirstChild("HumanoidRootPart") or mobModel:FindFirstChild("PrimaryPart") or mobModel:FindFirstChildWhichIsA("BasePart")
                            
                            if mobPart then
                                currentMobs[mobModel] = true
                                
                                -- Create or update ESP label
                                if not mobEspLabels[mobModel] or not mobEspLabels[mobModel].Parent then
                                    local billboard, textLabel = createMobEspLabel(mobModel)
                                    mobEspLabels[mobModel] = billboard
                                end
                                
                                -- Update distance and display mob name without numbers
                                if mobEspLabels[mobModel] and mobEspLabels[mobModel].Parent then
                                    local distance = (mobPart.Position - humanoidRootPart.Position).Magnitude
                                    local textLabel = mobEspLabels[mobModel]:FindFirstChildWhichIsA("TextLabel")
                                    if textLabel then
                                        -- Strip numbers from end of name (e.g., "Zombie12345" -> "Zombie")
                                        local baseName = mobModel.Name:match("^(.-)%d*$") or mobModel.Name
                                        textLabel.Text = string.format("%s\n%.1f studs", baseName, distance)
                                    end
                                end
                            end
                        end
                    end
                end
                
                -- Remove ESP labels for mobs that died or no longer exist
                for mob, label in pairs(mobEspLabels) do
                    if not currentMobs[mob] or not mob.Parent then
                        if label and label.Parent then
                            label:Destroy()
                        end
                        mobEspLabels[mob] = nil
                    end
                end
            end)
        end)
    end
    
    local function stopMobEsp()
        if mobEspConnection then
            mobEspConnection:Disconnect()
            mobEspConnection = nil
        end
        
        -- Remove all ESP labels
        for _, label in pairs(mobEspLabels) do
            if label and label.Parent then
                label:Destroy()
            end
        end
        mobEspLabels = {}
    end
    
    VisualTab:Toggle({
        Title = "Living Mobs ESP",
        Value = false,
        CallBack = function(v)
            mobEspEnabled = v
            if v then
                startMobEsp()
            else
                stopMobEsp()
            end
        end
    })

    -- FPS Section
    VisualTab:Section({ Title = 'FPS', Collapsible = true })

    local fpsBoostEnabled = false
    local fpsSettings = {
        Players = {
            ["Ignore Me"] = true,
            ["Ignore Others"] = true,
            ["Ignore Tools"] = true
        },
        Meshes = {
            NoMesh = false,
            NoTexture = false,
            Destroy = false
        },
        Images = {
            Invisible = true,
            Destroy = false
        },
        Explosions = {
            Smaller = true,
            Invisible = false,
            Destroy = false
        },
        Particles = {
            Invisible = true,
            Destroy = false
        },
        TextLabels = {
            LowerQuality = false,
            Invisible = false,
            Destroy = false
        },
        MeshParts = {
            LowerQuality = true,
            Invisible = false,
            NoTexture = false,
            NoMesh = false,
            Destroy = false
        },
        Other = {
            ["FPS Cap"] = true,
            ["No Camera Effects"] = true,
            ["No Clothes"] = true,
            ["Low Water Graphics"] = true,
            ["No Shadows"] = true,
            ["Low Rendering"] = true,
            ["Low Quality Parts"] = true,
            ["Low Quality Models"] = true,
            ["Reset Materials"] = true,
            ["Lower Quality MeshParts"] = true,
            ClearNilInstances = false
        }
    }

    local function applyFpsBoost()
        local Players, Lighting, StarterGui, MaterialService = game:GetService("Players"), game:GetService("Lighting"), game:GetService("StarterGui"), game:GetService("MaterialService")
        local ME, CanBeEnabled = Players.LocalPlayer, {"ParticleEmitter", "Trail", "Smoke", "Fire", "Sparkles"}
        
        local function PartOfCharacter(Inst)
            for i, v in pairs(Players:GetPlayers()) do
                if v ~= ME and v.Character and Inst:IsDescendantOf(v.Character) then
                    return true
                end
            end
            return false
        end
        
        local function DescendantOfIgnore(Inst)
            for i, v in pairs(_G.Ignore or {}) do
                if Inst:IsDescendantOf(v) then
                    return true
                end
            end
            return false
        end
        
        local function CheckIfBad(Inst)
            if not Inst:IsDescendantOf(Players) and (fpsSettings.Players["Ignore Others"] and not PartOfCharacter(Inst) 
            or not fpsSettings.Players["Ignore Others"]) and (fpsSettings.Players["Ignore Me"] and ME.Character and not Inst:IsDescendantOf(ME.Character) 
            or not fpsSettings.Players["Ignore Me"]) and (fpsSettings.Players["Ignore Tools"] and not Inst:IsA("BackpackItem") and not Inst:FindFirstAncestorWhichIsA("BackpackItem") 
            or not fpsSettings.Players["Ignore Tools"]) and ((_G.Ignore and not table.find(_G.Ignore, Inst) and not DescendantOfIgnore(Inst)) 
            or (not _G.Ignore or type(_G.Ignore) ~= "table" or #(_G.Ignore) <= 0)) then
                if Inst:IsA("DataModelMesh") then
                    if Inst:IsA("SpecialMesh") then
                        if fpsSettings.Meshes.NoMesh then
                            Inst.MeshId = ""
                        end
                        if fpsSettings.Meshes.NoTexture then
                            Inst.TextureId = ""
                        end
                    end
                    if fpsSettings.Meshes.Destroy then
                        Inst:Destroy()
                    end
                elseif Inst:IsA("FaceInstance") then
                    if fpsSettings.Images.Invisible then
                        Inst.Transparency = 1
                        Inst.Shiny = 1
                    end
                    if fpsSettings.Images.Destroy then
                        Inst:Destroy()
                    end
                elseif Inst:IsA("ShirtGraphic") then
                    if fpsSettings.Images.Invisible then
                        Inst.Graphic = ""
                    end
                    if fpsSettings.Images.Destroy then
                        Inst:Destroy()
                    end
                elseif table.find(CanBeEnabled, Inst.ClassName) then
                    if fpsSettings.Particles.Invisible then
                        Inst.Enabled = false
                    end
                    if fpsSettings.Particles.Destroy then
                        Inst:Destroy()
                    end
                elseif Inst:IsA("PostEffect") and fpsSettings.Other["No Camera Effects"] then
                    Inst.Enabled = false
                elseif Inst:IsA("Explosion") then
                    if fpsSettings.Explosions.Smaller then
                        Inst.BlastPressure = 1
                        Inst.BlastRadius = 1
                    end
                    if fpsSettings.Explosions.Invisible then
                        Inst.BlastPressure = 1
                        Inst.BlastRadius = 1
                        Inst.Visible = false
                    end
                    if fpsSettings.Explosions.Destroy then
                        Inst:Destroy()
                    end
                elseif Inst:IsA("Clothing") or Inst:IsA("SurfaceAppearance") or Inst:IsA("BaseWrap") then
                    if fpsSettings.Other["No Clothes"] then
                        Inst:Destroy()
                    end
                elseif Inst:IsA("BasePart") and not Inst:IsA("MeshPart") then
                    if fpsSettings.Other["Low Quality Parts"] then
                        Inst.Material = Enum.Material.Plastic
                        Inst.Reflectance = 0
                    end
                elseif Inst:IsA("TextLabel") and Inst:IsDescendantOf(workspace) then
                    if fpsSettings.TextLabels.LowerQuality then
                        Inst.Font = Enum.Font.SourceSans
                        Inst.TextScaled = false
                        Inst.RichText = false
                        Inst.TextSize = 14
                    end
                    if fpsSettings.TextLabels.Invisible then
                        Inst.Visible = false
                    end
                    if fpsSettings.TextLabels.Destroy then
                        Inst:Destroy()
                    end
                elseif Inst:IsA("Model") then
                    if fpsSettings.Other["Low Quality Models"] then
                        Inst.LevelOfDetail = 1
                    end
                elseif Inst:IsA("MeshPart") then
                    if fpsSettings.MeshParts.LowerQuality then
                        Inst.RenderFidelity = 2
                        Inst.Reflectance = 0
                        Inst.Material = Enum.Material.Plastic
                    end
                    if fpsSettings.MeshParts.Invisible then
                        Inst.Transparency = 1
                        Inst.RenderFidelity = 2
                        Inst.Reflectance = 0
                        Inst.Material = Enum.Material.Plastic
                    end
                    if fpsSettings.MeshParts.NoTexture then
                        Inst.TextureID = ""
                    end
                    if fpsSettings.MeshParts.NoMesh then
                        Inst.MeshId = ""
                    end
                    if fpsSettings.MeshParts.Destroy then
                        Inst:Destroy()
                    end
                end
            end
        end

        -- Apply FPS optimizations
        coroutine.wrap(pcall)(function()
            if fpsSettings.Other["Low Water Graphics"] then
                local terrain = workspace:FindFirstChildOfClass("Terrain")
                if not terrain then
                    repeat
                        task.wait()
                    until workspace:FindFirstChildOfClass("Terrain")
                    terrain = workspace:FindFirstChildOfClass("Terrain")
                end
                terrain.WaterWaveSize = 0
                terrain.WaterWaveSpeed = 0
                terrain.WaterReflectance = 0
                terrain.WaterTransparency = 0
                if sethiddenproperty then
                    sethiddenproperty(terrain, "Decoration", false)
                end
            end
        end)
        
        coroutine.wrap(pcall)(function()
            if fpsSettings.Other["No Shadows"] then
                Lighting.GlobalShadows = false
                Lighting.FogEnd = 9e9
                Lighting.ShadowSoftness = 0
                if sethiddenproperty then
                    sethiddenproperty(Lighting, "Technology", 2)
                end
            end
        end)
        
        coroutine.wrap(pcall)(function()
            if fpsSettings.Other["Low Rendering"] then
                settings().Rendering.QualityLevel = 1
                settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level04
            end
        end)
        
        coroutine.wrap(pcall)(function()
            if fpsSettings.Other["Reset Materials"] then
                for i, v in pairs(MaterialService:GetChildren()) do
                    v:Destroy()
                end
                MaterialService.Use2022Materials = false
            end
        end)
        
        coroutine.wrap(pcall)(function()
            if fpsSettings.Other["FPS Cap"] then
                if setfpscap then
                    setfpscap(1e6)
                end
            end
        end)
        
        coroutine.wrap(pcall)(function()
            if fpsSettings.Other.ClearNilInstances then
                if getnilinstances then
                    for _, v in pairs(getnilinstances()) do
                        pcall(v.Destroy, v)
                    end
                end
            end
        end)
        
        -- Apply to existing instances
        local Descendants = game:GetDescendants()
        for i, v in pairs(Descendants) do
            CheckIfBad(v)
        end
        
        -- Connect to new instances
        game.DescendantAdded:Connect(function(value)
            wait(1)
            CheckIfBad(value)
        end)
    end

    VisualTab:Toggle({
        Title = "Boost FPS",
        Description = "turning off wont do anything",
        Value = false,
        CallBack = function(v)
            fpsBoostEnabled = v
            if v then
                applyFpsBoost()
            end
        end
    })
end

return initVisualTab
