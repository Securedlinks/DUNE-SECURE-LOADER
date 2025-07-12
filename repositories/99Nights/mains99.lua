-- Script using Obsedian library with 2 tabs: Main and UI Settings
-- Main tab is empty, UI Settings tab contains all UI settings from Obsedian example

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

Library.ForceCheckbox = false
Library.ShowToggleFrameInKeybinds = true

local Window = Library:CreateWindow({
	Title = "RE:FACTOR",
	Footer = "Made By Micheal Doxins",
	Icon = 137010157074208,
	NotifySide = "Right",
	ShowCustomCursor = true,
})

-- Create tabs
local Tabs = {
	Main = Window:AddTab("Main", "user"),
	["UI Settings"] = Window:AddTab("UI Settings", "settings"),
	Items = Window:AddTab("Items", "box"), -- New Items tab
	Visuals = Window:AddTab("Visuals", "eye"), -- New Visuals tab
	Teleport = Window:AddTab("Teleport", "star"), -- New Teleport tab
}

-- Main tab - Kill Aura functionality
local KillAuraGroup = Tabs.Main:AddLeftGroupbox("Kill Aura", "zap")

-- Variables for Kill Aura
local KillAuraEnabled = false
local KillAuraRange = 50

-- Animal names to target
local AnimalNames = {
    "Wolf",
    "Bunny", 
    "AlphaWolf",
    "Alpha Wolf",
    "Rabbit",
    "Hare"
}

-- Function to get player's tool
local function GetPlayerTool()
    local player = game.Players.LocalPlayer
    if not player:FindFirstChild("Inventory") then return nil end

    -- Try to find any axe or weapon in inventory
    local tools = {"Old Axe", "Axe", "Iron Axe", "Steel Axe", "Diamond Axe", "Knife", "Sword"}
    for _, toolName in pairs(tools) do
        local tool = player.Inventory:FindFirstChild(toolName)
        if tool then
            return tool
        end
    end

    -- If no specific tool found, get the first tool in inventory
    for _, tool in pairs(player.Inventory:GetChildren()) do
        if tool:IsA("Tool") or tool:IsA("Folder") then
            return tool
        end
    end

    return nil
end

-- Function to check if object is an animal
local function IsAnimal(obj)
    if not obj then return false end

    local objName = obj.Name:lower()
    for _, animalName in pairs(AnimalNames) do
        if objName:find(animalName:lower()) then
            return true
        end
    end

    return false
end

-- Function to get nearby animals
local function GetNearbyAnimals()
    local player = game.Players.LocalPlayer
    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        return {}
    end

    local playerPosition = player.Character.HumanoidRootPart.Position
    local nearbyAnimals = {}

    -- Check workspace.Characters folder first
    if workspace:FindFirstChild("Characters") then
        for _, animal in pairs(workspace.Characters:GetChildren()) do
            if IsAnimal(animal) and animal:FindFirstChild("HumanoidRootPart") then
                local distance = (animal.HumanoidRootPart.Position - playerPosition).Magnitude
                if distance <= KillAuraRange then
                    table.insert(nearbyAnimals, animal)
                end
            end
        end
    end

    -- Also check direct workspace children
    for _, animal in pairs(workspace:GetChildren()) do
        if IsAnimal(animal) and animal:FindFirstChild("HumanoidRootPart") then
            local distance = (animal.HumanoidRootPart.Position - playerPosition).Magnitude
            if distance <= KillAuraRange then
                table.insert(nearbyAnimals, animal)
            end
        end
    end

    return nearbyAnimals
end

-- Function to attack an animal using the proper remote
local function AttackAnimal(animal)
    if not animal or not animal:FindFirstChild("HumanoidRootPart") then return false end

    local player = game.Players.LocalPlayer
    local tool = GetPlayerTool()

    if not tool then
        Library:Notify({
            Title = "Kill Aura",
            Description = "No weapon found in inventory!",
            Time = 3,
        })
        return false
    end

    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        return false
    end

    -- Generate a unique ID (similar to the one you found)
    local uniqueId = tostring(math.random(10, 99)) .. "_" .. tostring(tick()):gsub("%.", "")

    -- Get the animal's position for CFrame
    local animalPosition = animal.HumanoidRootPart.Position
    local playerPosition = player.Character.HumanoidRootPart.Position

    -- Create CFrame looking at the animal
    local lookDirection = (animalPosition - playerPosition).Unit
    local attackCFrame = CFrame.lookAt(playerPosition, animalPosition)

    -- Prepare arguments for the remote call
    local args = {
        animal,  -- Target animal
        tool,    -- Player's weapon
        uniqueId, -- Unique ID
        attackCFrame -- Attack position and direction
    }

    -- Call the ToolDamageObject remote
    local success, result = pcall(function()
        return game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("ToolDamageObject"):InvokeServer(unpack(args))
    end)

    return success
end

-- Main Kill Aura loop
local function KillAuraLoop()
    while KillAuraEnabled do
        local nearbyAnimals = GetNearbyAnimals()

        for _, animal in pairs(nearbyAnimals) do
            if animal and animal.Parent then
                AttackAnimal(animal)
                wait(0.1) -- Small delay between attacks
            end
        end

        wait(0.2) -- Delay before next scan
    end
end

-- Toggle for Kill Aura
KillAuraGroup:AddToggle("KillAuraToggle", {
    Text = "Kill Aura",
    Default = false,
    Tooltip = "Automatically attacks nearby targets with Humanoid using the proper game mechanics",
    Callback = function(Value)
        KillAuraEnabled = Value

        if Value then
            -- Check if player has a tool
            local tool = GetPlayerTool()
            if not tool then
                Library:Notify({
                    Title = "Kill Aura",
                    Description = "No weapon found! Get an axe or other tool first.",
                    Time = 4,
                })
                Toggles.KillAuraToggle:SetValue(false)
                return
            end

            -- Start Kill Aura
            task.spawn(KillAuraLoop)

            Library:Notify({
                Title = "Kill Aura",
                Description = "Kill Aura enabled with " .. tool.Name,
                Time = 3,
            })
        else
            Library:Notify({
                Title = "Kill Aura", 
                Description = "Kill Aura disabled",
                Time = 2,
            })
        end
    end,
})

-- Range slider for Kill Aura
KillAuraGroup:AddSlider("KillAuraRange", {
    Text = "Kill Aura Range",
    Default = 50,
    Min = 10,
    Max = 200,
    Rounding = 1,
    Tooltip = "Range in studs to detect and attack animals",
    Callback = function(Value)
        KillAuraRange = Value
    end,
})

-- Button to manually attack nearby animals
KillAuraGroup:AddButton({
    Text = "Attack Nearby Animals",
    Func = function()
        local nearbyAnimals = GetNearbyAnimals()
        local count = 0
        local tool = GetPlayerTool()

        if not tool then
            Library:Notify({
                Title = "Kill Aura",
                Description = "No weapon found in inventory!",
                Time = 3,
            })
            return
        end

        for _, animal in pairs(nearbyAnimals) do
            if animal and animal.Parent then
                if AttackAnimal(animal) then
                    count = count + 1
                end
                wait(0.1)
            end
        end

        Library:Notify({
            Title = "Kill Aura",
            Description = "Attacked " .. count .. " nearby animals with " .. tool.Name,
            Time = 3,
        })
    end,
    Tooltip = "Manually attack all nearby animals once using proper game mechanics",
})

-- Chest functionality
local ChestGroup = Tabs.Main:AddLeftGroupbox("Chest", "box")

-- Variables for Auto Open Chest
local AutoOpenChestEnabled = false

-- Function to find and open all item chests
local function FindAndOpenAllChests()
    local chestsOpened = 0
    local remoteEvent = game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("RequestOpenItemChest")

    -- Function to scan a container for chests
    local function scanForChests(container)
        if not container then return end

        for _, obj in pairs(container:GetChildren()) do
            -- Check if this is an Item Chest (matches pattern "Item Chest" + optional numbers)
            if string.match(obj.Name, "^Item Chest%d*$") and (obj:IsA("BasePart") or obj:IsA("Model")) then
                -- Check if the chest is already opened
                local isOpened = obj:GetAttribute("888785720BOpened")
                if not isOpened then  -- Only open if not already opened
                    local args = {obj}
                    pcall(function()
                        remoteEvent:FireServer(unpack(args))
                        chestsOpened = chestsOpened + 1
                    end)
                end
            end
        end
    end

    -- Scan workspace.Items (primary location)
    if workspace:FindFirstChild("Items") then
        scanForChests(workspace.Items)
    end

    -- Also scan direct workspace children (secondary location)
    scanForChests(workspace)

    return chestsOpened
end

-- Main Auto Open Chest loop
local function AutoOpenChestLoop()
    while AutoOpenChestEnabled do
        pcall(function()
            local chestsOpened = FindAndOpenAllChests()
            if chestsOpened > 0 then
                Library:Notify({
                    Title = "Auto Open Chest",
                    Description = "Opened " .. chestsOpened .. " chests",
                    Time = 2,
                })
            end
        end)
        wait(2) -- Slightly longer delay to avoid spamming
    end
end

-- Toggle for Auto Open Chest
ChestGroup:AddToggle("AutoOpenChestToggle", {
    Text = "Auto Open Chest",
    Default = false,
    Tooltip = "Automatically opens all item chests in the game",
    Callback = function(Value)
        AutoOpenChestEnabled = Value

        if Value then
            -- Start Auto Open Chest
            task.spawn(AutoOpenChestLoop)

            Library:Notify({
                Title = "Auto Open Chest",
                Description = "Auto Open Chest enabled - will open all chests automatically",
                Time = 3,
            })
        else
            Library:Notify({
                Title = "Auto Open Chest", 
                Description = "Auto Open Chest disabled",
                Time = 2,
            })
        end
    end,
})

-- Button to manually find and open all chests
ChestGroup:AddButton({
    Text = "Open All Chests Now",
    Func = function()
        local chestsOpened = FindAndOpenAllChests()

        if chestsOpened > 0 then
            Library:Notify({
                Title = "Chest Opener",
                Description = "Successfully opened " .. chestsOpened .. " chests",
                Time = 3,
            })
        else
            Library:Notify({
                Title = "Chest Opener",
                Description = "No unopened chests found",
                Time = 3,
            })
        end
    end,
    Tooltip = "Immediately find and open all available chests",
})

-- Move Logs functionality
local MoveLogsGroup = Tabs.Main:AddRightGroupbox("Move Logs", "package")

-- Variables for Move Logs
local MoveLogsEnabled = false
local LogMoveConnection = nil

-- Function to get the Center location
local function GetCenterLocation()
    local center = nil

    -- Try to find Center in workspace.Map.Campground
    if workspace:FindFirstChild("Map") and 
       workspace.Map:FindFirstChild("Campground") and 
       workspace.Map.Campground:FindFirstChild("Center") then
        center = workspace.Map.Campground.Center
    end

    -- Fallback: search other locations
    if not center then
        -- Try workspace.Map
        if workspace:FindFirstChild("Map") then
            for _, obj in pairs(workspace.Map:GetDescendants()) do
                if obj.Name == "Center" then
                    center = obj
                    break
                end
            end
        end

        -- Try direct workspace search
        if not center then
            for _, obj in pairs(workspace:GetDescendants()) do
                if obj.Name == "Center" then
                    center = obj
                    break
                end
            end
        end
    end

    return center
