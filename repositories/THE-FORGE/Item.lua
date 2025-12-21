local function initItemTab(Window)
    local ItemTab = Window:InitTab({ Title = 'Item' })

    -- Define Notifier for compatibility
    local Notifier = {new = function(data) 
        if Window and Window.Notify then
            Window:Notify({Title = data.Title, Content = data.Content, Duration = data.Duration})
        elseif getgenv().syde and getgenv().syde.Notify then
            getgenv().syde:Notify({Title = data.Title, Content = data.Content, Duration = data.Duration})
        end
    end}

    -- Add item-related features here
    -- Example: ItemTab:Toggle, ItemTab:Button, etc.

    -- ============================================
    -- SELL ITEMS Section in ITEM tab
    -- ============================================
    ItemTab:Section({ Title = 'Sell Items', Collapsible = true })

    local selectedOresToSell = {}
    local sellQuantity = 1
    local sellOresEnabled = false
    local sellOresConnection = nil    -- All ores in the game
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
    
    -- Group ores UI under a border group for visual separation
    local OresGroup = ItemTab:BorderGroup({ 
        Title = 'Ores',
        Color = Color3.fromRGB(0, 123, 255) -- Nice blue
    })

    OresGroup:Dropdown({
        Title = "Select Ores to Sell",
        Options = allOres,
        Multi = true,
        CallBack = function(selected)
            selectedOresToSell = {}
            if type(selected) == "table" then
                for _, ore in ipairs(selected) do
                    selectedOresToSell[ore] = true
                end
            end
        end
    })

    -- New: Sell by Rarity
    local selectedRarities = {}
    local rarityOresDropdown = nil

    -- Build rarity list from game data
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local success, raritiesData = pcall(function()
        return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Rarities"))
    end)

    local rarityNames = {}
    if success and raritiesData then
        for rarityName, _ in pairs(raritiesData) do
            table.insert(rarityNames, rarityName)
        end
        table.sort(rarityNames)
    else
        -- Fallback common rarities
        rarityNames = {"Common","Uncommon","Rare","Epic","Legendary","Mythic","Relic","Exotic","Divine","Unobtainable"}
    end

    -- Rarity selection dropdown (multi)
    local rarityDropdown = OresGroup:Dropdown({
        Title = "Select Rarities",
        Options = rarityNames,
        Multi = true,
        CallBack = function(selected)
            selectedRarities = {}
            if type(selected) == "table" then
                for _, rarity in ipairs(selected) do
                    selectedRarities[rarity] = true
                end
            end
            -- Refresh ore dropdown values when rarities change
            if rarityOresDropdown then
                -- Recompute allowed ores
                local allowed = {}
                local ok, reroll = pcall(function()
                    return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RerollModule"))
                end)
                for _, oreName in ipairs(allOres) do
                    if next(selectedRarities) == nil then
                        table.insert(allowed, oreName)
                    else
                        if ok and reroll then
                            local rtype = reroll:GetRarityType(oreName)
                            if rtype and selectedRarities[rtype] then
                                table.insert(allowed, oreName)
                            end
                        end
                    end
                end
                -- Update dropdown values
                -- rarityOresDropdown:SetOptions(allowed) -- Syde doesn't support SetOptions
            end
        end
    })

    -- Dropdown for ores filtered by selected rarities
    rarityOresDropdown = OresGroup:Dropdown({
        Title = "Select Ores By Rarity",
        Options = allOres,
        Multi = true,
        CallBack = function(selected)
            -- When user picks ores here, apply selection to the main selectedOresToSell table
            selectedOresToSell = {}
            if type(selected) == "table" then
                for _, ore in ipairs(selected) do
                    selectedOresToSell[ore] = true
                end
            end
        end
    })
    
    -- Add quantity input
    OresGroup:TextInput({
        Title = "Quantity",
        PlaceHolder = "1",
        NumberOnly = true,
        ClearOnLost = false,
        CallBack = function(value)
            local num = tonumber(value)
            if num and num >= 1 then
                sellQuantity = num
            else
                sellQuantity = 1
            end
        end
    })
    
    local hasInitializedSell = false
    local sellMoveConnection = nil
    local sellNoclipConnection = nil
    local originalSellPosition = nil
    local isSellingNow = false
    
    local function getPlayerReplica()
        local success, result = pcall(function()
            local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
            return PlayerController.Replica
        end)
        if success then return result end
        return nil
    end
    
    local function getOreCount(oreName)
        local replica = getPlayerReplica()
        if not replica or not replica.Data or not replica.Data.Inventory then return 0 end
        local qty = replica.Data.Inventory[oreName]
        if qty and type(qty) == "number" then
            return qty
        end
        return 0
    end
    
    local function noclipMoveTo(targetCFrame, onArrived)
        local player = game:GetService("Players").LocalPlayer
        local character = player.Character
        if not character then return end
        
        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then return end
        
        local targetPosition = targetCFrame.Position
        
        -- Clean up existing connections
        if sellMoveConnection then sellMoveConnection:Disconnect() end
        if sellNoclipConnection then sellNoclipConnection:Disconnect() end
        
        -- Enable noclip during movement
        sellNoclipConnection = game:GetService("RunService").Stepped:Connect(function()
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
        
        -- Start moving
        sellMoveConnection = game:GetService("RunService").Heartbeat:Connect(function()
            pcall(function()
                local char = player.Character
                if not char then return end
                
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                
                local currentPosition = hrp.Position
                local distance = (targetPosition - currentPosition).Magnitude
                local frameSpeed = 50 / 60
                
                if distance > 2 then
                    local direction = (targetPosition - currentPosition).Unit
                    local newPosition = currentPosition + (direction * frameSpeed)
                    hrp.CFrame = CFrame.new(newPosition, targetPosition)
                    hrp.Velocity = Vector3.new(0, 0, 0)
                    hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                else
                    -- Arrived
                    hrp.CFrame = targetCFrame
                    
                    -- Stop connections
                    if sellMoveConnection then
                        sellMoveConnection:Disconnect()
                        sellMoveConnection = nil
                    end
                    if sellNoclipConnection then
                        sellNoclipConnection:Disconnect()
                        sellNoclipConnection = nil
                    end
                    
                    -- Re-enable collision
                    for _, part in pairs(char:GetDescendants()) do
                        if part:IsA("BasePart") then
                            part.CanCollide = true
                        end
                    end
                    
                    -- Call callback
                    if onArrived then
                        onArrived()
                    end
                end
            end)
        end)
    end
    
    local function sellQuantityOfOres()
        local replica = getPlayerReplica()
        if not replica or not replica.Data or not replica.Data.Inventory then return end
        
        local basket = {}
        for oreName, isSelected in pairs(selectedOresToSell) do
            if isSelected then
                local count = getOreCount(oreName)
                if count >= sellQuantity then
                    basket[oreName] = sellQuantity
                end
            end
        end
        
        if next(basket) then
            pcall(function()
                local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
                local args = {
                    "SellConfirm",
                    {
                        Basket = basket
                    }
                }
                DialogueService:WaitForChild("RF"):WaitForChild("RunCommand"):InvokeServer(unpack(args))
            end)
            
            if Notifier then
                local totalOres = 0
                for _, qty in pairs(basket) do
                    totalOres = totalOres + qty
                end
                Notifier.new({ Title = "Ores Sold", Content = string.format("Sold %d ores", totalOres), Duration = 2 })
            end
        end
    end
    
    -- Add sell quantity button
    OresGroup:Button({
        Title = "Sell Quantity",
        CallBack = function()
            sellQuantityOfOres()
        end
    })
    
    local function clearDialogueState()
        -- Make sure player is not stuck in dialogue
        pcall(function()
            local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
            DialogueService:WaitForChild("RE"):WaitForChild("DialogueEvent"):FireServer("Closed")
        end)
        
        -- Reset camera
        pcall(function()
            workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
        end)
        
        -- Re-enable collision and movement
        pcall(function()
            local player = game:GetService("Players").LocalPlayer
            local character = player.Character
            if character then
                for _, part in pairs(character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = true
                    end
                end
                local humanoid = character:FindFirstChild("Humanoid")
                if humanoid then
                    humanoid.WalkSpeed = 16
                    humanoid.PlatformStand = false
                end
            end
        end)
    end
    
    local function startSellOres()
        sellOresConnection = task.spawn(function()
            while sellOresEnabled do
                pcall(function()
                    if isSellingNow then return end
                    
                    local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                    local replica = PlayerController.Replica
                    
                    if not replica or not replica.Data or not replica.Data.Inventory then return end
                    
                    -- Build basket of ores to sell
                    local basket = {}
                    
                    for oreName, isSelected in pairs(selectedOresToSell) do
                        if isSelected then
                            local quantity = replica.Data.Inventory[oreName]
                            if quantity and type(quantity) == "number" and quantity >= sellQuantity then
                                basket[oreName] = sellQuantity
                            end
                        end
                    end
                    
                    if next(basket) then
                        isSellingNow = true
                        
                        -- Sell the ores directly
                        pcall(function()
                            local greedyCey = workspace:FindFirstChild("Proximity"):FindFirstChild("Greedy Cey")
                            if not greedyCey then 
                                isSellingNow = false
                                return 
                            end
                            
                            local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
                            local args = {
                                "SellConfirm",
                                {
                                    Basket = basket
                                }
                            }
                            DialogueService:WaitForChild("RF"):WaitForChild("RunCommand"):InvokeServer(unpack(args))
                            
                            -- Clear dialogue state immediately
                            clearDialogueState()
                            
                            if Notifier then
                                local totalOres = 0
                                for _, qty in pairs(basket) do
                                    totalOres = totalOres + qty
                                end
                                Notifier.new({ Title = "Ores Sold", Content = string.format("Sold %d ores", totalOres), Duration = 2, Icon = "95448792622941" })
                            end
                        end)
                        
                        task.wait(0.2)
                        
                        -- Clear dialogue again
                        clearDialogueState()
                        
                        isSellingNow = false
                    end
                end)
                
                -- Wait before checking again
                task.wait(3)
            end
            -- Sell loop ended
        end)
    end
    
    local function stopSellOres()
        -- Stop movement connections
        if sellMoveConnection then
            sellMoveConnection:Disconnect()
            sellMoveConnection = nil
        end
        if sellNoclipConnection then
            sellNoclipConnection:Disconnect()
            sellNoclipConnection = nil
        end
        
        -- Clear dialogue state and restore movement
        clearDialogueState()
        
        isSellingNow = false
    end
    
    OresGroup:Toggle({
        Title = "Sell Ores",
        Value = false,
        CallBack = function(v)
            sellOresEnabled = v
            if v then
                startSellOres()
            else
                stopSellOres()
            end
        end
    })
    
    local autoSellEnabled = false
    local autoSellConnection = nil
    
    local function startAutoSell()
        if autoSellConnection then autoSellConnection:Disconnect() end
        
        autoSellConnection = game:GetService("RunService").Heartbeat:Connect(function()
            if not autoSellEnabled then return end
            
            pcall(function()
                local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                local replica = PlayerController.Replica
                
                if not replica or not replica.Data or not replica.Data.Inventory then return end
                
                -- Determine stash count and capacity using same rules as the game's Inventory module
                local function getStashCountAndCapacity(rep)
                    local count = 0
                    if rep and rep.Data and rep.Data.Inventory then
                        local inv = rep.Data.Inventory
                        -- Count ores using _G.ItemTypes (same as game)
                        for oreName, qty in pairs(inv) do
                            if type(oreName) == "string" and _G.ItemTypes[oreName] and _G.ItemTypes[oreName][1] == "Ore" then
                                count = count + (tonumber(qty) or 0)
                            end
                        end

                        -- Count misc items (runes, potions) similar to Inventory.CalculateTotal
                        if type(inv.Misc) == "table" then
                            for _, item in pairs(inv.Misc) do
                                local id = item.Id
                                if id and _G.ItemTypes[id] and _G.ItemTypes[id][1] == "Rune" then
                                    count = count + 1
                                end
                            end
                            for _, item in pairs(inv.Misc) do
                                local name = item.Name
                                if name and _G.ItemTypes[name] and _G.ItemTypes[name][1] == "Potion" then
                                    count = count + (item.Quantity or 1)
                                end
                            end
                        end
                    end

                    -- Capacity follows GetBagCapacity(): 100 + Level*2, doubled by DoubleStorage gamepass
                    local capacity = 100
                    if rep and rep.Data and rep.Data.Level then
                        capacity = capacity + (tonumber(rep.Data.Level) or 0) * 2
                    end
                    if rep and rep.Data and rep.Data.Gamepasses and rep.Data.Gamepasses.DoubleStorage then
                        capacity = capacity * 2
                    end

                    return count, capacity
                end

                local stashCount, stashCapacity = getStashCountAndCapacity(replica)

                if stashCount >= stashCapacity then
                    
                    -- Build basket of ALL ores in inventory (not just selected ones)
                    local basket = {}
                    local hasOresToSell = false
                    
                    -- Sell ALL ores that are in inventory and classified as "Ore"
                    for oreName, qty in pairs(replica.Data.Inventory) do
                        if type(oreName) == "string" and _G.ItemTypes[oreName] and _G.ItemTypes[oreName][1] == "Ore" then
                            if qty and type(qty) == "number" and qty > 0 then
                                basket[oreName] = qty
                                hasOresToSell = true
                            end
                        end
                    end
                    
                    if hasOresToSell then
                        
                        -- Sell the ores directly
                        local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
                        local args = {
                            "SellConfirm",
                            {
                                Basket = basket
                            }
                        }
                        local success, result = pcall(function()
                            return DialogueService:WaitForChild("RF"):WaitForChild("RunCommand"):InvokeServer(unpack(args))
                        end)
                        
                        if success then
                            if Notifier then
                                local totalOres = 0
                                for _, qty in pairs(basket) do
                                    totalOres = totalOres + qty
                                end
                                Notifier.new({ Title = "Auto Sold", Content = "Sold " .. totalOres .. " ores (stash full)", Duration = 2, Icon = "95448792622941" })
                            end
                        end
                    end
                end
            end)
        end)
    end
    
    local function stopAutoSell()
        if autoSellConnection then
            autoSellConnection:Disconnect()
            autoSellConnection = nil
        end
    end
    
    ItemTab:Toggle({
        Title = "Auto Sell (Stash Full)",
        Description = "⚠️ WARNING: Automatically sells ALL ores in your inventory when stash is full, regardless of dropdown selection. Use carefully!",
        Value = false,
        CallBack = function(v)
            autoSellEnabled = v
            if v then
                startAutoSell()
            else
                stopAutoSell()
            end
        end
    })

    -- Materials: Select and Sell
    local selectedMaterials = {}
    local materialSellEnabled = false
    local materialSellConnection = nil

    -- Build materials list from Shared.Data.Materials
    local materialsList = {}
    pcall(function()
        local mats = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Materials"))
        if mats and mats.Items then
            for _, m in ipairs(mats.Items) do
                if m and m.Name then
                    table.insert(materialsList, m.Name)
                end
            end
        end
    end)

    if #materialsList == 0 then
        -- Fallback - common material names
        materialsList = {"Tiny Essence","Small Essence","Medium Essence","Large Essence","Greater Essence","Superior Essence","Epic Essence","Legendary Essence","Mythical Essence"}
    end

    -- Materials border group
    local MaterialsGroup = ItemTab:BorderGroup({ 
        Title = 'Materials',
        Color = Color3.fromRGB(0, 123, 255) -- Nice blue
    })

    MaterialsGroup:Dropdown({
        Title = "Select Material",
        Options = materialsList,
        Multi = true,
        CallBack = function(selected)
            selectedMaterials = {}
            if type(selected) == "table" then
                for _, mat in ipairs(selected) do
                    selectedMaterials[mat] = true
                end
            end
        end
    })

    local function startMaterialSell()
        if materialSellConnection then materialSellConnection:Disconnect() end
        materialSellConnection = game:GetService("RunService").Heartbeat:Connect(function()
            if not materialSellEnabled then return end
            pcall(function()
                local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                local replica = PlayerController.Replica
                if not replica or not replica.Data or not replica.Data.Inventory then return end

                -- Scan Misc inventory for selected materials
                local basket = {}
                local hasMaterials = false
                if type(replica.Data.Inventory.Misc) == "table" then
                    for _, item in pairs(replica.Data.Inventory.Misc) do
                        local name = item.Name
                        local qty = item.Quantity or 1
                        if name and selectedMaterials[name] and qty and qty > 0 then
                            basket[name] = qty
                            hasMaterials = true
                        end
                    end
                end

                if hasMaterials then
                    local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
                    local args = {
                        "SellConfirm",
                        {
                            Basket = basket
                        }
                    }
                    DialogueService:WaitForChild("RF"):WaitForChild("RunCommand"):InvokeServer(unpack(args))
                    
                    if Notifier then
                        local total = 0
                        for _, q in pairs(basket) do total = total + q end
                        Notifier.new({ Title = "Materials Sold", Content = "Sold " .. total .. " materials", Duration = 2, Icon = "95448792622941" })
                    end
                end
            end)
            task.wait(2)
        end)
    end

    local function stopMaterialSell()
        if materialSellConnection then
            materialSellConnection:Disconnect()
            materialSellConnection = nil
        end
    end

    MaterialsGroup:Toggle({
        Title = "Sell Material",
        Value = false,
        CallBack = function(v)
            materialSellEnabled = v
            if v then
                startMaterialSell()
            else
                stopMaterialSell()
            end
        end
    })

    -- Runes: Select and Sell
    local selectedRunes = {}
    local runeSellEnabled = false
    local runeSellConnection = nil    -- Build rune list from Shared.Data.Runes
    local runesList = {}
    pcall(function()
        local runesModule = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Runes"))
        if runesModule and runesModule.Runes then
            for runeId, runeData in pairs(runesModule.Runes) do
                -- Use the rune module key as identifier; show friendly name if available
                local display = runeData and runeData.Name or runeId
                table.insert(runesList, display)
            end
            table.sort(runesList)
        end
    end)

    if #runesList == 0 then
        -- Fallback placeholder
        runesList = {"DevRune1"}
    end

    -- Runes border group
    local RunesGroup = ItemTab:BorderGroup({ 
        Title = 'Runes',
        Color = Color3.fromRGB(0, 123, 255) -- Nice blue
    })

    RunesGroup:Dropdown({
        Title = "Select Rune to Sell",
        Options = runesList,
        Multi = true,
        CallBack = function(selected)
            selectedRunes = {}
            if type(selected) == "table" then
                for _, rune in ipairs(selected) do
                    selectedRunes[rune] = true
                end
            end
        end
    })

    local function startRuneSell()
        if runeSellConnection then runeSellConnection:Disconnect() end
        runeSellConnection = game:GetService("RunService").Heartbeat:Connect(function()
            if not runeSellEnabled then return end
            pcall(function()
                local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                local replica = PlayerController.Replica
                if not replica or not replica.Data or not replica.Data.Inventory then return end

                -- Build basket using GUIDs for runes found in Inventory.Misc
                local basket = {}
                local hasRunes = false
                if type(replica.Data.Inventory.Misc) == "table" then
                    -- Map of displayName->id for runes (kept lightweight copy here to avoid dependency ordering)
                    local runeNameToIdLocal = {
                        ["Blast Chip"] = "Explosion_T1",
                        ["Miner Shard"] = "Pickaxe_T1",
                        ["Miner Shard 2"] = "TestPickaxe_T1",
                        ["Venom Crumb"] = "Poison_T1",
                        ["Drain Edge"] = "Lifesteal_T1",
                        ["Briar Notch"] = "Thorn_T1",
                        ["Rot Stitch"] = "ToxicVeins_T1",
                        ["Developer Sigil"] = "DevRune1",
                        ["Frost Speck"] = "Ice_T1",
                        ["Chill Dust"] = "Snow_T1",
                        ["Flame Spark"] = "Fire_T1",
                        ["Rage Mark"] = "Berserker_T1",
                        ["Ward Patch"] = "Shield_T1"
                    }

                    -- Normalize selectedRunes into a set of display names for robust matching
                    local selectedNames = {}
                    for k, v in pairs(selectedRunes) do
                        if type(k) == "number" and type(v) == "string" then
                            selectedNames[v] = true
                        elseif type(k) == "string" then
                            if v then selectedNames[k] = true end
                        end
                    end

                    -- For each selected display name, compute target id and scan misc for items with that Id
                    for selName, _ in pairs(selectedNames) do
                        local targetId = runeNameToIdLocal[selName] or selName
                        for _, item in pairs(replica.Data.Inventory.Misc) do
                            if item and item.GUID and item.Id and item.Id == targetId then
                                basket[item.GUID] = 1
                                hasRunes = true
                            end
                        end
                    end
                end

                if hasRunes then
                    local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
                    local args = {
                        "SellConfirm",
                        {
                            Basket = basket
                        }
                    }
                    DialogueService:WaitForChild("RF"):WaitForChild("RunCommand"):InvokeServer(unpack(args))
                    if Notifier then
                        local total = 0
                        for _, q in pairs(basket) do total = total + q end
                        Notifier.new({ Title = "Runes Sold", Content = "Sold " .. total .. " runes", Duration = 2, Icon = "95448792622941" })
                    end
                end
            end)
            task.wait(1)
        end)
    end

    local function stopRuneSell()
        if runeSellConnection then
            runeSellConnection:Disconnect()
            runeSellConnection = nil
        end
    end

    RunesGroup:Toggle({
        Title = "Sell Rune",
        Value = false,
        CallBack = function(v)
            runeSellEnabled = v
            if v then
                startRuneSell()
            else
                stopRuneSell()
            end
        end
    })

    -- Advanced Rune Sell Border Group
    local AdvancedRuneSellGroup = ItemTab:BorderGroup({ 
        Title = 'Advanced Rune Sell',
        Color = Color3.fromRGB(0, 123, 255) -- Nice blue
    })

    -- Variables for advanced rune sell
    local advancedRuneSellEnabled1 = false
    local advancedRuneSellEnabled2 = false
    local selectedTraits1 = {}
    local selectedTraits2 = {}
    local minValue1 = 0
    local minValue2 = 0

    -- Common rune traits (display name -> stat key mapping)
    local traitNameToStatKey = {
        ["Swift Mining"] = "MineSpeed",
        ["Luck"] = "LuckBoost",
        ["Mine Power"] = "MinePower",
        ["Extra Mine Drop"] = "ExtraMineDrop",
        ["Health"] = "HealthBoost",
        ["Attack Damage"] = "DamageBoost",
        ["Attack Speed"] = "AttackSpeedBoost",
        ["Movement Speed"] = "MoveSpeed",
        ["Stamina"] = "StaminaBoost",
        ["Life Steal"] = "LifeSteal",
        ["Dash IFrame"] = "DashIFrame",
        ["Dash Cooldown"] = "DashCooldown",
        ["Dash Distance"] = "DashDistance",
        ["Critical Chance"] = "CriticalChance",
        ["Critical Damage"] = "CriticalDamage",
        ["EXP Boost"] = "XPBoost",
        ["Explosion"] = "ExplosionDamage",
        ["Fire"] = "FireDamage",
        ["Ice"] = "IceDamage",
        ["Poison"] = "PoisonDamage",
        ["Snow"] = "SnowDamage",
        ["Shield"] = "ShieldChance",
        ["Thorn"] = "ThornDamage",
        ["Berserker"] = "BerserkerDamage",
        ["Bad Smell"] = "BadSmellDamage",
        ["Flat Regen"] = "FlatHealthRegen",
        ["Radioactive"] = "RadioactiveDamage",
        ["Toxic Veins"] = "ToxicVeinsDamage",
    }
    
    local runeTraits = {}
    for displayName, _ in pairs(traitNameToStatKey) do
        table.insert(runeTraits, displayName)
    end
    table.sort(runeTraits)

    -- Dropdown for traits 1
    AdvancedRuneSellGroup:Dropdown({
        Title = "Select Trait Pool 1",
        Options = runeTraits,
        Multi = true,
        CallBack = function(selected)
            selectedTraits1 = {}
            if type(selected) == "table" then
                for _, trait in ipairs(selected) do
                    selectedTraits1[trait] = true
                end
            end
        end
    })

    -- Slider for minimum 1
    AdvancedRuneSellGroup:CreateSlider({
        Title = "Minimum Value Pool 1",
        Description = "Set minimum stat value threshold for pool 1",
        Sliders = {
            {
                Title = "Minimum Value",
                Range = {0, 100},
                Increment = 1,
                StarterValue = 0,
                CallBack = function(value)
                    minValue1 = value
                end
            }
        }
    })

    -- Dropdown for traits 2
    AdvancedRuneSellGroup:Dropdown({
        Title = "Select Trait Pool 2",
        Options = runeTraits,
        Multi = true,
        CallBack = function(selected)
            selectedTraits2 = {}
            if type(selected) == "table" then
                for _, trait in ipairs(selected) do
                    selectedTraits2[trait] = true
                end
            end
        end
    })

    -- Slider for minimum 2
    AdvancedRuneSellGroup:CreateSlider({
        Title = "Minimum Value Pool 2",
        Description = "Set minimum stat value threshold for pool 2",
        Sliders = {
            {
                Title = "Minimum Value",
                Range = {0, 100},
                Increment = 1,
                StarterValue = 0,
                CallBack = function(value)
                    minValue2 = value
                end
            }
        }
    })

    -- Function to extract trait values from rune data
    local function getRuneTraitValues(runeData)
        local traitValues = {}
        if runeData and runeData.Traits and type(runeData.Traits) == "table" then
            for _, trait in pairs(runeData.Traits) do
                if type(trait) == "table" then
                    for key, value in pairs(trait) do
                        if key ~= "Id" and key ~= "Tier" and key ~= "Whitelist" and type(value) == "number" then
                            traitValues[key] = (traitValues[key] or 0) + value
                        end
                    end
                end
            end
        end
        return traitValues
    end
    
    -- Function to check if a rune should be sold based on advanced criteria
    local function shouldSellRuneAdvanced(runeData, poolEnabled, selectedTraits, minValue)
        if not poolEnabled then return false end
        if not next(selectedTraits) then return false end
        
        -- Get trait values directly from the rune
        local traitValues = getRuneTraitValues(runeData)
        
        -- Check if any selected trait (by display name) exists AND is below the minimum value
        for displayName, _ in pairs(selectedTraits) do
            local statKey = traitNameToStatKey[displayName]
            if statKey then
                local statValue = traitValues[statKey]
                -- Only sell if the rune HAS this trait AND the value is below minimum
                if statValue ~= nil and statValue < minValue then
                    return true -- Sell if this trait exists and is below minimum
                end
            end
        end
        return false
    end

    -- Advanced rune sell connection
    local advancedRuneSellConnection = nil

    local function startAdvancedRuneSell()
        if advancedRuneSellConnection then return end
        
        -- AdvancedRuneSell started (debug prints removed)
        
        advancedRuneSellConnection = task.spawn(function()
            while advancedRuneSellEnabled1 or advancedRuneSellEnabled2 do
                pcall(function()
                    local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                    local replica = PlayerController.Replica
                    
                    if not replica or not replica.Data or not replica.Data.Inventory or not replica.Data.Inventory.Misc then 
                        return 
                    end
                    
                    local basket = {}
                    local hasRunesToSell = false
                    
                    -- Check each rune in Misc
                    for _, item in pairs(replica.Data.Inventory.Misc) do
                        local isRune = item.Id and _G.ItemTypes and _G.ItemTypes[item.Id] and _G.ItemTypes[item.Id][1] == "Rune"
                        
                        if isRune then
                            -- Get trait values for debug
                            local traitValues = getRuneTraitValues(item)
                            
                            -- Check if this rune should be sold based on criteria
                            local sellRune = false
                            
                            if advancedRuneSellEnabled1 and next(selectedTraits1) then
                                local result = shouldSellRuneAdvanced(item, true, selectedTraits1, minValue1)
                                if result then
                                    -- Rune matches Pool1 criteria (debug prints removed)
                                end
                                sellRune = sellRune or result
                            end
                            
                            if advancedRuneSellEnabled2 and next(selectedTraits2) then
                                local result = shouldSellRuneAdvanced(item, true, selectedTraits2, minValue2)
                                sellRune = sellRune or result
                            end
                            
                            if sellRune then
                                basket[item.GUID] = 1
                                hasRunesToSell = true
                            end
                        end
                    end
                    
                    if hasRunesToSell then
                        local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
                        local args = {
                            "SellConfirm",
                            {
                                Basket = basket
                            }
                        }
                        DialogueService:WaitForChild("RF"):WaitForChild("RunCommand"):InvokeServer(unpack(args))
                        
                        if Notifier then
                            local totalRunes = 0
                            for _ in pairs(basket) do
                                totalRunes = totalRunes + 1
                            end
                            Notifier.new({ Title = "Advanced Rune Sold", Content = "Sold " .. totalRunes .. " runes based on criteria", Duration = 2 })
                        end
                    end
                end)
                task.wait(1)
            end
            -- AdvancedRuneSell stopped (debug prints removed)
        end)
    end

    local function stopAdvancedRuneSell()
        if advancedRuneSellConnection then
            pcall(function()
                task.cancel(advancedRuneSellConnection)
            end)
            advancedRuneSellConnection = nil
        end
    end

    -- Toggle 1
    AdvancedRuneSellGroup:Toggle({
        Title = "Advanced Sell Pool 1",
        Value = false,
        CallBack = function(v)
            advancedRuneSellEnabled1 = v
            if advancedRuneSellEnabled1 or advancedRuneSellEnabled2 then
                startAdvancedRuneSell()
            else
                stopAdvancedRuneSell()
            end
        end
    })

    -- Toggle 2
    AdvancedRuneSellGroup:Toggle({
        Title = "Advanced Sell Pool 2",
        Value = false,
        CallBack = function(v)
            advancedRuneSellEnabled2 = v
            if advancedRuneSellEnabled1 or advancedRuneSellEnabled2 then
                startAdvancedRuneSell()
            else
                stopAdvancedRuneSell()
            end
        end
    })

    ItemTab:Section({ Title = 'Potions', Collapsible = true })
    
    local selectedPotionsToBuy = {}
    local selectedPotionsToUse = {}
    local potionQuantity = 1
    local autoBuyEnabled = false
    local autoUseEnabled = false
    local autoBuyConnection = nil
    local autoUseConnection = nil
    local potionBuyNoclipConnection = nil
    
    -- All available potions in the game (world-specific)
    local allPotions
    local potionNpcLocations
    if game.PlaceId == 129009554587176 then
        -- World 2: Forgotten Kingdom
        allPotions = {
            "HealthPotion2",
            "AttackDamagePotion2",
            "MinerPotion1",
            "MovementSpeedPotion1",
            "LuckPotion1"
        }
        potionNpcLocations = {
            ["HealthPotion2"] = CFrame.new(-87.92, 21.24, -43.32),
            ["AttackDamagePotion2"] = CFrame.new(-90.25, 21.21, -41.54),
            ["MinerPotion1"] = CFrame.new(-93.50, 21.24, -40.96),
            ["MovementSpeedPotion1"] = CFrame.new(-100.24, 21.61, -39.16),
            ["LuckPotion1"] = CFrame.new(-102.86, 21.20, -38.79)
        }
    else
        -- World 1: Stonewake's Cross
        allPotions = {
            "HealthPotion1",
            "AttackDamagePotion1",
            "MinerPotion1",
            "MovementSpeedPotion1",
            "LuckPotion1"
        }
        potionNpcLocations = {
            ["HealthPotion1"] = CFrame.new(-147.03, 27.74, 112.39),
            ["AttackDamagePotion1"] = CFrame.new(-145.91, 26.99, 110.31),
            ["MinerPotion1"] = CFrame.new(-159.71, 27.61, 118.14),
            ["MovementSpeedPotion1"] = CFrame.new(-149.35, 27.62, 112.70),
            ["LuckPotion1"] = CFrame.new(-162.48, 27.49, 120.36)
        }
    end
    
    ItemTab:Dropdown({
        Title = "Select Potion to Buy",
        Options = allPotions,
        Multi = true,
        CallBack = function(selected)
            selectedPotionsToBuy = {}
            if type(selected) == "table" then
                for _, potion in ipairs(selected) do
                    selectedPotionsToBuy[potion] = true
                end
            end
        end
    })
    
    ItemTab:TextInput({
        Title = "Quantity",
        PlaceHolder = "1-50",
        NumberOnly = true,
        ClearOnLost = false,
        CallBack = function(value)
            local num = tonumber(value)
            if num and num >= 1 and num <= 50 then
                potionQuantity = num
            else
                potionQuantity = 1
            end
        end
    })
    
    local function teleportToLocation(targetCFrame)
        local player = game:GetService("Players").LocalPlayer
        local character = player.Character
        if not character then return false end

        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then return false end

        local startPosition = humanoidRootPart.Position
        local targetPosition = targetCFrame.Position
        local completed = false

        -- Enable noclip during movement
        if potionBuyNoclipConnection then potionBuyNoclipConnection:Disconnect() end
        potionBuyNoclipConnection = game:GetService("RunService").Stepped:Connect(function()
            pcall(function()
                if not character then return end

                local humanoid = character:FindFirstChild("Humanoid")
                if humanoid then humanoid.PlatformStand = false end

                -- Disable collision on ALL parts
                for _, part in pairs(character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = false
                        part.Velocity = Vector3.new(0, 0, 0)
                        part.RotVelocity = Vector3.new(0, 0, 0)
                    end
                end
            end)
        end)

        -- Use TweenService for smooth movement with speed limit
        local TweenService = game:GetService("TweenService")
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
        completed = true

        -- Disable noclip
        if potionBuyNoclipConnection then
            potionBuyNoclipConnection:Disconnect()
            potionBuyNoclipConnection = nil
        end

        -- Re-enable collision
        pcall(function()
            if character then
                for _, part in pairs(character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = true
                    end
                end
            end
        end)

        return completed
    end

    local function getPotionCount(potionName)
        local replica = getPlayerReplica()
        if not replica or not replica.Data or not replica.Data.Inventory then return 0 end
        
        if replica.Data.Inventory.Misc and type(replica.Data.Inventory.Misc) == "table" then
            for _, item in pairs(replica.Data.Inventory.Misc) do
                if type(item) == "table" and item.Name == potionName then
                    return item.Quantity or 0
                end
            end
        end
        return 0
    end

    local function startAutoBuy()
        autoBuyConnection = true
        task.spawn(function()
            while autoBuyConnection and autoBuyEnabled do
                task.wait(5) -- Check every 5 seconds
                
                if not autoBuyEnabled or not autoBuyConnection then 
                    break 
                end
                
                pcall(function()
                    local player = game:GetService("Players").LocalPlayer
                    local character = player.Character
                    if not character then return end
                    
                    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                    if not humanoidRootPart then return end
                    
                    -- Check if we need to buy any potions
                    local needsToBuy = false
                    for potionName, isSelected in pairs(selectedPotionsToBuy) do
                        if isSelected then
                            local currentCount = getPotionCount(potionName)
                            if currentCount < potionQuantity then
                                needsToBuy = true
                                break
                            end
                        end
                    end
                    
                    -- Only proceed if we actually need to buy potions
                    if not needsToBuy then
                        return
                    end
                    
                    -- Save original position
                    local originalPosition = humanoidRootPart.CFrame
                    
                    -- Pause auto mine and auto kill if running (use getgenv for cross-script access)
                    local wasAutoMining = getgenv().autoMineEnabled
                    local wasAutoKilling = getgenv().autoKillEnabled
                    
                    if wasAutoMining then
                        getgenv().autoMineEnabled = false
                        task.wait(0.1)
                    end
                    if wasAutoKilling then
                        getgenv().autoKillEnabled = false
                        task.wait(0.1)
                    end
                    
                    local stashFull = false
                    local ProximityService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ProximityService"):WaitForChild("RF")
                    
                    -- Check each selected potion
                    for potionName, isSelected in pairs(selectedPotionsToBuy) do
                        if not autoBuyEnabled or not autoBuyConnection then 
                            break 
                        end
                        
                        if stashFull then
                            break
                        end
                        
                        if isSelected and potionNpcLocations[potionName] then
                            -- Teleport to potion NPC once
                            local success = teleportToLocation(potionNpcLocations[potionName])
                            
                            if success then
                                task.wait(0.5)
                                
                                -- Keep buying until we reach target quantity or stash full
                                while autoBuyEnabled and autoBuyConnection and not stashFull do
                                    -- Get current count fresh each time
                                    local currentCount = getPotionCount(potionName)
                                    
                                    -- Check if we've reached target quantity
                                    if currentCount >= potionQuantity then
                                        break
                                    end
                                    
                                    -- Buy one more
                                    local buySuccess, buyResult = pcall(function()
                                        local args = {potionName, 1}
                                        return ProximityService:WaitForChild("Purchase"):InvokeServer(unpack(args))
                                    end)
                                    
                                    -- Check if we got stash full error
                                    if not buySuccess or (buyResult == false) then
                                        stashFull = true
                                        if Notifier then
                                            Notifier.new({ Title = "Auto Buy Stopped", Content = "Stash full or potion limit reached", Duration = 3, Icon = "95448792622941" })
                                        end
                                        break
                                    end
                                    
                                    task.wait(0.5) -- Wait between purchases
                                end
                            end
                        end
                    end
                    
                    -- Return to original position
                    teleportToLocation(originalPosition)
                    task.wait(0.5)
                    
                    -- Resume auto mine and auto kill if they were running
                    if wasAutoMining then
                        getgenv().autoMineEnabled = true
                    end
                    if wasAutoKilling then
                        getgenv().autoKillEnabled = true
                    end
                end)
            end
        end)
    end
    
    local function stopAutoBuy()
        autoBuyEnabled = false
        autoBuyConnection = false
        if potionBuyNoclipConnection then
            potionBuyNoclipConnection:Disconnect()
            potionBuyNoclipConnection = nil
        end
    end
    
    ItemTab:Toggle({
        Title = "Auto Buy Selected Potions",
        Value = false,
        CallBack = function(v)
            autoBuyEnabled = v
            if v then
                startAutoBuy()
            else
                stopAutoBuy()
            end
        end
    })
    
    ItemTab:Dropdown({
        Title = "Use Potion",
        Options = allPotions,
        Multi = true,
        CallBack = function(selected)
            selectedPotionsToUse = {}
            if type(selected) == "table" then
                for _, potion in ipairs(selected) do
                    selectedPotionsToUse[potion] = true
                end
            end
        end
    })
    
    local potionCooldowns = {}
    
    local function startAutoUse()
        if autoUseConnection then
            autoUseConnection:Disconnect()
            autoUseConnection = nil
        end
        
        -- Cache the remote path once like the working example
        local Remote = game:GetService("ReplicatedStorage")
            :WaitForChild("Shared")
            :WaitForChild("Packages")
            :WaitForChild("Knit")
            :WaitForChild("Services")
            :WaitForChild("ToolService")
            :WaitForChild("RF")
            :WaitForChild("ToolActivated")
        
        -- Set connection flag
        autoUseConnection = true
        
        -- Clean loop instead of Heartbeat with task.wait()
        task.spawn(function()
            while autoUseConnection and autoUseEnabled do
                task.wait(2.5) -- Stable timing
                
                pcall(function()
                    -- Protected require
                    local success, PlayerController = pcall(function()
                        return require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                    end)
                    
                    if not success or not PlayerController then 
                        return 
                    end
                    
                    local replica = PlayerController.Replica
                    if not replica or not replica.Data or not replica.Data.Inventory then 
                        return 
                    end
                    
                    local currentTime = tick()
                    
                    -- Loop through each selected potion
                    for potionName, isSelected in pairs(selectedPotionsToUse) do
                        if isSelected then
                            -- Per-potion cooldown (3 seconds)
                            if potionCooldowns[potionName] and currentTime - potionCooldowns[potionName] < 3 then
                                continue
                            end
                            
                            -- Check if we have this potion as an item
                            -- Potions are stored in replica.Data.Inventory.Misc as an array
                            local potionCount = 0
                            local inventory = replica.Data.Inventory
                            
                            -- Check Misc array for the potion
                            if inventory.Misc and type(inventory.Misc) == "table" then
                                for _, item in pairs(inventory.Misc) do
                                    if type(item) == "table" and item.Name == potionName then
                                        potionCount = item.Quantity or 0
                                        break
                                    end
                                end
                            end
                            
                            -- If we have the potion, use it
                            if potionCount > 0 then
                                local args = {potionName}
                                pcall(function()
                                    Remote:InvokeServer(unpack(args))
                                end)
                                
                                -- Update cooldown
                                potionCooldowns[potionName] = currentTime
                                task.wait(0.3) -- Small delay between different potions
                            end
                        end
                    end
                end)
            end
        end)
    end
    
    local function stopAutoUse()
        autoUseConnection = false
        potionCooldowns = {}
    end
    
    ItemTab:Toggle({
        Title = "Auto Use Potions",
        Value = false,
        CallBack = function(v)
            autoUseEnabled = v
            if v then
                startAutoUse()
            else
                stopAutoUse()
            end
        end
    })

    -- ============================================
    -- PICKAXE Section in ITEM tab
    -- ============================================
    ItemTab:Section({ Title = 'Pickaxe', Collapsible = true })
    
    local selectedPickaxe = nil
    local pickaxeBuyNoclipConnection = nil
    
    -- Pickaxe locations (world-specific)
    local pickaxeLocations
    local pickaxeOptions
    if game.PlaceId == 129009554587176 then
        -- World 2: Forgotten Kingdom
        pickaxeLocations = {
            ["Mythril Pickaxe"] = CFrame.new(-146.89, 22.19, -112.99),
            ["Uranium Pickaxe"] = CFrame.new(-142.53, 22.16, -112.35),
            ["Titanium Pickaxe"] = CFrame.new(-165.64, 22.21, -113.25),
            ["Cobalt Pickaxe"] = CFrame.new(-169.06, 22.18, -112.77),
            ["Magma Pickaxe"] = CFrame.new(377.53, 87.67, 109.07),
            ["Lightite Pickaxe"] = CFrame.new(-140.43, 21.64, -105.03),
            ["Demonic Pickaxe"] = CFrame.new(649.69, 53.59, 269.19)
        }
        pickaxeOptions = {
            "Mythril Pickaxe",
            "Uranium Pickaxe",
            "Titanium Pickaxe",
            "Cobalt Pickaxe",
            "Magma Pickaxe",
            "Lightite Pickaxe",
            "Demonic Pickaxe"
        }
    else
        -- World 1: Stonewake's Cross
        pickaxeLocations = {
            ["Bronze Pickaxe"] = CFrame.new(-80.23, 28.27, 83.95),
            ["Iron Pickaxe"] = CFrame.new(-82.60, 28.56, 85.53),
            ["Gold Pickaxe"] = CFrame.new(-95.75, 28.71, 100.07),
            ["Platinum Pickaxe"] = CFrame.new(-98.66, 28.71, 101.64),
            ["Arcane Pickaxe"] = CFrame.new(234.41, -14.00, -336.50),
            ["Stonewakes Pickaxe"] = CFrame.new(-34.68, -1.08, -267.71)
        }
        pickaxeOptions = {
            "Bronze Pickaxe",
            "Iron Pickaxe",
            "Gold Pickaxe",
            "Platinum Pickaxe",
            "Arcane Pickaxe",
            "Stonewakes Pickaxe"
        }
    end
    
    ItemTab:Dropdown({
        Title = "Select Pickaxe",
        Options = pickaxeOptions,
        CallBack = function(value)
            selectedPickaxe = value
        end
    })
    
    local function teleportToPickaxe(targetCFrame)
        local player = game:GetService("Players").LocalPlayer
        local character = player.Character
        if not character then return false end
        
        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then return false end
        
        local targetPosition = targetCFrame.Position
        local completed = false
        
        -- Enable noclip during movement
        if pickaxeBuyNoclipConnection then pickaxeBuyNoclipConnection:Disconnect() end
        pickaxeBuyNoclipConnection = game:GetService("RunService").Stepped:Connect(function()
            pcall(function()
                if not character then return end
                
                local humanoid = character:FindFirstChild("Humanoid")
                if humanoid then humanoid.PlatformStand = false end
                
                -- Disable collision on ALL parts
                for _, part in pairs(character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = false
                        part.Velocity = Vector3.new(0, 0, 0)
                        part.RotVelocity = Vector3.new(0, 0, 0)
                    end
                end
            end)
        end)
        
        -- Move to target
        local startTime = tick()
        while not completed and tick() - startTime < 10 do
            pcall(function()
                if not humanoidRootPart then return end
                
                local currentPosition = humanoidRootPart.Position
                local distance = (targetPosition - currentPosition).Magnitude
                
                if distance < 2 then
                    humanoidRootPart.CFrame = targetCFrame
                    completed = true
                else
                    local direction = (targetPosition - currentPosition).Unit
                    local frameSpeed = 50 / 60  -- 50 studs per second
                    local newPosition = currentPosition + (direction * frameSpeed)
                    humanoidRootPart.CFrame = CFrame.new(newPosition, targetPosition)
                    
                    humanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                    humanoidRootPart.RotVelocity = Vector3.new(0, 0, 0)
                    humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                end
            end)
            task.wait()
        end
        
        -- Disable noclip
        if pickaxeBuyNoclipConnection then
            pickaxeBuyNoclipConnection:Disconnect()
            pickaxeBuyNoclipConnection = nil
        end
        
        -- Re-enable collision
        pcall(function()
            if character then
                for _, part in pairs(character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = true
                    end
                end
            end
        end)
        
        return completed
    end
    
    ItemTab:Button({
        Title = "Buy Selected Pickaxe",
        CallBack = function()
            if not selectedPickaxe or not pickaxeLocations[selectedPickaxe] then
                if Notifier then
                    Notifier.new({ Title = "Error", Content = "Please select a pickaxe first", Duration = 2, Icon = "95448792622941" })
                end
                return
            end
            
            task.spawn(function()
                pcall(function()
                    local player = game:GetService("Players").LocalPlayer
                    local character = player.Character
                    if not character then return end
                    
                    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                    if not humanoidRootPart then return end
                    
                    -- Save original position
                    local originalPosition = humanoidRootPart.CFrame
                    
                    -- Pause auto mine and auto kill if running
                    local wasAutoMining = autoMineEnabled
                    local wasAutoKilling = autoKillEnabled
                    
                    if wasAutoMining then
                        autoMineEnabled = false
                        task.wait(0.1)
                    end
                    if wasAutoKilling then
                        autoKillEnabled = false
                        task.wait(0.1)
                    end
                    
                    if Notifier then
                        Notifier.new({ Title = "Buying Pickaxe", Content = "Moving to " .. selectedPickaxe, Duration = 2, Icon = "95448792622941" })
                    end
                    
                    -- Teleport to pickaxe location
                    local success = teleportToPickaxe(pickaxeLocations[selectedPickaxe])
                    
                    if success then
                        task.wait(0.5)
                        
                        -- Purchase the pickaxe using ProximityService
                        local ProximityService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ProximityService"):WaitForChild("RF")
                        
                        local buySuccess, buyResult = pcall(function()
                            local args = {selectedPickaxe, 1}
                            return ProximityService:WaitForChild("Purchase"):InvokeServer(unpack(args))
                        end)
                        
                        if buySuccess then
                            if Notifier then
                                Notifier.new({ Title = "Success", Content = "Purchased " .. selectedPickaxe, Duration = 3, Icon = "95448792622941" })
                            end
                        else
                            if Notifier then
                                Notifier.new({ Title = "Error", Content = "Failed to purchase (insufficient gold or already owned)", Duration = 3, Icon = "95448792622941" })
                            end
                        end
                        
                        task.wait(0.5)
                    else
                        if Notifier then
                            Notifier.new({ Title = "Error", Content = "Failed to reach pickaxe location", Duration = 2, Icon = "95448792622941" })
                        end
                    end
                    
                    -- Return to original position
                    teleportToPickaxe(originalPosition)
                    task.wait(0.5)
                    
                    -- Resume auto mine and auto kill if they were running
                    if wasAutoMining then
                        autoMineEnabled = true
                    end
                    if wasAutoKilling then
                        autoKillEnabled = true
                    end
                end)
            end)
        end
    })

    -- ============================================
    -- RACE Section in ITEM tab
    -- ============================================
    ItemTab:Section({ Title = 'Race', Collapsible = true })
    
    local selectedRace = nil
    local autoRollEnabled = false
    local autoRollConnection = nil
    local spinsText = nil
    
    -- All available races
    local allRaces = {
        "Human",
        "Elf",
        "Zombie",
        "Goblin",
        "Undead",
        "Orc",
        "Dwarf",
        "Shadow",
        "Minotaur",
        "Dragonborn",
        "Golem",
        "Angel",
        "Demon"
    }
    
    ItemTab:Dropdown({
        Title = "Select Race",
        Options = allRaces,
        CallBack = function(value)
            selectedRace = value
        end
    })
    
    -- Create a paragraph to show spins (will update text dynamically)
    local spinsParagraph = ItemTab:Paragraph({
        Title = "Spins Left",
        Content = "Loading..."
    })
    
    local function updateSpinsText()
        pcall(function()
            local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
            local replica = PlayerController.Replica
            
            if replica and replica.Data and replica.Data.Spins then
                local spinsCount = tostring(replica.Data.Spins)
                -- Update paragraph content
                if spinsParagraph then
                    spinsParagraph:Set("Spins Left", spinsCount)
                end
            end
        end)
    end
    
    -- Initial update
    task.delay(1, updateSpinsText)
    
    -- Create a paragraph to show current race
    local raceParagraph = ItemTab:Paragraph({
        Title = "Current Race",
        Content = "Loading..."
    })
    
    local function updateRaceText()
        pcall(function()
            local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
            local replica = PlayerController.Replica
            
            if replica and replica.Data then
                local currentRace = replica.Data.Race or "Human"
                -- Update paragraph content
                if raceParagraph then
                    raceParagraph:Set("Current Race", currentRace)
                end
            end
        end)
    end
    
    -- Update race text in the same loop
    local updateLoop = task.spawn(function()
        while true do
            task.wait(2)
            updateSpinsText()
            updateRaceText()
        end
    end)
    
    local function startAutoRoll()
        if autoRollConnection then autoRollConnection:Disconnect() end
        
        autoRollConnection = game:GetService("RunService").Heartbeat:Connect(function()
            if not autoRollEnabled then return end
            
            pcall(function()
                local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                local replica = PlayerController.Replica
                
                if not replica or not replica.Data then return end
                
                -- Update spins display
                updateSpinsText()
                
                -- Check current race
                local currentRace = replica.Data.Race or "Human"
                
                -- If we got the desired race, stop auto rolling
                if currentRace == selectedRace then
                    autoRollEnabled = false
                    if Notifier then
                        Notifier.new({ Title = "Race Obtained!", Content = "Got " .. selectedRace .. " race!", Duration = 3, Icon = "95448792622941" })
                    end
                    return
                end
                
                -- Check if we have spins left
                local spins = replica.Data.Spins or 0
                if spins <= 0 then
                    autoRollEnabled = false
                    if Notifier then
                        Notifier.new({ Title = "No Spins", Content = "Out of spins!", Duration = 2, Icon = "95448792622941" })
                    end
                    return
                end
                
                -- Reroll for the race
                local RaceService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("RaceService"):WaitForChild("RF")
                
                pcall(function()
                    RaceService:WaitForChild("Reroll"):InvokeServer()
                end)
                
                -- Wait 3 seconds before next roll (gives time for roll animation)
                task.wait(3)
            end)
        end)
    end
    
    local function stopAutoRoll()
        if autoRollConnection then
            autoRollConnection:Disconnect()
            autoRollConnection = nil
        end
    end
    
    ItemTab:Toggle({
        Title = "Auto Roll Race",
        Value = false,
        CallBack = function(v)
            autoRollEnabled = v
            if v then
                if not selectedRace then
                    if Notifier then
                        Notifier.new({ Title = "Error", Content = "Please select a race first", Duration = 2, Icon = "95448792622941" })
                    end
                    autoRollEnabled = false
                    return
                end
                startAutoRoll()
            else
                stopAutoRoll()
            end
        end
    })

    -- ============================================
    -- RUNE Section in ITEM tab
    -- ============================================
    ItemTab:Section({ Title = 'Rune', Collapsible = true })

    -- Build master rune list from Shared.Data.Runes
    local masterRunesList = {}
    pcall(function()
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local ok, runesModule = pcall(function()
            return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Runes"))
        end)
        if ok and runesModule and runesModule.Runes then
            for id, data in pairs(runesModule.Runes) do
                local name = (data and data.Name) or id
                table.insert(masterRunesList, name)
            end
            table.sort(masterRunesList)
        end
    end)

    if #masterRunesList == 0 then
        masterRunesList = {
            "Blast Chip", "Miner Shard", "Miner Shard 2", "Venom Crumb", "Drain Edge", "Briar Notch", "Rot Stitch", "Developer Sigil", "Frost Speck", "Chill Dust", "Flame Spark", "Rage Mark", "Ward Patch"
        }
    end

    local selectedAttachRunes = {}
    local autoAttachEnabled = false
    local autoDetachEnabled = false

    ItemTab:Dropdown({
        Title = "Select Runes to Attach",
        Options = masterRunesList,
        Multi = true,
        CallBack = function(selected)
            selectedAttachRunes = {}
            if type(selected) == "table" then
                for _, rune in ipairs(selected) do
                    selectedAttachRunes[rune] = true
                end
            end
        end
    })

    ItemTab:Toggle({
        Title = "Auto Attach on Equip",
        Value = false,
        CallBack = function(v)
            autoAttachEnabled = v
        end
    })

    ItemTab:Toggle({
        Title = "Auto Detach on Unequip",
        Value = false,
        CallBack = function(v)
            autoDetachEnabled = v
        end
    })

    -- Helper: find GUIDs in player's Inventory.Misc for a rune name
    local runeNameToId = {
        ["Blast Chip"] = "Explosion_T1",
        ["Miner Shard"] = "Pickaxe_T1",
        ["Miner Shard 2"] = "TestPickaxe_T1",
        ["Venom Crumb"] = "Poison_T1",
        ["Drain Edge"] = "Lifesteal_T1",
        ["Briar Notch"] = "Thorn_T1",
        ["Rot Stitch"] = "ToxicVeins_T1",
        ["Developer Sigil"] = "DevRune1",
        ["Frost Speck"] = "Ice_T1",
        ["Chill Dust"] = "Snow_T1",
        ["Flame Spark"] = "Fire_T1",
        ["Rage Mark"] = "Berserker_T1",
        ["Ward Patch"] = "Shield_T1"
    }
    local function findRuneGUIDs(replica, runeName)
        local guids = {}
        if not replica or not replica.Data or not replica.Data.Inventory then
            return guids
        end
        local misc = replica.Data.Inventory.Misc
        if type(misc) ~= "table" then
            return guids
        end
        local targetId = runeNameToId[runeName]
        if not targetId then
            return guids
        end
        for _, item in pairs(misc) do
            if item and item.GUID and item.Id == targetId then
                table.insert(guids, item.GUID)
            end
        end
        return guids
    end

    -- Call attach/detach safely with full sequence including UI simulation
    local function invokeRuneService(action, toolName, guid)
        pcall(function()
            local RS = game:GetService("ReplicatedStorage")
            local statusService = RS:WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("StatusService")
            local rf = statusService:WaitForChild("RF")
            -- Call GetPlayerEquipmentInfo twice before
            pcall(function() rf:WaitForChild("GetPlayerEquipmentInfo"):InvokeServer() end)
            pcall(function() rf:WaitForChild("GetPlayerEquipmentInfo"):InvokeServer() end)
            -- Simulate opening Runemaker UI
            local proximityService = RS:WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ProximityService")
            pcall(function() proximityService:WaitForChild("RF"):WaitForChild("Dialogue"):InvokeServer(workspace:WaitForChild("Proximity"):WaitForChild("Runemaker")) end)
            local dialogueService = RS:WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
            pcall(function() dialogueService:WaitForChild("RE"):WaitForChild("DialogueEvent"):FireServer("Opened") end)
            local inventoryService = RS:WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("InventoryService")
            local invArgs = { "Pickaxe", "Weapon", "HealthPotion1", "MinerPotion1", "", "", "", "", "", "", "", "Inventory" }
            pcall(function() inventoryService:WaitForChild("RE"):WaitForChild("Event"):FireServer(invArgs) end)
            pcall(function() dialogueService:WaitForChild("RE"):WaitForChild("DialogueEvent"):FireServer("Closed") end)
            pcall(function() inventoryService:WaitForChild("RE"):WaitForChild("Event"):FireServer(invArgs) end)
            -- Call GetPriceInfo
            local runeService = RS:WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("RuneService")
            local runeRF = runeService:WaitForChild("RF")
            local args = {toolName, guid, action}  -- action: "Attach" or "Detach"
            pcall(function() runeRF:WaitForChild("GetPriceInfo"):InvokeServer(unpack(args)) end)
            -- Then call PurchaseAttach or PurchaseDetach
            local purchaseMethod = action == "Attach" and "PurchaseAttach" or "PurchaseDetach"
            pcall(function() runeRF:WaitForChild(purchaseMethod):InvokeServer(toolName, guid) end)
            -- Finally, call GetPlayerEquipmentInfo
            pcall(function() rf:WaitForChild("GetPlayerEquipmentInfo"):InvokeServer() end)
        end)
    end

    -- Attach runes to a tool (tool: Instance)
    local function attachRunesToTool(tool)
        if not tool or not autoAttachEnabled then return end
        pcall(function()
            local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
            local replica = PlayerController.Replica
            if not replica then return end
            local toolName = tool.Name or ""
            -- Determine equipment identifier (prefer GUID from replica.Data.Equipped)
            local equipId = nil
            pcall(function()
                local equipped = replica.Data.Equipped
                if equipped then
                    -- Try pickaxe slot
                    if equipped.Pickaxe and (equipped.Pickaxe.GUID or equipped.Pickaxe.Name) then
                        if string.match((toolName or ""):lower(), "pickaxe") or (equipped.Pickaxe.Name and equipped.Pickaxe.Name == toolName) then
                            equipId = equipped.Pickaxe.GUID or equipped.Pickaxe.Name
                        end
                    end
                    -- Try weapon slot if not found
                    if not equipId and equipped.Weapon and (equipped.Weapon.GUID or equipped.Weapon.Name) then
                        if not string.match((toolName or ""):lower(), "pickaxe") or (equipped.Weapon.Name and equipped.Weapon.Name == toolName) then
                            equipId = equipped.Weapon.GUID or equipped.Weapon.Name
                        end
                    end
                    -- Fallback: search Equipments list for a matching Name
                    if not equipId and replica.Data.Inventory and replica.Data.Inventory.Equipments then
                        for _, e in pairs(replica.Data.Inventory.Equipments) do
                            if e and (e.GUID == toolName or e.Name == toolName) then
                                equipId = e.GUID or e.Name
                                break
                            end
                        end
                    end
                end
            end)
            if not equipId then equipId = toolName end
            for runeName, enabled in pairs(selectedAttachRunes) do
                if enabled then
                    local guids = findRuneGUIDs(replica, runeName)
                    for _, guid in ipairs(guids) do
                        invokeRuneService("Attach", equipId, guid)
                        task.wait(0.15)
                    end
                end
            end
            if Notifier then
                Notifier.new({
                    Title = "Runes Attached",
                    Content = "Attempted to attach selected runes to "..(tool.Name or "tool"),
                    Duration = 2,
                    Icon = "95448792622941"
                })
            end
        end)
    end

    -- Detach runes from a tool
    local function detachRunesFromTool(tool)
        if not tool or not autoDetachEnabled then return end
        pcall(function()
            local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
            local replica = PlayerController.Replica
            if not replica then return end
            local toolName = tool.Name or ""
            -- Determine equipment identifier (prefer GUID from replica.Data.Equipped)
            local equipId = nil
            pcall(function()
                local equipped = replica.Data.Equipped
                if equipped then
                    if equipped.Pickaxe and (equipped.Pickaxe.GUID or equipped.Pickaxe.Name) then
                        if string.match((toolName or ""):lower(), "pickaxe") or (equipped.Pickaxe.Name and equipped.Pickaxe.Name == toolName) then
                            equipId = equipped.Pickaxe.GUID or equipped.Pickaxe.Name
                        end
                    end
                    if not equipId and equipped.Weapon and (equipped.Weapon.GUID or equipped.Weapon.Name) then
                        if not string.match((toolName or ""):lower(), "pickaxe") or (equipped.Weapon.Name and equipped.Weapon.Name == toolName) then
                            equipId = equipped.Weapon.GUID or equipped.Weapon.Name
                        end
                    end
                    if not equipId and replica.Data.Inventory and replica.Data.Inventory.Equipments then
                        for _, e in pairs(replica.Data.Inventory.Equipments) do
                            if e and (e.GUID == toolName or e.Name == toolName) then
                                equipId = e.GUID or e.Name
                                break
                            end
                        end
                    end
                end
            end)
            if not equipId then equipId = toolName end
            for runeName, enabled in pairs(selectedAttachRunes) do
                if enabled then
                    local guids = findRuneGUIDs(replica, runeName)
                    for _, guid in ipairs(guids) do
                        invokeRuneService("Detach", equipId, guid)
                        task.wait(0.15)
                    end
                end
            end
            if Notifier then Notifier.new({ Title = "Runes Detached", Content = "Attempted to detach runes from "..(tool.Name or "tool"), Duration = 2, Icon = "95448792622941" }) end
        end)
    end

    -- Monitor tools: connect Equipped / Unequipped
    local toolConnections = {}
    local function cleanupToolConnections()
        for _, conn in pairs(toolConnections) do
            pcall(function()
                if type(conn) == "table" then
                    if conn.eq and conn.eq.Disconnect then pcall(conn.eq.Disconnect, conn.eq) end
                    if conn.uneq and conn.uneq.Disconnect then pcall(conn.uneq.Disconnect, conn.uneq) end
                elseif conn and conn.Disconnect then
                    pcall(conn.Disconnect, conn)
                end
            end)
        end
        toolConnections = {}
    end

    local function watchTool(tool)
        if not tool or not tool:IsA("Tool") then
            return
        end
        -- Avoid double-connecting
        if toolConnections[tool] then
            return
        end
        -- watching tool
        local eqConn = tool.Equipped:Connect(function()
            -- Auto attach when equipped
            if autoAttachEnabled then attachRunesToTool(tool) end
        end)
        local uneqConn = tool.Unequipped:Connect(function()
            if autoDetachEnabled then detachRunesFromTool(tool) end
        end)
        toolConnections[tool] = { eq = eqConn, uneq = uneqConn }
    end

    -- Monitor player's Backpack and Character
    local function monitorPlayerTools()
        local Players = game:GetService("Players")
        local player = Players.LocalPlayer
        if not player then
            return
        end
        -- cleanup existing
        cleanupToolConnections()

        local function handleToolAdded(tool)
            pcall(function() watchTool(tool) end)
        end

        -- Connect to backpack
        local backpack = player:WaitForChild("Backpack")
        for _, t in pairs(backpack:GetChildren()) do
            if t:IsA("Tool") then
                handleToolAdded(t)
            end
        end
        backpack.ChildAdded:Connect(function(c)
            if c:IsA("Tool") then handleToolAdded(c) end
        end)

        -- Connect to character
        if player.Character then
            for _, t in pairs(player.Character:GetChildren()) do
                if t:IsA("Tool") then
                    handleToolAdded(t)
                end
            end
        end
        player.CharacterAdded:Connect(function(char)
            for _, t in pairs(char:GetChildren()) do
                if t:IsA("Tool") then handleToolAdded(t) end
            end
        end)
    end

    -- Kick off watcher
    task.spawn(monitorPlayerTools)

    -- ============================================
    -- ENHANCE Section in ITEM tab
    -- ============================================
    ItemTab:Section({ Title = 'Enhance', Collapsible = true })
    
    local selectedEquipment = nil
    local equipmentList = {}
    local stopAtLevel = 1
    local guaranteedOnly = false
    local autoEnhanceEnabled = false
    local autoEnhanceConnection = nil
    local equipmentDropdown = nil
    
    local function updateEquipmentDropdown()
        equipmentList = {}
        local dropdownValues = {"None"}
        
        pcall(function()
            local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
            local replica = PlayerController.Replica
            
            if not replica or not replica.Data or not replica.Data.Inventory then return end
            
            -- Get fresh equipment data with current enhancement levels and quality
            for _, equipment in pairs(replica.Data.Inventory.Equipments) do
                if equipment.GUID and equipment.Type then
                    local upgradeLevel = equipment.Upgrade or 0
                    local quality = equipment.Quality or 0
                    local displayName = string.format("%s (+%d) [%d%%]", equipment.Type, upgradeLevel, math.floor(quality))
                    
                    table.insert(equipmentList, {
                        GUID = equipment.GUID,
                        Type = equipment.Type,
                        Upgrade = upgradeLevel,
                        Quality = quality,
                        displayName = displayName,
                        fullData = equipment
                    })
                    
                    table.insert(dropdownValues, displayName)
                end
            end
        end)
        
        -- Update selected equipment if it still exists
        if selectedEquipment then
            local updatedEquipment = nil
            for _, equipment in pairs(equipmentList) do
                if equipment.GUID == selectedEquipment.GUID then
                    updatedEquipment = equipment
                    selectedEquipment = equipment
                    break
                end
            end
            
            if not updatedEquipment then
                selectedEquipment = nil
            end
        end
        
        -- Recreate dropdown with fresh enhancement levels and quality percentages
        -- Note: Syde may not support destroying dropdowns, so we'll create a new one if needed
        if equipmentDropdown then
            -- In Syde, we might not be able to destroy, so we'll just update the selected value
            -- equipmentDropdown:Destroy() -- Commented out as Syde might not support this
        end
        
            if equipmentDropdown and type(equipmentDropdown.SetOptions) == "function" then
                -- Refresh existing dropdown options instead of recreating
                pcall(function()
                    equipmentDropdown:SetOptions(dropdownValues)
                end)
            else
                equipmentDropdown = ItemTab:Dropdown({
                    Title = "Select Equipment",
                    Options = dropdownValues,
                    Default = selectedEquipment and selectedEquipment.displayName or "None",
                    CallBack = function(value)
                        if value == "None" then
                            selectedEquipment = nil
                        else
                            for _, equipment in pairs(equipmentList) do
                                if equipment.displayName == value then
                                    selectedEquipment = equipment
                                    break
                                end
                            end
                        end
                    end
                })
            end
        
        if Notifier then
            Notifier.new({ Title = "Equipment List", Content = "Found " .. #equipmentList .. " equipment items with current stats", Duration = 2, Icon = "95448792622941" })
        end
    end
    
    -- Initial dropdown
    updateEquipmentDropdown()
    
    ItemTab:Button({
        Title = "Refresh Item List",
        CallBack = function()
            -- Update dropdown options (refresh in-place)
            updateEquipmentDropdown()
        end
    })
    
    ItemTab:CreateSlider({
        Title = "Stop at Level",
        Sliders = {
            {
                Title = "Level",
                Range = {1, 9},
                Increment = 1,
                StarterValue = 1,
                CallBack = function(value)
                    stopAtLevel = value
                end
            }
        }
    })
    
    ItemTab:Toggle({
        Title = "Enhance Guaranteed Only",
        Value = false,
        CallBack = function(v)
            guaranteedOnly = v
        end
    })
    
    local function startAutoEnhance()
        if autoEnhanceConnection then autoEnhanceConnection:Disconnect() end
        
        autoEnhanceConnection = game:GetService("RunService").Heartbeat:Connect(function()
            if not autoEnhanceEnabled then return end
            
            pcall(function()
                if not selectedEquipment then return end
                
                -- Refresh equipment data
                local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                local replica = PlayerController.Replica
                
                if not replica or not replica.Data or not replica.Data.Inventory then return end
                
                -- Find current equipment data
                local currentEquipment = nil
                for _, equipment in pairs(replica.Data.Inventory.Equipments) do
                    if equipment.GUID == selectedEquipment.GUID then
                        currentEquipment = equipment
                        break
                    end
                end
                
                if not currentEquipment then return end
                
                local currentUpgrade = currentEquipment.Upgrade or 0
                
                -- Check if reached target level
                if currentUpgrade >= stopAtLevel then
                    return
                end
                
                -- Check if at max level
                if currentUpgrade >= 9 then
                    return
                end
                
                -- If guaranteed only is enabled, check success chance
                if guaranteedOnly then
                    local EnhanceService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("EnhanceService"):WaitForChild("RF")
                    
                    local success, successChance = pcall(function()
                        return EnhanceService:WaitForChild("CalculateSuccessChance"):InvokeServer(currentEquipment)
                    end)
                    
                    if success and successChance then
                        -- Only enhance if 100% success chance
                        if successChance < 100 then
                            return
                        end
                    else
                        return
                    end
                end
                
                -- Enhance the equipment
                local EnhanceService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("EnhanceService"):WaitForChild("RF")
                
                pcall(function()
                    local args = {selectedEquipment.GUID}
                    EnhanceService:WaitForChild("EnhanceEquipment"):InvokeServer(unpack(args))
                end)
                
                -- Wait a bit before next enhancement
                task.wait(0.5)
            end)
        end)
    end
    
    local function stopAutoEnhance()
        if autoEnhanceConnection then
            autoEnhanceConnection:Disconnect()
            autoEnhanceConnection = nil
        end
    end
    
    -- ============================================
    -- SELL EQUIPMENT Section in ITEM tab
    -- ============================================
    ItemTab:Section({ Title = 'Sell Equipment', Collapsible = true })

    ItemTab:Button({
        Title = "Fix Sell",
        CallBack = function()
            local TweenService = game:GetService("TweenService")
            local Players = game:GetService("Players")
            local ReplicatedStorage = game:GetService("ReplicatedStorage")

            local player = Players.LocalPlayer
            local character = player.Character or player.CharacterAdded:Wait()
            local humanoidRootPart = character:WaitForChild("HumanoidRootPart")

            -- Save original position
            local originalPosition = humanoidRootPart.CFrame

            -- Target location (world-specific)
            local targetPosition = game.PlaceId == 129009554587176 and CFrame.new(-115.48, 21.41, -94.02) or CFrame.new(-179.95, 28.66, 13.30)

            -- Tween settings
            local tweenInfo = TweenInfo.new(
                2, -- Duration in seconds
                Enum.EasingStyle.Linear,
                Enum.EasingDirection.InOut
            )

            local function closeDialogue()
                pcall(function()
                    local DialogueService = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
                    DialogueService:WaitForChild("RE"):WaitForChild("DialogueEvent"):FireServer("Closed")
                end)
            end

            -- Step 1: Tween to target location
            local tween1 = TweenService:Create(humanoidRootPart, tweenInfo, {CFrame = targetPosition})
            tween1:Play()
            tween1.Completed:Wait()

            wait(0.5)

            -- Step 2: Run the dialogue remote
            pcall(function()
                local args = {
                    workspace:WaitForChild("Proximity"):WaitForChild("Marbles")
                }
                ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ProximityService"):WaitForChild("RF"):WaitForChild("Dialogue"):InvokeServer(unpack(args))
            end)

            wait(1)

            -- Step 3: Close dialogue
            closeDialogue()

            wait(0.5)

            -- Step 4: Tween back to original position
            local tween2 = TweenService:Create(humanoidRootPart, tweenInfo, {CFrame = originalPosition})
            tween2:Play()
            tween2.Completed:Wait()
        end
    })

    -- Weapons border group
    local WeaponsGroup = ItemTab:BorderGroup({ 
        Title = 'Weapons',
        Color = Color3.fromRGB(0, 123, 255) -- Nice blue
    })

    -- Get all weapon names from Shared.Data.Equipments
    local allWeapons = {}
    pcall(function()
        local Equipments = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Equipments"))
        if Equipments and Equipments.Items and Equipments.Items.Weapon then
            for weaponName, _ in pairs(Equipments.Items.Weapon) do
                table.insert(allWeapons, weaponName)
            end
            table.sort(allWeapons)
        end
    end)

    -- Fallback if module fails
    if #allWeapons == 0 then
        allWeapons = {
            "Dagger", "Falchion Knife", "Gladius Dagger", "Hook", "Falchion", "Gladius", "Cutlass", "Rapier", "Chaos",
            "Ironhand", "Boxing Gloves", "Relevator", "Uchigatana", "Tachi", "Crusader Sword", "Long Sword",
            "Double Battle Axe", "Scythe", "Reaper", "Hammer", "Great Sword", "Dragon Slayer", "Skull Crusher",
            "Comically Large Spoon"
        }
    end

    local selectedWeaponsToSell = {}
    local sellWeaponsEnabled = false
    local sellWeaponsConnection = nil

    WeaponsGroup:Dropdown({
        Title = "Select Weapons to Sell",
        Options = allWeapons,
        Multi = true,
        CallBack = function(selected)
            selectedWeaponsToSell = {}
            if type(selected) == "table" then
                for _, weapon in ipairs(selected) do
                    selectedWeaponsToSell[weapon] = true
                end
            end
        end
    })

    local function startSellWeapons()
        sellWeaponsConnection = task.spawn(function()
            while sellWeaponsEnabled do
                pcall(function()
                    local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                    local replica = PlayerController.Replica
                    
                    if not replica then
                        return
                    end
                    if not replica.Data then
                        return
                    end
                    if not replica.Data.Inventory then
                        return
                    end
                    if not replica.Data.Inventory.Equipments then
                        return
                    end
                    
                    -- Build basket of weapons to sell (using GUIDs)
                    local basket = {}
                    local hasWeaponsToSell = false
                    
                    for _, equipment in pairs(replica.Data.Inventory.Equipments) do
                        if equipment and equipment.GUID and equipment.Type then
                            if selectedWeaponsToSell[equipment.Type] then
                                basket[equipment.GUID] = true
                                hasWeaponsToSell = true
                            end
                        end
                    end
                    
                    if hasWeaponsToSell then
                        -- Sell the weapons directly
                        pcall(function()
                            local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
                            local args = {
                                "SellConfirm",
                                {
                                    Basket = basket
                                }
                            }
                            DialogueService:WaitForChild("RF"):WaitForChild("RunCommand"):InvokeServer(unpack(args))
                            
                            -- Clear dialogue state
                            clearDialogueState()
                            
                            if Notifier then
                                local totalWeapons = 0
                                for _ in pairs(basket) do
                                    totalWeapons = totalWeapons + 1
                                end
                                Notifier.new({ Title = "Weapons Sold", Content = string.format("Sold %d weapons", totalWeapons), Duration = 2, Icon = "95448792622941" })
                            end
                        end)
                        
                        task.wait(0.2)
                        
                        -- Clear dialogue again
                        clearDialogueState()
                    end
                end)
                
                -- Wait before checking again
                task.wait(3)
            end
            -- Sell loop ended
        end)
    end
    
    local function stopSellWeapons()
        sellWeaponsEnabled = false
        if sellWeaponsConnection then
            task.cancel(sellWeaponsConnection)
            sellWeaponsConnection = nil
        end
        
        -- Clear dialogue state
        clearDialogueState()
    end
    
    WeaponsGroup:Toggle({
        Title = "Sell Selected Weapons",
        Value = false,
        CallBack = function(v)
            sellWeaponsEnabled = v
            if v then
                startSellWeapons()
            else
                stopSellWeapons()
            end
        end
    })

    -- Pickaxes border group
    local PickaxesGroup = ItemTab:BorderGroup({ 
        Title = 'Pickaxes',
        Color = Color3.fromRGB(0, 123, 255) -- Nice blue
    })

    -- Get all pickaxe names from Shared.Data.Equipments
    local allPickaxes = {}
    pcall(function()
        local Equipments = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Equipments"))
        if Equipments and Equipments.Items and Equipments.Items.Pickaxe then
            for pickaxeName, _ in pairs(Equipments.Items.Pickaxe) do
                table.insert(allPickaxes, pickaxeName)
            end
            table.sort(allPickaxes)
        end
    end)

    -- Fallback if module fails
    if #allPickaxes == 0 then
        allPickaxes = {
            "Stone Pickaxe", "Bronze Pickaxe", "Iron Pickaxe", "Gold Pickaxe", "Stonewake's Pickaxe",
            "Platinum Pickaxe", "Arcane Pickaxe", "Cobalt Pickaxe", "Titanium Pickaxe", "Uranium Pickaxe",
            "Mythril Pickaxe", "Lightite Pickaxe", "Magma Pickaxe", "Demonic Pickaxe"
        }
    end

    local selectedPickaxesToSell = {}
    local sellPickaxesEnabled = false
    local sellPickaxesConnection = nil

    PickaxesGroup:Dropdown({
        Title = "Select Pickaxes to Sell",
        Options = allPickaxes,
        Multi = true,
        CallBack = function(selected)
            selectedPickaxesToSell = {}
            if type(selected) == "table" then
                for _, pickaxe in ipairs(selected) do
                    selectedPickaxesToSell[pickaxe] = true
                end
            end
        end
    })

    local function startSellPickaxes()
        sellPickaxesConnection = task.spawn(function()
            while sellPickaxesEnabled do
                pcall(function()
                    local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                    local replica = PlayerController.Replica
                    
                    if not replica then
                        return
                    end
                    if not replica.Data then
                        return
                    end
                    if not replica.Data.Inventory then
                        return
                    end
                    if not replica.Data.Inventory.Equipments then
                        return
                    end
                    
                    -- Build basket of pickaxes to sell (using names)
                    local basket = {}
                    local hasPickaxesToSell = false
                    
                    for _, equipment in pairs(replica.Data.Inventory.Equipments) do
                        if equipment and equipment.Name and selectedPickaxesToSell[equipment.Name] then
                            basket[equipment.Name] = true
                            hasPickaxesToSell = true
                        end
                    end
                    
                    if hasPickaxesToSell then
                        -- Sell the pickaxes directly
                        pcall(function()
                            local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
                            local args = {
                                "SellConfirm",
                                {
                                    Basket = basket
                                }
                            }
                            DialogueService:WaitForChild("RF"):WaitForChild("RunCommand"):InvokeServer(unpack(args))
                            
                            -- Clear dialogue state
                            clearDialogueState()
                            
                            if Notifier then
                                local totalPickaxes = 0
                                for _ in pairs(basket) do
                                    totalPickaxes = totalPickaxes + 1
                                end
                                Notifier.new({ Title = "Pickaxes Sold", Content = string.format("Sold %d pickaxes", totalPickaxes), Duration = 2, Icon = "95448792622941" })
                            end
                        end)
                        
                        task.wait(0.2)
                        
                        -- Clear dialogue again
                        clearDialogueState()
                    end
                end)
                
                -- Wait before checking again
                task.wait(3)
            end
            -- Sell loop ended
        end)
    end
    
    local function stopSellPickaxes()
        sellPickaxesEnabled = false
        if sellPickaxesConnection then
            task.cancel(sellPickaxesConnection)
            sellPickaxesConnection = nil
        end
        
        -- Clear dialogue state
        clearDialogueState()
    end
    
    PickaxesGroup:Toggle({
        Title = "Sell Selected Pickaxes",
        Value = false,
        CallBack = function(v)
            sellPickaxesEnabled = v
            if v then
                startSellPickaxes()
            else
                stopSellPickaxes()
            end
        end
    })

    -- Armor border group
    local ArmorGroup = ItemTab:BorderGroup({ 
        Title = 'Armor',
        Color = Color3.fromRGB(0, 123, 255) -- Nice blue
    })

    -- Get all armor names from Shared.Data.Equipments
    local allArmor = {}
    pcall(function()
        local Equipments = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Equipments"))
        if Equipments and Equipments.Items and Equipments.Items.Armor then
            for armorName, _ in pairs(Equipments.Items.Armor) do
                table.insert(allArmor, armorName)
            end
            table.sort(allArmor)
        end
    end)

    -- Fallback if module fails
    if #allArmor == 0 then
        allArmor = {
            -- Helmets
            "Light Helmet", "Medium Helmet", "Samurai Helmet", "Knight Helmet", "Dark Knight Helmet",
            -- Chestplates
            "Light Chestplate", "Medium Chestplate", "Samurai Chestplate", "Knight Chestplate", "Dark Knight Chestplate",
            -- Leggings
            "Light Leggings", "Medium Leggings", "Samurai Leggings", "Knight Leggings", "Dark Knight Leggings"
        }
    end

    local selectedArmorToSell = {}
    local sellArmorEnabled = false
    local sellArmorConnection = nil

    ArmorGroup:Dropdown({
        Title = "Select Armor to Sell",
        Options = allArmor,
        Multi = true,
        CallBack = function(selected)
            selectedArmorToSell = {}
            if type(selected) == "table" then
                for _, armor in ipairs(selected) do
                    selectedArmorToSell[armor] = true
                end
            end
        end
    })

    local function startSellArmor()
        sellArmorConnection = task.spawn(function()
            while sellArmorEnabled do
                pcall(function()
                    local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                    local replica = PlayerController.Replica
                    
                    if not replica then
                        return
                    end
                    if not replica.Data then
                        return
                    end
                    if not replica.Data.Inventory then
                        return
                    end
                    if not replica.Data.Inventory.Equipments then
                        return
                    end
                    
                    -- Build basket of armor to sell (using GUIDs)
                    local basket = {}
                    local hasArmorToSell = false
                    
                    for _, equipment in pairs(replica.Data.Inventory.Equipments) do
                        if equipment and equipment.GUID and equipment.Type and selectedArmorToSell[equipment.Type] then
                            basket[equipment.GUID] = true
                            hasArmorToSell = true
                        end
                    end
                    
                    if hasArmorToSell then
                        -- Sell the armor directly
                        pcall(function()
                            local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
                            local args = {
                                "SellConfirm",
                                {
                                    Basket = basket
                                }
                            }
                            DialogueService:WaitForChild("RF"):WaitForChild("RunCommand"):InvokeServer(unpack(args))
                            
                            -- Clear dialogue state
                            clearDialogueState()
                            
                            if Notifier then
                                local totalArmor = 0
                                for _ in pairs(basket) do
                                    totalArmor = totalArmor + 1
                                end
                                Notifier.new({ Title = "Armor Sold", Content = string.format("Sold %d armor", totalArmor), Duration = 2, Icon = "95448792622941" })
                            end
                        end)
                        
                        task.wait(0.2)
                        
                        -- Clear dialogue again
                        clearDialogueState()
                    end
                end)
                
                -- Wait before checking again
                task.wait(3)
            end
            -- Sell loop ended
        end)
    end
    
    local function stopSellArmor()
        sellArmorEnabled = false
        if sellArmorConnection then
            task.cancel(sellArmorConnection)
            sellArmorConnection = nil
        end
        
        -- Clear dialogue state
        clearDialogueState()
    end
    
    ArmorGroup:Toggle({
        Title = "Sell Selected Armor",
        Value = false,
        CallBack = function(v)
            sellArmorEnabled = v
            if v then
                startSellArmor()
            else
                stopSellArmor()
            end
        end
    })

end

-- Automatic sell NPC visit when script executes
local function visitSellNPC()
    local player = game:GetService("Players").LocalPlayer
    local character = player.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local RunService = game:GetService("RunService")

    local originalCFrame = hrp.CFrame

    local sellCFrame
    local undergroundHeight
    if game.PlaceId == 129009554587176 then
        -- World 2: Forgotten Kingdom
        sellCFrame = CFrame.new(-140.06, 21.30, -26.24)
        undergroundHeight = -25.33
    else
        -- World 1: Stonewake's Cross
        sellCFrame = CFrame.new(-112.75, 37.52, -37.29)
        undergroundHeight = -72.79
    end
    
    -- Helper: Allow anti-teleport bypass
    local function bypassAntiTeleport(seconds)
        if getgenv().allowMovement then
            getgenv().allowMovement(seconds)
        end
    end
    
    -- Helper: Enable noclip
    local noclipConn = nil
    local function enableNoclip()
        if noclipConn then return end
        noclipConn = RunService.Stepped:Connect(function()
            pcall(function()
                local char = player.Character
                if not char then return end
                local humanoid = char:FindFirstChild("Humanoid")
                if humanoid then humanoid.PlatformStand = false end
                for _, part in pairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = false
                    end
                end
            end)
        end)
    end
    
    local function disableNoclip()
        if noclipConn then
            noclipConn:Disconnect()
            noclipConn = nil
        end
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
    end
    
    -- Helper: Smooth move using RunService.Heartbeat (keeps height and stays smooth)
    local function moveSmoothTo(targetCFrame, maxSpeed)
        maxSpeed = maxSpeed or 50
        bypassAntiTeleport( (targetCFrame.Position - hrp.Position).Magnitude / maxSpeed + 1 )

        local arrived = false
        local conn
        conn = RunService.Heartbeat:Connect(function(dt)
            pcall(function()
                if not hrp or not hrp.Parent then
                    if conn then conn:Disconnect() end
                    arrived = true
                    return
                end

                local currentPos = hrp.Position
                local targetPos = targetCFrame.Position

                -- Move in straight line toward target while preserving Y from targetCFrame
                local dir = targetPos - currentPos
                local dist = dir.Magnitude
                if dist <= 1 then
                    hrp.CFrame = targetCFrame
                    hrp.Velocity = Vector3.new(0,0,0)
                    hrp.AssemblyLinearVelocity = Vector3.new(0,0,0)
                    if conn then conn:Disconnect() end
                    arrived = true
                    return
                end

                local step = math.min(maxSpeed * dt, dist)
                local newPos = currentPos + dir.Unit * step

                -- Keep the target Y so movement stays at the desired height
                newPos = Vector3.new(newPos.X, targetPos.Y, newPos.Z)

                hrp.CFrame = CFrame.new(newPos, targetPos)
                hrp.Velocity = Vector3.new(0,0,0)
                hrp.AssemblyLinearVelocity = Vector3.new(0,0,0)
            end)
        end)

        -- Block until arrival to preserve previous flow (like the old tween)
        while not arrived do
            task.wait()
        end
    end
    
    -- Helper: Instant teleport with anti-teleport bypass
    local function teleportTo(targetCFrame)
        bypassAntiTeleport(0.5)
        hrp.CFrame = targetCFrame
        hrp.Velocity = Vector3.new(0, 0, 0)
        hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        task.wait(0.1)
    end
    
    -- Helper function to check if dialogue UI is open
    local function isDialogueOpen()
        local playerGui = player:FindFirstChild("PlayerGui")
        if not playerGui then return false end
        
        for _, gui in pairs(playerGui:GetChildren()) do
            if gui:IsA("ScreenGui") then
                local name = gui.Name:lower()
                if name:find("dialogue") or name:find("dialog") then
                    if gui.Enabled then return true end
                end
                for _, child in pairs(gui:GetDescendants()) do
                    if child:IsA("Frame") and child.Visible then
                        local childName = child.Name:lower()
                        if childName:find("dialogue") or childName:find("dialog") or childName:find("npc") then
                            return true
                        end
                    end
                end
            end
        end
        return false
    end
    
    -- Calculate distance to NPC
    local distanceToNPC = (sellCFrame.Position - hrp.Position).Magnitude
    
    enableNoclip()
    
    if distanceToNPC < 90 then
        -- Close enough - teleport directly
        teleportTo(sellCFrame)
    else
        -- Far away - use underground route
        -- Step 1: Teleport down to underground height
        local undergroundStart = CFrame.new(hrp.Position.X, undergroundHeight, hrp.Position.Z)
        teleportTo(undergroundStart)
        
        -- Step 2: Smooth-move underground toward NPC position
        local undergroundTarget = CFrame.new(sellCFrame.Position.X, undergroundHeight, sellCFrame.Position.Z)
        moveSmoothTo(undergroundTarget, 50)
        
        -- Step 3: Teleport up to NPC
        teleportTo(sellCFrame)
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
    
    -- Wait for dialogue to open (max 3 seconds timeout)
    local dialogueOpened = false
    local startTime = tick()
    while tick() - startTime < 3 do
        if isDialogueOpen() then
            dialogueOpened = true
            break
        end
        task.wait(0.1)
    end
    
    -- Once dialogue is detected (or timeout), wait 0.5 seconds then close
    if dialogueOpened then
        task.wait(0.5)
    end
    
    pcall(function()
        local DialogueService = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DialogueService")
        DialogueService:WaitForChild("RE"):WaitForChild("DialogueEvent"):FireServer("Closed")
    end)
    
    task.wait(0.2)
    
    -- Return to original position
    if distanceToNPC < 90 then
        -- Was close - teleport directly back
        teleportTo(originalCFrame)
    else
        -- Was far - use underground route back
        -- Step 1: Teleport down to underground
        local undergroundNPC = CFrame.new(sellCFrame.Position.X, undergroundHeight, sellCFrame.Position.Z)
        teleportTo(undergroundNPC)
        
        -- Step 2: Smooth-move underground toward original position
        local undergroundOriginal = CFrame.new(originalCFrame.Position.X, undergroundHeight, originalCFrame.Position.Z)
        moveSmoothTo(undergroundOriginal, 50)
        
        -- Step 3: Teleport up to original position
        teleportTo(originalCFrame)
    end
    
    disableNoclip()
end

-- Execute the sell NPC visit automatically when script runs
if game:GetService("Players").LocalPlayer then
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local flagName = "ItemTabSellRoutineRan"
    local sellFlag = ReplicatedStorage:FindFirstChild(flagName)
    if not sellFlag then
        sellFlag = Instance.new("BoolValue")
        sellFlag.Name = flagName
        sellFlag.Value = false
        sellFlag.Parent = ReplicatedStorage
    end

    if not sellFlag.Value then
        sellFlag.Value = true
        pcall(function()
            visitSellNPC()
        end)
    end
end

return initItemTab