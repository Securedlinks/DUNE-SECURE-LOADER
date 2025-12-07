local function initTeleportTab(Window)
    local TeleportTab = Window:InitTab({ Title = 'Teleport' })

    TeleportTab:Section({ Title = 'Teleport', Collapsible = false })

    -- NPC locations from Basic.lua
    local npcLocations = {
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

    local selectedNpc = "Forge"
    local moveToNpcConnection = nil
    local moveNoclipConnection = nil

    TeleportTab:Dropdown({
        Title = 'Select NPC',
        Options = {
            "Arcane Pickaxe",
            "AttackDamagePotion1",
            "Bard",
            "BardGuitar",
            "Bronze Pickaxe",
            "Tomo",
            "Enhancer",
            "FallenAngelCaveDoor",
            "Forge",
            "Gold Pickaxe",
            "Greedy Cey",
            "Health Potion 1",
            "Injured miner",
            "Iron Pickaxe",
            "Lucky Potion 1",
            "Marbles",
            "Maria",
            "Miner Fred",
            "Miner Potion 1",
            "SpeedPotion1",
            "Nord",
            "Platinum Pickaxe",
            "Runemaker",
            "Sensei Moro",
            "Simple Lantern",
            "Stonewakes Pickaxe",
            "Suspescous Fisher",
            "Unut The Brave",
            "Undead",
            "Wizard"
        },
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
            tween:Play()
            tween.Completed:Wait()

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