end

-- Function to get Center position
local function GetCenterPosition()
    local center = GetCenterLocation()

    if not center then
        return nil
    end

    -- Get position from the center object
    if center:IsA("Part") or center:IsA("MeshPart") then
        return center.Position
    elseif center:IsA("Model") then
        -- Try GetPivot first
        local success, pivot = pcall(function()
            return center:GetPivot().Position
        end)
        if success and pivot then
            return pivot
        end

        -- Try PrimaryPart
        if center.PrimaryPart then
            return center.PrimaryPart.Position
        end

        -- Find any Part in the model
        for _, child in pairs(center:GetDescendants()) do
            if child:IsA("BasePart") then
                return child.Position
            end
        end
    end

    return nil
end

-- Function to find all logs
local function FindAllLogs()
    local logs = {}

    -- Search in workspace.Items for Log objects
    if workspace:FindFirstChild("Items") then
        for _, obj in pairs(workspace.Items:GetChildren()) do
            if obj.Name == "Log" then
                table.insert(logs, obj)
            end
        end
    end

    -- Also search direct workspace children
    for _, obj in pairs(workspace:GetChildren()) do
        if obj.Name == "Log" then
            table.insert(logs, obj)
        end
    end

    return logs
end

-- Function to properly move a single log to center using game's drag system with gradual movement
local function MoveLogToCenter(log, centerPosition)
    if not log or not log.Parent or not centerPosition then
        return false
    end

    local player = game.Players.LocalPlayer
    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        return false
    end

    -- Get current log position
    local logPosition = nil
    if log:IsA("Model") then
        if log.PrimaryPart then
            logPosition = log.PrimaryPart.Position
        else
            -- Find any part in the model
            for _, child in pairs(log:GetChildren()) do
                if child:IsA("BasePart") then
                    logPosition = child.Position
                    break
                end
            end
            end
    elseif log:IsA("BasePart") then
        logPosition = log.Position
    end

    if not logPosition then
        return false
    end

    -- Calculate final position (closer to center but with variation)
    local finalOffset = Vector3.new(
        math.random(-3, 3), -- Random X offset
        1, -- Slight Y elevation to prevent clipping
        math.random(-3, 3)  -- Random Z offset
    )
    local finalPosition = centerPosition + finalOffset

    -- Use the proper drag system to move the log gradually
    local success = pcall(function()
        -- Step 1: Start dragging the log (tells server we're picking it up)
        local startDragArgs = {
            log -- The log we want to drag
        }
        game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("RequestStartDraggingItem"):FireServer(unpack(startDragArgs))

        -- Step 2: Give the server a moment to process the drag start
        task.wait(0.1)

        -- Step 3: Move log gradually from current position to 15 studs away from center, then to center
        local startPosition = logPosition
        local intermediatePosition = centerPosition + Vector3.new(
            math.random(-15, 15), -- 15 studs away in random direction
            1,
            math.random(-15, 15)
        )

        -- Phase 1: Move to intermediate position (15 studs from center)
        local steps1 = 8 -- Number of movement steps
        for i = 1, steps1 do
            if not log or not log.Parent then break end

            local progress = i / steps1
            local currentPos = startPosition:lerp(intermediatePosition, progress)

            if log:IsA("Model") then
                log:SetPrimaryPartCFrame(CFrame.new(currentPos))
            elseif log:IsA("BasePart") then
                log.CFrame = CFrame.new(currentPos)
            end

            task.wait(0.05) -- Small delay between steps for smooth movement
        end

        -- Step 4: Brief pause at intermediate position
        task.wait(0.2)

        -- Phase 2: Move slowly from intermediate position to final center position
        local steps2 = 12 -- More steps for slower final approach
        for i = 1, steps2 do
            if not log or not log.Parent then break end

            local progress = i / steps2
            local currentPos = intermediatePosition:lerp(finalPosition, progress)

            if log:IsA("Model") then
                log:SetPrimaryPartCFrame(CFrame.new(currentPos))
            elseif log:IsA("BasePart") then
                log.CFrame = CFrame.new(currentPos)
            end

            task.wait(0.08) -- Slower movement for final approach
        end

        -- Step 5: Final positioning and brief pause
        if log and log.Parent then
            if log:IsA("Model") then
                log:SetPrimaryPartCFrame(CFrame.new(finalPosition))
            elseif log:IsA("BasePart") then
                log.CFrame = CFrame.new(finalPosition)
            end
        end
        task.wait(0.2)

        -- Step 6: Stop dragging (tells server the log is now at the final position)
        local stopDragArgs = {
            log -- The same log we were dragging
        }
        game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("StopDraggingItem"):FireServer(unpack(stopDragArgs))

        -- Step 7: Wait for server to process the drop
        task.wait(0.15)
    end)

    return success
end

-- Function to move all logs to center
local function MoveAllLogsToCenter()
    local centerPosition = GetCenterPosition()

    if not centerPosition then
        Library:Notify({
            Title = "Move Logs",
            Description = "❌ Could not find Center location!",
            Time = 3,
        })
        return false
    end

    local logs = FindAllLogs()

    if #logs == 0 then
        Library:Notify({
            Title = "Move Logs",
            Description = "No logs found to move!",
            Time = 2,
        })
        return false
    end

    local movedCount = 0

    Library:Notify({
        Title = "Move Logs",
        Description = string.format("🪵 Starting gradual movement of %d logs (15 studs→center)...", #logs),
        Time = 2,
    })

    for _, log in pairs(logs) do
        if log and log.Parent then
            if MoveLogToCenter(log, centerPosition) then
                movedCount = movedCount + 1
            end
            task.wait(0.5) -- Brief delay between logs since movement is now internal
        end
    end

    Library:Notify({
        Title = "Move Logs",
        Description = string.format("✅ Successfully moved %d/%d logs with gradual movement! Should register as fuel.", movedCount, #logs),
        Time = 4,
    })

    return movedCount > 0
end

-- Auto move logs loop
local function AutoMoveLogsLoop()
    while MoveLogsEnabled do
        local logs = FindAllLogs()
        local centerPosition = GetCenterPosition()

        if centerPosition and #logs > 0 then
            local movedCount = 0

            for _, log in pairs(logs) do
                if not MoveLogsEnabled then break end

                if log and log.Parent then
                    if MoveLogToCenter(log, centerPosition) then
                        movedCount = movedCount + 1
                    end
                    task.wait(0.5) -- Brief delay since movement timing is now internal
                end
            end

            -- Show notification if logs were moved
            if movedCount > 0 then
                Library:Notify({
                    Title = "Move Logs",
                    Description = string.format("🪵 Moved %d logs with gradual movement!", movedCount),
                    Time = 2,
                })
            end
        end

        task.wait(3) -- Wait longer before next scan to prevent server spam
    end
end

-- Toggle to automatically move logs
MoveLogsGroup:AddToggle("MoveLogsToggle", {
    Text = "Auto Move Logs",
    Default = false,
    Tooltip = "Automatically move all logs to the Center location",
    Callback = function(Value)
        MoveLogsEnabled = Value

        if Value then
            -- Check if Center exists
            local centerPosition = GetCenterPosition()
            if not centerPosition then
                Library:Notify({
                    Title = "Move Logs",
                    Description = "❌ Center location not found! Make sure you're near the campground.",
                    Time = 4,
                })
                Toggles.MoveLogsToggle:SetValue(false)
                return
            end

            -- Start auto move loop
            task.spawn(AutoMoveLogsLoop)

            Library:Notify({
                Title = "Move Logs",
                Description = "🔄 Auto move logs enabled - logs will be moved to Center",
                Time = 3,
            })
        else
            Library:Notify({
                Title = "Move Logs",
                Description = "⏹️ Auto move logs disabled",
                Time = 2,
            })
        end
    end,
})

-- Auto Send All Meat to Center functionality
local MoveMeatEnabled = false

-- List of meat items that drop from animals
local MeatItems = {
    "Morsel",
    "Rabbits Foot",
    "Steak",
    "Meat"
}

-- Function to check if an item is meat
local function IsMeatItem(obj)
    if not obj then return false end

    local objName = obj.Name
    for _, meatName in pairs(MeatItems) do
        if objName == meatName or objName:find(meatName) then
            return true
        end
    end

    return false
end

-- Function to find all meat items
local function FindAllMeat()
    local meat = {}

    -- Search in workspace.Items for meat objects
    if workspace:FindFirstChild("Items") then
        for _, obj in pairs(workspace.Items:GetChildren()) do
            if IsMeatItem(obj) then
                table.insert(meat, obj)
            end
        end
    end

    -- Also search direct workspace children
    for _, obj in pairs(workspace:GetChildren()) do
        if IsMeatItem(obj) then
            table.insert(meat, obj)
        end
    end

    return meat
end

-- Function to move a single meat item to center
local function MoveMeatToCenter(meat, centerPosition)
    if not meat or not meat.Parent or not centerPosition then
        return false
    end

    -- Determine the primary part we will manipulate
    local meatPart = nil
    if meat:IsA("BasePart") then
        meatPart = meat
    elseif meat:IsA("Model") then
        meatPart = meat.PrimaryPart
        if not meatPart then
            for _, child in pairs(meat:GetDescendants()) do
                if child:IsA("BasePart") then
                    meatPart = child
                    break
                end
            end
        end
    end
    if not meatPart then return false end

    -- Record starting position
    local startPosition = meatPart.Position

    -- Final position (small random offset around center to make a neat stack)
    local finalOffset = Vector3.new(math.random(-1, 1), 1, math.random(-1, 1))
    local finalPosition = centerPosition + finalOffset

    -- Intermediate position roughly 15 studs away in a random direction
    local intermediatePosition = centerPosition + Vector3.new(math.random(-15, 15), 1, math.random(-15, 15))

    -- Wrap in pcall so script never crashes
    local success = pcall(function()
        -- Start dragging so server registers item movement (same remote used for logs)
        game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("RequestStartDraggingItem"):FireServer(meat)
        task.wait(0.1)

        -- Phase 1: Move from current spot to 15-stud ring
        local steps1 = 6
        for i = 1, steps1 do
            local pos = startPosition:Lerp(intermediatePosition, i/steps1)
            if meat:IsA("Model") then
                meat:SetPrimaryPartCFrame(CFrame.new(pos))
            else
                meatPart.CFrame = CFrame.new(pos)
            end
            task.wait(0.05)
        end

        task.wait(0.15)

        -- Phase 2: Slow approach to final center stack
        local steps2 = 10
        for i = 1, steps2 do
            local pos = intermediatePosition:Lerp(finalPosition, i/steps2)
            if meat:IsA("Model") then
                meat:SetPrimaryPartCFrame(CFrame.new(pos))
            else
                meatPart.CFrame = CFrame.new(pos)
            end
            task.wait(0.07)
        end

        -- Ensure final placement
        if meat:IsA("Model") then
            meat:SetPrimaryPartCFrame(CFrame.new(finalPosition))
        else
            meatPart.CFrame = CFrame.new(finalPosition)
        end
        task.wait(0.1)

        -- Stop dragging
        game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("StopDraggingItem"):FireServer(meat)
        task.wait(0.1)
    end)

    return success
end

-- Auto move meat loop
local function AutoMoveMeatLoop()
    while MoveMeatEnabled do
        local meat = FindAllMeat()
        local centerPosition = GetCenterPosition()

        if centerPosition and #meat > 0 then
            for _, meatItem in pairs(meat) do
                if not MoveMeatEnabled then break end

                if meatItem and meatItem.Parent then
                    MoveMeatToCenter(meatItem, centerPosition)
                    task.wait(0.5) -- Slight delay between items to mimic log behaviour
                end
            end
        end

        task.wait(2) -- Longer delay before next scan to reduce server stress
    end
end

-- Toggle to automatically move meat
MoveLogsGroup:AddToggle("MoveMeatToggle", {
    Text = "Auto Send All Meat to Center",
    Default = false,
    Tooltip = "Automatically move all meat drops to the Center location",
    Callback = function(Value)
        MoveMeatEnabled = Value

        if Value then
            -- Check if Center exists
            local centerPosition = GetCenterPosition()
            if not centerPosition then
                Library:Notify({
                    Title = "Move Meat",
                    Description = "❌ Center location not found! Make sure you're near the campground.",
                    Time = 4,
                })
                Toggles.MoveMeatToggle:SetValue(false)
                return
            end

            -- Start auto move loop
            task.spawn(AutoMoveMeatLoop)

            Library:Notify({
                Title = "Move Meat",
                Description = "🥩 Auto move meat enabled - meat will be sent to Center",
                Time = 3,
            })
        else
            Library:Notify({
                Title = "Move Meat",
                Description = "⏹️ Auto move meat disabled",
                Time = 2,
            })
        end
    end,
})

-- Eat functionality
local EatGroup = Tabs.Main:AddLeftGroupbox("Eat", "utensils")

-- Variables for Eat
local EatEnabled = false

-- Function to check if an item is a cooked food item
local function IsCookedItem(obj)
    if not obj then return false end

    local objName = obj.Name
    -- Check if the item name contains "Cooked"
    return objName:find("Cooked") ~= nil
end

-- Function to find all cooked items
local function FindAllCookedItems()
    local cookedItems = {}

    -- Search in workspace.Items for cooked food objects
    if workspace:FindFirstChild("Items") then
        for _, obj in pairs(workspace.Items:GetChildren()) do
            if IsCookedItem(obj) then
                table.insert(cookedItems, obj)
            end
        end
    end

    -- Also search direct workspace children
    for _, obj in pairs(workspace:GetChildren()) do
        if IsCookedItem(obj) then
            table.insert(cookedItems, obj)
        end
    end

    return cookedItems
end

-- Function to eat a single cooked item
local function EatCookedItem(item)
    if not item or not item.Parent then
        return false
    end

    local player = game.Players.LocalPlayer
    if not player.Character or not player.Character:FindFirstChild("Head") then
        return false
    end

    -- Call the RequestConsumeItem remote with the item
    local success1 = pcall(function()
        local args = {
            item -- Pass the actual item to consume
        }
        game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("RequestConsumeItem"):InvokeServer(unpack(args))
    end)

    -- Play the eating sound
    local success2 = pcall(function()
        local args = {
            "FireAllClients",
            "Eat",
            {
                Instance = player.Character:WaitForChild("Head"),
                Volume = 0.15
            }
        }
        game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("ReplicateSound"):FireServer(unpack(args))
    end)

    return success1 and success2
end

-- Auto eat loop
local function AutoEatLoop()
    while EatEnabled do
        local cookedItems = FindAllCookedItems()

        if #cookedItems > 0 then
            local eatenCount = 0

            for _, item in pairs(cookedItems) do
                if not EatEnabled then break end

                if item and item.Parent then
                    if EatCookedItem(item) then
                        eatenCount = eatenCount + 1
                    end
                    task.wait(0.5) -- Wait between eating items
                end
            end

            if eatenCount > 0 then
                Library:Notify({
                    Title = "Eat",
                    Description = string.format("🍖 Ate %d cooked items!", eatenCount),
                    Time = 2,
                })
            end
        end

        task.wait(1) -- Wait before next scan
    end
end

-- Toggle for Eat
EatGroup:AddToggle("EatToggle", {
    Text = "Auto Eat Cooked Items",
    Default = false,
    Tooltip = "Automatically eat all items with 'Cooked' in their name",
    Callback = function(Value)
        EatEnabled = Value

        if Value then
            -- Start auto eat loop
            task.spawn(AutoEatLoop)

            Library:Notify({
                Title = "Eat",
                Description = "🍽️ Auto eat cooked items enabled",
                Time = 3,
            })
        else
            Library:Notify({
                Title = "Eat",
                Description = "⏹️ Auto eat disabled",
                Time = 2,
            })
        end
    end,
})

-- Button to manually eat all cooked items once
EatGroup:AddButton({
    Text = "Eat All Cooked Items",
    Func = function()
        local cookedItems = FindAllCookedItems()

        if #cookedItems == 0 then
            Library:Notify({
                Title = "Eat",
                Description = "No cooked items found to eat!",
                Time = 2,
            })
            return
        end

        local eatenCount = 0

        for _, item in pairs(cookedItems) do
            if item and item.Parent then
                if EatCookedItem(item) then
                    eatenCount = eatenCount + 1
                end
                task.wait(0.2) -- Small delay between eating
            end
        end

        Library:Notify({
            Title = "Eat",
            Description = string.format("🍖 Manually ate %d/%d cooked items!", eatenCount, #cookedItems),
            Time = 3,
        })
    end,
    Tooltip = "Manually eat all cooked items in the area once",
})

-- Simple Tree Chopping functionality
local TreeGroup = Tabs.Main:AddRightGroupbox("Tree", "tree-pine")

-- Tree chopping variables
local TreeChopEnabled = false
local SelectedTreeTypes = {} -- Store selected tree types
local TreeChopRadius = 100 -- Radius in studs for tree detection
local RadiusVisualization = nil -- Visual indicator for radius
local RadiusUpdateConnection = nil -- Connection for updating radius position

-- Function to create/update radius visualization
local function UpdateRadiusVisualization()
    local player = game.Players.LocalPlayer
    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        return
    end

    -- Remove existing visualization and connection
    if RadiusVisualization then
        RadiusVisualization:Destroy()
        RadiusVisualization = nil
    end
    if RadiusUpdateConnection then
        RadiusUpdateConnection:Disconnect()
        RadiusUpdateConnection = nil
    end

    -- Create new visualization
    local rootPart = player.Character.HumanoidRootPart
    local radiusBox = Instance.new("Part")
    radiusBox.Name = "TreeChopRadiusBox"
    radiusBox.Size = Vector3.new(TreeChopRadius * 2, 1, TreeChopRadius * 2)
    radiusBox.CFrame = CFrame.new(rootPart.Position.X, rootPart.Position.Y - 2, rootPart.Position.Z)
    radiusBox.Anchored = true
    radiusBox.CanCollide = false
    radiusBox.Transparency = 0.8
    radiusBox.Color = Color3.new(0, 1, 0) -- Green color
    radiusBox.TopSurface = Enum.SurfaceType.Smooth
    radiusBox.BottomSurface = Enum.SurfaceType.Smooth
    radiusBox.Parent = workspace

    -- Add selection box outline
    local selectionBox = Instance.new("SelectionBox")
    selectionBox.Adornee = radiusBox
    selectionBox.Color3 = Color3.new(0, 1, 0)
    selectionBox.LineThickness = 0.2
    selectionBox.Transparency = 0.5
    selectionBox.Parent = radiusBox

    RadiusVisualization = radiusBox

    -- Connect to heartbeat to update position
    RadiusUpdateConnection = game:GetService("RunService").Heartbeat:Connect(function()
        if RadiusVisualization and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            local newPosition = player.Character.HumanoidRootPart.Position
            RadiusVisualization.CFrame = CFrame.new(newPosition.X, newPosition.Y - 2, newPosition.Z)
            -- Update size in case radius changed
            RadiusVisualization.Size = Vector3.new(TreeChopRadius * 2, 1, TreeChopRadius * 2)
        end
    end)
end

-- Function to hide radius visualization
local function HideRadiusVisualization()
    if RadiusVisualization then
        RadiusVisualization:Destroy()
        RadiusVisualization = nil
    end
    if RadiusUpdateConnection then
        RadiusUpdateConnection:Disconnect()
        RadiusUpdateConnection = nil
    end
end

-- Function to get current selected tree types
local function UpdateSelectedTreeTypes()
    SelectedTreeTypes = {}
    local dropdownValue = Options.TreeTypeSelector.Value

    if dropdownValue then
        for itemName, isSelected in pairs(dropdownValue) do
            if isSelected then
                table.insert(SelectedTreeTypes, itemName)
            end
        end
    end
end

-- Add multi-select dropdown for tree types
TreeGroup:AddDropdown("TreeTypeSelector", {
    Values = {"SmallTree", "Big Tree"},
    Default = 1,
    Multi = true,
    Text = "Select Tree Types to Chop",
    Tooltip = "Choose which tree types you want to auto-chop",
    Callback = function(Value)
        -- Value is a table where keys are selected items and values are true
        SelectedTreeTypes = {}
        local selectedNames = {}

        if Value then
            for itemName, isSelected in pairs(Value) do
                if isSelected then
                    table.insert(SelectedTreeTypes, itemName)
                    table.insert(selectedNames, itemName)
                end
            end
        end

        Library:Notify({
            Title = "Tree Chopper",
            Description = "Selected: " .. (#selectedNames > 0 and table.concat(selectedNames, ", ") or "None") .. " (Total: " .. #SelectedTreeTypes .. ")",
            Time = 2,
        })
    end,
})

-- Add radius slider for tree chopping
TreeGroup:AddSlider("TreeChopRadius", {
    Text = "Tree Chop Radius",
    Default = 100,
    Min = 25,
    Max = 500,
    Rounding = 1,
    Tooltip = "Radius in studs to detect and chop trees",
    Callback = function(Value)
        TreeChopRadius = Value
        -- Update visual indicator if it exists
        if RadiusVisualization then
            UpdateRadiusVisualization()
        end
    end,
})

-- Toggle to show/hide radius visualization
TreeGroup:AddToggle("ShowRadius", {
    Text = "Show Radius Box",
    Default = false,
    Tooltip = "Show visual radius indicator on the ground",
    Callback = function(Value)
        if Value then
            UpdateRadiusVisualization()
        else
            HideRadiusVisualization()
        end
    end,
})

-- Button to chop selected trees once
TreeGroup:AddButton({
    Text = "Auto Chop Wood",
    Func = function()
        -- Update selected tree types from dropdown
        UpdateSelectedTreeTypes()

        local trees = FindSelectedTrees()
        if #trees > 0 then
            local count = 0

            -- Show progress notification
            Library:Notify({
                Title = "Tree Chopper",
                Description = "Starting smart health-based chopping...",
                Time = 1,
            })

            local startTime = tick()

            -- Process trees with health monitoring
            for _, treeData in pairs(trees) do
                local tree = treeData.tree
                if tree and tree.Parent then
                    DestroyTreeSmart(tree, true) -- Show debug for manual chopping
                    count = count + 1
                end
            end

            local totalTime = tick() - startTime

            Library:Notify({
                Title = "Tree Chopper", 
                Description = string.format("Chopped %d trees in %.2fs within %.0f studs! (%.2fs/tree)", count, totalTime, TreeChopRadius, totalTime/count),
                Time = 3,
            })
        else
            Library:Notify({
                Title = "Tree Chopper",
                Description = string.format("No trees found within %.0f studs. Selected: %s", TreeChopRadius, table.concat(SelectedTreeTypes, ", ")),
                Time = 2,
            })
        end
    end,
    Tooltip = "Auto Chop Wood"
})

-- Smart function to chop one tree based on its actual health
local function ChopOneTree(tree)
    local player = game.Players.LocalPlayer
    local tool = player.Inventory:FindFirstChild("Old Axe") or 
                 player.Inventory:FindFirstChild("Iron Axe") or 
                 player.Inventory:FindFirstChild("Steel Axe") or
                 player.Inventory:FindFirstChild("Diamond Axe") or
                 player.Inventory:FindFirstChild("Axe")

    if not tool then
        return false
    end

    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        return false
    end

    -- Get the tree's position using the same method as FindNearestTree
    local treePosition = nil
    if tree:IsA("Model") then
        -- Try to get position using GetPivot (modern method)
        local success, pivot = pcall(function()
            return tree:GetPivot().Position
        end)
        if success and pivot then
            treePosition = pivot
        else
            -- Fallback: find the first Part/MeshPart in the model
            for _, child in pairs(tree:GetChildren()) do
                if child:IsA("Part") or child:IsA("MeshPart") then
                    treePosition = child.Position
                    break
                end
            end
        end
    elseif tree:IsA("Part") or tree:IsA("MeshPart") then
        treePosition = tree.Position
    end

    if not treePosition then
        return false
    end

    -- Create a CFrame facing the tree from the player's position
    local playerPosition = player.Character.HumanoidRootPart.Position

    -- Safety check: make sure both positions are valid
    if not playerPosition or not treePosition then
        return false
    end

    -- Safely create the CFrame
    local success, chopCFrame = pcall(function()
        local lookDirection = (treePosition - playerPosition).Unit
        return CFrame.lookAt(playerPosition, treePosition)
    end)

    if not success or not chopCFrame then
        -- Fallback to simple CFrame at tree position
        chopCFrame = CFrame.new(treePosition.X, treePosition.Y, treePosition.Z)
    end

    -- Create the exact same arguments as your example
    local args = {
        tree,  -- The tree object
        tool,  -- Your axe
        tostring(math.random(1,99)) .. "_" .. tostring(math.random(1000000,9999999)), -- Random ID like "3_8887857205"
        chopCFrame -- CFrame facing the tree from player position
    }

    -- Call the remote exactly like your example
    local success, result = pcall(function()
        return game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("ToolDamageObject"):InvokeServer(unpack(args))
    end)

    return success
end

-- HEALTH-BASED tree destruction function (hits tree until health = 0)
local function DestroyTreeSmart(tree, showDebug)
    if not tree or not tree.Parent then return false end

    -- Extra safety check to make sure ChopOneTree function exists
    if not ChopOneTree or type(ChopOneTree) ~= "function" then
        if showDebug then
            Library:Notify({
                Title = "Tree Chopper",
                Description = "⚠️ ChopOneTree function not available",
                Time = 2,
            })
        end
        return false
    end

    local startTime = tick()
    local initialHealth = nil
    local hitCount = 0
    local maxHits = 100 -- Safety limit to prevent infinite loops

    -- Get initial health
    local success, currentHealth = pcall(function()
        return tree:GetAttribute("Health")
    end)

    if not success or not currentHealth then
        -- Fallback: if we can't read health, assume it's destroyed after a few hits
        if showDebug then
                Library:Notify({
                    Title = "Tree Chopper",
                Description = "⚠️ Can't read tree health, using backup method",
                    Time = 2,
                })
        end

        -- Quick backup method - just hit a few times
        for hit = 1, 5 do
            if not tree or not tree.Parent then break end
            local success = pcall(function()
                ChopOneTree(tree)
            end)
            if not success then
                break
            end
            task.wait(0.01)
        end
        return true
    end

    initialHealth = currentHealth

    -- Hit the tree until health reaches 0 or tree is destroyed
    while currentHealth > 0 and tree.Parent and hitCount < maxHits do
        local success = pcall(function()
            return ChopOneTree(tree)
        end)
        success = success and true or false
        hitCount = hitCount + 1

        if success then
            task.wait(0.005) -- Very fast hitting - 200 hits/second max

            -- Check current health
            local success, newHealth = pcall(function()
                return tree:GetAttribute("Health")
            end)

            if success and newHealth then
                currentHealth = newHealth
            else
                -- If we can't read health, assume tree is destroyed
                break
            end
        else
            task.wait(0.01) -- Small delay on failed hit
        end

        -- Safety check: if tree is no longer in workspace, it's destroyed
        if not tree.Parent then
            break
        end
    end

    local totalTime = tick() - startTime

    -- Debug info (only show during manual chopping to avoid spam)
    if showDebug and initialHealth then
        Library:Notify({
            Title = "Tree Chopper",
            Description = string.format("Tree destroyed! %d→0 HP in %.2fs (%d hits)", 
                initialHealth, totalTime, hitCount),
            Time = 2,
        })
    end

    return true, totalTime, hitCount, initialHealth
end

-- Function to find all trees of selected types
local function FindSelectedTrees()
    local player = game.Players.LocalPlayer
    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        return {}
    end

    local playerPosition = player.Character.HumanoidRootPart.Position
    local foundTrees = {}

    -- Define tree categories - more comprehensive detection
    local treeCategories = {
        ["SmallTree"] = {"Small Tree", "SmallTree"},
        ["Big Tree"] = {
            "TreeBig1", "TreeBig2", "TreeBig3", "TreeBig4", "TreeBig5",
            "TreeBig6", "TreeBig7", "TreeBig8", "TreeBig9", "TreeBig10",
            "TreeBig", "Big Tree", "BigTree", "big tree"
        }
    }

    -- Build list of valid tree names based on selected types
    local validTreeNames = {}
    for _, selectedType in pairs(SelectedTreeTypes) do
        if treeCategories[selectedType] then
            for _, treeName in pairs(treeCategories[selectedType]) do
                table.insert(validTreeNames, treeName:lower()) -- Convert to lowercase for better matching
            end
        end
    end

    -- If no types selected, return empty
    if #validTreeNames == 0 then
        return {}
    end

    -- Function to check if object is a valid tree
    local function IsValidTree(obj)
        local objName = obj.Name:lower()
        for _, treeName in pairs(validTreeNames) do
            if objName == treeName or objName:find(treeName) then
                return true
            end
        end
        return false
    end

    -- Function to safely get position from any object
    local function GetObjectPosition(obj)
        local position = nil

        if obj:IsA("Model") then
            -- Method 1: Try GetPivot (modern method)
            local success, pivot = pcall(function()
                return obj:GetPivot().Position
            end)
            if success and pivot then
                return pivot
            end

            -- Method 2: Try PrimaryPart
            if obj.PrimaryPart then
                return obj.PrimaryPart.Position
            end

            -- Method 3: Find any Part/MeshPart/Union in the model
            for _, child in pairs(obj:GetDescendants()) do
                if child:IsA("BasePart") then
                    return child.Position
                end
            end
        elseif obj:IsA("BasePart") then
            -- If it's directly a part, use its position
            return obj.Position
        end

        return nil
    end

    -- Search function to scan any container for trees
    local function ScanForTrees(container, containerName)
        if not container then return end

        for _, obj in pairs(container:GetChildren()) do
            if IsValidTree(obj) then
                local treePosition = GetObjectPosition(obj)

                if treePosition then
                    local distance = (treePosition - playerPosition).Magnitude
                    if distance <= TreeChopRadius then
                        table.insert(foundTrees, {
                            tree = obj,
                            distance = distance,
                            location = containerName
                        })
                    end
                end
            end
        end

        -- Also recursively check subfolders
        for _, child in pairs(container:GetChildren()) do
            if child:IsA("Folder") or child:IsA("Model") then
                ScanForTrees(child, containerName .. "/" .. child.Name)
            end
        end
    end

    -- Search in multiple possible locations
    local searchLocations = {
        {workspace, "Workspace"},
        {workspace:FindFirstChild("Map"), "Map"},
        {workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Foliage"), "Map/Foliage"},
        {workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Landmarks"), "Map/Landmarks"},
        {workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Trees"), "Map/Trees"},
        {workspace:FindFirstChild("Trees"), "Trees"},
        {workspace:FindFirstChild("Landmarks"), "Landmarks"},
        {workspace:FindFirstChild("Objects"), "Objects"},
        {workspace:FindFirstChild("Environment"), "Environment"},
        {workspace:FindFirstChild("Foliage"), "Foliage"},
    }

    -- Scan all possible locations
    for _, locationData in pairs(searchLocations) do
        local container = locationData[1]
        local name = locationData[2]
        if container then
            ScanForTrees(container, name)
        end
    end

    -- Remove duplicates (same tree found in multiple scans)
    local uniqueTrees = {}
    local seenTrees = {}

    for _, treeData in pairs(foundTrees) do
        local treeId = tostring(treeData.tree)
        if not seenTrees[treeId] then
            seenTrees[treeId] = true
            table.insert(uniqueTrees, treeData)
        end
    end

    -- Sort trees by distance (nearest first)
    table.sort(uniqueTrees, function(a, b)
        return a.distance < b.distance
    end)

    return uniqueTrees
end

-- Add warning note about auto tree chopping being laggy
TreeGroup:AddLabel("⚠️ WARNING: Auto Chop Wood can be very laggy!")
TreeGroup:AddLabel("💡 Tip: Use for 20 seconds, then turn off and wait before using again")

TreeGroup:AddToggle("TreeChopToggle", {
    Text = "Auto Chop Wood",
    Default = false,
    Tooltip = "Auto Chop Wood - WARNING: Can be very laggy! Use for short periods only.",
    Callback = function(Value)
        TreeChopEnabled = Value

        if Value then
            -- Update selected tree types from dropdown
            UpdateSelectedTreeTypes()

            -- Check if any tree types are selected
            if #SelectedTreeTypes == 0 then
                Library:Notify({
                    Title = "Tree Chopper",
                    Description = "Please select tree types first! Currently selected: " .. tostring(#SelectedTreeTypes),
                    Time = 3,
                })
                Toggles.TreeChopToggle:SetValue(false)
                return
            end

            -- Start smart health-based tree chopping loop
            task.spawn(function()
                while TreeChopEnabled do
                    local trees = FindSelectedTrees()
                    if #trees > 0 then
                        -- Destroy all found trees using health monitoring
                        for _, treeData in pairs(trees) do
                            if not TreeChopEnabled then break end

                            local tree = treeData.tree
                            if tree and tree.Parent then
                                DestroyTreeSmart(tree, false) -- No debug spam for auto-chopping
                            end
                        end

                        -- Brief pause before scanning for new trees (trees respawn)
                        task.wait(0.5)
                    else
                        task.wait(2) -- Wait longer if no trees found
                    end
                end
            end)

            Library:Notify({
                Title = "Tree Chopper",
                Description = string.format("Auto chopping enabled: %s (%.0f stud radius)", table.concat(SelectedTreeTypes, ", "), TreeChopRadius),
                Time = 2,
            })
        else
            -- Hide radius visualization when auto chopping is disabled
            HideRadiusVisualization()

            Library:Notify({
                Title = "Tree Chopper",
                Description = "Auto tree chopping disabled",
                Time = 2,
            })
        end
    end,
})

-- Add Items tab UI (Guns and Armor groupbox, dropdown, and toggle/button)
local ItemsGroup = Tabs.Items:AddLeftGroupbox("Guns and Armor", "shield")

local GunsAndArmorList = {
    "Revolver",
    "Rifle",
    "Revolver Ammo",
    "Rifle Ammo",
    "Leather Body",
    "Iron Body",
    "Thorn Body"
}

local SelectedGunsAndArmor = {}

ItemsGroup:AddDropdown("GunsAndArmorDropdown", {
    Values = GunsAndArmorList,
    Default = 1,
    Multi = true,
    Text = "Select Guns and Armor",
    Tooltip = "Select which guns and armor to bring",
    Callback = function(Value)
        SelectedGunsAndArmor = {}
        if Value then
            for itemName, isSelected in pairs(Value) do
                if isSelected then
                    table.insert(SelectedGunsAndArmor, itemName)
                end
            end
        end
    end,
})

local function BringItemsToPlayer(itemNames)
    local player = game.Players.LocalPlayer
    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        Library:Notify({
            Title = "Guns and Armor",
            Description = "Player character not found!",
            Time = 2,
        })
        return
    end
    local playerPos = player.Character.HumanoidRootPart.Position
    local totalBrought = 0
    for _, itemName in ipairs(itemNames) do
        -- Search in workspace.Items first
        if workspace:FindFirstChild("Items") then
            for _, obj in pairs(workspace.Items:GetChildren()) do
                if obj.Name == itemName and (obj:IsA("BasePart") or obj:IsA("Model")) then
                    local movePos = playerPos + Vector3.new(math.random(-2,2), 2, math.random(-2,2))
                    pcall(function()
                        game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("RequestStartDraggingItem"):FireServer(obj)
                        task.wait(0.1)
                        if obj:IsA("Model") and obj.PrimaryPart then
                            obj:SetPrimaryPartCFrame(CFrame.new(movePos))
                        elseif obj:IsA("BasePart") then
                            obj.CFrame = CFrame.new(movePos)
                        end
                        task.wait(0.2)
                        game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("StopDraggingItem"):FireServer(obj)
                        task.wait(0.1)
                    end)
                    totalBrought = totalBrought + 1
                end
            end
        end
        -- Also search direct workspace children
        for _, obj in pairs(workspace:GetChildren()) do
            if obj.Name == itemName and (obj:IsA("BasePart") or obj:IsA("Model")) then
                local movePos = playerPos + Vector3.new(math.random(-2,2), 2, math.random(-2,2))
                pcall(function()
                    game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("RequestStartDraggingItem"):FireServer(obj)
                    task.wait(0.1)
                    if obj:IsA("Model") and obj.PrimaryPart then
                        obj:SetPrimaryPartCFrame(CFrame.new(movePos))
                    elseif obj:IsA("BasePart") then
                        obj.CFrame = CFrame.new(movePos)
                    end
                    task.wait(0.2)
                    game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("StopDraggingItem"):FireServer(obj)
                    task.wait(0.1)
                end)
                totalBrought = totalBrought + 1
            end
        end
    end
    Library:Notify({
        Title = "Items",
        Description = string.format("Brought %d items to player!", totalBrought),
        Time = 3,
    })
end

-- Helper: Loop to bring items while toggle is on
local BringItemsLoops = {}
local function StartBringingItemsLoop(toggleKey, getSelectedItems)
    BringItemsLoops[toggleKey] = true
    task.spawn(function()
        while BringItemsLoops[toggleKey] do
            local items = getSelectedItems()
            if #items > 0 then
                BringItemsToPlayer(items)
            end
            task.wait(1.5) -- Adjust delay as needed
        end
    end)
end
local function StopBringingItemsLoop(toggleKey)
    BringItemsLoops[toggleKey] = false
end

-- Guns and Armor
ItemsGroup:AddToggle("BringGunsAndArmorToggle", {
    Text = "Bring Guns and Armor",
    Default = false,
    Tooltip = "Bring the selected guns and armor to your player",
    Callback = function(Value)
        if Value then
            if #SelectedGunsAndArmor == 0 then
                Library:Notify({
                    Title = "Guns and Armor",
                    Description = "No items selected!",
                    Time = 2,
                })
                Toggles.BringGunsAndArmorToggle:SetValue(false)
                return
            end
            StartBringingItemsLoop("GunsAndArmor", function() return SelectedGunsAndArmor end)
        else
            StopBringingItemsLoop("GunsAndArmor")
        end
    end,
})

-- Add Crafting Items groupbox to Items tab
local CraftingGroup = Tabs.Items:AddLeftGroupbox("Crafting Items", "hammer")

local CraftingItemsList = {
    "Bolt",
    "Sheet Metal",
    "Old Radio",
    "Broken Fan",
    "Broken Microwave"
}

local SelectedCraftingItems = {}

CraftingGroup:AddDropdown("CraftingItemsDropdown", {
    Values = CraftingItemsList,
    Default = 1,
    Multi = true,
    Text = "Select Crafting Items",
    Tooltip = "Select which crafting items to bring",
    Callback = function(Value)
        SelectedCraftingItems = {}
        if Value then
            for itemName, isSelected in pairs(Value) do
                if isSelected then
                    table.insert(SelectedCraftingItems, itemName)
                end
            end
        end
    end,
})

CraftingGroup:AddToggle("BringCraftingItemsToggle", {
    Text = "Bring Crafting Items",
    Default = false,
    Tooltip = "Bring the selected crafting items to your player",
    Callback = function(Value)
        if Value then
            if #SelectedCraftingItems == 0 then
                Library:Notify({
                    Title = "Crafting Items",
                    Description = "No items selected!",
                    Time = 2,
                })
                Toggles.BringCraftingItemsToggle:SetValue(false)
                return
            end
            StartBringingItemsLoop("CraftingItems", function() return SelectedCraftingItems end)
        else
            StopBringingItemsLoop("CraftingItems")
        end
    end,
})

-- Add Fuel Items groupbox to Items tab
local FuelGroup = Tabs.Items:AddLeftGroupbox("Fuel Items", "fire")

local FuelItemsList = {
    "Log",
    "Chair",
    "Coal",
    "Fuel Canister",
    "Oil Barrel",
    "Biofuel"
}

local SelectedFuelItems = {}

FuelGroup:AddDropdown("FuelItemsDropdown", {
    Values = FuelItemsList,
    Default = 1,
    Multi = true,
    Text = "Select Fuel Items",
    Tooltip = "Select which fuel items to bring",
    Callback = function(Value)
        SelectedFuelItems = {}
        if Value then
            for itemName, isSelected in pairs(Value) do
                if isSelected then
                    table.insert(SelectedFuelItems, itemName)
                end
            end
        end
    end,
})

FuelGroup:AddToggle("BringFuelItemsToggle", {
    Text = "Bring Fuel Items",
    Default = false,
    Tooltip = "Bring the selected fuel items to your player",
    Callback = function(Value)
        if Value then
            if #SelectedFuelItems == 0 then
                Library:Notify({
                    Title = "Fuel Items",
                    Description = "No items selected!",
                    Time = 2,
                })
                Toggles.BringFuelItemsToggle:SetValue(false)
                return
            end
            StartBringingItemsLoop("FuelItems", function() return SelectedFuelItems end)
        else
            StopBringingItemsLoop("FuelItems")
        end
    end,
})

-- Add Food Items groupbox to Items tab
local FoodGroup = Tabs.Items:AddLeftGroupbox("Food Items", "utensils")

local FoodItemsList = {
    "Carrot",
    "Berry",
    "Morsel",
    "Steak",
    "Cooked Morsel",
    "Cooked Steak"
}

local SelectedFoodItems = {}

FoodGroup:AddDropdown("FoodItemsDropdown", {
    Values = FoodItemsList,
    Default = 1,
    Multi = true,
    Text = "Select Food Items",
    Tooltip = "Select which food items to bring",
    Callback = function(Value)
        SelectedFoodItems = {}
        if Value then
            for itemName, isSelected in pairs(Value) do
                if isSelected then
                    table.insert(SelectedFoodItems, itemName)
                end
            end
        end
    end,
})

FoodGroup:AddToggle("BringFoodItemsToggle", {
    Text = "Bring Food Items",
    Default = false,
    Tooltip = "Bring the selected food items to your player",
    Callback = function(Value)
        if Value then
            if #SelectedFoodItems == 0 then
                Library:Notify({
                    Title = "Food Items",
                    Description = "No items selected!",
                    Time = 2,
                })
                Toggles.BringFoodItemsToggle:SetValue(false)
                return
            end
            StartBringingItemsLoop("FoodItems", function() return SelectedFoodItems end)
        else
            StopBringingItemsLoop("FoodItems")
        end
    end,
})

-- Add Healing Items groupbox to Items tab
local HealingGroup = Tabs.Items:AddLeftGroupbox("Healing Items", "plus-square")

local HealingItemsList = {
    "Bandage",
    "MedKit"
}

local SelectedHealingItems = {}

HealingGroup:AddDropdown("HealingItemsDropdown", {
    Values = HealingItemsList,
    Default = 1,
    Multi = true,
    Text = "Select Healing Items",
    Tooltip = "Select which healing items to bring",
    Callback = function(Value)
        SelectedHealingItems = {}
        if Value then
            for itemName, isSelected in pairs(Value) do
                if isSelected then
                    table.insert(SelectedHealingItems, itemName)
                end
            end
        end
    end,
})

HealingGroup:AddToggle("BringHealingItemsToggle", {
    Text = "Bring Healing Items",
    Default = false,
    Tooltip = "Bring the selected healing items to your player",
    Callback = function(Value)
        if Value then
            if #SelectedHealingItems == 0 then
                Library:Notify({
                    Title = "Healing Items",
                    Description = "No items selected!",
                    Time = 2,
                })
                Toggles.BringHealingItemsToggle:SetValue(false)
                return
            end
            StartBringingItemsLoop("HealingItems", function() return SelectedHealingItems end)
        else
            StopBringingItemsLoop("HealingItems")
        end
    end,
})

-- Add Visuals tab and groupboxes
local VisualsGroup = Tabs.Visuals:AddLeftGroupbox("Visuals", "eye")

local CraftingVisualsList = {
    "Bolt",
    "Sheet Metal",
    "Old Radio",
    "Broken Fan",
    "Broken Microwave"
}

local SelectedCraftingVisuals = {}

VisualsGroup:AddDropdown("CraftingItemsVisualsDropdown", {
    Values = CraftingVisualsList,
    Default = 1,
    Multi = true,
    Text = "Crafting Items Visuals",
    Tooltip = "Select which crafting items to highlight",
    Callback = function(Value)
        SelectedCraftingVisuals = {}
        if Value then
            for itemName, isSelected in pairs(Value) do
                if isSelected then
                    table.insert(SelectedCraftingVisuals, itemName)
                end
            end
        end
    end,
})

-- Name ESP helpers for Crafting Items
local CraftingESPObjects = {}
local function ClearCraftingESP()
    for _, billboard in pairs(CraftingESPObjects) do
        pcall(function() billboard:Destroy() end)
    end
    CraftingESPObjects = {}
end

local function AddESPToItem(item, itemName)
    if not item or not item.Parent then return end

    -- Find a part to attach ESP to
    local part = nil
    if item:IsA("Model") then
        -- Try PrimaryPart first
        part = item.PrimaryPart

        -- If no PrimaryPart, search for any BasePart
        if not part then
            for _, child in ipairs(item:GetDescendants()) do -- Search all descendants, not just children
                if child:IsA("BasePart") then
                    part = child
                    break
                end
            end
        end
    elseif item:IsA("BasePart") then
        part = item
    end

    if not part then return end

    -- Prevent duplicate ESP
    if part:FindFirstChild("CraftingESPBillboard") then 
        part.CraftingESPBillboard:Destroy() 
    end

    -- Create a more visible ESP
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "CraftingESPBillboard"
    billboard.Adornee = part
    billboard.Size = UDim2.new(0, 250, 0, 60)  -- Even larger for better visibility
    billboard.StudsOffset = Vector3.new(0, 4, 0)  -- Higher position above object
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 500  -- Visible from very far away
    billboard.ZIndexBehavior = Enum.ZIndexBehavior.Global
    billboard.Active = true
    billboard.ResetOnSpawn = false
    billboard.Enabled = true  -- Explicitly enable the billboard

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1  -- Transparent background
    label.Text = tostring(itemName)
    label.TextColor3 = Color3.fromRGB(255, 255, 0)  -- Bright yellow text
    label.TextStrokeTransparency = 0  -- Full text stroke
    label.TextStrokeColor3 = Color3.new(0, 0, 0)
    label.TextSize = 22  -- Larger text size for better visibility
    label.Font = Enum.Font.SourceSansBold
    label.ZIndex = 11
    label.Visible = true  -- Explicitly make the label visible
    label.Parent = billboard

    -- Add the billboard to the part last (after all properties are set)
    billboard.Parent = part

    -- Store in our tracking table
    CraftingESPObjects[item] = billboard

    -- Remove ESP if item is removed
    item.AncestryChanged:Connect(function(_, parent)
        if not parent then
            if CraftingESPObjects[item] then
                pcall(function() CraftingESPObjects[item]:Destroy() end)
                CraftingESPObjects[item] = nil
            end
        end
    end)
end

local CraftingESPConnection = nil
local function UpdateCraftingESP(selectedNames)
    -- Track which items we find this update
    local foundItems = {}

    -- Scan workspace.Items and workspace for all selected crafting items
    local function scan(container)
        for _, obj in pairs(container:GetChildren()) do
            for _, itemName in ipairs(selectedNames) do
                if obj.Name == itemName and (obj:IsA("BasePart") or obj:IsA("Model")) then
                    -- Mark this item as found
                    foundItems[obj] = true

                    -- Only add ESP if it doesn't already have it
                    if not CraftingESPObjects[obj] then
                        AddESPToItem(obj, itemName)
                    end
                end
            end
        end
    end

    if workspace:FindFirstChild("Items") then 
        scan(workspace.Items) 
    end
    scan(workspace)

    -- Remove ESP from items that no longer exist or are no longer selected
    for item, billboard in pairs(CraftingESPObjects) do
        if not foundItems[item] then
            -- This item wasn't found in our scan, remove its ESP
            pcall(function() billboard:Destroy() end)
            CraftingESPObjects[item] = nil
        end
    end
end

local function StartCraftingESP()
    -- Clean up existing connection
    if CraftingESPConnection then 
        CraftingESPConnection:Disconnect() 
        CraftingESPConnection = nil
    end

    -- Force an initial update regardless of toggle state
    UpdateCraftingESP(SelectedCraftingVisuals)

    -- Set up the connection for continuous updates
    CraftingESPConnection = game:GetService("RunService").RenderStepped:Connect(function()
        -- More robust toggle check
        local toggleEnabled = false

        -- Try to access the toggle through the Toggles table
        if Toggles and Toggles.CraftingVisualsToggle then
            toggleEnabled = Toggles.CraftingVisualsToggle.Value == true
        end

        if toggleEnabled then
            -- Only update periodically to reduce performance impact
            if tick() % 1 < 0.1 then -- Update roughly every second
                UpdateCraftingESP(SelectedCraftingVisuals)
            end
        else
            ClearCraftingESP()
        end
    end)
end
local function StopCraftingESP()
    if CraftingESPConnection then CraftingESPConnection:Disconnect() end
    ClearCraftingESP()
end

-- Update Crafting Visuals toggle logic
VisualsGroup:AddToggle("CraftingVisualsToggle", {
    Text = "Crafting Items Name ESP",
    Default = false,
    Tooltip = "Show names above selected crafting items in the world",
    Callback = function(Value)
        if Value then
            -- Make sure we have items selected
            if #SelectedCraftingVisuals == 0 then
                -- Auto-select all items if none are selected
                for _, itemName in ipairs(CraftingVisualsList) do
                    table.insert(SelectedCraftingVisuals, itemName)
                end
            end

            -- Start the ESP system
            StartCraftingESP()

            -- Force an immediate update
            UpdateCraftingESP(SelectedCraftingVisuals)
        else
            StopCraftingESP()
        end
    end,
})

-- Add Lost Child ESP functionality after the Crafting ESP code
local LostChildESPObjects = {}
local function ClearLostChildESP()
    for _, billboard in pairs(LostChildESPObjects) do
        pcall(function() billboard:Destroy() end)
    end
    LostChildESPObjects = {}
end

local function AddESPToLostChild(npc, npcName)
    if not npc or not npc.Parent then return end

    -- Find a part to attach ESP to (HumanoidRootPart for NPCs)
    local part = nil
    if npc:IsA("Model") then
        -- Try PrimaryPart first (usually HumanoidRootPart for NPCs)
        part = npc.PrimaryPart

        -- If no PrimaryPart, search for HumanoidRootPart specifically
        if not part then
            part = npc:FindFirstChild("HumanoidRootPart")
        end

        -- If still no part, search for any BasePart
        if not part then
            for _, child in ipairs(npc:GetDescendants()) do
                if child:IsA("BasePart") then
                    part = child
                    break
                end
            end
        end
    elseif npc:IsA("BasePart") then
        part = npc
    end

    if not part then return end

    -- Prevent duplicate ESP
    if part:FindFirstChild("LostChildESPBillboard") then 
        part.LostChildESPBillboard:Destroy() 
    end

    -- Create a highly visible ESP for Lost Child NPCs
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "LostChildESPBillboard"
    billboard.Adornee = part
    billboard.Size = UDim2.new(0, 300, 0, 80)  -- Large size for NPC visibility
    billboard.StudsOffset = Vector3.new(0, 6, 0)  -- Higher position above NPC
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 1000  -- Visible from very far away
    billboard.ZIndexBehavior = Enum.ZIndexBehavior.Global
    billboard.Active = true
    billboard.ResetOnSpawn = false
    billboard.Enabled = true

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = "LOST CHILD"
    label.TextColor3 = Color3.fromRGB(255, 0, 0)  -- Bright red text for urgency
    label.TextStrokeTransparency = 0
    label.TextStrokeColor3 = Color3.new(0, 0, 0)
    label.TextSize = 28  -- Large text size for visibility
    label.Font = Enum.Font.SourceSansBold
    label.ZIndex = 12
    label.Visible = true
    label.Parent = billboard

    -- Add the billboard to the part last
    billboard.Parent = part

    -- Store in our tracking table
    LostChildESPObjects[npc] = billboard

    -- Remove ESP if NPC is removed
    npc.AncestryChanged:Connect(function(_, parent)
        if not parent then
            if LostChildESPObjects[npc] then
                pcall(function() LostChildESPObjects[npc]:Destroy() end)
                LostChildESPObjects[npc] = nil
            end
        end
    end)
end

local LostChildESPConnection = nil
local function UpdateLostChildESP()
    -- Track which NPCs we find this update
    local foundNPCs = {}

    -- Function to scan for Lost Child NPCs
    local function scanForLostChild(container)
        if not container then return end

        for _, obj in pairs(container:GetChildren()) do
            -- Check if this is a Lost Child NPC
            if obj:IsA("Model") and obj.Name:lower():find("lost") and obj.Name:lower():find("child") then
                -- Mark this NPC as found
                foundNPCs[obj] = true

                -- Only add ESP if it doesn't already have it
                if not LostChildESPObjects[obj] then
                    AddESPToLostChild(obj, "Lost Child")
                    print("[ESP] Found Lost Child NPC:", obj.Name)
                end
            end

            -- Also check for variations like "LostChild", "Lost_Child", etc.
            local objName = obj.Name:lower()
            if obj:IsA("Model") and (objName == "lostchild" or objName == "lost_child" or objName == "lost child") then
                foundNPCs[obj] = true
                if not LostChildESPObjects[obj] then
                    AddESPToLostChild(obj, "Lost Child")
                    print("[ESP] Found Lost Child NPC:", obj.Name)
                end
            end
        end
    end

    -- Scan multiple possible locations where NPCs might spawn
    local searchLocations = {
        workspace,
        workspace:FindFirstChild("Map"),
        workspace:FindFirstChild("Characters"),
        workspace:FindFirstChild("NPCs"),
        workspace:FindFirstChild("Enemies"),
        workspace:FindFirstChild("Spawns"),
        workspace:FindFirstChild("Landmarks"),
        workspace:FindFirstChild("Objects")
    }

    for _, location in pairs(searchLocations) do
        if location then
            scanForLostChild(location)
        end
    end

    -- Remove ESP from NPCs that no longer exist
    for npc, billboard in pairs(LostChildESPObjects) do
        if not foundNPCs[npc] then
            pcall(function() billboard:Destroy() end)
            LostChildESPObjects[npc] = nil
        end
    end
end

local function StartLostChildESP()
    -- Clean up existing connection
    if LostChildESPConnection then 
        LostChildESPConnection:Disconnect() 
        LostChildESPConnection = nil
    end

    -- Force an initial update
    UpdateLostChildESP()

    -- Set up the connection for continuous updates
    LostChildESPConnection = game:GetService("RunService").RenderStepped:Connect(function()
        -- Check if toggle is enabled
        local toggleEnabled = false
        if Toggles and Toggles.LostChildVisualsToggle then
            toggleEnabled = Toggles.LostChildVisualsToggle.Value == true
        end

        if toggleEnabled then
            -- Update periodically to reduce performance impact
            if tick() % 0.5 < 0.1 then -- Update roughly every 0.5 seconds
                UpdateLostChildESP()
            end
        else
            ClearLostChildESP()
        end
    end)
end

local function StopLostChildESP()
    if LostChildESPConnection then 
        LostChildESPConnection:Disconnect() 
        LostChildESPConnection = nil
    end
    ClearLostChildESP()
end

-- Update Lost Child Visuals toggle logic
VisualsGroup:AddToggle("LostChildVisualsToggle", {
    Text = "Lost Child ESP",
    Default = false,
    Tooltip = "Show ESP for Lost Child NPCs when they spawn",
    Callback = function(Value)
        if Value then
            -- Start the ESP system
            StartLostChildESP()

            -- Force an immediate update
            UpdateLostChildESP()

            Library:Notify({
                Title = "Lost Child ESP",
                Description = "Lost Child ESP enabled - will detect when Lost Child NPCs spawn",
                Time = 3,
            })
        else
            StopLostChildESP()

            Library:Notify({
                Title = "Lost Child ESP",
                Description = "Lost Child ESP disabled",
                Time = 2,
            })
        end
    end,
})

-- Name ESP helpers for Item Chests
local ChestESPObjects = {}
local function ClearChestESP()
    for _, billboard in pairs(ChestESPObjects) do
        pcall(function() billboard:Destroy() end)
    end
    ChestESPObjects = {}
end

local function AddESPToChest(item, itemName)
    if not item or not item.Parent then return end
    -- Find a part to attach ESP to
    local part = nil
    if item:IsA("Model") then
        part = item.PrimaryPart
        if not part then
            for _, child in ipairs(item:GetDescendants()) do
                if child:IsA("BasePart") then
                    part = child
                    break
                end
            end
        end
    elseif item:IsA("BasePart") then
        part = item
    end
    if not part then return end
    -- Prevent duplicate ESP
    if part:FindFirstChild("ChestESPBillboard") then
        part.ChestESPBillboard:Destroy()
    end
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "ChestESPBillboard"
    billboard.Adornee = part
    billboard.Size = UDim2.new(0, 250, 0, 60)
    billboard.StudsOffset = Vector3.new(0, 4, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = math.huge  -- Infinite distance
    billboard.ZIndexBehavior = Enum.ZIndexBehavior.Global
    billboard.Active = true
    billboard.ResetOnSpawn = false
    billboard.Enabled = true
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = "Chest Esp {unopen}"
    label.TextColor3 = Color3.fromRGB(0, 255, 255) -- Cyan for chests
    label.TextStrokeTransparency = 0
    label.TextStrokeColor3 = Color3.new(0, 0, 0)
    label.TextSize = 22
    label.Font = Enum.Font.SourceSansBold
    label.ZIndex = 11
    label.Visible = true
    label.Parent = billboard
    billboard.Parent = part
    ChestESPObjects[item] = billboard
    item.AncestryChanged:Connect(function(_, parent)
        if not parent then
            if ChestESPObjects[item] then
                pcall(function() ChestESPObjects[item]:Destroy() end)
                ChestESPObjects[item] = nil
            end
        end
    end)
end

local ChestESPConnection = nil
local function UpdateChestESP()
    local foundChests = {}
    local function scan(container)
        for _, obj in pairs(container:GetChildren()) do
            if string.match(obj.Name, "^Item Chest%d*$") and (obj:IsA("BasePart") or obj:IsA("Model")) then
                -- Only show ESP if the chest is not opened (888785720BOpened attribute is not true)
                local isOpened = obj:GetAttribute("888785720BOpened")
                if not isOpened then  -- Show ESP if the attribute is false or nil
                    foundChests[obj] = true
                    if not ChestESPObjects[obj] then
                        AddESPToChest(obj, obj.Name)
                    end
                end
            end
        end
    end
    if workspace:FindFirstChild("Items") then
        scan(workspace.Items)
    end
    scan(workspace)
    for item, billboard in pairs(ChestESPObjects) do
        if not foundChests[item] then
            pcall(function() billboard:Destroy() end)
            ChestESPObjects[item] = nil
        end
    end
end

local function StartChestESP()
    if ChestESPConnection then
        ChestESPConnection:Disconnect()
        ChestESPConnection = nil
    end
    UpdateChestESP()
    ChestESPConnection = game:GetService("RunService").RenderStepped:Connect(function()
        local toggleEnabled = false
        if Toggles and Toggles.ChestVisualsToggle then
            toggleEnabled = Toggles.ChestVisualsToggle.Value == true
        end
        if toggleEnabled then
            if tick() % 1 < 0.1 then
                UpdateChestESP()
            end
        else
            ClearChestESP()
        end
    end)
end

local function StopChestESP()
    if ChestESPConnection then ChestESPConnection:Disconnect() end
    ClearChestESP()
end

-- Add toggle to Visuals tab for Chest ESP
VisualsGroup:AddToggle("ChestVisualsToggle", {
    Text = "Item Chest Name ESP",
    Default = false,
    Tooltip = "Show names above all Item Chest objects in the world",
    Callback = function(Value)
        if Value then
            UpdateChestESP()
            StartChestESP()
        else
            StopChestESP()
        end
    end,
})

-- Teleport tab - Chest teleport functionality
local ChestTeleportGroup = Tabs.Teleport:AddLeftGroupbox("Chest", "box")

-- Variables for Chest Teleport
local SelectedChest = nil
local ChestList = {}
local ChestDropdown = nil

-- Function to scan for all item chests and populate the dropdown
local function ScanForChests()
    ChestList = {}
    local chestCounter = 1 -- Counter for chests with the same name

    -- Function to scan a container for chests
    local function scanContainer(container)
        if not container then return end

        for _, obj in pairs(container:GetChildren()) do
            -- Check if this is an Item Chest (name contains 'Item Chest', case-insensitive)
            if obj.Name:lower():find("item chest") and (obj:IsA("BasePart") or obj:IsA("Model")) then
                -- Get position for uniqueness
                local position = Vector3.new(0, 0, 0)
                if obj:IsA("Model") and obj.PrimaryPart then
                    position = obj.PrimaryPart.Position
                elseif obj:IsA("Model") then
                    for _, child in ipairs(obj:GetDescendants()) do
                        if child:IsA("BasePart") then
                            position = child.Position
                            break
                        end
                    end
                elseif obj:IsA("BasePart") then
                    position = obj.Position
                end
                -- Format position to be readable and short
                local posStr = string.format("[%.0f,%.0f,%.0f]", position.X, position.Y, position.Z)
                local displayName = obj.Name .. " " .. posStr
                -- Add to our list with reference to the actual object
                table.insert(ChestList, {
                    Name = displayName,
                    Object = obj
                })
            end
        end
    end

    -- Scan workspace.Items (primary location)
    if workspace:FindFirstChild("Items") then
        scanContainer(workspace.Items)
    end

    -- Also scan direct workspace children (secondary location)
    scanContainer(workspace)

    -- Sort the chest list by name/number for easier selection
    table.sort(ChestList, function(a, b)
        return a.Name < b.Name
    end)

    -- Update the dropdown with the new list
    if ChestDropdown then
        local dropdownOptions = {}
        for _, chest in ipairs(ChestList) do
            table.insert(dropdownOptions, chest.Name)
        end

        ChestDropdown:SetValues(dropdownOptions)

        -- Select the first chest by default if available
        if #dropdownOptions > 0 then
            ChestDropdown:SetValue(dropdownOptions[1])
        end
    end

    return #ChestList
end

-- Function to teleport to the selected chest
local function TeleportToSelectedChest()
    local player = game.Players.LocalPlayer
    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        Library:Notify({
            Title = "Chest Teleport",
            Description = "Character not found!",
            Time = 3,
        })
        return false
    end

    -- Find the selected chest object
    local selectedChestObj = nil
    for _, chest in ipairs(ChestList) do
        if chest.Name == SelectedChest then
            selectedChestObj = chest.Object
            break
        end
    end

    if not selectedChestObj then
        Library:Notify({
            Title = "Chest Teleport",
            Description = "Selected chest not found!",
            Time = 3,
        })
        return false
    end

    -- Find a part to teleport to
    local targetPart = nil
    if selectedChestObj:IsA("Model") then
        targetPart = selectedChestObj.PrimaryPart
        if not targetPart then
            for _, child in ipairs(selectedChestObj:GetDescendants()) do
                if child:IsA("BasePart") then
                    targetPart = child
                    break
                end
            end
        end
    elseif selectedChestObj:IsA("BasePart") then
        targetPart = selectedChestObj
    end

    if not targetPart then
        Library:Notify({
            Title = "Chest Teleport",
            Description = "Could not find a valid part to teleport to!",
            Time = 3,
        })
        return false
    end

    -- Teleport the player to the chest
    local targetPosition = targetPart.Position + Vector3.new(0, 5, 0) -- Teleport slightly above the chest
    player.Character.HumanoidRootPart.CFrame = CFrame.new(targetPosition)

    Library:Notify({
        Title = "Chest Teleport",
        Description = "Teleported to " .. SelectedChest,
        Time = 3,
    })

    return true
end

-- Create the dropdown for chest selection
ChestDropdown = ChestTeleportGroup:AddDropdown("ChestSelector", {
    Text = "Select Chest",
    Tooltip = "Choose a chest to teleport to",
    Values = {},
    Default = nil,
    Callback = function(Value)
        SelectedChest = Value
    end
})

-- Button to teleport to the selected chest
ChestTeleportGroup:AddButton({
    Text = "Teleport to Chest",
    Func = function()
        if not SelectedChest then
            Library:Notify({
                Title = "Chest Teleport",
                Description = "Please select a chest first!",
                Time = 3,
            })
            return
        end

        TeleportToSelectedChest()
    end,
    Tooltip = "Teleport to the selected chest",
})

-- Button to refresh the chest list
ChestTeleportGroup:AddButton({
    Text = "Refresh Chest List",
    Func = function()
        local chestCount = ScanForChests()

        Library:Notify({
            Title = "Chest Scanner",
            Description = "Found " .. chestCount .. " chests",
            Time = 2,
        })
    end,
    Tooltip = "Scan for all chests and update the dropdown",
})

-- Initial scan for chests
task.spawn(function()
    wait(1) -- Wait a moment for the game to load
    ScanForChests()
end)

-- Lost Kids teleport functionality
local LostKidsGroup = Tabs.Teleport:AddLeftGroupbox("Lost Kids", "child")

-- Variables for Lost Kids Teleport
local SelectedLostKid = nil
local LostKidsList = {}
local LostKidsDropdown = nil

-- Function to scan for all Lost Kids and populate the dropdown
local function ScanForLostKids()
    LostKidsList = {}

    -- Only scan workspace.Characters for Lost Child NPCs
    local charactersFolder = workspace:FindFirstChild("Characters")
    if charactersFolder then
        for _, obj in pairs(charactersFolder:GetChildren()) do
            if obj:IsA("Model") and obj.Name:lower():find("lost child") then
                table.insert(LostKidsList, {
                    Name = obj.Name,
                    Object = obj
                })
            end
        end
    end

    -- Sort the Lost Kids list by name for easier selection
    table.sort(LostKidsList, function(a, b)
        return a.Name < b.Name
    end)

    -- Update the dropdown with the new list
    if LostKidsDropdown then
        local dropdownOptions = {}
        for _, kid in ipairs(LostKidsList) do
            table.insert(dropdownOptions, kid.Name)
        end

        LostKidsDropdown:SetValues(dropdownOptions)

        -- Select the first kid by default if available
        if #dropdownOptions > 0 then
            LostKidsDropdown:SetValue(dropdownOptions[1])
        end
    end

    return #LostKidsList
end

-- Function to teleport to the selected Lost Kid
local function TeleportToSelectedLostKid()
    local player = game.Players.LocalPlayer
    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        Library:Notify({
            Title = "Lost Kid Teleport",
            Description = "Character not found!",
            Time = 3,
        })
        return false
    end

    -- Find the selected Lost Kid object
    local selectedKidObj = nil
    for _, kid in ipairs(LostKidsList) do
        if kid.Name == SelectedLostKid then
            selectedKidObj = kid.Object
            break
        end
    end

    if not selectedKidObj then
        Library:Notify({
            Title = "Lost Kid Teleport",
            Description = "Selected Lost Kid not found!",
            Time = 3,
        })
        return false
    end

    -- Find a part to teleport to
    local targetPart = nil
    if selectedKidObj:IsA("Model") then
        targetPart = selectedKidObj.PrimaryPart
        if not targetPart then
            targetPart = selectedKidObj:FindFirstChild("HumanoidRootPart")
        end
        if not targetPart then
            for _, child in ipairs(selectedKidObj:GetDescendants()) do
                if child:IsA("BasePart") then
                    targetPart = child
                    break
                end
            end
        end
    elseif selectedKidObj:IsA("BasePart") then
        targetPart = selectedKidObj
    end

    if not targetPart then
        Library:Notify({
            Title = "Lost Kid Teleport",
            Description = "Could not find a valid part to teleport to!",
            Time = 3,
        })
        return false
    end

    -- Teleport the player to the Lost Kid
    local targetPosition = targetPart.Position + Vector3.new(0, 5, 0) -- Teleport slightly above the kid
    player.Character.HumanoidRootPart.CFrame = CFrame.new(targetPosition)

    Library:Notify({
        Title = "Lost Kid Teleport",
        Description = "Teleported to " .. SelectedLostKid,
        Time = 3,
    })

    return true
end

-- Create the dropdown for Lost Kid selection
LostKidsDropdown = LostKidsGroup:AddDropdown("LostKidSelector", {
    Text = "Select Lost Kid",
    Tooltip = "Choose a Lost Kid to teleport to",
    Values = {},
    Default = nil,
    Callback = function(Value)
        SelectedLostKid = Value
    end
})

-- Button to teleport to the selected Lost Kid
LostKidsGroup:AddButton({
    Text = "Teleport to Lost Kid",
    Func = function()
        if not SelectedLostKid then
            Library:Notify({
                Title = "Lost Kid Teleport",
                Description = "Please select a Lost Kid first!",
                Time = 3,
            })
            return
        end

        TeleportToSelectedLostKid()
    end,
    Tooltip = "Teleport to the selected Lost Kid",
})

-- Button to refresh the Lost Kids list
LostKidsGroup:AddButton({
    Text = "Refresh Lost Kids List",
    Func = function()
        local kidCount = ScanForLostKids()

        Library:Notify({
            Title = "Lost Kids Scanner",
            Description = "Found " .. kidCount .. " Lost Kids",
            Time = 2,
        })
    end,
    Tooltip = "Scan for all Lost Kids and update the dropdown",
})

-- Initial scan for Lost Kids
-- task.spawn(function()
--     wait(1.5) -- Wait a moment for the game to load
--     ScanForLostKids()
-- end)

-- Auto-refresh Lost Kids list every 1 second
task.spawn(function()
    while true do
        ScanForLostKids()
        wait(1)
    end
end)

-- UI Settings tab with all settings from Obsedian example
local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu", "wrench")

MenuGroup:AddToggle("KeybindMenuOpen", {
	Default = Library.KeybindFrame.Visible,
	Text = "Open Keybind Menu",
	Callback = function(value)
		Library.KeybindFrame.Visible = value
	end,
})

MenuGroup:AddToggle("ShowCustomCursor", {
	Text = "Custom Cursor",
	Default = true,
	Callback = function(Value)
		Library.ShowCustomCursor = Value
	end,
})

MenuGroup:AddDropdown("NotificationSide", {
	Values = { "Left", "Right" },
	Default = "Right",
	Text = "Notification Side",
	Callback = function(Value)
		Library:SetNotifySide(Value)
	end,
})

MenuGroup:AddDropdown("DPIDropdown", {
	Values = { "50%", "75%", "100%", "125%", "150%", "175%", "200%" },
	Default = "100%",
	Text = "DPI Scale",
	Callback = function(Value)
		Value = Value:gsub("%%", "")
		local DPI = tonumber(Value)
		Library:SetDPIScale(DPI)
	end,
})

MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind")
	:AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })

MenuGroup:AddButton("Unload", function()
	Library:Unload()
end)

Library.ToggleKeybind = Options.MenuKeybind

-- Setup ThemeManager and SaveManager
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)

-- Configure SaveManager
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })

-- Set folder structure
ThemeManager:SetFolder("MyScript")
SaveManager:SetFolder("MyScript/configs")

-- Build config and theme sections in UI Settings tab
SaveManager:BuildConfigSection(Tabs["UI Settings"])
ThemeManager:ApplyToTab(Tabs["UI Settings"])

-- Load auto-config if available
SaveManager:LoadAutoloadConfig()

-- Unload handler
Library:OnUnload(function()
	-- Stop Kill Aura when script is unloaded
	KillAuraEnabled = false
	if KillAuraConnection then
		KillAuraConnection:Disconnect()
	end

	-- Stop Tree Chopping when script is unloaded
	TreeChopEnabled = false

	-- Stop Move Logs when script is unloaded
	MoveLogsEnabled = false

	-- Stop Move Meat when script is unloaded
	MoveMeatEnabled = false

	-- Stop Eat when script is unloaded
	EatEnabled = false

	-- Clean up radius visualization and connections
	HideRadiusVisualization()

	print("Script unloaded!")
end)

-- Campfire groupbox and auto teleport to campfire at night
local CampfireGroup = Tabs.Main:AddLeftGroupbox("Campfire", "fire")

local AutoCampfireEnabled = false
local lastCampfireTeleport = 0

-- Determine if it is currently night in-game (6 PM – 6 AM)
local function IsNightTime()
    local clock = game:GetService("Lighting").ClockTime
    return clock >= 18 or clock <= 6
end

-- Teleport the local player to the campground center
local function TeleportToCampfire()
    local player = game.Players.LocalPlayer
    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        return
    end

    local centerPos = GetCenterPosition()
    if not centerPos then
        Library:Notify({
            Title = "Campfire",
            Description = "❌ Center location not found! Make sure you're near the campground.",
            Time = 4,
        })
        return
    end

    -- Move the player slightly above the campfire to avoid clipping
    player.Character.HumanoidRootPart.CFrame = CFrame.new(centerPos + Vector3.new(0, 5, 0))
end

-- Background loop that checks for night and teleports when required
local function AutoCampfireLoop()
    while AutoCampfireEnabled do
        if IsNightTime() and (tick() - lastCampfireTeleport) > 30 then
            TeleportToCampfire()
            lastCampfireTeleport = tick()
        end
        task.wait(2)
    end
end

-- Toggle to enable / disable auto campfire teleport
CampfireGroup:AddToggle("AutoCampfireToggle", {
    Text = "Auto Teleport To Campfire (Night)",
    Default = false,
    Tooltip = "Automatically teleports you to the Campfire Center when night falls",
    Callback = function(Value)
        AutoCampfireEnabled = Value
        if Value then
            if not GetCenterPosition() then
                Library:Notify({
                    Title = "Campfire",
                    Description = "❌ Center location not found! Make sure you're near the campground.",
                    Time = 4,
                })
                Toggles.AutoCampfireToggle:SetValue(false)
                AutoCampfireEnabled = false
                return
            end
            task.spawn(AutoCampfireLoop)
            Library:Notify({
                Title = "Campfire",
                Description = "🔥 Auto campfire teleport enabled",
                Time = 3,
            })
        else
            Library:Notify({
                Title = "Campfire",
                Description = "🛑 Auto campfire teleport disabled",
                Time = 2,
            })
        end
    end,
})



-- Function to check if object is a valid target (has Humanoid, not local player)
local function IsValidTarget(obj)
    if not obj or not obj:IsA("Model") then return false end
    local humanoid = obj:FindFirstChildOfClass("Humanoid")
    -- Accept any model with a Humanoid, even if it doesn't have HumanoidRootPart
    if humanoid and obj ~= game.Players.LocalPlayer.Character then
        return true
    end
    return false
end

-- Helper to get a root part for a model (HumanoidRootPart, or any BasePart)
local function GetModelRootPart(model)
    if model:FindFirstChild("HumanoidRootPart") then
        return model.HumanoidRootPart
    end
    -- Try PrimaryPart
    if model.PrimaryPart then
        return model.PrimaryPart
    end
    -- Try any BasePart
    for _, child in ipairs(model:GetDescendants()) do
        if child:IsA("BasePart") then
            return child
        end
    end
    return nil
end

-- Function to get nearby valid targets
local function GetNearbyTargets()
    local player = game.Players.LocalPlayer
    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        return {}
    end

    local playerPosition = player.Character.HumanoidRootPart.Position
    local nearbyTargets = {}

    -- Check workspace.Characters folder first
    if workspace:FindFirstChild("Characters") then
        for _, model in pairs(workspace.Characters:GetChildren()) do
            if IsValidTarget(model) then
                local root = GetModelRootPart(model)
                if root then
                    local distance = (root.Position - playerPosition).Magnitude
                    if distance <= KillAuraRange then
                        table.insert(nearbyTargets, model)
                    end
                end
            end
        end
    end

    -- Also check direct workspace children
    for _, model in pairs(workspace:GetChildren()) do
        if IsValidTarget(model) then
            local root = GetModelRootPart(model)
            if root then
                local distance = (root.Position - playerPosition).Magnitude
                if distance <= KillAuraRange then
                    table.insert(nearbyTargets, model)
                end
            end
        end
    end

    return nearbyTargets
end

-- Function to attack a target using the proper remote
local function AttackTarget(target)
    local root = GetModelRootPart(target)
    if not target or not root then
        print("[KillAura][DEBUG] Skipping target (no root part):", target and target.Name)
        return false
    end

    local player = game.Players.LocalPlayer
    local tool = GetPlayerTool()

    if not tool then
        Library:Notify({
            Title = "Kill Aura",
            Description = "No weapon found in inventory!",
            Time = 3,
        })
        return false
    end

    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        return false
    end

    local uniqueId = tostring(math.random(10, 99)) .. "_" .. tostring(tick()):gsub("%.", "")
    local targetPosition = root.Position
    local playerPosition = player.Character.HumanoidRootPart.Position
    local attackCFrame = CFrame.lookAt(playerPosition, targetPosition)

    local args = {
        target,  -- Target model
        tool,    -- Player's weapon
        uniqueId, -- Unique ID
        attackCFrame -- Attack position and direction
    }

    print("[KillAura][DEBUG] Attacking target:", target.Name, "| Tool:", tool.Name, "| uniqueId:", uniqueId)
    print("[KillAura][DEBUG] Args:", args[1], args[2], args[3], args[4])

    local success, result = pcall(function()
        return game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("ToolDamageObject"):InvokeServer(unpack(args))
    end)

    print("[KillAura][DEBUG] Attack success:", success)
    return success
end

-- Main Kill Aura loop (now attacks anything with Humanoid)
local function KillAuraLoop()
    while KillAuraEnabled do
        local nearbyTargets = GetNearbyTargets()
        print("[KillAura][DEBUG] Found targets:", #nearbyTargets)
        for _, target in pairs(nearbyTargets) do
            if target and target.Parent then
                print("[KillAura][DEBUG] Attempting to attack:", target.Name)
                AttackTarget(target)
                wait(0.1)
            end
        end
        wait(0.2)
    end
end
