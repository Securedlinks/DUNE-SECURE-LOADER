local function initTeleportTab(Window)
    local TeleportTab = Window:InitTab({ Title = 'Teleport' })

    TeleportTab:Section({ Title = 'Teleport', Collapsible = false })

    -- NPC locations (world-specific)
    local world1Locations = {
        ["Arcane Pickaxe"] = CFrame.new(234.41, -14.00, -336.50),
        ["AttackDamagePotion1"] = CFrame.new(-145.43, 27.06, 110.88),
        ["Bard"] = CFrame.new(-130.75, 27.79, 109.65),
        ["BardGuitar"] = CFrame.new(-50.32, -24.89, -60.04),
        ["Bronze Pickaxe"] = CFrame.new(-80.23, 28.27, 83.95),
        ["Tomo"] = CFrame.new(-105.48, 49.67, -107.67),
        ["Enhancer"] = CFrame.new(-260.63, 19.85, 25.23),
        ["FallenAngelCaveDoor"] = CFrame.new(240.36, -13.76, -251.70),
        ["Forge"] = CFrame.new(-192.03, 29.47, 167.17),
        ["Gold Pickaxe"] = CFrame.new(-95.75, 28.71, 100.07),
        ["Greedy Cey"] = CFrame.new(-112.75, 37.52, -37.29),
        ["Health Potion 1"] = CFrame.new(-147.42, 27.48, 111.64),
        ["Injured miner"] = CFrame.new(81.56, -14.59, -364.29),
        ["Iron Pickaxe"] = CFrame.new(-82.60, 28.56, 85.53),
        ["Lucky Potion 1"] = CFrame.new(-162.46, 27.50, 120.60),
        ["Marbles"] = CFrame.new(-179.95, 28.66, 13.30),
        ["Maria"] = CFrame.new(-152.60, 27.99, 119.28),
        ["Miner Fred"] = CFrame.new(-89.50, 28.32, 92.21),
        ["Miner Potion 1"] = CFrame.new(-159.94, 27.73, 118.73),
        ["SpeedPotion1"] = CFrame.new(-149.44, 27.61, 112.44),
        ["Nord"] = CFrame.new(39.48, -5.51, -104.70),
        ["Platinum Pickaxe"] = CFrame.new(-98.66, 28.71, 101.64),
        ["Runemaker"] = CFrame.new(-271.49, 20.32, 145.91),
        ["Sensei Moro"] = CFrame.new(-199.23, 29.47, 157.81),
        ["Simple Lantern"] = CFrame.new(-122.38, 30.91, 115.24),
        ["Stonewakes Pickaxe"] = CFrame.new(-34.68, -1.08, -267.71),
        ["Suspescous Fisher"] = CFrame.new(-297.44, 23.83, -91.97),
        ["Unut The Brave"] = CFrame.new(11.54, -5.90, -118.75),
        ["Undead"] = CFrame.new(-45.65, -26.67, -59.68),
        ["Wizard"] = CFrame.new(-23.56, 80.88, -357.69)
    }

    local world2Locations = {
        ["Lightite Pickaxe"] = CFrame.new(-136.875000, 21.358580, -107.158241, 0.534974575, 0.298035592, -0.790554881, -0.000003964, 0.935714781, 0.352757514, 0.844868183, -0.188713178, 0.500584781),
        ["Farmer"] = CFrame.new(-119.129547, 21.918787, -35.599781, 0.942097962, -0.141612574, 0.303970069, -0.020600654, 0.880304813, 0.473961145, -0.334705174, -0.452779889, 0.826415956),
        ["Rhateus"] = CFrame.new(281.510681, 133.687927, -169.572968, 0.026509777, -0.008562505, -0.999611914, 0.227023423, 0.973886549, -0.002321422, 0.973528445, -0.226873770, 0.027761420),
        ["Sensei Moro 2"] = CFrame.new(10.424922, 24.722950, -54.688675, 0.857741892, -0.231939584, 0.458784133, -0.199342906, 0.672548354, 0.712699890, -0.473857820, -0.702767849, 0.530637503),
        ["Greedy Cey"] = CFrame.new(-136.367142, 21.568296, -23.531878, 0.516396642, 0.000000000, 0.856349528, 0.000000000, 1.000000000, 0.000000000, -0.856349528, 0.000000000, 0.516396642),
        ["Maria"] = CFrame.new(-95.036003, 21.042105, -35.386002, 0.970203042, 0.000000000, 0.242293328, 0.000000000, 1.000000000, 0.000000000, -0.242293328, 0.000000000, 0.970203042),
        ["Masked Stranger"] = CFrame.new(91.808907, 74.864845, -22.963760, 0.491376758, 0.000000000, 0.870947123, 0.000000000, 1.000000000, 0.000000000, -0.870947123, 0.000000000, 0.491376758),
        ["Runemaker"] = CFrame.new(-60.117001, 21.613651, -139.628998, 0.000122070, -0.000000000, -0.999999940, 0.000000000, 1.000000000, -0.000000000, 0.999999940, 0.000000000, 0.000122070),
        ["Marbles"] = CFrame.new(-113.237297, 21.711000, -97.239792, -0.829893470, 0.000000000, 0.557921886, 0.000000000, 1.000000000, 0.000000000, -0.557921886, 0.000000000, -0.829893470),
        ["TomoCat"] = CFrame.new(298.208191, 19.991787, -81.982964, 0.341349304, 0.000000000, 0.939936519, 0.000000000, 1.000000000, 0.000000000, -0.939936519, 0.000000000, 0.341349304),
        ["Mythril Pickaxe"] = CFrame.new(-145.915695, 23.298475, -115.664787, -0.984808564, -0.005857053, 0.173546806, 0.000010326, 0.999428988, 0.033788458, -0.173645601, 0.033276945, -0.984246135),
        ["Miner Fred"] = CFrame.new(-155.198090, 24.199156, -117.941208, -0.999991000, -0.004242676, 0.000021965, -0.004200399, 0.990729392, 0.135784730, -0.000597853, 0.135783404, -0.990738273),
        ["Amber"] = CFrame.new(371.600952, 89.022675, 111.935478, 0.980471551, 0.050187334, -0.190150186, -0.026161870, 0.991581440, 0.126814723, 0.194913894, -0.119363748, 0.973530173),
        ["SimpleLantern"] = CFrame.new(98.493904, 72.162079, -28.903725, 0.870790005, -0.000000000, -0.491655171, 0.000000000, 1.000000000, -0.000000000, 0.491655171, 0.000000000, 0.870790005),
        ["Henry"] = CFrame.new(2.410827, 74.955368, -40.565090, -0.152363896, -0.123550065, -0.980571628, -0.018960573, 0.992338359, -0.122086510, 0.988142610, -0.000009369, -0.153539181),
        ["Isaac"] = CFrame.new(16.998894, 74.691261, -22.126493, -0.000000119, 0.266921788, -0.963718474, 0.000000000, 0.963718295, 0.266921520, 1.000000358, 0.000000032, -0.000000115),
        ["Malik"] = CFrame.new(37.348888, 76.430237, -50.221481, -0.967981517, -0.047925010, -0.246405482, -0.123215117, 0.945929587, 0.300059021, 0.218701884, 0.320812643, -0.921547294),
        ["Barakkulf"] = CFrame.new(25.995556, 23.415543, -37.888779, 0.000000000, 0.000000000, 1.000000000, 0.000000000, 1.000000000, -0.000000000, -1.000000000, 0.000000000, 0.000000000),
        ["MinerPotion1"] = CFrame.new(-92.794113, 20.853243, -38.337692, -0.981522083, 0.000000000, -0.191349015, 0.000000000, 1.000000000, 0.000000000, 0.191349015, 0.000000000, -0.981522083),
        ["LuckPotion1"] = CFrame.new(-102.035057, 22.845598, -36.472149, -0.981520176, -0.016666049, -0.190631539, 0.000012994, 0.996194363, -0.087159649, 0.191358656, -0.085551426, -0.977784634),
        ["HealthPotion2"] = CFrame.new(-87.340965, 21.030483, -40.661869, -0.981522083, 0.000000000, -0.191349015, 0.000000000, 1.000000000, 0.000000000, 0.191349015, 0.000000000, -0.981522083),
        ["MovementSpeedPotion1"] = CFrame.new(-99.526817, 20.853243, -37.189945, -0.981522083, 0.000000000, -0.191349015, 0.000000000, 1.000000000, 0.000000000, 0.191349015, 0.000000000, -0.981522083),
        ["AttackDamagePotion1"] = CFrame.new(-89.552376, 22.742525, -38.984863, -0.981520176, -0.016666049, -0.190631539, 0.000012994, 0.996194363, -0.087159649, 0.191358656, -0.085551426, -0.977784634),
        ["Line"] = CFrame.new(-172.397491, 35.355030, 59.490021, -0.366088957, -0.372165322, 0.852919698, 0.011356568, 0.914691448, 0.403993428, -0.930510700, 0.157583818, -0.330631882),
        ["Monke"] = CFrame.new(-411.348480, 32.580101, -241.821167, 0.761111736, -0.118338771, 0.637734532, 0.225820124, 0.970048726, -0.089504480, -0.608041704, 0.212135956, 0.765038610),
        ["Aida"] = CFrame.new(104.837791, 47.302639, 157.962357, 0.617399931, -0.012438093, 0.786551118, 0.005416040, 0.999918520, 0.011560872, -0.786630869, -0.002877689, 0.617416978),
        ["Fisher"] = CFrame.new(-16.854040, 22.299934, -452.714233, -0.999593735, -0.024514403, -0.014534492, -0.026161864, 0.991581321, 0.126814827, 0.011303343, 0.127143562, -0.991819918),
        ["Gurak"] = CFrame.new(8.271783, 23.188103, -333.627197, 0.715444446, -0.297281474, 0.632268250, 0.005657041, 0.907395303, 0.420240164, -0.698646843, -0.297081709, 0.650872588),
        ["Azuk"] = CFrame.new(7.928182, 23.020586, -342.403076, -0.816692889, -0.299402684, 0.493326962, -0.047440164, 0.886817634, 0.459677994, -0.575119853, 0.352012277, -0.738461375),
        ["GoblinCaveKey"] = CFrame.new(79.780907, 19.490551, -335.766235, 0.024478555, 0.745915830, 0.665590286, -0.999488533, 0.004554749, 0.031654000, 0.020579576, -0.666024685, 0.745645761),
        ["GoblinCaveDoor"] = CFrame.new(84.420677, 21.924665, -296.475342, -0.984812796, -0.000011966, 0.173619613, 0.044342320, 0.966818333, 0.251587063, -0.167861640, 0.255464852, -0.952134490),
        ["Enhancer"] = CFrame.new(26.191999, 21.444828, -127.107002, 0.000000000, 0.000000000, 1.000000000, 0.000000000, 1.000000000, -0.000000000, -1.000000000, 0.000000000, 0.000000000),
        ["Uranium Pickaxe"] = CFrame.new(-141.734070, 22.135952, -115.041389, -0.984809518, -0.004822239, 0.173570752, 0.000007065, 0.999613166, 0.027811892, -0.173637718, 0.027390644, -0.984428644),
        ["Titanium Pickaxe"] = CFrame.new(-165.347321, 22.737602, -115.686859, -0.984812617, 0.000000000, -0.173621148, 0.000000000, 1.000000000, 0.000000000, 0.173621148, 0.000000000, -0.984812617),
        ["Cobalt Pickaxe"] = CFrame.new(-169.180054, 21.953672, -114.993561, -0.984812617, 0.000000000, -0.173621148, 0.000000000, 1.000000000, 0.000000000, 0.173621148, 0.000000000, -0.984812617),
        ["Magma Pickaxe"] = CFrame.new(376.790253, 86.887741, 113.165253, 0.981274247, -0.094298139, -0.167954639, -0.000041094, 0.871863961, -0.489748150, 0.192615941, 0.480584115, 0.855533719),
        ["Goblin King"] = CFrame.new(79.420197, 22.119871, -335.790039, -0.078282356, -0.210539997, 0.974445939, 0.009167843, 0.977252066, 0.211882800, -0.996889055, 0.025520267, -0.074571386),
        ["Demonic Pickaxe"] = CFrame.new(651.608032, 51.768269, 269.242737, -0.086823463, 0.421314329, -0.902749062, 0.007567704, 0.906423807, 0.422301471, 0.996194959, 0.029833928, -0.081887245),
        ["Captain Rowan"] = CFrame.new(14.854594, 75.144539, -70.250557, -0.388810992, 0.000000000, -0.921317935, 0.000000000, 1.000000000, 0.000000000, 0.921317935, 0.000000000, -0.388810992),
        ["Walter"] = CFrame.new(19.414103, 76.584984, -73.796173, -0.801034749, 0.121960461, -0.586062670, -0.104304686, 0.935613096, 0.337266564, 0.589461148, 0.331291378, -0.736737609),
        ["Wizard"] = CFrame.new(109.353836, 47.842842, 137.935226, 0.000000000, 0.000000000, 1.000000000, 0.000000000, 1.000000000, -0.000000000, -1.000000000, 0.000000000, 0.000000000),
        ["Skal"] = CFrame.new(719.584900, 47.664181, 105.475861, 0.422912091, -0.132072628, 0.896494329, 0.543805182, 0.828363359, -0.134499073, -0.724859357, 0.544399619, 0.422146559),
        ["DemoniteCaveDoor"] = CFrame.new(574.756531, 55.870861, 264.141510, -0.051280737, 0.249978587, -0.966892421, 0.279672593, 0.933022618, 0.226389065, 0.958724916, -0.258803904, -0.117758155)
    }

    local player = game:GetService("Players").LocalPlayer

    local lastCF, heartbeatConnection

    local movementResumeTime = 0

    local function startAntiTeleport()
        local character = player.Character or player.CharacterAdded:Wait()
        lastCF = character.HumanoidRootPart.CFrame
        heartbeatConnection = game:GetService("RunService").Heartbeat:Connect(function()
            if tick() < movementResumeTime then return end
            local currentCF = character.HumanoidRootPart.CFrame
            if (currentCF.Position - lastCF.Position).Magnitude > 10 then
                character.HumanoidRootPart.CFrame = lastCF
            else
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

    player.CharacterAdded:Connect(function(newCharacter)
        if heartbeatConnection then
            heartbeatConnection:Disconnect()
            heartbeatConnection = nil
        end
        newCharacter:WaitForChild("HumanoidRootPart")
        startAntiTeleport()
    end)

    local npcLocations
    local npcOptions
    if game.PlaceId == 129009554587176 then
        -- World 2: Forgotten Kingdom
        npcLocations = world2Locations
        npcOptions = {
            "Lightite Pickaxe", "Farmer", "Rhateus", "Sensei Moro 2", "Greedy Cey", "Maria", "Masked Stranger", "Runemaker", "Marbles", "TomoCat", "Mythril Pickaxe", "Miner Fred", "Amber", "SimpleLantern", "Henry", "Isaac", "Malik", "Barakkulf", "MinerPotion1", "LuckPotion1", "HealthPotion2", "MovementSpeedPotion1", "AttackDamagePotion1", "Line", "Monke", "Aida", "Fisher", "Gurak", "Azuk", "GoblinCaveKey", "GoblinCaveDoor", "Enhancer", "Uranium Pickaxe", "Titanium Pickaxe", "Cobalt Pickaxe", "Magma Pickaxe", "Goblin King", "Demonic Pickaxe", "Captain Rowan", "Walter", "Wizard", "Skal", "DemoniteCaveDoor"
        }
    else
        -- World 1: Stonewake's Cross
        npcLocations = world1Locations
        npcOptions = {
            "Arcane Pickaxe", "AttackDamagePotion1", "Bard", "BardGuitar", "Bronze Pickaxe", "Tomo", "Enhancer", "FallenAngelCaveDoor", "Forge", "Gold Pickaxe", "Greedy Cey", "Health Potion 1", "Injured miner", "Iron Pickaxe", "Lucky Potion 1", "Marbles", "Maria", "Miner Fred", "Miner Potion 1", "SpeedPotion1", "Nord", "Platinum Pickaxe", "Runemaker", "Sensei Moro", "Simple Lantern", "Stonewakes Pickaxe", "Suspescous Fisher", "Unut The Brave", "Undead", "Wizard"
        }
    end

    local selectedNpc = game.PlaceId == 129009554587176 and "Greedy Cey" or "Forge"
    local moveToNpcConnection = nil
    local moveNoclipConnection = nil

    TeleportTab:Dropdown({
        Title = 'Select NPC',
        Options = npcOptions,
        PlaceHolder = 'Select NPC...',
        CallBack = function(selected)
            selectedNpc = selected
        end,
    })

    TeleportTab:Button({
        Title = 'Move to NPC',
        CallBack = function()
            if not selectedNpc or not npcLocations[selectedNpc] then
                return
            end

            -- Stop any existing movement
            if moveToNpcConnection then
                moveToNpcConnection:Disconnect()
                moveToNpcConnection = nil
            end
            if moveNoclipConnection then
                moveNoclipConnection:Disconnect()
                moveNoclipConnection = nil
            end

            local targetCFrame = npcLocations[selectedNpc]

            -- Enable noclip during movement
            moveNoclipConnection = game:GetService("RunService").Stepped:Connect(function()
                pcall(function()
                    local player = game:GetService("Players").LocalPlayer
                    local character = player.Character
                    if not character then return end

                    local humanoid = character:FindFirstChild("Humanoid")
                    if humanoid then
                        humanoid.PlatformStand = false
                    end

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

            -- Use TweenService for smooth movement with speed limit
            local TweenService = game:GetService("TweenService")

            local player = game:GetService("Players").LocalPlayer
            local character = player.Character
            if not character then return end

            local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
            if not humanoidRootPart then return end
            
            local currentPosition = humanoidRootPart.Position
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

            local tween = TweenService:Create(humanoidRootPart, tweenInfo, {CFrame = targetCFrame})
            startAntiTeleport()
            tween:Play()
            tween.Completed:Wait()
            stopAntiTeleport()

            -- Stop noclip
            if moveNoclipConnection then
                moveNoclipConnection:Disconnect()
                moveNoclipConnection = nil
            end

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
    })
end

return initTeleportTab
