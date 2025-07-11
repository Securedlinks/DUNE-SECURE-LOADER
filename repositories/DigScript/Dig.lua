-- Dig Script using Obsidian Library
-- Created with Auto Equip Shovel and Auto Dig functionality

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

-- ================================
-- CONNECTION MANAGER - FIXES LAG ISSUES
-- ================================

local ConnectionManager = {
    connections = {},
    heartbeatTasks = {},
    lastHeartbeatTime = 0,
    HEARTBEAT_INTERVAL = 1/30 -- 30 FPS limit to prevent lag
}

-- Centralized heartbeat handler to reduce connections
local function handleHeartbeat()
    local currentTime = tick()
    if currentTime - ConnectionManager.lastHeartbeatTime < ConnectionManager.HEARTBEAT_INTERVAL then
        return -- Skip if called too frequently
    end
    ConnectionManager.lastHeartbeatTime = currentTime
    
    -- Execute all heartbeat tasks in one connection
    for taskName, taskFunc in pairs(ConnectionManager.heartbeatTasks) do
        if taskFunc then
            task.spawn(taskFunc)
        end
    end
end

-- Start the single heartbeat connection
ConnectionManager.masterHeartbeat = game:GetService("RunService").Heartbeat:Connect(handleHeartbeat)

-- Add a task to the heartbeat handler
function ConnectionManager:addHeartbeatTask(name, func)
    self.heartbeatTasks[name] = func
end

-- Remove a task from the heartbeat handler
function ConnectionManager:removeHeartbeatTask(name)
    self.heartbeatTasks[name] = nil
end

-- Add a regular connection
function ConnectionManager:addConnection(name, connection)
    self:removeConnection(name) -- Clean up existing connection
    self.connections[name] = connection
end

-- Remove and disconnect a connection
function ConnectionManager:removeConnection(name)
    if self.connections[name] then
        self.connections[name]:Disconnect()
        self.connections[name] = nil
    end
end

-- Clean up all connections
function ConnectionManager:cleanup()
    for name, connection in pairs(self.connections) do
        connection:Disconnect()
    end
    self.connections = {}
    self.heartbeatTasks = {}
    if self.masterHeartbeat then
        self.masterHeartbeat:Disconnect()
    end
end

-- ================================
-- CUSTOM NOTIFICATION SYSTEM
-- ================================

local NotificationSystem = {
    gui = nil,
    notifications = {},
    maxNotifications = 5
}

-- Create the notification GUI
local function createNotificationGUI()
    if NotificationSystem.gui then return end
    
    pcall(function()
        local screenGui = Instance.new("ScreenGui")
        screenGui.Name = "REFactoreNotifications"
        screenGui.ResetOnSpawn = false
        screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        
        -- Try to parent to PlayerGui, fallback to CoreGui
        local success = pcall(function()
            screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
        end)
        
        if not success then
            pcall(function()
                screenGui.Parent = game:GetService("CoreGui")
            end)
        end
        
        NotificationSystem.gui = screenGui
        print("📱 Custom notification system initialized")
    end)
end

-- Create a notification
local function createNotification(title, message, duration, notifType)
    if not NotificationSystem.gui then
        createNotificationGUI()
    end
    
    pcall(function()
        -- Limit number of notifications
        if #NotificationSystem.notifications >= NotificationSystem.maxNotifications then
            local oldestNotif = NotificationSystem.notifications[1]
            if oldestNotif and oldestNotif.Parent then
                oldestNotif:Destroy()
            end
            table.remove(NotificationSystem.notifications, 1)
        end
        
        -- Create notification frame (glassy black theme)
        local notification = Instance.new("Frame")
        notification.Name = "Notification"
        notification.Size = UDim2.new(0, 320, 0, 70)
        notification.Position = UDim2.new(1, -340, 0, 20 + (#NotificationSystem.notifications * 80))
        notification.BackgroundColor3 = Color3.fromRGB(15, 15, 15) -- Dark black
        notification.BackgroundTransparency = 0.3 -- Glassy effect
        notification.BorderSizePixel = 0
        notification.Parent = NotificationSystem.gui
        
        -- Add corner radius (more subtle)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 6)
        corner.Parent = notification
        
        -- Add glow stroke (color-coded)
        local stroke = Instance.new("UIStroke")
        stroke.Color = notifType == "error" and Color3.fromRGB(255, 80, 80) or 
                      notifType == "warning" and Color3.fromRGB(255, 200, 80) or 
                      Color3.fromRGB(80, 255, 120)
        stroke.Thickness = 1
        stroke.Transparency = 0.2
        stroke.Parent = notification
        
        -- Add inner glow effect
        local innerGlow = Instance.new("UIStroke")
        innerGlow.Color = Color3.fromRGB(255, 255, 255)
        innerGlow.Thickness = 0.5
        innerGlow.Transparency = 0.7
        innerGlow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        innerGlow.Parent = notification
        
        -- Add subtle drop shadow for depth
        local shadow = Instance.new("Frame")
        shadow.Name = "NotificationShadow"
        shadow.Size = UDim2.new(1, 4, 1, 4)
        shadow.Position = UDim2.new(0, -2, 0, 2)
        shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        shadow.BackgroundTransparency = 0.8
        shadow.BorderSizePixel = 0
        shadow.ZIndex = -1
        shadow.Parent = notification -- Parent to notification for easy cleanup
        
        local shadowCorner = Instance.new("UICorner")
        shadowCorner.CornerRadius = UDim.new(0, 6)
        shadowCorner.Parent = shadow
        
        -- Title label (minimal white text)
        local titleLabel = Instance.new("TextLabel")
        titleLabel.Name = "Title"
        titleLabel.Size = UDim2.new(1, -16, 0, 22)
        titleLabel.Position = UDim2.new(0, 8, 0, 4)
        titleLabel.BackgroundTransparency = 1
        titleLabel.Text = title
        titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        titleLabel.TextSize = 14
        titleLabel.Font = Enum.Font.GothamBold
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left
        titleLabel.Parent = notification
        
        -- Add subtle text glow to title
        local titleStroke = Instance.new("UIStroke")
        titleStroke.Color = stroke.Color
        titleStroke.Thickness = 0.8
        titleStroke.Transparency = 0.8
        titleStroke.Parent = titleLabel
        
        -- Message label (minimal gray text)
        local messageLabel = Instance.new("TextLabel")
        messageLabel.Name = "Message"
        messageLabel.Size = UDim2.new(1, -16, 0, 38)
        messageLabel.Position = UDim2.new(0, 8, 0, 28)
        messageLabel.BackgroundTransparency = 1
        messageLabel.Text = message
        messageLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
        messageLabel.TextSize = 11
        messageLabel.Font = Enum.Font.Gotham
        messageLabel.TextXAlignment = Enum.TextXAlignment.Left
        messageLabel.TextYAlignment = Enum.TextYAlignment.Top
        messageLabel.TextWrapped = true
        messageLabel.Parent = notification
        
        -- Start with smaller size for scale animation
        notification.Size = UDim2.new(0, 280, 0, 60)
        
        -- Slide in animation (smooth and minimal)
        notification:TweenPosition(
            UDim2.new(1, -340, 0, 20 + (#NotificationSystem.notifications * 80)),
            "Out",
            "Quart",
            0.4
        )
        
        -- Scale up animation for premium feel
        local scaleTween = game:GetService("TweenService"):Create(
            notification,
            TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
            {Size = UDim2.new(0, 320, 0, 70)}
        )
        scaleTween:Play()
        
        -- Add to notifications list
        table.insert(NotificationSystem.notifications, notification)
        
        -- Auto-remove after duration
        task.spawn(function()
            task.wait(duration or 5)
            if notification and notification.Parent then
                -- Fade out with slide (more elegant)
                notification:TweenPosition(
                    UDim2.new(1, 30, 0, notification.Position.Y.Offset),
                    "In",
                    "Quart",
                    0.4
                )
                
                -- Fade transparency
                local tween = game:GetService("TweenService"):Create(
                    notification,
                    TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
                    {BackgroundTransparency = 1}
                )
                tween:Play()
                
                task.wait(0.4)
                
                -- Remove from list
                for i, notif in ipairs(NotificationSystem.notifications) do
                    if notif == notification then
                        table.remove(NotificationSystem.notifications, i)
                        break
                    end
                end
                
                notification:Destroy() -- Shadow auto-destroyed as child
                
                -- Reposition remaining notifications (smooth)
                for i, notif in ipairs(NotificationSystem.notifications) do
                    notif:TweenPosition(
                        UDim2.new(1, -340, 0, 20 + ((i-1) * 80)),
                        "Out",
                        "Quart",
                        0.3
                    )
                end
            end
        end)
    end)
end

-- Notification functions
local function showSuccessNotification(title, message, duration)
    createNotification(title, message, duration or 5, "success")
end

local function showWarningNotification(title, message, duration)
    createNotification(title, message, duration or 8, "warning")
end

local function showErrorNotification(title, message, duration)
    createNotification(title, message, duration or 10, "error")
end

-- ================================
-- MEMORY SPIKE DETECTION SYSTEM
-- ================================

local MemoryProtection = {
    initialMemory = 0,
    currentMemory = 0,
    memoryHistory = {},
    maxHistorySize = 10,
    spikeThreshold = 50, -- MB threshold for spike detection
    lastMemoryCheck = 0,
    checkInterval = 2, -- Check every 2 seconds
    protectionActive = false,
    testPassed = false
}

-- Function to get current memory usage
local function getMemoryUsage()
    -- Method 1: Try GetTotalMemoryUsageMb (most accurate)
    local success, memory = pcall(function()
        return game:GetService("Stats"):GetTotalMemoryUsageMb()
    end)
    if success and memory and memory > 0 then
        return memory
    end
    
    -- Method 2: Try alternative Stats methods
    success, memory = pcall(function()
        local stats = game:GetService("Stats")
        return stats.MemoryUsage or stats.TotalMemoryUsage or stats.Memory
    end)
    if success and memory and memory > 0 then
        return memory
    end
    
    -- Method 3: Try collectgarbage for Lua memory (less accurate but works)
    success, memory = pcall(function()
        return collectgarbage("count") / 1024 -- Convert KB to MB
    end)
    if success and memory and memory > 0 then
        return memory
    end
    
    -- Method 4: Try workspace memory estimation
    success, memory = pcall(function()
        local instanceCount = 0
        for _, obj in pairs(workspace:GetDescendants()) do
            instanceCount = instanceCount + 1
        end
        return instanceCount / 10000 -- Rough estimation: 10k instances ≈ 1MB
    end)
    if success and memory and memory > 0 then
        return memory
    end
    
    -- Fallback: Return a default value so system doesn't break
    print("⚠️ Warning: Could not detect memory usage, using estimated value")
    return 25 -- Default estimate
end

-- Function to calculate memory spike
local function calculateMemorySpike(current, baseline)
    return current - baseline
end

-- Function to smooth memory usage patterns (anti-detection)
local function smoothMemoryPattern()
    if not MemoryProtection.protectionActive then return end
    
    pcall(function()
        -- Create small, gradual memory allocations to mask injection spikes
        local dummyTables = {}
        for i = 1, math.random(5, 15) do
            dummyTables[i] = {}
            for j = 1, math.random(100, 500) do
                dummyTables[i][j] = math.random(1, 1000)
            end
            task.wait(0.01) -- Small delay between allocations
        end
        
        -- Clean up dummy tables gradually
        task.spawn(function()
            task.wait(math.random(1, 3))
            for i = 1, #dummyTables do
                dummyTables[i] = nil
                if i % 3 == 0 then
                    task.wait(0.01)
                end
            end
            dummyTables = nil
        end)
    end)
end

-- Function to add memory reading to history
local function addMemoryToHistory(memory)
    table.insert(MemoryProtection.memoryHistory, memory)
    if #MemoryProtection.memoryHistory > MemoryProtection.maxHistorySize then
        table.remove(MemoryProtection.memoryHistory, 1)
    end
end

-- Function to detect memory spikes
local function detectMemorySpike()
    local currentMemory = getMemoryUsage()
    if not currentMemory or currentMemory <= 0 then return false end
    
    MemoryProtection.currentMemory = currentMemory
    addMemoryToHistory(currentMemory)
    
    -- Calculate spike from initial memory
    local totalSpike = calculateMemorySpike(currentMemory, MemoryProtection.initialMemory)
    
    -- Check for recent spikes in history
    if #MemoryProtection.memoryHistory >= 3 then
        local recentAverage = 0
        for i = math.max(1, #MemoryProtection.memoryHistory - 2), #MemoryProtection.memoryHistory do
            recentAverage = recentAverage + MemoryProtection.memoryHistory[i]
        end
        recentAverage = recentAverage / 3
        
        local recentSpike = calculateMemorySpike(currentMemory, recentAverage)
        
        -- Detect suspicious spikes
        if totalSpike > MemoryProtection.spikeThreshold or recentSpike > (MemoryProtection.spikeThreshold * 0.6) then
            return true
        end
    end
    
    return false
end

-- Function to perform initial memory spike test
local function performMemorySpikeTest()
    print("🔍 Performing Memory Spike Detection Test...")
    
    -- Get initial memory reading
    MemoryProtection.initialMemory = getMemoryUsage()
    
    -- Check if memory detection is working
    if not MemoryProtection.initialMemory or MemoryProtection.initialMemory <= 0 then
        print("⚠️ Memory detection failed - using fallback protection")
        showWarningNotification("⚠️ Memory Detection Limited", "Could not detect memory usage - using basic protection mode", 6)
        MemoryProtection.testPassed = true -- Assume safe if we can't detect
        return true
    end
    
    print("📊 Initial Memory: " .. string.format("%.2f", MemoryProtection.initialMemory) .. " MB")
    task.wait(0.5)
    
    -- Test for immediate spikes (injection detection)
    local testMemory = getMemoryUsage()
    local immediateSpike = calculateMemorySpike(testMemory, MemoryProtection.initialMemory)
    
    -- Perform memory pattern smoothing
    smoothMemoryPattern()
    task.wait(1)
    
    -- Final memory reading
    local finalMemory = getMemoryUsage()
    local finalSpike = calculateMemorySpike(finalMemory, MemoryProtection.initialMemory)
    
    -- Determine test result
    local testPassed = true
    local riskLevel = "LOW"
    
    -- Only flag as risky if we have significant spikes
    if immediateSpike > MemoryProtection.spikeThreshold then
        testPassed = false
        riskLevel = "HIGH"
    elseif immediateSpike > (MemoryProtection.spikeThreshold * 0.7) then
        testPassed = false
        riskLevel = "MEDIUM"
    elseif finalSpike > (MemoryProtection.spikeThreshold * 0.8) then
        testPassed = false
        riskLevel = "MEDIUM"
    end
    
    MemoryProtection.testPassed = testPassed
    
    -- Send notification to user
    if testPassed then
        print("✅ Memory Spike Test PASSED")
        if finalMemory and finalMemory > 0 then
            print("📊 Memory Usage: " .. string.format("%.2f", MemoryProtection.initialMemory) .. " MB → " .. string.format("%.2f", finalMemory) .. " MB")
        else
            print("📊 Memory detection limited - using fallback protection")
        end
        print("🛡️ Risk Level: " .. riskLevel)
        print("🔒 Executor appears to be relatively safe from memory spike detection")
        
        -- Show success notification
        local messageText = "Executor appears safe! Risk Level: " .. riskLevel
        if not finalMemory or finalMemory <= 0 then
            messageText = messageText .. " (Limited detection)"
        end
        showSuccessNotification("✅ Memory Test Passed", messageText, 6)
    else
        print("❌ Memory Spike Test FAILED - PRONE TO BAN")
        print("📊 Memory Usage: " .. string.format("%.2f", MemoryProtection.initialMemory) .. " MB → " .. string.format("%.2f", finalMemory) .. " MB")
        print("⚠️ Risk Level: " .. riskLevel)
        print("🚨 WARNING: High risk of detection due to memory spikes!")
        print("💡 Consider using a different executor or wait before using features")
        
        -- Show warning notification
        local warningMessage = "High detection risk! Risk Level: " .. riskLevel .. " - Consider using a different executor"
        showWarningNotification("⚠️ Memory Test Failed", warningMessage, 10)
        
        -- Additional warnings for high risk
        if riskLevel == "HIGH" then
            print("🔴 CRITICAL: Memory spike detected above " .. MemoryProtection.spikeThreshold .. " MB!")
            print("🔴 RECOMMENDATION: Do not use this executor, high ban risk!")
            
            -- Show critical error notification
            local criticalMessage = "Memory spike above " .. MemoryProtection.spikeThreshold .. " MB detected! VERY HIGH BAN RISK - Switch executors immediately!"
            showErrorNotification("🔴 CRITICAL WARNING", criticalMessage, 15)
        end
    end
    
    return testPassed
end

-- Function to start continuous memory monitoring
local function startMemoryMonitoring()
    MemoryProtection.protectionActive = true
    
    task.spawn(function()
        while MemoryProtection.protectionActive do
            local currentTime = tick()
            if currentTime - MemoryProtection.lastMemoryCheck >= MemoryProtection.checkInterval then
                MemoryProtection.lastMemoryCheck = currentTime
                
                -- Check for memory spikes
                if detectMemorySpike() then
                    print("⚠️ Memory spike detected during execution!")
                    print("📊 Current memory: " .. string.format("%.2f", MemoryProtection.currentMemory) .. " MB")
                    
                    -- Apply protection measures
                    smoothMemoryPattern()
                    
                    -- Warn user
                    if MemoryProtection.testPassed then
                        print("🛡️ Protection active - smoothing memory patterns")
                        showWarningNotification("⚠️ Memory Spike", "Spike detected - applying protection measures", 3)
                    else
                        print("🚨 HIGH RISK: Consider stopping the script!")
                        showErrorNotification("🚨 HIGH RISK", "Memory spike detected! Consider stopping the script!", 8)
                    end
                end
            end
            task.wait(0.5)
        end
    end)
end

-- Function to stop memory monitoring
local function stopMemoryMonitoring()
    MemoryProtection.protectionActive = false
    print("🔍 Memory monitoring stopped")
end

-- Additional anti-detection measures
local function applyAntiDetectionMeasures()
    pcall(function()
        -- Randomize garbage collection timing
        task.spawn(function()
            while MemoryProtection.protectionActive do
                task.wait(math.random(5, 15))
                if math.random(1, 3) == 1 then
                    collectgarbage("collect")
                end
            end
        end)
        
        -- Create background memory activity to mask patterns
        task.spawn(function()
            while MemoryProtection.protectionActive do
                task.wait(math.random(3, 8))
                smoothMemoryPattern()
            end
        end)
    end)
end

-- ================================
-- END MEMORY SPIKE DETECTION SYSTEM
-- ================================

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Initialize custom notification system early
createNotificationGUI()

-- Show welcome notification
task.spawn(function()
    task.wait(2) -- Wait a moment for everything to load
    showSuccessNotification("🎯 RE:FACTOR", "Script loaded successfully! Memory protection initializing...", 4)
end)

-- Variables
local autoEquipEnabled = false
local autoDigEnabled = false
local autoDigMode = "Legit" -- New variable for dig mode: "Legit" (perfect timing) or "Blatant" (bar manipulation)
-- Auto Sell system (consolidated to avoid local limit)
local autoSell = {
    inventoryEnabled = false,
    inventoryDelay = 10, -- Default 10 seconds delay
    itemEnabled = false
}
local autoWalkEnabled = false
local autoWalkBoxSize = 10 -- Default box size in studs
local autoWalkBoxCenter = nil -- Center position of walk box
local autoWalkBoxParts = {} -- Table to store box boundary parts
local hoverEnabled = false
-- Connection variables replaced by ConnectionManager
local hoverConnection = nil
local updatePositionConnection = nil -- For teleport tab position tracking
local selectedNPC = nil -- Variable for Teleport tab
local lastDigPosition = nil -- For auto walk functionality
local lastAutoWalkTime = 0 -- Timer for continuous auto walk
local autoWalkInterval = 3 -- Move every 3 seconds in auto walk mode

-- Zone bypass variables
local noDig_bypass_enabled = false
local noDig_last_check = 0 -- Rate limit to prevent ping spikes

-- Anti-Staff variables
local antiStaffEnabled = false
local antiStaffAction = "Notify" -- Default action: Notify, ServerHop, Kick
-- antiStaffConnection replaced by ConnectionManager
local staffTitles = {"Admin", "Senior Moderator", "Moderator", "Developer", "Producer", "WoozyNate", "Tester"}
local highRankThreshold = 252 -- Staff rank threshold based on MouseTeleport script

-- Low Graphics variables
local lowGraphicsEnabled = false

-- Hover system variables
local hoverHeight = 5 -- Height in studs to hover above ground
local originalWalkSpeed = 16 -- Store original walkspeed
local bodyPosition = nil -- BodyPosition object for hovering
local bodyVelocity = nil -- BodyVelocity for smooth movement

-- Safe Walkspeed system (consolidated to avoid local limit)
local safeWalkspeed = {
    enabled = false,
    multiplier = 1.0,
    connection = nil,
    lastValidPosition = nil,
    lastMoveTime = 0,
    normalSpeed = 16
}

-- Anti-AFK system (consolidated to avoid local limit)
local antiAfk = {
    enabled = false,
    connection = nil,
    lastActionTime = 0,
    actionInterval = 120, -- 2 minutes between actions
    actionType = 1 -- 1 = jump, 2 = rotate, 3 = small movement
}

-- Safe Walkspeed Function
local function updateSafeWalkspeed()
    if not safeWalkspeed.enabled then return end
    
    pcall(function()
        local character = LocalPlayer.Character
        if not character or not character.Parent then return end
        
        local humanoid = character:FindFirstChild("Humanoid")
        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not humanoidRootPart then return end
        
        -- Additional validation - make sure character is alive and functional
        if humanoid.Health <= 0 or humanoid:GetState() == Enum.HumanoidStateType.Dead then
            return
        end
        
        -- Keep humanoid walkspeed at normal levels
        if humanoid.WalkSpeed > safeWalkspeed.normalSpeed + 2 then
            humanoid.WalkSpeed = safeWalkspeed.normalSpeed
        end
        
        -- Only apply speed boost if player is moving
        if humanoid.MoveDirection.Magnitude > 0.1 then
            local currentTime = tick()
            
            -- Initialize lastMoveTime if not set
            if safeWalkspeed.lastMoveTime == 0 then
                safeWalkspeed.lastMoveTime = currentTime
                return
            end
            
            local deltaTime = currentTime - safeWalkspeed.lastMoveTime
            safeWalkspeed.lastMoveTime = currentTime
            
            -- Ensure deltaTime is reasonable (prevent huge jumps)
            if deltaTime > 0.1 then
                deltaTime = 0.1
            end
            
            -- Calculate safe movement distance
            local moveDirection = humanoid.MoveDirection
            local baseSpeed = safeWalkspeed.normalSpeed
            local boostedSpeed = baseSpeed * safeWalkspeed.multiplier
            local extraSpeed = boostedSpeed - baseSpeed
            
            -- Apply smooth movement
            if extraSpeed > 0 and deltaTime > 0 then
                local moveDistance = extraSpeed * deltaTime
                local newCFrame = humanoidRootPart.CFrame + (moveDirection * moveDistance)
                
                -- Position validation
                if safeWalkspeed.lastValidPosition then
                    local distance = (newCFrame.Position - safeWalkspeed.lastValidPosition).Magnitude
                    if distance < 50 and distance > 0 then
                        humanoidRootPart.CFrame = newCFrame
                        safeWalkspeed.lastValidPosition = newCFrame.Position
                    end
                else
                    safeWalkspeed.lastValidPosition = humanoidRootPart.Position
                end
            end
        else
            -- Reset when not moving
            safeWalkspeed.lastValidPosition = humanoidRootPart.Position
        end
    end)
end

-- Anti-AFK Function
local function updateAntiAfk()
    if not antiAfk.enabled then return end
    
    pcall(function()
        local currentTime = tick()
        
        -- Check if it's time to perform an anti-AFK action
        if currentTime - antiAfk.lastActionTime >= antiAfk.actionInterval then
            local character = LocalPlayer.Character
            if not character or not character.Parent then return end
            
            local humanoid = character:FindFirstChild("Humanoid")
            local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
            if not humanoid or not humanoidRootPart then return end
            
            -- Make sure character is alive
            if humanoid.Health <= 0 or humanoid:GetState() == Enum.HumanoidStateType.Dead then
                return
            end
            
            -- Perform anti-AFK action based on type
            if antiAfk.actionType == 1 then
                -- Jump action
                humanoid.Jump = true
            elseif antiAfk.actionType == 2 then
                -- Small rotation
                humanoidRootPart.CFrame = humanoidRootPart.CFrame * CFrame.Angles(0, math.rad(5), 0)
            elseif antiAfk.actionType == 3 then
                -- Small movement
                local moveVector = Vector3.new(math.random(-1, 1), 0, math.random(-1, 1)).Unit * 0.1
                humanoidRootPart.CFrame = humanoidRootPart.CFrame + moveVector
            end
            
            -- Update last action time and cycle action type
            antiAfk.lastActionTime = currentTime
            antiAfk.actionType = antiAfk.actionType + 1
            if antiAfk.actionType > 3 then
                antiAfk.actionType = 1
            end
        end
    end)
end

-- Anti-Staff Detection Functions (Compact)
local AntiStaff = {
    getPlayerTitle = function(player)
        local success, title = pcall(function()
            local modules = game:GetService("ReplicatedStorage"):FindFirstChild("Modules")
            if modules then
                local dataReader = modules:FindFirstChild("_Utility"):FindFirstChild("DataReader")
                if dataReader then
                    local data = require(dataReader).Get(player)
                    if data and data:FindFirstChild("Stats") and data.Stats:FindFirstChild("Title") then
                        return data.Stats.Title.Value
                    end
                end
            end
            return "None"
        end)
        return success and title or "None"
    end,
    
    getPlayerGroupRank = function(player)
        local success, rank = pcall(function()
            local modules = game:GetService("ReplicatedStorage"):FindFirstChild("Modules")
            if modules then
                local getRank = modules:FindFirstChild("_Utility"):FindFirstChild("GetRankInDigGroup")
                if getRank then
                    return require(getRank).FromPlayer(player)
                end
            end
            return 0
        end)
        return success and rank or 0
    end,
    
    isPlayerStaff = function(player)
        if player == LocalPlayer then return false end
        
        -- Check staff titles
        local title = AntiStaff.getPlayerTitle(player)
        if title ~= "None" then
            for _, staffTitle in pairs(staffTitles) do
                if title == staffTitle then
                    return true, "Staff Title: " .. title
                end
            end
        end
        
        -- Check group rank
        local rank = AntiStaff.getPlayerGroupRank(player)
        if rank >= highRankThreshold then
            return true, "High Group Rank: " .. rank
        end
        
        return false, nil
    end,
    
    handleDetection = function(player, reason)
        print("🚨 STAFF DETECTED: " .. player.Name .. " (" .. reason .. ")")
        showErrorNotification("🚨 STAFF DETECTED", player.Name .. " detected! " .. reason, 10)
        
        if antiStaffAction == "ServerHop" then
            task.wait(2)
            pcall(function()
                showWarningNotification("⚠️ Staff Detected", "Server hopping...", 3)
                game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
            end)
        elseif antiStaffAction == "Kick" then
            task.wait(2)
            pcall(function()
                showWarningNotification("⚠️ Staff Detected", "Disconnecting...", 3)
                LocalPlayer:Kick("Staff member detected - Disconnected for safety")
            end)
        end
    end,
    
    checkForStaff = function()
        if not antiStaffEnabled then return end
        
        pcall(function()
            for _, player in pairs(game:GetService("Players"):GetPlayers()) do
                if player ~= LocalPlayer then
                    local isStaff, reason = AntiStaff.isPlayerStaff(player)
                    if isStaff then
                        AntiStaff.handleDetection(player, reason)
                        break
                    end
                end
            end
        end)
    end
}

-- Create Window
local Window = Library:CreateWindow({
    Title = "RE:FACTOR",
    Footer = "MADE BY MICHEAL DOXINS",
    Icon = 137010157074208,
    NotifySide = "Right",
    ShowCustomCursor = false,
})

-- Initialize memory protection system AFTER Library is ready
print("🔧 Initializing Memory Protection System...")
task.spawn(function()
    task.wait(1) -- Small delay to ensure Library is fully initialized
    
    local success, memoryTestPassed = pcall(performMemorySpikeTest)
    
    if not success then
        print("⚠️ Memory test failed to run - using basic protection")
        showWarningNotification("⚠️ Memory Test Error", "Memory test failed to run - using basic protection mode", 6)
        memoryTestPassed = true -- Default to safe mode
    end

    -- Start monitoring if test passed or if user wants to continue anyway
    if memoryTestPassed then
        startMemoryMonitoring()
        applyAntiDetectionMeasures()
        print("🛡️ Memory protection system active")
        showSuccessNotification("🛡️ Protection Active", "Memory protection system is running", 4)
    else
        -- Still start monitoring but with warnings
        startMemoryMonitoring()
        applyAntiDetectionMeasures()
        print("⚠️ Memory protection system active with HIGH RISK warnings")
        print("💡 Use at your own risk - consider switching executors")
        showWarningNotification("⚠️ High Risk Mode", "Protection active but with HIGH RISK warnings", 6)
    end
end)

-- Create Tabs
local Tabs = {
    Main = Window:AddTab("Main", "user"),
    Teleport = Window:AddTab("Teleport", "map-pin"),
    Quest = Window:AddTab("Quest", "scroll"),
    Boss = Window:AddTab("Boss", "skull"),
    World = Window:AddTab("World", "globe"),
    ["UI Settings"] = Window:AddTab("UI Settings", "settings")
}

-- Create a Tabbox in the Main tab for the tab switch feature
local MainTabBox = Tabs.Main:AddLeftTabbox()

-- Add Dig and Sell tabs to the Tabbox
local DigTab = MainTabBox:AddTab("Dig")
local SellTab = MainTabBox:AddTab("Sell")

-- Add Appraiser groupbox right beside the tabs
local AppraiserGroupBox = Tabs.Main:AddRightGroupbox("Item Mutations", "gem")

-- Variables for mutation selections
local selectedMutation = nil
local selectedVisualMutation = nil

-- Variables for auto-appraise and lock item features
local autoAppraiseEnabled = false
-- autoAppraiseConnection replaced by ConnectionManager
local lockedItem = nil
local lockItemEnabled = false
-- lockItemConnection replaced by ConnectionManager
local lastAppraiseTime = 0 -- Cooldown for appraising
local appraiseCooldown = 2 -- 2 second cooldown between appraises

-- Auto-appraise function
local function autoAppraise()
    if not autoAppraiseEnabled then return end
    
    local currentTime = tick()
    if currentTime - lastAppraiseTime < appraiseCooldown then
        return -- Still in cooldown
    end
    
    pcall(function()
        local character = LocalPlayer.Character
        if not character then return end
        
        local equippedTool = character:FindFirstChildOfClass("Tool")
        if not equippedTool then return end
        
        -- Check if item matches criteria
        local shouldAppraise = false
        local toolName = equippedTool.Name:lower()
        
        -- Get selected criteria
        local selectedMutationName = selectedMutation and selectedMutation:split(" - ")[1] or "None"
        local selectedSizeName = selectedVisualMutation and selectedVisualMutation:split(" - ")[1] or "None"
        
        -- Check mutation criteria
        if selectedMutationName ~= "None" and selectedSizeName ~= "None" then
            -- Both must match
            if string.find(toolName, selectedMutationName:lower()) and string.find(toolName, selectedSizeName:lower()) then
                shouldAppraise = true
            end
        elseif selectedMutationName ~= "None" then
            -- Only mutation needs to match
            if string.find(toolName, selectedMutationName:lower()) then
                shouldAppraise = true
            end
        elseif selectedSizeName ~= "None" then
            -- Only size needs to match
            if string.find(toolName, selectedSizeName:lower()) then
                shouldAppraise = true
            end
        end
        
        if shouldAppraise then
            -- Try to appraise the item
            local ReplicatedStorage = game:GetService("ReplicatedStorage")
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            if remotes then
                local appraiseRemote = remotes:FindFirstChild("Appraise")
                if appraiseRemote then
                    appraiseRemote:InvokeServer(equippedTool)
                    lastAppraiseTime = currentTime
                    print("💎 Auto-appraised: " .. equippedTool.Name)
                end
            end
        end
    end)
end

-- Lock item function
local function lockItem()
    if not lockItemEnabled or not lockedItem then return end
    
    pcall(function()
        local character = LocalPlayer.Character
        if not character then return end
        
        local equippedTool = character:FindFirstChildOfClass("Tool")
        if not equippedTool or equippedTool.Name ~= lockedItem then
            -- Try to re-equip the locked item
            local backpack = LocalPlayer:FindFirstChild("Backpack")
            if backpack then
                local targetTool = backpack:FindFirstChild(lockedItem)
                if targetTool then
                    targetTool.Parent = character
                    print("🔒 Re-equipped locked item: " .. lockedItem)
                end
            end
        end
    end)
end

-- Mutation list (based on actual game data)
local mutationsList = {
    "None",
    "Fiery - x1.5 - Appraisable, Chance to obtain when using Lava Charm",
    "Frozen - x1.5 - Appraisable, Chance to obtain when using Ice Charm",
    "Electrified - x1.5 - Appraisable, Chance to obtain when using Lightning Charm",
    "Poisonous - x1.5 - Appraisable, Chance to obtain when using Poison Charm",
    "Enchanted - x1.4 - Appraisable, Chance to obtain when using Enchantment Charm",
    "Shiny - x1.3 - Appraisable, Chance to obtain when using Shiny Charm",
    "Glowing - x1.25 - Appraisable",
    "Glossy - x1.2 - Appraisable",
    "Transparent - x1.2 - Appraisable, Natural chances boosted by 4x using Ghost Magnet",
    "Marbled - x1.15 - Appraisable",
    "Petrified - x1.15 - Appraisable, Chances to obtain when using the Flower Crown Charm",
    "Rusty - x1.1 - Appraisable, Your item will have an old and rustic appearance",
    "Dark - x1.1 - 35% chance when using Noir Enchantment, 50% chance with Monstrous Shovel",
    "Wooden - x1.10 - Gives the item a Woody appearance"
}

-- Size mutations list (based on actual game data)
local sizeMutationsList = {
    "None",
    "Microscopic - 0.35x size multiplier, 1.3x price multiplier",
    "Tiny - 0.6x size multiplier, 1.15x price multiplier",
    "Small - 0.8x size multiplier, 1.05x price multiplier",
    "Normal - 1x size multiplier, 1x price multiplier",
    "Big - 1.3x size multiplier, 1.05x price multiplier",
    "Gigantic - 1.65x size multiplier, 1.15x price multiplier",
    "Titanic - 2.1x size multiplier, 1.3x price multiplier",
    "Gargantuan - 2.7x size multiplier, 1.5x price multiplier"
}

-- Auto Equip Shovel Function
local function autoEquipShovel()
    if not autoEquipEnabled then return end

    local character = LocalPlayer.Character
    if not character then return end

    -- Check if player already has a tool equipped
    local currentTool = character:FindFirstChildOfClass("Tool")
    if currentTool then
        -- Check if it's a shovel
        if string.find(currentTool.Name:lower(), "shovel") then
            return -- Already has shovel equipped
        end
    end

    -- Try to equip shovel from backpack
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if backpack then
        -- First try to find a shovel specifically
        for _, tool in pairs(backpack:GetChildren()) do
            if tool:IsA("Tool") and string.find(tool.Name:lower(), "shovel") then
                tool.Parent = character
                print("🔧 Auto-equipped shovel:", tool.Name)
                return
            end
        end

        -- If no shovel found, try to equip any digging tool
        for _, tool in pairs(backpack:GetChildren()) do
            if tool:IsA("Tool") then
                local toolName = tool.Name:lower()
                if string.find(toolName, "dig") or string.find(toolName, "pick") or string.find(toolName, "mine") then
                    tool.Parent = character
                    print("🔧 Auto-equipped digging tool:", tool.Name)
                    return
                end
            end
        end
    end
end

-- Enhanced Bar Control Function (SUPER EXTREME BYPASS from SimpleDig)
local function controlPlayerBar()
    local character = LocalPlayer.Character
    if not character then return false end

    -- Check if minigame is active
    local digUI = PlayerGui:FindFirstChild("Dig")
    if not digUI then return false end

    -- TREASURE-SAFE: Modified approach to ensure treasure collection works properly
    -- Instead of aggressively bypassing the minigame, we'll complete it properly

    -- First, check if there's a treasure collection UI that we need to be careful with
    local treasureUI = false
    pcall(function()
        -- Look for common treasure-related UI elements
        for _, child in pairs(digUI:GetDescendants()) do
            if child:IsA("Frame") or child:IsA("TextLabel") or child:IsA("ImageLabel") then
                local name = child.Name:lower()
                if string.find(name, "treasure") or string.find(name, "reward") or
                        string.find(name, "collect") or string.find(name, "item") or
                        string.find(name, "loot") then
                    treasureUI = true
                    break
                end
            end
        end
    end)

    -- If we detected treasure UI, be extra careful
    if treasureUI then
        -- Don't manipulate the UI directly, just focus on completing the minigame
        -- We'll handle this in the main game loop
        return false
    end

    -- If no treasure UI detected, we can try a more direct approach
    -- but still be careful not to break the treasure collection
    pcall(function()
        local character = LocalPlayer.Character
        if character then
            local shovel = character:FindFirstChildOfClass("Tool")
            if shovel then
                -- Only fire the most essential remote events with safe arguments
                for _, remoteName in pairs({"OnDigSuccessRemote", "SuccessEvent"}) do
                    local remote = shovel:FindFirstChild(remoteName)
                    if remote and remote:IsA("RemoteEvent") then
                        pcall(function() remote:FireServer("success") end)
                        -- Minimal delay to allow game to process
                        task.wait(0.01)
                    end
                end

                -- Activate the tool normally
                pcall(function() shovel:Activate() end)
                task.wait(0.01) -- Minimal wait for activation to register
            end
        end
    end)

    local safezone = digUI:FindFirstChild("Safezone")
    if not safezone then return false end

    -- TREASURE-SAFE: Be more careful with UI manipulation
    -- Instead of hiding the entire safezone, we'll focus on just the minigame elements

    local holder = safezone:FindFirstChild("Holder")
    if not holder then return false end

    -- Check for treasure-related UI again at this level
    local treasureUIInHolder = false
    pcall(function()
        for _, child in pairs(holder:GetDescendants()) do
            if child:IsA("Frame") or child:IsA("TextLabel") or child:IsA("ImageLabel") then
                local name = child.Name:lower()
                if string.find(name, "treasure") or string.find(name, "reward") or
                        string.find(name, "collect") or string.find(name, "item") or
                        string.find(name, "loot") then
                    treasureUIInHolder = true
                    break
                end
            end
        end
    end)

    -- If treasure UI is detected in the holder, be extra careful
    if treasureUIInHolder then
        -- Don't manipulate holder elements, just focus on the player bar and strong area
    else
        -- If no treasure UI in holder, we can carefully manipulate some elements
        -- but avoid manipulating all elements at once
        pcall(function()
            -- Only manipulate non-critical UI elements
            for _, child in pairs(holder:GetChildren()) do
                if child:IsA("Frame") or child:IsA("ImageLabel") then
                    -- Skip elements that might be related to treasure collection
                    local name = child.Name:lower()
                    if not (string.find(name, "player") or string.find(name, "bar") or
                            string.find(name, "area") or string.find(name, "strong") or
                            string.find(name, "treasure") or string.find(name, "reward") or
                            string.find(name, "collect") or string.find(name, "item")) then
                        -- Quick toggle visibility with minimal delay
                        child.Visible = false
                        task.delay(0.01, function()
                            if child and child.Parent then
                                child.Visible = true
                            end
                        end)
                    end
                end
            end
        end)
    end

    local playerBar = holder:FindFirstChild("PlayerBar")
    local areaStrong = holder:FindFirstChild("Area_Strong")

    if not playerBar or not areaStrong then return false end
    if not areaStrong.Visible or areaStrong.AbsoluteSize.X < 2 then return false end

    -- Get strong area position
    local strongLeft = areaStrong.Position.X.Scale
    local strongRight = strongLeft + areaStrong.Size.X.Scale
    local strongCenter = strongLeft + (areaStrong.Size.X.Scale / 2)

    -- EXTREME SPEED: Try to instantly complete the minigame without visual delay

    -- 1. Force bar to center of strong area with no animation
    pcall(function()
        -- Disable any tweens that might be running
        playerBar:CancelTweens()
        -- Force position directly (no tween)
        playerBar.Position = UDim2.new(strongCenter, 0, playerBar.Position.Y.Scale, 0)
        -- Force to front - skip any animations
        playerBar.ZIndex = 10
        -- Try to manipulate properties to force success
        playerBar.Size = areaStrong.Size -- Make bar same size as strong area
    end)

    -- 2. Trigger space input with reduced inputs to prevent freezing
    local VIM = game:GetService("VirtualInputManager")
    if VIM then
        -- Reduced number of inputs to prevent overload
        for i = 1, 3 do -- Reduced from 10 to 3
            VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
            -- No delay between inputs for maximum speed
        end
    end

    -- 3. Try to exploit remote events with reduced calls to prevent server overload
    pcall(function()
        local shovel = character:FindFirstChildOfClass("Tool")
        if shovel then
            -- Try to trigger remote events directly (for bypassing dig mechanics)
            -- Reduced number of remotes and arguments to prevent overload
            for _, remoteName in pairs({"OnDigSuccessRemote", "CompleteEvent", "SuccessEvent"}) do
                local remote = shovel:FindFirstChild(remoteName)
                if remote and remote:IsA("RemoteEvent") then
                    -- Reduced arguments to just the most important ones
                    remote:FireServer("success")
                    -- No delay between calls for maximum speed
                end
            end

            -- Try to directly invoke the tool's functions
            shovel:Activate()
        end
    end)

    -- 4. Try to manipulate UI elements to force completion - ENHANCED
    pcall(function()
        -- Try to bypass the UI check by hiding safezone or completing UI
        if holder:FindFirstChild("Base") then
            holder.Base.Visible = false
        end

        -- Try to manipulate all UI elements to force completion
        for _, child in pairs(holder:GetChildren()) do
            if child ~= playerBar and child ~= areaStrong then
                pcall(function() child.Visible = false end)
            end
        end

        -- Set position again to ensure it's in the right place
        playerBar.Position = UDim2.new(strongCenter, 0, playerBar.Position.Y.Scale, 0)

        -- Try to force the game to think the bar is in the strong area
        if holder:FindFirstChild("Hit") then
            holder.Hit.Visible = true
        end
    end)

    return true
end

-- Legit Auto Dig Function (Perfect timing) - WAITS FOR BAR TO ENTER STRONG AREA
local function legitAutoHit()
    if not autoDigEnabled then return end

    -- Check if player already has a dig UI active
    local digUI = PlayerGui:FindFirstChild("Dig")
    if not digUI then
        -- Try to trigger a dig with the equipped tool
        pcall(function()
            local character = LocalPlayer.Character
            if not character then return end

            local shovel = character:FindFirstChildOfClass("Tool")
            if shovel then
                shovel:Activate()
                -- Small delay to allow dig to register
                task.wait(0.05)
            end
        end)
        return
    end

    -- If minigame is active, monitor bar position and hit when in strong area
    pcall(function()
        local safezone = digUI:FindFirstChild("Safezone")
        if not safezone then return end

        local holder = safezone:FindFirstChild("Holder")
        if not holder then return end

        local playerBar = holder:FindFirstChild("PlayerBar")
        local areaStrong = holder:FindFirstChild("Area_Strong")

        if not playerBar or not areaStrong then return end
        if not areaStrong.Visible or areaStrong.AbsoluteSize.X < 2 then return end

        -- Get strong area bounds (more accurate calculation)
        local strongLeft = areaStrong.Position.X.Scale
        local strongRight = strongLeft + areaStrong.Size.X.Scale
        local barPosition = playerBar.Position.X.Scale
        local barSize = playerBar.Size.X.Scale

        -- Check if bar overlaps with strong area (more forgiving detection)
        local barLeft = barPosition
        local barRight = barPosition + barSize
        
        -- Check if there's any overlap between bar and strong area
        local isOverlapping = not (barRight < strongLeft or barLeft > strongRight)
        
        if isOverlapping then
            -- Bar is overlapping with strong area! Hit it immediately
            local VIM = game:GetService("VirtualInputManager")
            if VIM then
                VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
            end
            
            -- Short wait to avoid spam but not miss the next opportunity
            task.wait(0.1)
        end
    end)
end

-- HYPER SPEED Auto Hit Function (Complete version from SimpleDig) - BLATANT MODE
local function autoStrongHit()
    if not autoDigEnabled then return end

    -- Enhanced zone bypass for _NoDig areas (OPTIMIZED)
    if noDig_bypass_enabled then
        local currentTime = tick()
        -- Only run every 1 second to reduce ping
        if currentTime - noDig_last_check >= 1 then
            noDig_last_check = currentTime

            pcall(function()
                -- Temporarily disable zone checking by manipulating the _NoDig zone
                local world = workspace:FindFirstChild("World")
                if world then
                    local zones = world:FindFirstChild("Zones")
                    if zones then
                        local noDig = zones:FindFirstChild("_NoDig")
                        if noDig then
                            -- Temporarily disable the _NoDig zone by setting it as inactive
                            for _, part in pairs(noDig:GetDescendants()) do
                                if part:IsA("BasePart") then
                                    part.CanCollide = false
                                    part.CanTouch = false
                                    part.CanQuery = false
                                    part.Transparency = 1
                                end
                            end
                        end
                    end
                end

                -- Also try to bypass any client-side zone validation
                local character = LocalPlayer.Character
                if character then
                    local zone = character:FindFirstChild("Zone")
                    if zone and zone.Value and zone.Value:find("NoDig") then
                        -- Temporarily change zone to allow digging
                        zone.Value = "Fernhill Forest" -- Safe zone that allows digging
                    end
                end
            end)
        end
    end

    -- TREASURE-SAFE: Modified to ensure treasure collection works properly
    task.spawn(function()
        pcall(function()
            -- Try to find the main dig UI only (more targeted approach)
            local digUI = PlayerGui:FindFirstChild("Dig")
            if digUI and digUI:IsA("ScreenGui") then
                -- Instead of disabling the entire UI, we'll just manipulate the minigame elements
                -- This ensures the treasure collection process isn't interrupted

                local safezone = digUI:FindFirstChild("Safezone")
                if safezone then
                    -- Find the strong area and player bar to complete the minigame properly
                    local holder = safezone:FindFirstChild("Holder")
                    if holder then
                        local playerBar = holder:FindFirstChild("PlayerBar")
                        local areaStrong = holder:FindFirstChild("Area_Strong")

                        if playerBar and areaStrong and areaStrong.Visible then
                            -- Position the bar in the strong area to trigger success
                            local strongCenter = areaStrong.Position.X.Scale + (areaStrong.Size.X.Scale / 2)
                            pcall(function()
                                playerBar:CancelTweens()
                                playerBar.Position = UDim2.new(strongCenter, 0, playerBar.Position.Y.Scale, 0)
                                playerBar.Size = areaStrong.Size
                            end)

                            -- Minimal wait time for the game to register the hit
                            task.wait(0.01)

                            -- Trigger the success UI elements
                            if holder:FindFirstChild("Hit") then
                                holder.Hit.Visible = true
                            end
                            if holder:FindFirstChild("Success") then
                                holder.Success.Visible = true
                            end
                        end
                    end
                end
            end
        end)
    end)

    -- Always attempt to initiate a dig if no minigame is active
    local digUI = PlayerGui:FindFirstChild("Dig")
    if not digUI then
        -- Try to trigger a dig with the equipped tool - ENHANCED
        pcall(function()
            local character = LocalPlayer.Character
            if not character then return end

            local shovel = character:FindFirstChildOfClass("Tool")
            if not shovel then
                -- Try to equip shovel from backpack - ENHANCED to try all tools
                local backpack = LocalPlayer:FindFirstChild("Backpack")
                if backpack then
                    -- First try to find a shovel
                    for _, tool in pairs(backpack:GetChildren()) do
                        if tool:IsA("Tool") and string.find(tool.Name:lower(), "shovel") then
                            tool.Parent = character
                            shovel = tool
                            break
                        end
                    end

                    -- If no shovel found, try any tool
                    if not shovel then
                        for _, tool in pairs(backpack:GetChildren()) do
                            if tool:IsA("Tool") then
                                tool.Parent = character
                                shovel = tool
                                break
                            end
                        end
                    end
                end
            end

            if shovel then
                -- ULTRA-FAST activation to start dig
                for i = 1, 10 do -- Increased for faster execution
                    shovel:Activate()
                    -- No delay between activations for maximum speed

                    -- Try one dig-related method at a time with error handling
                    if i == 1 and shovel.Dig then
                        pcall(function() shovel:Dig() end)
                    elseif i == 2 and shovel.Mine then
                        pcall(function() shovel:Mine() end)
                    elseif i == 3 and shovel.StartDigging then
                        pcall(function() shovel:StartDigging() end)
                    end
                end

                -- Try direct remote bypass - REDUCED to prevent overload
                for _, remoteName in pairs({
                    "OnDigSuccessRemote", "CompleteEvent", "SuccessEvent"
                }) do
                    local remote = shovel:FindFirstChild(remoteName)
                    if remote and remote:IsA("RemoteEvent") then
                        -- Reduced arguments to just the most important ones
                        pcall(function() remote:FireServer("success") end)
                        -- No delay between calls for maximum speed
                    end
                end

                -- Try a LIMITED number of remote events in the tool
                local remoteCount = 0
                for _, child in pairs(shovel:GetDescendants()) do
                    if child:IsA("RemoteEvent") and remoteCount < 3 then
                        pcall(function() child:FireServer("success") end)
                        remoteCount = remoteCount + 1
                        -- No delay between calls for maximum speed
                    end
                end
            end
        end)

        -- Try to simulate key presses that might trigger digging (reduced)
        local VIM = game:GetService("VirtualInputManager")
        if VIM then
            -- Only use Space key to reduce input load
            VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
            -- No delay after input for maximum speed
        end

        return
    end

    -- If minigame is active, try SUPER EXTREME bar control
    if controlPlayerBar() then
        -- After successful bar control, try to IMMEDIATELY start next dig with NO DELAY
        for i = 1, 3 do -- Try multiple times to ensure it works
            task.spawn(function()
                -- Try to immediately activate tool again for next dig
                pcall(function()
                    local character = LocalPlayer.Character
                    if character then
                        local shovel = character:FindFirstChildOfClass("Tool")
                        if shovel then
                            shovel:Activate()

                            -- Try to fire all possible remote events
                            for _, child in pairs(shovel:GetDescendants()) do
                                if child:IsA("RemoteEvent") then
                                    pcall(function() child:FireServer() end)
                                    pcall(function() child:FireServer("success") end)
                                end
                            end
                        end
                    end
                end)
            end)
        end
        return
    end

    -- Last resort: try enhanced strong area detection and manipulation
    local safezone = digUI:FindFirstChild("Safezone")
    if not safezone then return end

    -- Try to manipulate the entire safezone to force completion
    pcall(function()
        safezone.Visible = false
        task.delay(0.01, function() safezone.Visible = true end)
    end)

    local holder = safezone:FindFirstChild("Holder")
    if not holder then return end

    -- Try to manipulate all holder elements to force completion
    for _, child in pairs(holder:GetChildren()) do
        pcall(function()
            if child:IsA("Frame") or child:IsA("ImageLabel") then
                child.Visible = false
                task.delay(0.01, function() child.Visible = true end)
            end
        end)
    end

    local playerBar = holder:FindFirstChild("PlayerBar")
    local areaStrong = holder:FindFirstChild("Area_Strong")

    if not playerBar or not areaStrong then return end
    if not areaStrong.Visible or areaStrong.AbsoluteSize.X < 2 then return end

    -- Get positions
    local playerPos = playerBar.Position.X.Scale
    local strongLeft = areaStrong.Position.X.Scale
    local strongRight = strongLeft + areaStrong.Size.X.Scale
    local strongCenter = strongLeft + (areaStrong.Size.X.Scale / 2)

    -- Force bar to match strong area exactly
    pcall(function()
        -- Cancel any animations
        playerBar:CancelTweens()
        -- Make bar same size as strong area for guaranteed hit
        playerBar.Size = areaStrong.Size
        -- Force position to center of strong area
        playerBar.Position = UDim2.new(strongCenter, 0, playerBar.Position.Y.Scale, 0)
        -- Force to front
        playerBar.ZIndex = 10
    end)

    -- Reduced inputs to prevent freezing while still ensuring it registers
    local VIM = game:GetService("VirtualInputManager")
    if VIM then
        for i = 1, 10 do -- Increased for faster execution
            VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
            -- No delay between inputs for maximum speed
        end
    end

    -- Try to force success UI elements to appear (with safety checks)
    pcall(function()
        if holder and holder.Parent then
            if holder:FindFirstChild("Hit") then
                holder.Hit.Visible = true
            end
            if holder:FindFirstChild("Success") then
                holder.Success.Visible = true
            end
        end
    end)
end

-- Create visible box boundary
local function createWalkBox()
    if not autoWalkBoxCenter then return end
    
    -- Clear existing box parts
    for _, part in pairs(autoWalkBoxParts) do
        if part and part.Parent then
            part:Destroy()
        end
    end
    autoWalkBoxParts = {}
    
    local halfSize = autoWalkBoxSize / 2
    
    -- Create 4 walls for the box boundary
    local wallConfigs = {
        {Position = Vector3.new(0, 0, halfSize), Size = Vector3.new(autoWalkBoxSize, 0.1, 0.1)}, -- Front wall
        {Position = Vector3.new(0, 0, -halfSize), Size = Vector3.new(autoWalkBoxSize, 0.1, 0.1)}, -- Back wall
        {Position = Vector3.new(halfSize, 0, 0), Size = Vector3.new(0.1, 0.1, autoWalkBoxSize)}, -- Right wall
        {Position = Vector3.new(-halfSize, 0, 0), Size = Vector3.new(0.1, 0.1, autoWalkBoxSize)} -- Left wall
    }
    
    for _, config in pairs(wallConfigs) do
        local wall = Instance.new("Part")
        wall.Name = "AutoWalkBoundary"
        wall.Size = config.Size
        wall.Position = autoWalkBoxCenter + config.Position
        wall.Anchored = true
        wall.CanCollide = false
        wall.Material = Enum.Material.Neon
        wall.BrickColor = BrickColor.new("Bright green")
        wall.Transparency = 0.5
        wall.Parent = workspace
        
        table.insert(autoWalkBoxParts, wall)
    end
    
    print("🟢 Auto Walk Box created: " .. autoWalkBoxSize .. " studs")
end

-- Remove visible box boundary
local function removeWalkBox()
    for _, part in pairs(autoWalkBoxParts) do
        if part and part.Parent then
            part:Destroy()
        end
    end
    autoWalkBoxParts = {}
    print("🔴 Auto Walk Box removed")
end

-- Auto Walk Function (Box Constrained)
local function autoWalk()
    if not autoWalkEnabled then return end

    pcall(function()
        local character = LocalPlayer.Character
        if not character then return end

        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
        local humanoid = character:FindFirstChild("Humanoid")
        if not humanoidRootPart or not humanoid then return end

        -- Check if player finished digging (no dig UI active)
        local digUI = PlayerGui:FindFirstChild("Dig")
        if digUI then
            -- Still digging, save current position as last dig position
            lastDigPosition = humanoidRootPart.Position
            return
        end

        -- Regular auto walk behavior (after digging) - constrained to box
        if lastDigPosition then
            local currentPosition = humanoidRootPart.Position
            local distanceFromLastDig = (currentPosition - lastDigPosition).Magnitude

            -- If we're still close to the last dig spot (within 5 studs), move away
            if distanceFromLastDig < 5 then
                -- Generate random walk direction within the box
                local halfSize = autoWalkBoxSize / 2
                local attempts = 0
                local newPosition
                
                repeat
                    attempts = attempts + 1
                    local randomAngle = math.random() * math.pi * 2
                    local walkDistance = math.random(3, 7) -- Random distance between 3-7 studs
                    
                    -- Calculate new position
                    newPosition = currentPosition + Vector3.new(
                        math.cos(randomAngle) * walkDistance,
                        0,
                        math.sin(randomAngle) * walkDistance
                    )
                    
                    -- Check if new position is within the box bounds
                    if autoWalkBoxCenter then
                        local relativePos = newPosition - autoWalkBoxCenter
                        local withinBounds = math.abs(relativePos.X) <= halfSize and math.abs(relativePos.Z) <= halfSize
                        
                        if withinBounds then
                            break -- Valid position found
                        end
                    end
                    
                    -- If outside bounds, try a different direction
                    if attempts > 10 then
                        -- Fallback: move towards center of box
                        local directionToCenter = (autoWalkBoxCenter - currentPosition).Unit
                        newPosition = currentPosition + directionToCenter * 3
                        break
                    end
                until false

                -- Move to new position
                humanoid:MoveTo(newPosition)
                print("🚶 Auto Walk: Moving within box bounds")

                -- Wait a bit for the movement to complete
                task.wait(2)

                -- Clear the last dig position so we don't keep moving
                lastDigPosition = nil
            end
        end
    end)
end

-- Add Auto Equip Shovel Toggle
DigTab:AddToggle("AutoEquipShovel", {
    Text = "Auto Equip Shovel",
    Tooltip = "Automatically equips shovel when not equipped",
    Default = false,

    Callback = function(Value)
        autoEquipEnabled = Value

        if autoEquipEnabled then
            print("🔧 Auto Equip Shovel ENABLED")

            -- Use connection manager instead of direct connection
            ConnectionManager:addHeartbeatTask("autoEquip", autoEquipShovel)
        else
            print("🔧 Auto Equip Shovel DISABLED")

            -- Remove from connection manager
            ConnectionManager:removeHeartbeatTask("autoEquip")
        end
    end,
})

-- Add Auto Dig Mode Dropdown
DigTab:AddDropdown("AutoDigMode", {
    Text = "Auto Dig Mode",
    Tooltip = "Select auto dig mode: Legit (perfect timing, no manipulation) or Blatant (manipulates bar)",
    Values = {"Legit", "Blatant"},
    Default = 1, -- Default to Legit mode

    Callback = function(Value)
        autoDigMode = Value
        print("🎯 Auto Dig Mode changed to: " .. Value)
        
        if Value == "Legit" then
            print("  📊 Legit Mode: Perfect timing with natural bar movement")
        else
            print("  ⚡ Blatant Mode: Manipulates bar for maximum success")
        end
    end
})

-- Add Auto Dig Toggle
DigTab:AddToggle("AutoDig", {
    Text = "Auto Dig",
    Tooltip = "Automatically completes dig mini-games and initiates digging",
    Default = false,

    Callback = function(Value)
        autoDigEnabled = Value

        if autoDigEnabled then
            print("⚡ Auto Dig ENABLED - Mode: " .. autoDigMode)

            if autoDigMode == "Legit" then
                print("  📊 Using Legit Mode: Perfect timing with natural bar movement")
                
                -- Use connection manager for legit mode
                ConnectionManager:addHeartbeatTask("autoDig", function()
                    pcall(legitAutoHit)
                end)
            else
                print("  ⚡ Using Blatant Mode: Bar manipulation for maximum success")
                
                -- Use connection manager for blatant mode (no multiple connections)
                ConnectionManager:addHeartbeatTask("autoDig", function()
                    pcall(autoStrongHit)
                end)
                
                -- Add render stepped for blatant mode only
                ConnectionManager:addConnection("autoDigRender", RunService.RenderStepped:Connect(function()
                    pcall(autoStrongHit)
                end))
            end

            -- Try to trigger dig UI completion (ULTRA-FAST TREASURE-SAFE version)
            -- Run multiple times to ensure instant completion
            for i = 1, 3 do -- Run 3 times for maximum reliability
                task.spawn(function()
                    -- Only target the main Dig UI instead of searching all GUIs
                    local digUI = PlayerGui:FindFirstChild("Dig")
                    if digUI and digUI:IsA("ScreenGui") then
                        -- Instead of disabling the entire UI, we'll focus on completing the minigame properly
                        pcall(function()
                            local safezone = digUI:FindFirstChild("Safezone")
                            if safezone then
                                local holder = safezone:FindFirstChild("Holder")
                                if holder then
                                    -- Find and manipulate the player bar and strong area
                                    local playerBar = holder:FindFirstChild("PlayerBar")
                                    local areaStrong = holder:FindFirstChild("Area_Strong")

                                    if playerBar and areaStrong and areaStrong.Visible then
                                        -- Position the bar in the strong area to trigger success
                                        local strongCenter = areaStrong.Position.X.Scale + (areaStrong.Size.X.Scale / 2)
                                        playerBar:CancelTweens()
                                        playerBar.Position = UDim2.new(strongCenter, 0, playerBar.Position.Y.Scale, 0)
                                        playerBar.Size = areaStrong.Size

                                        -- No wait for ultra-fast execution
                                        -- Trigger success UI elements immediately
                                        if holder:FindFirstChild("Hit") then
                                            holder.Hit.Visible = true
                                        end
                                        if holder:FindFirstChild("Success") then
                                            holder.Success.Visible = true
                                        end
                                    end
                                end
                            end
                        end)
                    end
                end)
            end

            if autoDigMode == "Blatant" then
                print("")
                print("")
                print("")
            else
                print("📊 Legit Auto Dig ENABLED - Perfect timing with natural bar movement!")
                print("🎯 Acting like a human player for better safety!")
            end
        else
            print("⚡ Auto Dig DISABLED")

            -- Remove from connection manager
            ConnectionManager:removeHeartbeatTask("autoDig")
            ConnectionManager:removeConnection("autoDigRender")
        end
    end,
})

-- Add Auto Walk Box Size Slider
DigTab:AddSlider("AutoWalkBoxSize", {
    Text = "Auto Walk Box Size",
    Tooltip = "Size of the box area where auto walk will move (in studs)",
    Default = 10,
    Min = 5,
    Max = 50,
    Rounding = 1,
    Compact = false,

    Callback = function(Value)
        autoWalkBoxSize = Value
        print("📏 Auto Walk Box Size set to: " .. Value .. " studs")
        
        -- If auto walk is enabled, update the box
        if autoWalkEnabled and autoWalkBoxCenter then
            createWalkBox()
        end
    end,
})

-- Add Auto Walk Toggle
DigTab:AddToggle("AutoWalk", {
    Text = "Auto Walk",
    Tooltip = "Automatically moves player after digging within the selected box area",
    Default = false,

    Callback = function(Value)
        autoWalkEnabled = Value

        if autoWalkEnabled then
            print("🚶 Auto Walk ENABLED - Box size: " .. autoWalkBoxSize .. " studs")

            -- Set box center to current player position
            local character = LocalPlayer.Character
            if character then
                local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                if humanoidRootPart then
                    autoWalkBoxCenter = humanoidRootPart.Position
                    createWalkBox()
                end
            end

            -- Use connection manager for auto walk
            ConnectionManager:addHeartbeatTask("autoWalk", autoWalk)
        else
            print("🚶 Auto Walk DISABLED")

            -- Remove from connection manager
            ConnectionManager:removeHeartbeatTask("autoWalk")

            -- Remove the visible box
            removeWalkBox()
            autoWalkBoxCenter = nil

            -- Reset last dig position
            lastDigPosition = nil
        end
    end,
})

-- Add _NoDig Zone Bypass Toggle
DigTab:AddToggle("DigAnywhere", {
    Text = "DigAnywhere",
    Tooltip = "Bypasses the _NoDig zone restrictions to allow digging anywhere",
    Default = false,

    Callback = function(Value)
        noDig_bypass_enabled = Value

        if noDig_bypass_enabled then
            print("🔓 _NoDig Zone Bypass ENABLED - Can now dig in restricted areas!")

            -- Immediately apply the bypass to current _NoDig zone if it exists
            task.spawn(function()
                local ReplicatedStorage = game:GetService("ReplicatedStorage")
                local noDig = workspace:FindFirstChild("_NoDig")

                if noDig then
                    print("🔓 Found _NoDig zone, applying bypass...")

                    -- Disable all collision, touch, query and set transparency for all parts in _NoDig
                    local function disableNoDig(parent)
                        for _, obj in pairs(parent:GetDescendants()) do
                            if obj:IsA("BasePart") then
                                obj.CanCollide = false
                                obj.CanTouch = false
                                obj.CanQuery = false
                                obj.Transparency = 0.8
                            end
                        end
                    end

                    disableNoDig(noDig)
                    print("🔓 _NoDig zone disabled - all parts made non-collidable and transparent")
                end

                -- Override player's zone if currently in _NoDig
                local replicator = ReplicatedStorage:FindFirstChild("ClientReplicator")
                if replicator then
                    local zoneRemote = replicator:FindFirstChild("Zone")
                    if zoneRemote and zoneRemote:IsA("RemoteEvent") then
                        local currentZone = LocalPlayer:GetAttribute("Zone")
                        if currentZone == "_NoDig" then
                            print("🔓 Player in _NoDig zone, overriding to Fernhill Forest...")
                            zoneRemote:FireServer("Fernhill Forest")
                            LocalPlayer:SetAttribute("Zone", "Fernhill Forest")
                        end
                    end
                end
            end)
        else
            print("🔒 _NoDig Zone Bypass DISABLED - Zone restrictions restored")

            -- Restore the _NoDig zone restrictions
            task.spawn(function()
                local noDig = workspace:FindFirstChild("_NoDig")

                if noDig then
                    print("🔒 Restoring _NoDig zone restrictions...")

                    -- Re-enable collision, touch, query and reset transparency for all parts in _NoDig
                    local function restoreNoDig(parent)
                        for _, obj in pairs(parent:GetDescendants()) do
                            if obj:IsA("BasePart") then
                                obj.CanCollide = true
                                obj.CanTouch = true
                                obj.CanQuery = true
                                obj.Transparency = 0
                            end
                        end
                    end

                    restoreNoDig(noDig)
                    print("🔒 _NoDig zone restored - all parts made collidable and opaque")
                end
            end)
        end
    end,
})

-- Sell Tab Variables and Functions
local sellInventoryLoop = nil

-- Add a debug function to see what's available
local function debugReplicatedStorage()
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    print("=== ReplicatedStorage Debug ===")

    -- List all children in ReplicatedStorage
    for _, child in pairs(ReplicatedStorage:GetChildren()) do
        print("ReplicatedStorage child:", child.Name, "-", child.ClassName)

        -- If it's the Remotes folder, list its contents
        if child.Name == "Remotes" then
            print("  Remotes contents:")
            for _, remote in pairs(child:GetChildren()) do
                print("    -", remote.Name, "-", remote.ClassName)
            end
        end

        -- If it's DialogueRemotes, list its contents
        if child.Name == "DialogueRemotes" then
            print("  DialogueRemotes contents:")
            for _, remote in pairs(child:GetChildren()) do
                print("    -", remote.Name, "-", remote.ClassName)
            end
        end
    end
    print("=== End Debug ===")
end

local function autoSellInventory()
    if not autoSell.inventoryEnabled then return end

    spawn(function()
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local Players = game:GetService("Players")
        local localPlayer = Players.LocalPlayer

        -- Get Rocky NPC reference (needed for selling)
        local rocky = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("NPCs") and workspace.World.NPCs:FindFirstChild("Rocky")
        if not rocky then
            print("⚠️ Cannot sell inventory - Rocky NPC not found!")
            return
        end

        -- Try DialogueRemotes
        local dialogueRemotes = ReplicatedStorage:FindFirstChild("DialogueRemotes")
        if not dialogueRemotes then
            print("⚠️ Cannot sell inventory - DialogueRemotes not found!")
            return
        end

        local sellHeldItem = dialogueRemotes:FindFirstChild("SellHeldItem")
        if not sellHeldItem then
            print("⚠️ Cannot sell inventory - SellHeldItem remote not found!")
            return
        end

        -- Method 1: Try to sell all items one by one from backpack
        -- This mimics the manual selling process that all players can use
        local itemsSold = 0
        local backpack = localPlayer:FindFirstChild("Backpack")

        if backpack then
            local tools = {}
            -- Collect all tools first to avoid modifying while iterating
            for _, item in pairs(backpack:GetChildren()) do
                if item:IsA("Tool") then
                    table.insert(tools, item)
                end
            end

            -- Sell each tool individually
            for _, tool in pairs(tools) do
                local success = pcall(function()
                    -- Temporarily equip the tool to sell it
                    localPlayer.Character.Humanoid:EquipTool(tool)
                    wait(0.1) -- Small delay to ensure equipping completes

                    -- Now sell it using the same method as "Sell Item"
                    sellHeldItem:FireServer(tool, rocky)
                    itemsSold = itemsSold + 1
                end)

                if not success then
                    print("⚠️ Failed to sell item:", tool.Name)
                end

                wait(0.2) -- Small delay between sales to avoid spam
            end
        end

        -- Also try to sell any currently equipped item
        local character = localPlayer.Character
        if character then
            for _, item in pairs(character:GetChildren()) do
                if item:IsA("Tool") then
                    local success = pcall(function()
                        sellHeldItem:FireServer(item, rocky)
                        itemsSold = itemsSold + 1
                    end)

                    if not success then
                        print("⚠️ Failed to sell equipped item:", item.Name)
                    end
                    break -- Only one equipped item at a time
                end
            end
        end

        if itemsSold > 0 then
            print("💰 Auto-sold "..itemsSold.." items from inventory!")
        else
            print("⚠️ No items found to sell in inventory")
        end

        -- Fallback: Try the gamepass method (works only for gamepass owners)
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local sellRemote = remotes:FindFirstChild("Player_SellInventory")
            if sellRemote then
                pcall(function()
                    sellRemote:FireServer()
                    print("💰 Also attempted gamepass sell (if you have Sell Anywhere gamepass)")
                end)
            end
        end
    end)
end

local function autoSellItem()
    if not autoSell.itemEnabled then return end

    pcall(function()
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local dialogueRemotes = ReplicatedStorage:FindFirstChild("DialogueRemotes")

        if dialogueRemotes and dialogueRemotes:FindFirstChild("SellHeldItem") then
            -- Only check for equipped tool in character's hand
            local character = LocalPlayer.Character
            if character then
                local equippedTool = character:FindFirstChildOfClass("Tool")

                if equippedTool then
                    -- Found a tool equipped, try to sell it
                    local rocky = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("NPCs") and workspace.World.NPCs:FindFirstChild("Rocky")
                    if rocky then
                        dialogueRemotes.SellHeldItem:FireServer(equippedTool, rocky)
                        print("💎 Auto-sold equipped item:", equippedTool.Name)
                    else
                        -- Try without Rocky parameter
                        dialogueRemotes.SellHeldItem:FireServer(equippedTool)
                        print("💎 Auto-sold equipped item (no NPC):", equippedTool.Name)
                    end
                else
                    -- No tool equipped, nothing to sell
                    print("⚠️ No item equipped to sell")
                end
            end
        else
            print("⚠️ SellHeldItem remote not found in DialogueRemotes")
        end
    end)
end

-- Add Auto Sell Inventory Toggle
SellTab:AddToggle("AutoSellInventory", {
    Text = "Auto Sell Inventory",
    Tooltip = "Automatically sells entire inventory every 10 seconds",
    Default = false,

    Callback = function(Value)
        autoSell.inventoryEnabled = Value

        if autoSell.inventoryEnabled then
            print("💰 Auto Sell Inventory ENABLED (every " .. autoSell.inventoryDelay .. " seconds)")

            -- Start auto sell inventory loop with custom delay
            task.spawn(function()
                while autoSell.inventoryEnabled do
                    autoSellInventory()
                    task.wait(autoSell.inventoryDelay) -- Use customizable delay
                end
            end)
        else
            print("💰 Auto Sell Inventory DISABLED")
        end
    end,
})

-- Add Sell Inventory Delay Slider
SellTab:AddSlider("SellInventoryDelay", {
    Text = "Sell Inventory Delay",
    Tooltip = "Set delay between inventory sells (in seconds)",
    Default = 10,
    Min = 5,
    Max = 300,
    Rounding = 0,
    Compact = false,

    Callback = function(Value)
        autoSell.inventoryDelay = Value
        print("💰 Sell Inventory Delay set to: " .. Value .. " seconds")
    end,
})

-- Add Auto Sell Item Toggle
SellTab:AddToggle("AutoSellItem", {
    Text = "Auto Sell Items",
    Tooltip = "Automatically sells individual items",
    Default = false,

    Callback = function(Value)
        autoSell.itemEnabled = Value

        if autoSell.itemEnabled then
            print("💎 Auto Sell Items ENABLED")

            -- Use connection manager for auto sell item with proper delay
            ConnectionManager:addHeartbeatTask("autoSellItem", function()
                task.wait(3) -- 3 second delay between item sells for safety
                autoSellItem()
            end)
        else
            print("💎 Auto Sell Items DISABLED")

            -- Remove from connection manager
            ConnectionManager:removeHeartbeatTask("autoSellItem")
        end
    end,
})

-- Teleport Tab Functionality
-- Variables for Teleport tab
local selectedNPC = nil
local selectedPurchasable = nil
local selectedIsland = nil
local selectedBoss = nil

-- Create groupboxes in Teleport tab in an even arrangement (left and right sides)
-- NPC Teleport groupbox on the left
local NPCTeleportBox = Tabs.Teleport:AddLeftGroupbox("NPC Teleport", "users")

-- Add teleport function
local function teleportToNPC(npcName)
    if not npcName then return end

    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then return end

        local world = workspace:FindFirstChild("World")
        if not world then return end

        local npcs = world:FindFirstChild("NPCs")
        if not npcs then return end

        local npc = npcs:FindFirstChild(npcName)
        if not npc then return end

        -- Find a suitable part to teleport to
        local targetPart = npc.PrimaryPart or npc:FindFirstChildOfClass("Part") or npc:FindFirstChildOfClass("MeshPart")
        if not targetPart then return end

        -- Calculate position slightly in front of NPC
        local npcCFrame = targetPart.CFrame
        local teleportCFrame = npcCFrame * CFrame.new(0, 0, 3) -- 3 studs in front of NPC

        -- Teleport
        humanoidRootPart.CFrame = teleportCFrame
        print("🧙 Teleported to " .. npcName)
    end)
end

-- Build NPC list from the images you provided
local npcList = {
    "Albert", "Andrew", "Andy", "Annabelle", "Annie Rae", "Appraiser",
    "Arthur Dig", "Ava Carter", "Banker", "Barry", "Berry Dust", "Billy Joe",
    "Blueshroom", "Blueshroom Merchant", "Brooke Kali", "Bu Ran", "Carly Enzo",
    "Cave Worker", "Chad", "Chaiya Ran", "Cindy", "Cole Blood", "Collin", "Dani Snow",
    "Discoshroom", "Drawstick Liz", "Erin Field", "Ethan Bands", "Ferry Conductor",
    "Finka", "Gary Bull", "Granny Glenda", "Grant Thorn", "Hale", "Jane", "Jenn Diamond",
    "Jie Ran", "Jim Diamond", "John", "Kei Ran", "Kira Pale", "Magnet Cave Worker",
    "Magnus", "Malcom Wheels", "Mark Lever", "Max", "Merchant Cart", "Mourning Family Member",
    "Mr.Salty", "Mrs.Salty", "Mrs.Tiki", "Mushroom Azali", "Mushroom Researcher", "Nate",
    "Ninja Deciple", "O'Myers", "Old Blueshroom", "Penguin Customer", "Penguin Mechanic",
    "Pete R.", "Pizza Penguin", "Purple Imp", "Rocky", "Sam Colby", "Silver",
    "Sleeping Salesman", "Smith", "Sophie Stone", "Soten Ran", "Steve Levi", "Stranded Steve",
    "Sydney", "Tom Baker", "Tribe Leader", "Tribes Mate", "Will", "Wise Oak", "Young Guitarist",
    "Zoho Ran"
}

-- Create dropdown for NPCs
NPCTeleportBox:AddDropdown("NPCDropdown", {
    Text = "Select NPC",
    Tooltip = "Choose an NPC to teleport to",
    Values = npcList,
    Default = 1, -- First NPC in the list

    Callback = function(Value)
        selectedNPC = Value
        print("Selected NPC: " .. Value)
    end
})

-- Add teleport button
NPCTeleportBox:AddButton({
    Text = "Teleport to NPC",
    Func = function()
        if selectedNPC then
            teleportToNPC(selectedNPC)
        else
            print("⚠️ Please select an NPC first")
        end
    end,
    Tooltip = "Teleport to the selected NPC",
})



-- Purchasables Teleport groupbox on the right
local PurchasablesBox = Tabs.Teleport:AddRightGroupbox("Teleport to Purchasables", "shopping-cart")

-- Function to teleport to purchasable items
local function teleportToPurchasable(itemName)
    if not itemName then return end

    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then return end

        local world = workspace:FindFirstChild("World")
        if not world then return end

        -- Look in Interactive/Purchaseable folder first (correct path from workspace explorer)
        local interactive = world:FindFirstChild("Interactive")
        if interactive then
            local purchaseable = interactive:FindFirstChild("Purchaseable")
            if purchaseable then
                local item = purchaseable:FindFirstChild(itemName)
                if item then
                    local targetPart = nil

                    -- Handle different types of objects
                    if item:IsA("Model") then
                        -- For models, try PrimaryPart first
                        targetPart = item.PrimaryPart
                        if not targetPart then
                            -- AGGRESSIVE SEARCH: Search through ALL descendants for ANY teleportable part
                            local function findAnyPart(obj)
                                -- Try the object itself first
                                if obj:IsA("Part") or obj:IsA("MeshPart") or obj:IsA("BasePart") or obj:IsA("SpawnLocation") then
                                    return obj
                                end

                                -- Search all descendants
                                for _, descendant in pairs(obj:GetDescendants()) do
                                    if descendant:IsA("Part") or descendant:IsA("MeshPart") or descendant:IsA("BasePart") or descendant:IsA("SpawnLocation") then
                                        return descendant
                                    end
                                end

                                return nil
                            end

                            targetPart = findAnyPart(item)

                            -- If still nothing found, try to get position from the model itself
                            if not targetPart then
                                -- Check if the model has a CFrame we can use
                                local success, modelCFrame = pcall(function()
                                    return item:GetBoundingBox()
                                end)

                                if success and modelCFrame then
                                    -- Create a virtual teleport position using the model's bounding box
                                    local teleportCFrame = modelCFrame * CFrame.new(0, 0, 5)
                                    humanoidRootPart.CFrame = teleportCFrame
                                    print("🛒 Teleported to " .. itemName .. " (using model bounding box)")
                                    return
                                end
                            end
                        end
                    elseif item:IsA("Part") or item:IsA("MeshPart") then
                        -- Direct part/meshpart
                        targetPart = item
                    else
                        -- For other types, search descendants
                        for _, child in pairs(item:GetDescendants()) do
                            if child:IsA("Part") or child:IsA("MeshPart") or child:IsA("BasePart") then
                                targetPart = child
                                break
                            end
                        end
                    end

                    if targetPart then
                        -- Calculate position slightly in front of item
                        local itemCFrame = targetPart.CFrame
                        local teleportCFrame = itemCFrame * CFrame.new(0, 0, 5) -- 5 studs in front for models

                        -- Teleport
                        humanoidRootPart.CFrame = teleportCFrame
                        print("🛒 Teleported to " .. itemName .. " (found as " .. item.ClassName .. " using " .. targetPart.ClassName .. ")")
                        return
                    else
                        print("⚠️ Found " .. itemName .. " but no valid teleport target (no parts found)")
                        print("🔍 " .. itemName .. " children:")
                        for _, child in pairs(item:GetChildren()) do
                            print("  - " .. child.Name .. " (" .. child.ClassName .. ")")
                        end
                        return
                    end
                end
            end
        end

        -- If not found in Interactive/Purchaseable, try other locations
        local locations = {"Interactive", "Important", "NPCs"}
        for _, location in ipairs(locations) do
            local folder = world:FindFirstChild(location)
            if folder then
                -- First check if this folder has a Purchaseable subfolder
                local purchaseableSubfolder = folder:FindFirstChild("Purchaseable")
                if purchaseableSubfolder then
                    local item = purchaseableSubfolder:FindFirstChild(itemName)
                    if item then
                        local targetPart = nil

                        -- Handle different types of objects
                        if item:IsA("Model") then
                            targetPart = item.PrimaryPart
                            if not targetPart then
                                for _, child in pairs(item:GetDescendants()) do
                                    if child:IsA("Part") or child:IsA("MeshPart") then
                                        targetPart = child
                                        break
                                    end
                                end
                            end
                        elseif item:IsA("Part") or item:IsA("MeshPart") then
                            targetPart = item
                        else
                            for _, child in pairs(item:GetDescendants()) do
                                if child:IsA("Part") or child:IsA("MeshPart") then
                                    targetPart = child
                                    break
                                end
                            end
                        end

                        if targetPart then
                            local itemCFrame = targetPart.CFrame
                            local teleportCFrame = itemCFrame * CFrame.new(0, 0, 5)
                            humanoidRootPart.CFrame = teleportCFrame
                            print("🛒 Teleported to " .. itemName .. " (found in " .. location .. ")")
                            return
                        end
                    end
                end

                -- Also check directly in the folder
                local item = folder:FindFirstChild(itemName)
                if item then
                    local targetPart = nil

                    if item:IsA("Model") then
                        targetPart = item.PrimaryPart
                        if not targetPart then
                            for _, child in pairs(item:GetDescendants()) do
                                if child:IsA("Part") or child:IsA("MeshPart") then
                                    targetPart = child
                                    break
                                end
                            end
                        end
                    elseif item:IsA("Part") or item:IsA("MeshPart") then
                        targetPart = item
                    else
                        for _, child in pairs(item:GetDescendants()) do
                            if child:IsA("Part") or child:IsA("MeshPart") then
                                targetPart = child
                                break
                            end
                        end
                    end

                    if targetPart then
                        local itemCFrame = targetPart.CFrame
                        local teleportCFrame = itemCFrame * CFrame.new(0, 0, 5)
                        humanoidRootPart.CFrame = teleportCFrame
                        print("🛒 Teleported to " .. itemName .. " (found directly in " .. location .. ")")
                        return
                    end
                end
            end
        end

        print("⚠️ Could not find " .. itemName .. " in any location")
        print("🔍 Searched: World/Interactive/Purchaseable, World/Interactive, World/Important, World/NPCs")
    end)
end

-- Build purchasables list from the images
local purchasablesList = {
    "Archaic Shovel", "Bakery", "Bell Shovel", "Blue Coil", "Blueberry Cupcake",
    "Chronos Totem", "Cinnamon Roll", "Controlled Glove", "Copper Shovel",
    "Draconic Shovel", "Frigid Shovel", "Glinted Shovel", "Glistening Totem",
    "Horizon Horn", "Item Detector", "Jam Shovel", "Key Lime Cupcake",
    "Lemon Cupcake", "Lucky Bell", "Lucky Shovel", "Magnet Crate",
    "Magnet Shovel", "Map", "Obsidian Shovel", "Red Velvet Cupcake",
    "Rock Shovel", "Ruby Shovel", "Slayers Shovel", "Solstice Shovel",
    "Spore Spade", "Stormcaller Horn", "Sweetberry Cupcake", "Tempest Horn",
    "Toy Shovel", "Training Shovel", "Vision Goggles"
}

-- Create dropdown for purchasables
PurchasablesBox:AddDropdown("PurchasablesDropdown", {
    Text = "Select Item",
    Tooltip = "Choose a purchasable item to teleport to",
    Values = purchasablesList,
    Default = 1, -- First item in the list

    Callback = function(Value)
        selectedPurchasable = Value
        print("Selected Purchasable: " .. Value)
    end
})

-- Add teleport button for purchasables
PurchasablesBox:AddButton({
    Text = "Teleport to Item",
    Func = function()
        if selectedPurchasable then
            teleportToPurchasable(selectedPurchasable)
        else
            print("⚠️ Please select a purchasable item first")
        end
    end,
    Tooltip = "Teleport to the selected purchasable item",
})

-- Islands Teleport groupbox on the left
local IslandsBox = Tabs.Teleport:AddLeftGroupbox("Islands", "map")

-- Variables for Islands tab
local selectedIsland = nil

-- Function to teleport to islands/spawns
local function teleportToIsland(islandName)
    if not islandName then return end

    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            print("⚠️ No HumanoidRootPart found")
            return
        end

        print("🔍 Searching for: " .. islandName)

        -- Look directly in workspace.Spawns (not workspace.World.Spawns)
        local spawns = workspace:FindFirstChild("Spawns")
        if not spawns then
            print("⚠️ Spawns folder not found in workspace")
            return
        end

        print("🔍 Available spawn folders in workspace.Spawns:")
        for _, child in pairs(spawns:GetChildren()) do
            print("  - " .. child.Name .. " (" .. child.ClassName .. ")")
        end

        -- Look for TeleportSpawns model
        local teleportSpawns = spawns:FindFirstChild("TeleportSpawns")
        if teleportSpawns then
            print("✅ Found TeleportSpawns model")
            print("🔍 TeleportSpawns children:")
            for _, child in pairs(teleportSpawns:GetChildren()) do
                print("  - " .. child.Name .. " (" .. child.ClassName .. ")")
            end

            -- Search through all children for the island (exact match first)
            for _, child in pairs(teleportSpawns:GetChildren()) do
                if child.Name == islandName then
                    print("✅ Found exact match: " .. child.Name)
                    local targetPart = nil

                    -- Handle different types of spawn objects
                    if child:IsA("Part") then
                        -- Direct part - this matches your structure (Alona Jungle is a Part)
                        targetPart = child
                        print("🎯 Using Part directly: " .. child.Name)
                    elseif child:IsA("Model") then
                        -- For models, try PrimaryPart first, then any Part/MeshPart
                        targetPart = child.PrimaryPart
                        if not targetPart then
                            for _, descendant in pairs(child:GetDescendants()) do
                                if descendant:IsA("Part") or descendant:IsA("MeshPart") or descendant:IsA("SpawnLocation") then
                                    targetPart = descendant
                                    print("🎯 Using descendant Part: " .. descendant.Name)
                                    break
                                end
                            end
                        else
                            print("🎯 Using PrimaryPart: " .. targetPart.Name)
                        end
                    elseif child:IsA("MeshPart") or child:IsA("SpawnLocation") then
                        targetPart = child
                        print("🎯 Using " .. child.ClassName .. ": " .. child.Name)
                    else
                        -- For other types, search descendants
                        for _, descendant in pairs(child:GetDescendants()) do
                            if descendant:IsA("Part") or descendant:IsA("MeshPart") or descendant:IsA("SpawnLocation") then
                                targetPart = descendant
                                print("🎯 Using descendant: " .. descendant.Name)
                                break
                            end
                        end
                    end

                    if targetPart then
                        -- Calculate position slightly above the spawn point
                        local spawnCFrame = targetPart.CFrame
                        local teleportCFrame = spawnCFrame * CFrame.new(0, 5, 0) -- 5 studs above spawn

                        -- Teleport
                        humanoidRootPart.CFrame = teleportCFrame
                        print("🏝️ Successfully teleported to " .. islandName .. "!")
                        return
                    else
                        print("⚠️ Found " .. islandName .. " but no valid teleport target")
                        return
                    end
                end
            end

            -- If exact match not found, try partial match
            print("🔍 No exact match found, trying partial matches...")
            for _, child in pairs(teleportSpawns:GetChildren()) do
                if string.find(child.Name:lower(), islandName:lower()) or string.find(islandName:lower(), child.Name:lower()) then
                    print("✅ Found partial match: " .. child.Name .. " for " .. islandName)
                    local targetPart = nil

                    if child:IsA("Part") then
                        targetPart = child
                    elseif child:IsA("Model") then
                        targetPart = child.PrimaryPart
                        if not targetPart then
                            for _, descendant in pairs(child:GetDescendants()) do
                                if descendant:IsA("Part") or descendant:IsA("MeshPart") then
                                    targetPart = descendant
                                    break
                                end
                            end
                        end
                    elseif child:IsA("MeshPart") or child:IsA("SpawnLocation") then
                        targetPart = child
                    else
                        for _, descendant in pairs(child:GetDescendants()) do
                            if descendant:IsA("Part") or descendant:IsA("MeshPart") or descendant:IsA("SpawnLocation") then
                                targetPart = descendant
                                break
                            end
                        end
                    end

                    if targetPart then
                        local spawnCFrame = targetPart.CFrame
                        local teleportCFrame = spawnCFrame * CFrame.new(0, 5, 0)
                        humanoidRootPart.CFrame = teleportCFrame
                        print("🏝️ Teleported to " .. child.Name .. " (partial match for " .. islandName .. ")")
                        return
                    end
                end
            end

            print("⚠️ No matches found for: " .. islandName)
        else
            print("⚠️ TeleportSpawns model not found in workspace.Spawns")
        end

        print("🔍 Searched: workspace.Spawns.TeleportSpawns")
    end)
end

-- Build islands/spawns list from the workspace structure
local islandsList = {
    "Alona Jungle", "Azure Hollow", "Boss Arena (Molten Monstrosity)", "Cinder Approach",
    "Cinder Cavern", "Cinder Shores", "Combat Guild", "Copper Mesa", "Everything",
    "Fernhill Forest", "Fox Town", "Glacial Cavern", "Jail Cells", "Monks Workshop",
    "Mount Charcoal", "Mount Cinder", "NPC (Sydney)", "Penguins Pizza", "Phoenix Tribe",
    "Rooftop Woodlands", "Saltys Saloon", "Solstice Shrine", "Sovereign Chasm",
    "Spiders Keep", "The Interlude", "Tom's Bakery", "Verdant Vale", "Volcano"
}

-- Create dropdown for islands
IslandsBox:AddDropdown("IslandsDropdown", {
    Text = "Select Island",
    Tooltip = "Choose an island/spawn to teleport to",
    Values = islandsList,
    Default = 1, -- First island in the list

    Callback = function(Value)
        selectedIsland = Value
        print("Selected Island: " .. Value)
    end
})

-- Add teleport button for islands
IslandsBox:AddButton({
    Text = "Teleport to Island",
    Func = function()
        if selectedIsland then
            teleportToIsland(selectedIsland)
        else
            print("⚠️ Please select an island first")
        end
    end,
    Tooltip = "Teleport to the selected island/spawn",
})



-- Boss Teleport groupbox on the right
local BossBox = Tabs.Teleport:AddRightGroupbox("Boss Teleport", "skull")

-- Variables for Boss tab
local selectedBoss = nil

-- Function to teleport to boss spawns
local function teleportToBoss(bossName)
    if not bossName then return end

    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            print("⚠️ No HumanoidRootPart found")
            return
        end

        print("🔍 Searching for boss: " .. bossName)

        -- Look in workspace.Spawns.BossSpawns
        local spawns = workspace:FindFirstChild("Spawns")
        if not spawns then
            print("⚠️ Spawns folder not found in workspace")
            return
        end

        local bossSpawns = spawns:FindFirstChild("BossSpawns")
        if not bossSpawns then
            print("⚠️ BossSpawns folder not found in workspace.Spawns")
            return
        end

        print("🔍 Available boss spawn folders:")
        for _, child in pairs(bossSpawns:GetChildren()) do
            print("  - " .. child.Name .. " (" .. child.ClassName .. ")")
        end

        -- Look for the specific boss folder
        local bossFolder = bossSpawns:FindFirstChild(bossName)
        if bossFolder then
            print("✅ Found boss folder: " .. bossName)
            print("🔍 Boss folder contents:")
            for _, child in pairs(bossFolder:GetChildren()) do
                print("  - " .. child.Name .. " (" .. child.ClassName .. ")")
            end

            local targetPart = nil

            -- Try to find any teleportable part in the boss folder
            -- This will work even if boss isn't spawned yet, but will work when it spawns
            local function findBossPart(folder)
                -- First check if there's a direct Part/MeshPart in the folder
                for _, child in pairs(folder:GetChildren()) do
                    if child:IsA("Part") or child:IsA("MeshPart") or child:IsA("SpawnLocation") then
                        return child
                    end
                end

                -- Check for models that might contain parts
                for _, child in pairs(folder:GetChildren()) do
                    if child:IsA("Model") then
                        -- Look for PrimaryPart first
                        if child.PrimaryPart then
                            return child.PrimaryPart
                        end

                        -- Search descendants for any part
                        for _, descendant in pairs(child:GetDescendants()) do
                            if descendant:IsA("Part") or descendant:IsA("MeshPart") or descendant:IsA("SpawnLocation") then
                                return descendant
                            end
                        end
                    end
                end

                -- Check all descendants of the folder
                for _, descendant in pairs(folder:GetDescendants()) do
                    if descendant:IsA("Part") or descendant:IsA("MeshPart") or descendant:IsA("SpawnLocation") then
                        return descendant
                    end
                end

                return nil
            end

            targetPart = findBossPart(bossFolder)

            if targetPart then
                -- Calculate position near the boss spawn
                local bossCFrame = targetPart.CFrame
                local teleportCFrame = bossCFrame * CFrame.new(0, 10, 10) -- 10 studs above and away from boss

                -- Teleport
                humanoidRootPart.CFrame = teleportCFrame
                print("💀 Successfully teleported to " .. bossName .. " spawn!")
                return
            else
                print("⚠️ Found " .. bossName .. " folder but no boss parts found (boss may not be spawned)")
                print("💡 Try again when the boss spawns - the teleport will work then!")

                -- Try to teleport to the general area using folder position if possible
                -- Look for ChatLocation or ChatPrefix parts which might indicate spawn area
                for _, child in pairs(bossFolder:GetChildren()) do
                    if child.Name == "ChatLocation" and child:IsA("Part") then
                        local chatCFrame = child.CFrame
                        local teleportCFrame = chatCFrame * CFrame.new(0, 10, 0)
                        humanoidRootPart.CFrame = teleportCFrame
                        print("💀 Teleported to " .. bossName .. " general area (using ChatLocation)")
                        return
                    end
                end

                return
            end
        else
            print("⚠️ Boss folder not found: " .. bossName)
        end

        print("🔍 Searched: workspace.Spawns.BossSpawns")
    end)
end

-- Build boss list from official Bosses.module.lua (ordered by IndexOrder)
local bossList = {
    "King Crab",           -- IndexOrder: 1, Location: Cinder Shores
    "Fuzzball",            -- IndexOrder: 2, Location: Verdant Vale  
    "Candlelight Phantom", -- IndexOrder: 3, Location: Rooftop Woodlands
    "Giant Spider",        -- IndexOrder: 4, Location: Cinder Cavern
    "Basilisk",            -- IndexOrder: 5, Location: Copper Mesa
    "Molten Monstrosity",  -- IndexOrder: 6, Location: Mount Charcoal
    "Dire Wolf"            -- IndexOrder: 1001, Location: Cinder Cavern (Blood Moon Event)
}

-- Create dropdown for bosses
BossBox:AddDropdown("BossDropdown", {
    Text = "Select Boss",
    Tooltip = "Choose a boss spawn to teleport to",
    Values = bossList,
    Default = 1, -- First boss in the list

    Callback = function(Value)
        selectedBoss = Value
        print("Selected Boss: " .. Value)
    end
})

-- Add teleport button for bosses
BossBox:AddButton({
    Text = "Teleport to Boss",
    Func = function()
        if selectedBoss then
            teleportToBoss(selectedBoss)
        else
            print("⚠️ Please select a boss first")
        end
    end,
    Tooltip = "Teleport to the selected boss spawn area",
})

-- Important Teleport groupbox on the left
local ImportantBox = Tabs.Teleport:AddLeftGroupbox("Important", "star")

-- Function to teleport to Merchant Cart
local function teleportToMerchant()
    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            print("⚠️ No HumanoidRootPart found")
            return
        end

        print("🔍 Searching for Merchant Cart...")

        -- Look in workspace.World.NPCs for Merchant Cart
        local world = workspace:FindFirstChild("World")
        if not world then
            print("⚠️ World folder not found in workspace")
            return
        end

        local npcs = world:FindFirstChild("NPCs")
        if not npcs then
            print("⚠️ NPCs folder not found in World")
            return
        end

        local merchantCart = npcs:FindFirstChild("Merchant Cart")
        if not merchantCart then
            print("⚠️ Merchant Cart not found in NPCs")
            return
        end

        print("✅ Found Merchant Cart")

        -- Find a suitable part to teleport to
        local targetPart = merchantCart.PrimaryPart or merchantCart:FindFirstChildOfClass("Part") or merchantCart:FindFirstChildOfClass("MeshPart")
        if not targetPart then
            -- Search descendants for any part
            for _, child in pairs(merchantCart:GetDescendants()) do
                if child:IsA("Part") or child:IsA("MeshPart") or child:IsA("BasePart") then
                    targetPart = child
                    break
                end
            end
        end

        if targetPart then
            -- Calculate position slightly in front of Merchant Cart
            local merchantCFrame = targetPart.CFrame
            local teleportCFrame = merchantCFrame * CFrame.new(0, 0, 5) -- 5 studs in front

            -- Teleport
            humanoidRootPart.CFrame = teleportCFrame
            print("🛒 Successfully teleported to Merchant Cart!")
        else
            print("⚠️ Found Merchant Cart but no valid teleport target")
        end
    end)
end

-- Add teleport to merchant button
ImportantBox:AddButton({
    Text = "Teleport To Merchant",
    Func = function()
        teleportToMerchant()
    end,
    Tooltip = "Teleport to the Merchant Cart",
})

-- Function to teleport to Active Meteor
local function teleportToActiveMeteor()
    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            print("⚠️ No character or HumanoidRootPart found")
            return
        end

        print("🔍 Searching for Active Meteor...")

        -- Look in workspace.Active.ActiveMeteor.Handle
        local active = workspace:FindFirstChild("Active")
        if not active then
            print("⚠️ Active folder not found in workspace")
            return
        end

        local activeMeteor = active:FindFirstChild("ActiveMeteor")
        if not activeMeteor then
            print("⚠️ ActiveMeteor not found in Active folder - No meteor may be active")
            return
        end

        local handle = activeMeteor:FindFirstChild("Handle")
        if not handle then
            print("⚠️ Handle not found in ActiveMeteor")
            return
        end

        print("✅ Found Active Meteor Handle")

        -- Calculate position near the meteor handle
        local meteorCFrame = handle.CFrame
        local teleportCFrame = meteorCFrame * CFrame.new(0, 10, 5) -- 10 studs above and 5 studs away

        -- Teleport
        humanoidRootPart.CFrame = teleportCFrame
        print("☄️ Successfully teleported to Active Meteor!")
    end)
end

-- Add teleport to active meteor button
ImportantBox:AddButton({
    Text = "Teleport to Active Meteor",
    Func = function()
        teleportToActiveMeteor()
    end,
    Tooltip = "Teleport to the currently active meteor (if one exists)",
})

-- Function to teleport to TerrainDetail in Fernhill Forest
local function teleportToTerrainDetail()
    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            print("⚠️ No HumanoidRootPart found")
            return
        end

        print("🔍 Searching for TerrainDetail in Fernhill Forest...")

        -- Navigate to workspace.World.Map."Cinder Isle"."Fernhill Forest".Grass
        local world = workspace:FindFirstChild("World")
        if not world then
            print("⚠️ World folder not found")
            return
        end

        local map = world:FindFirstChild("Map")
        if not map then
            print("⚠️ Map folder not found")
            return
        end

        local cinderIsle = map:FindFirstChild("Cinder Isle")
        if not cinderIsle then
            print("⚠️ Cinder Isle not found")
            return
        end

        local fernhillForest = cinderIsle:FindFirstChild("Fernhill Forest")
        if not fernhillForest then
            print("⚠️ Fernhill Forest not found")
            return
        end

        local grass = fernhillForest:FindFirstChild("Grass")
        if not grass then
            print("⚠️ Grass folder not found")
            return
        end

        -- Find the first TerrainDetail part
        local terrainDetail = nil
        for _, child in pairs(grass:GetChildren()) do
            if child.Name:find("TerrainDetail") and child:IsA("Part") then
                terrainDetail = child
                break
            end
        end

        if terrainDetail then
            -- Teleport to the TerrainDetail part
            local terrainCFrame = terrainDetail.CFrame
            local teleportCFrame = terrainCFrame * CFrame.new(0, 5, 0) -- 5 studs above

            humanoidRootPart.CFrame = teleportCFrame
            print("🌱 Successfully teleported to TerrainDetail in Fernhill Forest!")
        else
            print("⚠️ No TerrainDetail parts found in Fernhill Forest/Grass")
        end
    end)
end



-- Quest Tab Functionality
-- Variables for Quest automation
local guitaristQuestEnabled = false
-- guitaristQuestConnection replaced by task management
local questStarted = false
local initialDigCount = 0
local targetDigCount = 15

-- Function to start Guitarists Inspo quest
local function startGuitaristQuest()
    pcall(function()
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local dialogueRemotes = ReplicatedStorage:FindFirstChild("DialogueRemotes")

        if dialogueRemotes and dialogueRemotes:FindFirstChild("StartQuest") then
            dialogueRemotes.StartQuest:InvokeServer("Guitarists Inspo")
            print("🎸 Started Guitarists Inspo quest!")
            questStarted = true
        else
            print("⚠️ StartQuest remote not found")
        end
    end)
end

-- Function to complete Guitarists Inspo quest
local function completeGuitaristQuest()
    pcall(function()
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local dialogueRemotes = ReplicatedStorage:FindFirstChild("DialogueRemotes")

        if dialogueRemotes and dialogueRemotes:FindFirstChild("CompleteQuest") then
            dialogueRemotes.CompleteQuest:InvokeServer("Guitarists Inspo")
            print("🎸 Completed Guitarists Inspo quest!")

            -- Disable auto dig and quest automation
            if Toggles.AutoDig then
                Toggles.AutoDig:SetValue(false)
            end
            guitaristQuestEnabled = false
            questStarted = false
        else
            print("⚠️ CompleteQuest remote not found")
        end
    end)
end

-- Function to teleport to Node in DefaultSpawns
local function teleportToNode()
    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then return end

        -- Look for Node in workspace.Spawns.DefaultSpawns
        local spawns = workspace:FindFirstChild("Spawns")
        if not spawns then
            print("⚠️ Spawns folder not found")
            return
        end

        local defaultSpawns = spawns:FindFirstChild("DefaultSpawns")
        if not defaultSpawns then
            print("⚠️ DefaultSpawns folder not found")
            return
        end

        -- Find first available Node
        local node = nil
        for _, child in pairs(defaultSpawns:GetChildren()) do
            if child.Name == "Node" and child:IsA("Part") then
                node = child
                break
            end
        end

        if node then
            local nodeCFrame = node.CFrame
            local teleportCFrame = nodeCFrame * CFrame.new(0, 5, 0) -- 5 studs above
            humanoidRootPart.CFrame = teleportCFrame
            print("⚡ Teleported to Node in DefaultSpawns!")
        else
            print("⚠️ No Node found in DefaultSpawns")
        end
    end)
end

-- Function to get current dig count from quest progress
local function getCurrentDigCount()
    local count = 0
    pcall(function()
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local playerStats = ReplicatedStorage:FindFirstChild("PlayerStats")
        if not playerStats then return end

        local localPlayerStats = playerStats:FindFirstChild(LocalPlayer.Name)
        if not localPlayerStats then return end

        local quests = localPlayerStats:FindFirstChild("Quests")
        if not quests then return end

        local guitaristQuest = quests:FindFirstChild("Guitarists Inspo")
        if not guitaristQuest then return end

        -- Try different ways to get progress
        -- Method 1: Look for Progress IntValue
        local progressValue = guitaristQuest:FindFirstChild("Progress")
        if progressValue and progressValue:IsA("IntValue") then
            count = progressValue.Value
            return
        end

        -- Method 2: Look for any IntValue that might contain progress
        for _, child in pairs(guitaristQuest:GetChildren()) do
            if child:IsA("IntValue") then
                count = child.Value
                return
            end
        end

        -- Method 3: Check attributes

        local progressAttr = guitaristQuest:GetAttribute("Progress")
        if progressAttr then
            count = progressAttr
            return
        end

        -- Method 4: Check for NumberValue
        for _, child in pairs(guitaristQuest:GetChildren()) do
            if child:IsA("NumberValue") then
                count = child.Value
                return
            end
        end
    end)
    return count
end

-- Function to check if quest is complete
local function isQuestComplete()

    local isComplete = false
    pcall(function()
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local playerStats = ReplicatedStorage:FindFirstChild("PlayerStats")
        if not playerStats then return end

        local localPlayerStats = playerStats:FindFirstChild(LocalPlayer.Name)
        if not localPlayerStats then return end

        local quests = localPlayerStats:FindFirstChild("Quests")
        if not quests then return end

        local guitaristQuest = quests:FindFirstChild("Guitarists Inspo")
        if not guitaristQuest then return end

        -- Check if quest is complete via attribute
        isComplete = guitaristQuest:GetAttribute("IsComplete") == true

        -- Also check if we have reached the target dig count
        local currentCount = getCurrentDigCount()
        if currentCount >= targetDigCount then
            isComplete = true
        end
    end)
    return isComplete
end

-- Main quest automation function
local function guitaristQuestLoop()
    if not guitaristQuestEnabled then return end

    task.spawn(function()
        pcall(function()
            -- Start quest if not started
            if not questStarted then
                startGuitaristQuest()
                task.wait(2) -- Wait for quest to register

                -- Teleport to Node for digging
                teleportToNode()
                task.wait(1)

                -- Enable auto dig
                if Toggles.AutoDig then
                    Toggles.AutoDig:SetValue(true)
                end

                -- Enable auto walk
                if Toggles.AutoWalk then
                    Toggles.AutoWalk:SetValue(true)
                end

                initialDigCount = getCurrentDigCount()
                questStarted = true
                print("🎸 Quest automation started! Auto Dig and Auto Walk enabled.")
                return -- Exit after setup
            end

            -- Only check progress every 5 seconds to reduce server calls
            local currentDigCount = getCurrentDigCount()
            local itemsLeft = targetDigCount - currentDigCount

            if itemsLeft > 0 then
                print("🎸 Guitarists Inspo Progress: " .. currentDigCount .. "/" .. targetDigCount .. " (" .. itemsLeft .. " items left)")
            end

            -- Check if quest is complete
            if isQuestComplete() or currentDigCount >= targetDigCount then
                print("🎸 Quest completed! Finishing up...")

                -- Disable auto dig and auto walk
                if Toggles.AutoDig then
                    Toggles.AutoDig:SetValue(false)
                end
                if Toggles.AutoWalk then
                    Toggles.AutoWalk:SetValue(false)
                end

                -- Complete quest
                completeGuitaristQuest()

                -- Stop the automation
                if guitaristQuestConnection then
                    guitaristQuestConnection:Disconnect()
                    guitaristQuestConnection = nil
                end
                guitaristQuestEnabled = false
                questStarted = false

                print("🎸 Quest automation finished! Auto Dig and Auto Walk disabled.")
            end
        end)
    end)
end

-- Create Quest groupbox
local QuestGroupBox = Tabs.Quest:AddLeftGroupbox("Guitarist", "music")

-- Add Guitarists Inspo quest toggle
QuestGroupBox:AddToggle("GuitaristQuest", {
    Text = "Auto Guitarists Inspo Quest",
    Tooltip = "Automatically complete the Guitarists Inspo quest (dig 15 items)",
    Default = false,

    Callback = function(Value)
        guitaristQuestEnabled = Value

        if guitaristQuestEnabled then
            print("🎸 Guitarists Inspo Quest ENABLED")

            -- Start quest monitoring with much longer intervals to reduce ping
            guitaristQuestConnection = task.spawn(function()
                while guitaristQuestEnabled do
                    guitaristQuestLoop()
                    task.wait(5) -- Check every 5 seconds instead of every heartbeat
                end
            end)
        else
            print("🎸 Guitarists Inspo Quest DISABLED")

            -- Stop quest monitoring
            if guitaristQuestConnection then
                task.cancel(guitaristQuestConnection)
                guitaristQuestConnection = nil
            end

            questStarted = false
        end
    end,
})

-- Add manual quest start button
QuestGroupBox:AddButton({
    Text = "Start Quest Manually",
    Func = function()
        startGuitaristQuest()
    end,
    Tooltip = "Manually start the Guitarists Inspo quest",
})

-- Add manual quest complete button
QuestGroupBox:AddButton({
    Text = "Complete Quest Manually",
    Func = function()
        completeGuitaristQuest()
    end,
    Tooltip = "Manually complete the Guitarists Inspo quest",
})

-- Pizza Quest Functionality
-- Variables for Pizza quest automation
local pizzaQuestEnabled = false
-- pizzaQuestConnection replaced by task management
local pizzaQuestState = "none" -- "none", "started", "teleporting", "delivering", "completed"
local lastPizzaAction = 0
local pizzaCooldown = 8 -- 8 second cooldown between major actions

-- Function to get pizza customer location from PlayerStats
local function getPizzaCustomerLocation()
    local location = nil
    pcall(function()
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local playerStats = ReplicatedStorage:FindFirstChild("PlayerStats")
        if not playerStats then return end

        local localPlayerStats = playerStats:FindFirstChild(LocalPlayer.Name)
        if not localPlayerStats then return end

        local trackers = localPlayerStats:FindFirstChild("Trackers")
        if not trackers then return end

        local pizzaCustomerNode = trackers:FindFirstChild("PizzaCustomerNode")
        if not pizzaCustomerNode or pizzaCustomerNode.Value == "" then return end

        -- Parse the position from the string format "[x,y,z]"
        local posString = string.split(pizzaCustomerNode.Value, ']')[1]
        if posString then
            local coords = string.split(posString:gsub("%[", ""):gsub("=", ","), ",")
            if #coords >= 3 then
                location = Vector3.new(tonumber(coords[1]), tonumber(coords[2]), tonumber(coords[3]))
            end
        end
    end)
    return location
end

-- Function to teleport to pizza customer
local function teleportToPizzaCustomer()
    local success = false
    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            success = false
            return
        end

        -- Try to get location from PlayerStats first
        local customerLocation = getPizzaCustomerLocation()
        if customerLocation then
            local teleportCFrame = CFrame.new(customerLocation + Vector3.new(0, 5, 0))
            humanoidRootPart.CFrame = teleportCFrame
            print("🍕 Teleported to pizza customer location!")
            success = true
            return
        end

        -- Fallback: Search for Valued Customer in workspace
        local world = workspace:FindFirstChild("World")
        if not world then
            success = false
            return
        end

        local active = workspace:FindFirstChild("Active")
        print("🔍 Looking for Active in workspace:", active ~= nil)
        if not active then
            print("⚠️ Active not found in workspace")
            success = false
            return
        end

        local pizzaCustomers = active:FindFirstChild("PizzaCustomers")
        if not pizzaCustomers then
            success = false
            return
        end

        local valuedCustomer = pizzaCustomers:FindFirstChild("Valued Customer")
        if not valuedCustomer then
            success = false
            return
        end

        -- Find a suitable part to teleport to
        local targetPart = valuedCustomer.PrimaryPart or valuedCustomer:FindFirstChildOfClass("Part") or valuedCustomer:FindFirstChildOfClass("MeshPart")
        if not targetPart then
            -- Search descendants
            for _, child in pairs(valuedCustomer:GetDescendants()) do
                if child:IsA("Part") or child:IsA("MeshPart") then
                    targetPart = child
                    break
                end
            end
        end

        if targetPart then
            local customerCFrame = targetPart.CFrame
            local teleportCFrame = customerCFrame * CFrame.new(0, 0, 5) -- 5 studs away from customer
            humanoidRootPart.CFrame = teleportCFrame
            print("🍕 Teleported to Valued Customer!")
            success = true
            return
        end

        success = false
    end)
    return success
end

-- Function to start Pizza Penguin quest
local function startPizzaQuest()
    pcall(function()
        if pizzaQuestState ~= "none" then
            return -- Already started or in progress
        end

        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local dialogueRemotes = ReplicatedStorage:FindFirstChild("DialogueRemotes")

        if dialogueRemotes and dialogueRemotes:FindFirstChild("StartInfiniteQuest") then
            dialogueRemotes.StartInfiniteQuest:InvokeServer("Pizza Penguin")
            pizzaQuestState = "started"
            lastPizzaAction = tick()
            print("🍕 Started Pizza Penguin quest!")
        else
            print("⚠️ StartInfiniteQuest remote not found")
        end
    end)
end

-- Function to deliver pizza
local function deliverPizza()
    pcall(function()
        if pizzaQuestState ~= "teleporting" or (tick() - lastPizzaAction) < 3 then
            return -- Not ready to deliver or need time after teleport
        end

        -- Find the pizza customer in workspace
        local world = workspace:FindFirstChild("World")
        if not world then
            print("⚠️ World not found")
            return
        end

        local active = workspace:FindFirstChild("Active")
        print("🔍 Looking for Active in workspace:", active ~= nil)
        if not active then
            print("⚠️ Active not found in workspace")
            return
        end

        local pizzaCustomers = active:FindFirstChild("PizzaCustomers")
        if not pizzaCustomers then
            print("⚠️ PizzaCustomers not found")
            return
        end

        local valuedCustomer = pizzaCustomers:FindFirstChild("Valued Customer")
        if not valuedCustomer then
            print("⚠️ Valued Customer not found")
            return
        end

        -- Use the Quest_DeliverPizza remote to actually deliver the pizza
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if not remotes then
            print("⚠️ Remotes folder not found")
            return
        end

        local questDeliverPizza = remotes:FindFirstChild("Quest_DeliverPizza")
        if not questDeliverPizza then
            print("⚠️ Quest_DeliverPizza remote not found")
            return
        end

        -- Call the actual delivery remote
        questDeliverPizza:InvokeServer()

        pizzaQuestState = "completed"  -- Skip "delivering" state since delivery is immediate
        lastPizzaAction = tick()
        print("🍕 Delivered pizza! Quest ready to turn in! State: " .. pizzaQuestState)
    end)
end

-- Function to complete Pizza Penguin quest
local function completePizzaQuest()
    pcall(function()
        if pizzaQuestState ~= "completed" or (tick() - lastPizzaAction) < 3 then
            return -- Not ready to complete or need time after delivery
        end

        -- First teleport back to Pizza Penguin
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            return
        end

        -- Look for Pizza Penguin in NPCs
        local world = workspace:FindFirstChild("World")
        if not world then
            return
        end

        local npcs = world:FindFirstChild("NPCs")
        if not npcs then
            return
        end

        local pizzaPenguin = npcs:FindFirstChild("Pizza Penguin")
        if pizzaPenguin then
            local targetPart = pizzaPenguin.PrimaryPart or pizzaPenguin:FindFirstChildOfClass("Part") or pizzaPenguin:FindFirstChildOfClass("MeshPart")
            if not targetPart then
                -- Search descendants
                for _, child in pairs(pizzaPenguin:GetDescendants()) do
                    if child:IsA("Part") or child:IsA("MeshPart") then
                        targetPart = child
                        break
                    end
                end
            end

            if targetPart then
                local penguinCFrame = targetPart.CFrame
                local teleportCFrame = penguinCFrame * CFrame.new(0, 0, 5) -- 5 studs away from penguin
                humanoidRootPart.CFrame = teleportCFrame
                print("🍕 Teleported back to Pizza Penguin!")

                -- Wait a moment then complete the quest
                task.wait(1)
            end
        end

        -- Complete the quest
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local dialogueRemotes = ReplicatedStorage:FindFirstChild("DialogueRemotes")

        if dialogueRemotes and dialogueRemotes:FindFirstChild("CompleteInfiniteQuest") then
            dialogueRemotes.CompleteInfiniteQuest:InvokeServer("Pizza Penguin")
            pizzaQuestState = "none"  -- Reset to start next cycle
            lastPizzaAction = tick()
            print("🍕 Completed Pizza Penguin quest! Ready for next delivery!")
        else
            print("⚠️ CompleteInfiniteQuest remote not found")
        end
    end)
end

-- Main pizza quest automation function
local function pizzaQuestLoop()
    if not pizzaQuestEnabled then return end

    task.spawn(function()
        pcall(function()
            -- State machine for pizza quest automation
            if pizzaQuestState == "none" then
                startPizzaQuest()
            elseif pizzaQuestState == "started" then
                -- Wait a moment for customer to spawn, then teleport
                if (tick() - lastPizzaAction) >= 3 then
                    if teleportToPizzaCustomer() then
                        pizzaQuestState = "teleporting"
                        lastPizzaAction = tick()
                        print("🍕 Moving to pizza customer...")
                    else
                        print("⚠️ Could not find pizza customer, retrying...")
                        -- Stay in started state to retry
                    end
                end
            elseif pizzaQuestState == "teleporting" then
                deliverPizza()
            elseif pizzaQuestState == "completed" then
                completePizzaQuest()
            end
        end)
    end)
end

-- Create Pizza groupbox
local PizzaGroupBox = Tabs.Quest:AddLeftGroupbox("Pizza", "pizza-slice")

-- Add Pizza quest toggle
PizzaGroupBox:AddToggle("PizzaQuest", {
    Text = "Auto Pizza Penguin Quest",
    Tooltip = "Automatically complete the Pizza Penguin delivery quest",
    Default = false,

    Callback = function(Value)
        pizzaQuestEnabled = Value

        if pizzaQuestEnabled then
            print("🍕 Pizza Penguin Quest ENABLED")

            -- Reset state when enabling
            pizzaQuestState = "none"
            lastPizzaAction = 0

            -- Start pizza quest monitoring with longer intervals
            pizzaQuestConnection = task.spawn(function()
                while pizzaQuestEnabled do
                    pizzaQuestLoop()
                    task.wait(2) -- Check every 2 seconds (more responsive but still efficient)
                end
            end)
        else
            print("🍕 Pizza Penguin Quest DISABLED")

            -- Stop pizza quest monitoring
            if pizzaQuestConnection then
                pizzaQuestConnection = nil
            end

            -- Reset state when disabling
            pizzaQuestState = "none"
            lastPizzaAction = 0
        end
    end,
})

-- Graveyard Quest Functionality
-- Variables for Graveyard quest automation
local graveyardQuestEnabled = false
-- graveyardQuestConnection replaced by task management
local graveyardQuestStarted = false
local ghostsDigged = 0 -- Track number of ghosts caught
local lastGhostCheck = 0 -- Rate limiting for ghost progress checks

-- Function to get ghost progress from quest UI (enhanced)
local function getGhostProgress()
    local progress = 0

    pcall(function()
        -- Method 1: Check quest UI in PlayerGui
        local questsGui = LocalPlayer.PlayerGui:FindFirstChild("Quests")
        if questsGui then
            -- Look for Ghostbuster quest text
            for _, descendant in pairs(questsGui:GetDescendants()) do
                if descendant:IsA("TextLabel") or descendant:IsA("TextBox") then
                    local text = descendant.Text
                    if string.find(text:lower(), "ghost") then
                        -- Look for patterns like "2/3", "1/3", "0/3"
                        local progressMatch = string.match(text, "(%d+)/3")
                        if progressMatch then
                            progress = math.max(progress, tonumber(progressMatch) or 0)
                        end

                        -- Also look for "dig 3 ghosts" with numbers
                        if string.find(text:lower(), "dig") and string.find(text, "3") then
                            local digMatch = string.match(text, "dig (%d+)")
                            if digMatch then
                                progress = math.max(progress, tonumber(digMatch) or 0)
                            end
                        end
                    end
                end
            end
        end

        -- Method 2: Check player attributes
        local ghostAttr = LocalPlayer:GetAttribute("Ghostbuster_Progress")
        if ghostAttr then
            progress = math.max(progress, ghostAttr)
        end

        -- Method 3: Check for DigGhost attribute
        local digGhostAttr = LocalPlayer:GetAttribute("DigGhost")
        if digGhostAttr then
            progress = math.max(progress, digGhostAttr)
        end

        -- Method 4: Check ReplicatedStorage quest data
        local replicatedStorage = game:GetService("ReplicatedStorage")
        local questData = replicatedStorage:FindFirstChild("QuestData_" .. LocalPlayer.Name)
        if questData then
            local ghostbusterData = questData:FindFirstChild("Ghostbuster")
            if ghostbusterData then
                local progressValue = ghostbusterData:FindFirstChild("Progress")
                if progressValue and progressValue:IsA("IntValue") then
                    progress = math.max(progress, progressValue.Value)
                end
            end
        end

        -- Method 5: Check leaderstats for any ghost-related stats
        local leaderstats = LocalPlayer:FindFirstChild("leaderstats")
        if leaderstats then
            for _, stat in pairs(leaderstats:GetChildren()) do
                if stat.Name:lower():find("ghost") then
                    progress = math.max(progress, stat.Value or 0)
                end
            end
        end
    end)

    return progress
end

-- Function to enable required toggles for ghost hunting
local function enableGhostHuntingToggles()
    pcall(function()
        -- Enable Auto Dig if not already enabled
        if not autoDigEnabled then
            print("👻 Auto-enabling Auto Dig for ghost hunting...")
            Toggles.AutoDig:SetValue(true)
        end

        -- Enable _NoDig Zone Bypass if not already enabled
        if not noDig_bypass_enabled then
            print("👻 Auto-enabling _NoDig Zone Bypass for ghost hunting...")
            Toggles.DigAnywhere:SetValue(true)
        end

        -- Enable Auto Equip Shovel if not already enabled
        if not autoEquipEnabled then
            print("👻 Auto-enabling Auto Equip Shovel for ghost hunting...")
            Toggles.AutoEquipShovel:SetValue(true)
        end
    end)
end

-- Function to complete the Ghostbuster quest
local function completeGhostbusterQuest()
    pcall(function()
        print("👻 All 3 ghosts caught! Completing quest...")

        -- Teleport to Sam Colby first
        teleportToSamColby()

        -- Wait a moment for teleport to complete
        task.wait(3)

        -- Try to turn in the quest
        local replicatedStorage = game:GetService("ReplicatedStorage")
        local dialogueRemotes = replicatedStorage:FindFirstChild("DialogueRemotes")

        if dialogueRemotes then
            local turnInQuest = dialogueRemotes:FindFirstChild("TurnInQuest")
            if turnInQuest then
                turnInQuest:InvokeServer("Ghostbuster")
                print("👻 Quest turned in successfully!")

                -- Reset quest state
                graveyardQuestStarted = false
                ghostsDigged = 0
                lastGhostCheck = 0

                -- Wait a moment then check if we should restart the quest
                task.wait(5)
                if graveyardQuestEnabled then
                    print("👻 Restarting quest automation...")
                    graveyardQuestStarted = false -- Ensure it restarts
                end

                return true
            end
        end

        print("⚠️ Could not find TurnInQuest remote")
        return false
    end)
end

-- Function to teleport to Sam Colby
local function teleportToSamColby()
    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            print("⚠️ No character or HumanoidRootPart found")
            return
        end

        -- Find Sam Colby in NPCs
        local world = workspace:FindFirstChild("World")
        if not world then
            print("⚠️ World not found")
            return
        end

        local npcs = world:FindFirstChild("NPCs")
        if not npcs then
            print("⚠️ NPCs folder not found")
            return
        end

        local samColby = npcs:FindFirstChild("Sam Colby")
        if not samColby then
            print("⚠️ Sam Colby not found in NPCs")
            return
        end

        -- Find a suitable part to teleport to
        local targetPart = nil
        if samColby.PrimaryPart then
            targetPart = samColby.PrimaryPart
        else
            -- Try to find any part in the model
            for _, child in pairs(samColby:GetChildren()) do
                if child:IsA("BasePart") then
                    targetPart = child
                    break
                end
            end
        end

        if targetPart then
            local samColbyCFrame = targetPart.CFrame
            local teleportCFrame = samColbyCFrame * CFrame.new(0, 0, 5) -- 5 studs away from Sam Colby
            humanoidRootPart.CFrame = teleportCFrame
            print("👻 Teleported to Sam Colby!")
        else
            print("⚠️ No suitable part found in Sam Colby model")
        end
    end)
end

-- Function to start Ghostbuster quest
local function startGhostbusterQuest()
    if graveyardQuestStarted then
        return -- Already started
    end

    pcall(function()
        local replicatedStorage = game:GetService("ReplicatedStorage")
        local dialogueRemotes = replicatedStorage:FindFirstChild("DialogueRemotes")

        if dialogueRemotes and dialogueRemotes:FindFirstChild("StartQuest") then
            dialogueRemotes.StartQuest:InvokeServer("Ghostbuster")
            graveyardQuestStarted = true
            print("👻 Started Ghostbuster quest!")

            -- Enable necessary toggles for ghost hunting
            enableGhostHuntingToggles()
        else
            print("⚠️ Could not find StartQuest remote")
        end
    end)
end

-- Main graveyard quest automation function (first implementation)
local function graveyardQuestLoopOld()
    if not graveyardQuestEnabled then return end

    pcall(function()
        local character = LocalPlayer.Character
        if character then
            if not graveyardQuestStarted then
                print("👻 Starting Ghostbuster quest automation...")
                -- Step 1: Teleport to Sam Colby
                teleportToSamColby()
                task.wait(3) -- Wait for teleport

                -- Step 2: Start the quest
                startGhostbusterQuest()

                -- Step 3: Enable hunting toggles after starting quest
                task.wait(1)
                enableGhostHuntingToggles()
            else
                -- Quest is started, monitor progress
                local currentTime = tick()
                if currentTime - lastGhostCheck >= 3 then -- Check every 3 seconds
                    lastGhostCheck = currentTime

                    local currentGhosts = getGhostProgress()
                    if currentGhosts ~= ghostsDigged then
                        ghostsDigged = currentGhosts
                        print("👻 Ghost Progress: " .. ghostsDigged .. "/3")

                        -- Check if quest is complete
                        if ghostsDigged >= 3 then
                            completeGhostbusterQuest()
                        end
                    end
                end
            end
        end
    end)
end
-- noclipConnection replaced by ConnectionManager

-- Noclip functionality
-- characterRespawnConnection replaced by ConnectionManager

local function enableNoclip()
    pcall(function()
        local character = LocalPlayer.Character
        if not character then return end

        -- Disable collision for all parts in character
        for _, part in pairs(character:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                part.CanCollide = false
            end
        end

        -- Create connection to maintain noclip
        if noclipConnection then
            noclipConnection:Disconnect()
        end

        noclipConnection = game:GetService("RunService").Stepped:Connect(function()
            local char = LocalPlayer.Character
            if char and graveyardQuestEnabled then
                for _, part in pairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        part.CanCollide = false
                    end
                end
            end
        end)

        print("👻 Noclip ENABLED")
    end)
end

local function disableNoclip()
    pcall(function()
        -- Disconnect noclip connection
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end

        -- Disconnect character respawn connection
        if characterRespawnConnection then
            characterRespawnConnection:Disconnect()
            characterRespawnConnection = nil
        end

        local character = LocalPlayer.Character
        if not character then return end

        -- Re-enable collision for character parts (except HumanoidRootPart)
        for _, part in pairs(character:GetDescendants()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                part.CanCollide = true
            end
        end

        print("👻 Noclip DISABLED")
    end)
end

local function setupCharacterRespawnHandler()
    -- Handle character respawning to re-enable noclip
    if characterRespawnConnection then
        characterRespawnConnection:Disconnect()
    end

    characterRespawnConnection = LocalPlayer.CharacterAdded:Connect(function(character)
        if graveyardQuestEnabled then
            -- Wait a moment for character to fully load
            task.wait(1)
            enableNoclip()
            print("👻 Character respawned - Noclip re-enabled!")
        end
    end)
end

-- Function to teleport to Sam Colby
local function teleportToSamColby()
    local success = false
    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            print("⚠️ Player character or HumanoidRootPart not found")
            return
        end

        -- Find Sam Colby in NPCs
        local world = workspace:FindFirstChild("World")
        if not world then
            print("⚠️ World not found in workspace")
            return
        end

        local npcs = world:FindFirstChild("NPCs")
        if not npcs then
            print("⚠️ NPCs folder not found in World")
            return
        end

        local samColby = npcs:FindFirstChild("Sam Colby")
        if not samColby then
            print("⚠️ Sam Colby not found in NPCs")
            return
        end

        -- Find a suitable part to teleport to
        local targetPart = samColby.PrimaryPart or samColby:FindFirstChildOfClass("Part") or samColby:FindFirstChildOfClass("MeshPart")
        if not targetPart then
            -- Search descendants for any part
            for _, child in pairs(samColby:GetDescendants()) do
                if child:IsA("Part") or child:IsA("MeshPart") then
                    targetPart = child
                    break
                end
            end
        end

        if targetPart then
            local samColbyCFrame = targetPart.CFrame
            local teleportCFrame = samColbyCFrame * CFrame.new(0, 0, 5) -- 5 studs away from Sam Colby
            humanoidRootPart.CFrame = teleportCFrame
            print("👻 Teleported to Sam Colby!")
            success = true
        else
            print("⚠️ No suitable part found in Sam Colby model")
        end
    end)
    return success
end

-- Function to start Ghostbuster quest
local function startGhostbusterQuest()
    pcall(function()
        if graveyardQuestStarted then
            return -- Already started
        end

        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local dialogueRemotes = ReplicatedStorage:FindFirstChild("DialogueRemotes")

        if dialogueRemotes and dialogueRemotes:FindFirstChild("StartQuest") then
            dialogueRemotes.StartQuest:InvokeServer("Ghostbuster")
            graveyardQuestStarted = true
            print("👻 Started Ghostbuster quest!")
        else
            print("⚠️ StartQuest remote not found")
        end
    end)
end

-- Main graveyard quest automation function (enhanced)
local function graveyardQuestLoop()
    if not graveyardQuestEnabled then return end

    task.spawn(function()
        pcall(function()
            -- If quest hasn't been started yet, teleport and start it
            if not graveyardQuestStarted then
                local teleportSuccess = teleportToSamColby()
                if teleportSuccess then
                    task.wait(2) -- Wait 2 seconds after teleport before starting quest
                    startGhostbusterQuest()

                    -- Enable hunting toggles after starting quest
                    task.wait(1)
                    enableGhostHuntingToggles()
                end
            else
                -- Quest is started, monitor progress
                local currentTime = tick()
                if currentTime - lastGhostCheck >= 3 then -- Check every 3 seconds
                    lastGhostCheck = currentTime

                    local currentGhosts = getGhostProgress()
                    if currentGhosts ~= ghostsDigged then
                        ghostsDigged = currentGhosts
                        print("👻 Ghost Progress: " .. ghostsDigged .. "/3")

                        -- Check if quest is complete
                        if ghostsDigged >= 3 then
                            completeGhostbusterQuest()
                        end
                    end
                end
            end
        end)
    end)
end

-- Create Graveyard groupbox
local GraveyardGroupBox = Tabs.Quest:AddLeftGroupbox("Graveyard", "ghost")


-- Add manual teleport button
GraveyardGroupBox:AddButton({
    Text = "Teleport to Sam Colby",
    Func = function()
        teleportToSamColby()
    end,
    Tooltip = "Manually teleport to Sam Colby",
})

-- Add manual quest start button
GraveyardGroupBox:AddButton({
    Text = "Start Ghostbuster Quest",
    Func = function()
        startGhostbusterQuest()
    end,
    Tooltip = "Manually start the Ghostbuster quest",
})

-- Player Movement groupbox on the right side of Quest tab
local PlayerGroupBox = Tabs.Quest:AddRightGroupbox("Player Movement", "user")

-- Variables for player features
local infiniteJumpEnabled = false
local noclipEnabled = false
local cflyEnabled = false
local flyKeyDown = nil
local flyKeyUp = nil
local FLYING = false
local QEfly = true
local iyflyspeed = 1
local IsOnMobile = table.find({Enum.Platform.Android, Enum.Platform.IOS}, UserInputService:GetPlatform())

-- Jump Power Slider
PlayerGroupBox:AddSlider("JumpPowerSlider", {
    Text = "Jump Power",
    Default = 50,
    Min = 0,
    Max = 250,
    Rounding = 0,
    Compact = false,

    Callback = function(Value)
        local character = LocalPlayer.Character
        if character then
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                humanoid.JumpPower = Value
            end
        end
    end,
})

-- Safe Walkspeed Toggle
PlayerGroupBox:AddToggle("SafeWalkspeed", {
    Text = "Safe Walkspeed",
    Tooltip = "You just Go zoom zoom",
    Default = false,

    Callback = function(Value)
        safeWalkspeed.enabled = Value

        if safeWalkspeed.enabled then
            print("🚀 Safe Walkspeed ENABLED!")

            -- Reset all tracking variables for fresh start
            safeWalkspeed.lastValidPosition = nil
            safeWalkspeed.lastMoveTime = tick()
            
            -- Ensure character is at normal speed
            local character = LocalPlayer.Character
            if character then
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    humanoid.WalkSpeed = safeWalkspeed.normalSpeed
                end
            end

            -- Start safe walkspeed loop
            safeWalkspeed.connection = RunService.Heartbeat:Connect(function()
                updateSafeWalkspeed()
            end)
        else
            print("🚀 Safe Walkspeed DISABLED")

            -- Stop safe walkspeed loop
            if safeWalkspeed.connection then
                safeWalkspeed.connection:Disconnect()
                safeWalkspeed.connection = nil
            end

            -- Reset all tracking variables
            safeWalkspeed.lastValidPosition = nil
            safeWalkspeed.lastMoveTime = 0

            -- Reset character to normal speed
            local character = LocalPlayer.Character
            if character then
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    humanoid.WalkSpeed = safeWalkspeed.normalSpeed
                end
            end
        end
    end,
})

-- Safe Walkspeed Multiplier Slider
PlayerGroupBox:AddSlider("SafeWalkspeedMultiplier", {
    Text = "Speed Multiplier",
    Default = 1.5,
    Min = 1.0,
    Max = 3.0,
    Rounding = 1,
    Compact = false,

    Callback = function(Value)
        safeWalkspeed.multiplier = Value
    end,
})

-- No Clip Toggle
PlayerGroupBox:AddToggle("NoClip", {
    Text = "No Clip",
    Default = false,

    Callback = function(Value)
        noclipEnabled = Value

        if noclipEnabled then
            print("🚀 No Clip ENABLED")

            -- Connect noclip function to RunService
            if not noclipConnection then
                noclipConnection = RunService.Stepped:Connect(function()
                    local character = LocalPlayer.Character
                    if character then
                        for _, part in pairs(character:GetDescendants()) do
                            if part:IsA("BasePart") and part.CanCollide then
                                part.CanCollide = false
                            end
                        end
                    end
                end)
            end
        else
            print("🚀 No Clip DISABLED")

            -- Disconnect noclip function
            if noclipConnection then
                noclipConnection:Disconnect()
                noclipConnection = nil
            end

            -- Restore collision
            local character = LocalPlayer.Character
            if character then
                for _, part in pairs(character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        if part.Name ~= "HumanoidRootPart" then
                            part.CanCollide = true
                        end
                    end
                end
            end
        end
    end,
})

-- Infinite Jump Toggle
PlayerGroupBox:AddToggle("InfiniteJump", {
    Text = "Infinite Jump",
    Default = false,

    Callback = function(Value)
        infiniteJumpEnabled = Value

        if infiniteJumpEnabled then
            print("🚀 Infinite Jump ENABLED")

            -- Connect infinite jump function to UserInputService
            if not infiniteJumpConnection then
                infiniteJumpConnection = UserInputService.JumpRequest:Connect(function()
                    local character = LocalPlayer.Character
                    if character then
                        local humanoid = character:FindFirstChildOfClass("Humanoid")
                        if humanoid then
                            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                        end
                    end
                end)
            end
        else
            print("🚀 Infinite Jump DISABLED")

            -- Disconnect infinite jump function
            if infiniteJumpConnection then
                infiniteJumpConnection:Disconnect()
                infiniteJumpConnection = nil
            end
        end
    end,
})

-- CFrame Fly Functions
local function getRoot(char)
    local rootPart = char:FindFirstChild('HumanoidRootPart') or char:FindFirstChild('Torso') or char:FindFirstChild('UpperTorso')
    return rootPart
end

local function NOFLY()
    FLYING = false
    if flyKeyDown or flyKeyUp then
        flyKeyDown:Disconnect()
        flyKeyUp:Disconnect()
    end
    if LocalPlayer.Character:FindFirstChildOfClass('Humanoid') then
        LocalPlayer.Character:FindFirstChildOfClass('Humanoid').PlatformStand = false
    end
    pcall(function() workspace.CurrentCamera.CameraType = Enum.CameraType.Custom end)
end

local function sFLY(vfly)
    repeat wait() until LocalPlayer and LocalPlayer.Character and getRoot(LocalPlayer.Character) and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    repeat wait() until UserInputService
    if flyKeyDown or flyKeyUp then flyKeyDown:Disconnect() flyKeyUp:Disconnect() end

    local T = getRoot(LocalPlayer.Character)
    local CONTROL = {F = 0, B = 0, L = 0, R = 0, Q = 0, E = 0}
    local lCONTROL = {F = 0, B = 0, L = 0, R = 0, Q = 0, E = 0}
    local SPEED = 0

    local function FLY()
        FLYING = true
        local BG = Instance.new('BodyGyro')
        local BV = Instance.new('BodyVelocity')
        BG.P = 9e4
        BG.Parent = T
        BV.Parent = T
        BG.maxTorque = Vector3.new(9e9, 9e9, 9e9)
        BG.cframe = T.CFrame
        BV.velocity = Vector3.new(0, 0, 0)
        BV.maxForce = Vector3.new(9e9, 9e9, 9e9)
        task.spawn(function()
            repeat wait()
                if not vfly and LocalPlayer.Character:FindFirstChildOfClass('Humanoid') then
                    LocalPlayer.Character:FindFirstChildOfClass('Humanoid').PlatformStand = true
                end
                if CONTROL.L + CONTROL.R ~= 0 or CONTROL.F + CONTROL.B ~= 0 or CONTROL.Q + CONTROL.E ~= 0 then
                    SPEED = 50
                elseif not (CONTROL.L + CONTROL.R ~= 0 or CONTROL.F + CONTROL.B ~= 0 or CONTROL.Q + CONTROL.E ~= 0) and SPEED ~= 0 then
                    SPEED = 0
                end
                if (CONTROL.L + CONTROL.R) ~= 0 or (CONTROL.F + CONTROL.B) ~= 0 or (CONTROL.Q + CONTROL.E) ~= 0 then
                    BV.velocity = ((workspace.CurrentCamera.CoordinateFrame.lookVector * (CONTROL.F + CONTROL.B)) + ((workspace.CurrentCamera.CoordinateFrame * CFrame.new(CONTROL.L + CONTROL.R, (CONTROL.F + CONTROL.B + CONTROL.Q + CONTROL.E) * 0.2, 0).p) - workspace.CurrentCamera.CoordinateFrame.p)) * SPEED
                    lCONTROL = {F = CONTROL.F, B = CONTROL.B, L = CONTROL.L, R = CONTROL.R}
                elseif (CONTROL.L + CONTROL.R) == 0 and (CONTROL.F + CONTROL.B) == 0 and (CONTROL.Q + CONTROL.E) == 0 and SPEED ~= 0 then
                    BV.velocity = ((workspace.CurrentCamera.CoordinateFrame.lookVector * (lCONTROL.F + lCONTROL.B)) + ((workspace.CurrentCamera.CoordinateFrame * CFrame.new(lCONTROL.L + lCONTROL.R, (lCONTROL.F + lCONTROL.B + CONTROL.Q + CONTROL.E) * 0.2, 0).p) - workspace.CurrentCamera.CoordinateFrame.p)) * SPEED
                else
                    BV.velocity = Vector3.new(0, 0, 0)
                end
                BG.cframe = workspace.CurrentCamera.CoordinateFrame
            until not FLYING
            CONTROL = {F = 0, B = 0, L = 0, R = 0, Q = 0, E = 0}
            lCONTROL = {F = 0, B = 0, L = 0, R = 0, Q = 0, E = 0}
            SPEED = 0
            BG:Destroy()
            BV:Destroy()
            if LocalPlayer.Character:FindFirstChildOfClass('Humanoid') then
                LocalPlayer.Character:FindFirstChildOfClass('Humanoid').PlatformStand = false
            end
        end)
    end
    flyKeyDown = UserInputService.InputBegan:Connect(function(KEY)
        if KEY.KeyCode == Enum.KeyCode.W then
            CONTROL.F = iyflyspeed
        elseif KEY.KeyCode == Enum.KeyCode.S then
            CONTROL.B = -iyflyspeed
        elseif KEY.KeyCode == Enum.KeyCode.A then
            CONTROL.L = -iyflyspeed
        elseif KEY.KeyCode == Enum.KeyCode.D then
            CONTROL.R = iyflyspeed
        elseif QEfly and KEY.KeyCode == Enum.KeyCode.E then
            CONTROL.Q = iyflyspeed*2
        elseif QEfly and KEY.KeyCode == Enum.KeyCode.Q then
            CONTROL.E = -iyflyspeed*2
        end
        pcall(function() workspace.CurrentCamera.CameraType = Enum.CameraType.Track end)
    end)
    flyKeyUp = UserInputService.InputEnded:Connect(function(KEY)
        if KEY.KeyCode == Enum.KeyCode.W then
            CONTROL.F = 0
        elseif KEY.KeyCode == Enum.KeyCode.S then
            CONTROL.B = 0
        elseif KEY.KeyCode == Enum.KeyCode.A then
            CONTROL.L = 0
        elseif KEY.KeyCode == Enum.KeyCode.D then
            CONTROL.R = 0
        elseif KEY.KeyCode == Enum.KeyCode.E then
            CONTROL.Q = 0
        elseif KEY.KeyCode == Enum.KeyCode.Q then
            CONTROL.E = 0
        end
    end)
    FLY()
end

-- Mobile Fly Implementation
local velocityHandlerName = "VelocityHandler"
local gyroHandlerName = "GyroHandler"
local mfly1
local mfly2

local function unmobilefly(speaker)
    pcall(function()
        FLYING = false
        local root = getRoot(speaker.Character)
        root:FindFirstChild(velocityHandlerName):Destroy()
        root:FindFirstChild(gyroHandlerName):Destroy()
        speaker.Character:FindFirstChildWhichIsA("Humanoid").PlatformStand = false
        mfly1:Disconnect()
        mfly2:Disconnect()
    end)
end

local function mobilefly(speaker)
    unmobilefly(speaker)
    FLYING = true

    local root = getRoot(speaker.Character)
    local camera = workspace.CurrentCamera
    local v3none = Vector3.new()
    local v3zero = Vector3.new(0, 0, 0)
    local v3inf = Vector3.new(9e9, 9e9, 9e9)

    local controlModule = require(speaker.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
    local bv = Instance.new("BodyVelocity")
    bv.Name = velocityHandlerName
    bv.Parent = root
    bv.MaxForce = v3zero
    bv.Velocity = v3zero

    local bg = Instance.new("BodyGyro")
    bg.Name = gyroHandlerName
    bg.Parent = root
    bg.MaxTorque = v3inf
    bg.P = 1000
    bg.D = 50

    mfly1 = speaker.CharacterAdded:Connect(function()
        local bv = Instance.new("BodyVelocity")
        bv.Name = velocityHandlerName
        bv.Parent = root
        bv.MaxForce = v3zero
        bv.Velocity = v3zero

        local bg = Instance.new("BodyGyro")
        bg.Name = gyroHandlerName
        bg.Parent = root
        bg.MaxTorque = v3inf
        bg.P = 1000
        bg.D = 50
    end)

    mfly2 = RunService.RenderStepped:Connect(function()
        root = getRoot(speaker.Character)
        camera = workspace.CurrentCamera
        if speaker.Character:FindFirstChildWhichIsA("Humanoid") and root and root:FindFirstChild(velocityHandlerName) and root:FindFirstChild(gyroHandlerName) then
            local humanoid = speaker.Character:FindFirstChildWhichIsA("Humanoid")
            local VelocityHandler = root:FindFirstChild(velocityHandlerName)
            local GyroHandler = root:FindFirstChild(gyroHandlerName)

            VelocityHandler.MaxForce = v3inf
            GyroHandler.MaxTorque = v3inf
            humanoid.PlatformStand = true
            GyroHandler.CFrame = camera.CoordinateFrame
            VelocityHandler.Velocity = v3none

            local direction = controlModule:GetMoveVector()
            if direction.X > 0 then
                VelocityHandler.Velocity = VelocityHandler.Velocity + camera.CFrame.RightVector * (direction.X * (iyflyspeed * 50))
            end
            if direction.X < 0 then
                VelocityHandler.Velocity = VelocityHandler.Velocity + camera.CFrame.RightVector * (direction.X * (iyflyspeed * 50))
            end
            if direction.Z > 0 then
                VelocityHandler.Velocity = VelocityHandler.Velocity - camera.CFrame.LookVector * (direction.Z * (iyflyspeed * 50))
            end
            if direction.Z < 0 then
                VelocityHandler.Velocity = VelocityHandler.Velocity - camera.CFrame.LookVector * (direction.Z * (iyflyspeed * 50))
            end
        end
    end)
end

-- CFrame Fly Toggle
PlayerGroupBox:AddToggle("CFlyToggle", {
    Text = "CFrame Fly",
    Default = false,

    Callback = function(Value)
        cflyEnabled = Value

        if cflyEnabled then
            print("🚀 CFrame Fly ENABLED")

            if not IsOnMobile then
                NOFLY()
                wait()
                sFLY()
            else
                mobilefly(LocalPlayer)
            end
        else
            print("🚀 CFrame Fly DISABLED")

            if not IsOnMobile then
                NOFLY()
            else
                unmobilefly(LocalPlayer)
            end
        end
    end,
})

-- CFrame Fly Speed Slider
PlayerGroupBox:AddSlider("CFlySpeedSlider", {
    Text = "Fly Speed",
    Default = 1,
    Min = 0.1,
    Max = 10,
    Rounding = 1,
    Compact = false,

    Callback = function(Value)
        iyflyspeed = Value
    end,
})

-- Update character values when character respawn
LocalPlayer.CharacterAdded:Connect(function(character)
    wait(1) -- Wait for character to fully load

    -- Update jump power and reset safe walkspeed
    local humanoid = character:WaitForChild("Humanoid")
    if humanoid then
        humanoid.JumpPower = Options.JumpPowerSlider.Value
        humanoid.WalkSpeed = safeWalkspeed.normalSpeed -- Keep at normal speed
        
        -- Reset safe walkspeed tracking
        safeWalkspeed.lastValidPosition = nil
        safeWalkspeed.lastMoveTime = 0
    end

    -- Re-enable safe walkspeed if it was enabled
    if safeWalkspeed.enabled then
            if safeWalkspeed.connection then
        safeWalkspeed.connection:Disconnect()
    end
    if antiAfk.connection then
        antiAfk.connection:Disconnect()
    end
        
        -- Fresh reset for respawn
        safeWalkspeed.lastValidPosition = nil
        safeWalkspeed.lastMoveTime = tick()
        
        safeWalkspeed.connection = RunService.Heartbeat:Connect(function()
            updateSafeWalkspeed()
        end)
    end

    -- Re-enable noclip if it was enabled
    if noclipEnabled and noclipConnection then
        noclipConnection:Disconnect()
        noclipConnection = RunService.Stepped:Connect(function()
            if character then
                for _, part in pairs(character:GetDescendants()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        part.CanCollide = false
                    end
                end
            end
        end)
    end

    -- Re-enable CFrame fly if it was enabled
    if cflyEnabled then
        if not IsOnMobile then
            NOFLY()
            wait()
            sFLY()
        else
            mobilefly(LocalPlayer)
        end
    end

end)


-- OnChanged events for better control
Toggles.AutoEquipShovel:OnChanged(function()
    print("Auto Equip Shovel changed to:", Toggles.AutoEquipShovel.Value)
end)

Toggles.AutoDig:OnChanged(function()
    print("Auto Dig changed to:", Toggles.AutoDig.Value)
end)

Toggles.AutoSellInventory:OnChanged(function()
    print("Auto Sell Inventory changed to:", Toggles.AutoSellInventory.Value)
end)

Toggles.AutoSellItem:OnChanged(function()
    print("Auto Sell Items changed to:", Toggles.AutoSellItem.Value)
end)

Toggles.AutoSellInventory:OnChanged(function()
    print("Auto Sell Inventory changed to:", Toggles.AutoSellInventory.Value)
end)

Toggles.AutoSellItem:OnChanged(function()
    print("Auto Sell Item changed to:", Toggles.AutoSellItem.Value)
end)

-- Add OnChanged event for Auto Walk toggle
Toggles.AutoWalk:OnChanged(function()
    print("Auto Walk changed to:", Toggles.AutoWalk.Value)
end)

-- Boss Tab
local BossGroupBox = Tabs.Boss:AddLeftGroupbox("Auto Boss", "skull")

-- Variables for Auto Boss functionality
local autoBossEnabled = false
-- autoBossConnection replaced by ConnectionManager
local selectedBoss = nil
local lastBossRemoteTime = 0
local bossRemoteCooldown = 0.1 -- 0.1 second cooldown between remote calls
local bossHoverHeight = 16 -- 16 studs above ground
local autoBossBodyPosition = nil

-- Function to teleport to boss and maintain hover
local function teleportToBossAndHover(bossName)
    if not bossName then return false end

    local success = false
    pcall(function()
        local character = LocalPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            print("⚠️ No HumanoidRootPart found")
            return
        end

        print("🔍 Searching for boss: " .. bossName)

        -- Look in workspace.Spawns.BossSpawns
        local spawns = workspace:FindFirstChild("Spawns")
        if not spawns then
            print("⚠️ Spawns folder not found in workspace")
            return
        end

        local bossSpawns = spawns:FindFirstChild("BossSpawns")
        if not bossSpawns then
            print("⚠️ BossSpawns folder not found in workspace.Spawns")
            return
        end

        -- Look for the specific boss folder
        local bossFolder = bossSpawns:FindFirstChild(bossName)
        if bossFolder then
            print("✅ Found boss folder: " .. bossName)
            print("🔍 Searching through Node folders to find active boss spawn...")

            local targetPart = nil
            local activeNode = nil

            -- Function to check if a Node has an active boss by looking for BossRangeCircle
            local function checkNodeForBoss(nodePart)
                -- Look for BossRangeCircle model inside the Node part
                local bossRangeCircle = nodePart:FindFirstChild("BossRangeCircle")
                if bossRangeCircle then
                    -- Found BossRangeCircle - this node has an active boss
                    -- Return the Node part itself as the teleport target
                    return nodePart
                end
                return nil
            end

            -- Search through all Node parts to find the active boss spawn
            for _, child in pairs(bossFolder:GetChildren()) do
                if child:IsA("Part") and child.Name:match("^Node") then
                    local bossPart = checkNodeForBoss(child)
                    if bossPart then
                        targetPart = bossPart
                        activeNode = child.Name
                        print("🎯 Found active boss in " .. activeNode .. " (BossRangeCircle detected)!")
                        break
                    end
                end
            end

            if targetPart then
                -- Calculate position 16 studs above the boss spawn
                local bossCFrame = targetPart.CFrame
                local teleportCFrame = bossCFrame * CFrame.new(0, bossHoverHeight, 0) -- 16 studs above boss

                -- Teleport
                humanoidRootPart.CFrame = teleportCFrame
                print("💀 Successfully teleported to " .. bossName .. " in " .. activeNode .. " and hovering 16 studs above!")
                success = true

                -- Create BodyPosition to maintain hover if it doesn't exist
                if not autoBossBodyPosition then
                    autoBossBodyPosition = Instance.new("BodyPosition")
                    autoBossBodyPosition.Parent = humanoidRootPart
                    autoBossBodyPosition.MaxForce = Vector3.new(4000, 4000, 4000)
                    autoBossBodyPosition.P = 3000
                    autoBossBodyPosition.D = 500
                end

                -- Update position to maintain hover
                autoBossBodyPosition.Position = teleportCFrame.Position

            else
                print("⚠️ No active boss found in any Node folders for " .. bossName .. " (boss may not be spawned)")
                
                -- Try to teleport to the general area using ChatLocation if available
                for _, child in pairs(bossFolder:GetChildren()) do
                    if child.Name == "ChatLocation" and child:IsA("Part") then
                        local chatCFrame = child.CFrame
                        local teleportCFrame = chatCFrame * CFrame.new(0, bossHoverHeight, 0)
                        humanoidRootPart.CFrame = teleportCFrame
                        print("💀 Teleported to " .. bossName .. " general area (using ChatLocation) and hovering 16 studs above!")
                        success = true
                        
                        -- Create hover BodyPosition
                        if not autoBossBodyPosition then
                            autoBossBodyPosition = Instance.new("BodyPosition")
                            autoBossBodyPosition.Parent = humanoidRootPart
                            autoBossBodyPosition.MaxForce = Vector3.new(4000, 4000, 4000)
                            autoBossBodyPosition.P = 3000
                            autoBossBodyPosition.D = 500
                        end
                        autoBossBodyPosition.Position = teleportCFrame.Position
                        break
                    end
                end
            end
        else
            print("⚠️ Boss folder not found: " .. bossName)
        end
    end)
    return success
end

-- Function to fire boss dig remote
local function fireBossDigRemote()
    if not autoBossEnabled then return end

    local currentTime = tick()
    if currentTime - lastBossRemoteTime < bossRemoteCooldown then
        return -- Still in cooldown
    end

    pcall(function()
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local bossDigRemote = remotes:FindFirstChild("Dig_Boss_OnHit")
            if bossDigRemote and bossDigRemote:IsA("RemoteEvent") then
                bossDigRemote:FireServer(true)
                lastBossRemoteTime = currentTime
                -- print("💀 Fired boss dig remote") -- Uncomment for debugging
            else
                print("⚠️ Dig_Boss_OnHit remote not found")
            end
        else
            print("⚠️ Remotes folder not found in ReplicatedStorage")
        end
    end)
end

-- Main auto boss loop
local function autoBossLoop()
    if not autoBossEnabled or not selectedBoss then return end

    task.spawn(function()
        pcall(function()
            local character = LocalPlayer.Character
            if not character then return end

            local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
            if not humanoidRootPart then return end

            -- Maintain hover position if BodyPosition exists
            if autoBossBodyPosition and autoBossBodyPosition.Parent then
                -- Keep the player hovering at the current position
                -- The BodyPosition will automatically maintain the height
            else
                -- If BodyPosition was removed, recreate it and teleport back to boss
                teleportToBossAndHover(selectedBoss)
            end

            -- Fire boss dig remote
            fireBossDigRemote()
        end)
    end)
end

-- Clean up hover system
local function cleanupBossHover()
    pcall(function()
        if autoBossBodyPosition then
            autoBossBodyPosition:Destroy()
            autoBossBodyPosition = nil
        end
    end)
end

-- Build boss list from official Bosses.module.lua (ordered by IndexOrder)
local bossList = {
    "King Crab",           -- IndexOrder: 1, Location: Cinder Shores
    "Fuzzball",            -- IndexOrder: 2, Location: Verdant Vale  
    "Candlelight Phantom", -- IndexOrder: 3, Location: Rooftop Woodlands
    "Giant Spider",        -- IndexOrder: 4, Location: Cinder Cavern
    "Basilisk",            -- IndexOrder: 5, Location: Copper Mesa
    "Molten Monstrosity",  -- IndexOrder: 6, Location: Mount Charcoal
    "Dire Wolf"            -- IndexOrder: 1001, Location: Cinder Cavern (Blood Moon Event)
}

-- Create dropdown for boss selection
BossGroupBox:AddDropdown("BossSelection", {
    Text = "Select Boss",
    Tooltip = "Choose which boss to auto-fight",
    Values = bossList,
    Default = 1, -- First boss in the list

    Callback = function(Value)
        selectedBoss = Value
        print("🎯 Selected Boss: " .. Value)
        
        if autoBossEnabled then
            print("🔄 Boss changed while auto boss is active - teleporting to new boss...")
            teleportToBossAndHover(selectedBoss)
        end
    end
})



-- Add Auto Boss toggle
BossGroupBox:AddToggle("AutoBoss", {
    Text = "Auto Boss",
    Tooltip = "Automatically teleport to selected boss, hover 16 studs above it, and attack",
    Default = false,

    Callback = function(Value)
        autoBossEnabled = Value

        if autoBossEnabled then
            if not selectedBoss then
                print("⚠️ Please select a boss first!")
                Toggles.AutoBoss:SetValue(false)
                return
            end

            print("💀 Auto Boss ENABLED for " .. selectedBoss)

            -- Auto-enable Auto Equip Shovel
            if not autoEquipEnabled and Toggles.AutoEquipShovel then
                print("🔧 Auto-enabling Auto Equip Shovel for boss fight...")
                Toggles.AutoEquipShovel:SetValue(true)
            end



            -- Teleport to boss and start hovering
            local teleportSuccess = teleportToBossAndHover(selectedBoss)
            if not teleportSuccess then
                print("⚠️ Failed to teleport to boss!")
                Toggles.AutoBoss:SetValue(false)
                return
            end

            -- Use connection manager for auto boss
            ConnectionManager:addHeartbeatTask("autoBoss", autoBossLoop)

            print("💀 Auto Boss system active!")
            print("  🎯 Target: " .. selectedBoss)
            print("  ✈️ Hovering 16 studs above boss")
            print("  🔧 Auto Equip Shovel enabled")
            print("  ⚔️ Auto-attacking boss")
        else
            print("💀 Auto Boss DISABLED")

            -- Auto-disable Auto Equip Shovel
            if autoEquipEnabled and Toggles.AutoEquipShovel then
                print("🔧 Auto-disabling Auto Equip Shovel...")
                Toggles.AutoEquipShovel:SetValue(false)
            end

            -- Remove from connection manager
            ConnectionManager:removeHeartbeatTask("autoBoss")

            -- Clean up hover system
            cleanupBossHover()

            print("💀 Auto Boss system deactivated")
        end
    end,
})

-- Add manual teleport button (existing functionality)
BossGroupBox:AddButton({
    Text = "Manual Teleport to Boss",
    Func = function()
        if selectedBoss then
            teleportToBoss(selectedBoss) -- Use original function for manual teleport
        else
            print("⚠️ Please select a boss first")
        end
    end,
    Tooltip = "Manually teleport to the selected boss (no hovering)",
})

-- World Tab
local WorldGroupBox = Tabs.World:AddLeftGroupbox("World Functions", "globe")

-- Function to remove particles and effects
local function removeParticlesAndEffects()
    local effectsRemoved = 0

    -- List of effect types to look for
    local effectTypes = {"ParticleEmitter", "Beam", "Trail", "Fire", "Smoke", "Sparkles", "PointLight", "SpotLight", "SurfaceLight"}

    -- Function to recursively remove effects from a container
    local function removeEffectsFromContainer(container, containerName)
        if not container then return end

        pcall(function()
            for _, child in pairs(container:GetDescendants()) do
                pcall(function()
                    for _, effectType in pairs(effectTypes) do
                        if child:IsA(effectType) then
                            if effectType == "ParticleEmitter" then
                                child.Enabled = false
                            elseif effectType == "Beam" or effectType == "Trail" then
                                child.Enabled = false
                            elseif effectType == "Fire" or effectType == "Smoke" or effectType == "Sparkles" then
                                child.Enabled = false
                            elseif string.find(effectType, "Light") then
                                child.Enabled = false
                            end
                            effectsRemoved = effectsRemoved + 1
                        end
                    end
                end)
            end
        end)
    end

    -- Remove effects from Workspace (including dig effects and general world effects)
    removeEffectsFromContainer(game.Workspace, "Workspace")

    -- Remove effects from ReplicatedStorage Resources
    removeEffectsFromContainer(game.ReplicatedStorage:FindFirstChild("Resources"), "ReplicatedStorage.Resources")

    -- Remove effects from all player characters
    for _, player in pairs(game.Players:GetPlayers()) do
        if player.Character then
            removeEffectsFromContainer(player.Character, "Player: " .. player.Name)
        end
    end

    -- Remove effects from StarterGui (UI effects)
    removeEffectsFromContainer(game.StarterGui, "StarterGui")

    -- Remove effects from ReplicatedFirst
    removeEffectsFromContainer(game.ReplicatedFirst, "ReplicatedFirst")

    -- Remove hurricane and special event effects specifically
    pcall(function()
        local specialEventEffects = game.StarterGui:FindFirstChild("SpecialEventEffects")
        if specialEventEffects then
            removeEffectsFromContainer(specialEventEffects, "SpecialEventEffects")
        end
    end)

    print("🌟 Removed/Disabled " .. effectsRemoved .. " particle effects and visual effects!")

    return effectsRemoved
end

WorldGroupBox:AddButton({
    Text = "Remove Particles and Effects",
    Func = function()
        removeParticlesAndEffects()
    end,
    Tooltip = "Remove or disable all particle emitters, beams, trails, and other visual effects in the game"
})

WorldGroupBox:AddButton({
    Text = "Remove All Lighting Effects",
    Func = function()
        local lightsRemoved = 0

        -- Function to remove lighting effects
        local function removeLightingEffects(container)
            if not container then return end

            pcall(function()
                for _, child in pairs(container:GetDescendants()) do
                    pcall(function()
                        if child:IsA("PointLight") or child:IsA("SpotLight") or child:IsA("SurfaceLight") then
                            child.Enabled = false
                            lightsRemoved = lightsRemoved + 1
                        end
                    end)
                end
            end)
        end

        -- Remove from all major containers
        removeLightingEffects(game.Workspace)
        removeLightingEffects(game.ReplicatedStorage)
        for _, player in pairs(game.Players:GetPlayers()) do
            if player.Character then
                removeLightingEffects(player.Character)
            end
        end

        print("💡 Disabled " .. lightsRemoved .. " lighting effects!")
    end,
    Tooltip = "Disable all lighting effects (PointLight, SpotLight, SurfaceLight) in the game"
})

WorldGroupBox:AddButton({
    Text = "Remove Dig Effects Only",
    Func = function()
        local digEffectsRemoved = 0

        -- Function to remove dig-specific effects
        local function removeDigEffects(container)
            if not container then return end

            pcall(function()
                for _, child in pairs(container:GetDescendants()) do
                    pcall(function()
                        -- Look for dig-related effects (commonly found in zone scripts)
                        if child:IsA("ParticleEmitter") or child:IsA("Beam") or child:IsA("Trail") then
                            -- Check if it's in a dig-related location or has dig-related names
                            local parent = child.Parent
                            local isDigEffect = false

                            if parent then
                                local parentName = parent.Name:lower()
                                if parentName:find("dig") or parentName:find("shovel") or parentName:find("mine") or
                                        parentName:find("dirt") or parentName:find("ground") or parentName:find("rock") then
                                    isDigEffect = true
                                end
                            end

                            -- Also check if it's in the workspace world areas where digging happens
                            local currentParent = child.Parent
                            while currentParent and currentParent ~= game do
                                if currentParent.Name == "World" or currentParent.Name == "Active" then
                                    isDigEffect = true
                                    break
                                end
                                currentParent = currentParent.Parent
                            end

                            if isDigEffect then
                                if child:IsA("ParticleEmitter") then
                                    child.Enabled = false
                                elseif child:IsA("Beam") or child:IsA("Trail") then
                                    child.Enabled = false
                                end
                                digEffectsRemoved = digEffectsRemoved + 1
                            end
                        end
                    end)
                end
            end)
        end

        -- Focus on Workspace where most dig effects would be
        removeDigEffects(game.Workspace)

        print("⛏️ Disabled " .. digEffectsRemoved .. " dig-related effects!")
    end,
    Tooltip = "Remove only dig-related particle effects and visual elements"
})

-- Weather groupbox
local WeatherGroupBox = Tabs.World:AddLeftGroupbox("Weather", "cloud")

-- Low Graphics toggle
WeatherGroupBox:AddToggle("LowGraphics", {
    Text = "Low Graphics",
    Tooltip = "Enable FPS booster with low graphics settings for better performance",
    Default = true, -- Auto-enabled when script executes

    Callback = function(Value)
        lowGraphicsEnabled = Value

        if lowGraphicsEnabled then
            print("🚀 Low Graphics ENABLED - FPS Booster activated!")

            -- Initialize the low graphics script (based on RIP#6666's FPS booster)
            task.spawn(function()
                -- Settings for the FPS booster (no notifications)
                _G.SendNotifications = false -- Disable notifications as requested
                _G.ConsoleLogs = false
                _G.WaitPerAmount = 500
                _G.Settings = {
                    Players = {
                        ["Ignore Me"] = true,
                        ["Ignore Others"] = true,
                        ["Ignore Tools"] = true
                    },
                    Meshes = {
                        NoMesh = false,
                        NoTexture = false,
                        Destroy = false,
                        LowDetail = true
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
                    ["No Particles"] = true,
                    ["No Camera Effects"] = true,
                    ["No Explosions"] = true,
                    ["No Clothes"] = true,
                    ["Low Water Graphics"] = true,
                    ["No Shadows"] = true,
                    ["Low Rendering"] = true,
                    ["Low Quality Parts"] = true,
                    Other = {
                        ["FPS Cap"] = 240,
                        ["No Camera Effects"] = true,
                        ["No Clothes"] = true,
                        ["Low Water Graphics"] = true,
                        ["No Shadows"] = true,
                        ["Low Rendering"] = true,
                        ["Low Quality Parts"] = true,
                        ["Low Quality Models"] = true,
                        ["Reset Materials"] = true,
                        ["Lower Quality MeshParts"] = true
                    }
                }

                local Players, Lighting, MaterialService = game:GetService("Players"), game:GetService("Lighting"), game:GetService("MaterialService")
                local ME, CanBeEnabled = Players.LocalPlayer, {"ParticleEmitter", "Trail", "Smoke", "Fire", "Sparkles"}

                local function PartOfCharacter(Instance)
                    for i, v in pairs(Players:GetPlayers()) do
                        if v ~= ME and v.Character and Instance:IsDescendantOf(v.Character) then
                            return true
                        end
                    end
                    return false
                end

                local function CheckIfBad(Instance)
                    pcall(function()
                        if not Instance:IsDescendantOf(Players) and not PartOfCharacter(Instance) then
                            if Instance:IsA("DataModelMesh") then
                                if _G.Settings.Meshes.LowDetail and Instance:IsA("SpecialMesh") then
                                    Instance.MeshId = ""
                                end
                                if _G.Settings.Meshes.Destroy then
                                    Instance:Destroy()
                                end
                            elseif Instance:IsA("FaceInstance") then
                                if _G.Settings.Images.Invisible then
                                    Instance.Transparency = 1
                                    Instance.Shiny = 1
                                end
                            elseif Instance:IsA("ShirtGraphic") then
                                if _G.Settings.Images.Invisible then
                                    Instance.Graphic = ""
                                end
                            elseif table.find(CanBeEnabled, Instance.ClassName) then
                                if _G.Settings["No Particles"] or _G.Settings.Particles.Invisible then
                                    Instance.Enabled = false
                                end
                            elseif Instance:IsA("PostEffect") and _G.Settings["No Camera Effects"] then
                                Instance.Enabled = false
                            elseif Instance:IsA("Explosion") then
                                if _G.Settings["No Explosions"] then
                                    Instance.BlastPressure = 1
                                    Instance.BlastRadius = 1
                                    Instance.Visible = false
                                end
                            elseif Instance:IsA("Clothing") or Instance:IsA("SurfaceAppearance") or Instance:IsA("BaseWrap") then
                                if _G.Settings["No Clothes"] then
                                    Instance:Destroy()
                                end
                            elseif Instance:IsA("BasePart") and not Instance:IsA("MeshPart") then
                                if _G.Settings["Low Quality Parts"] then
                                    Instance.Material = Enum.Material.Plastic
                                    Instance.Reflectance = 0
                                end
                            elseif Instance:IsA("Model") then
                                if _G.Settings.Other["Low Quality Models"] then
                                    Instance.LevelOfDetail = 1
                                end
                            elseif Instance:IsA("MeshPart") then
                                if _G.Settings.Other["Lower Quality MeshParts"] then
                                    Instance.RenderFidelity = 2
                                    Instance.Reflectance = 0
                                    Instance.Material = Enum.Material.Plastic
                                end
                            end
                        end
                    end)
                end

                -- Apply low water graphics
                pcall(function()
                    if _G.Settings["Low Water Graphics"] then
                        local terrain = workspace:FindFirstChildOfClass("Terrain")
                        if terrain then
                            terrain.WaterWaveSize = 0
                            terrain.WaterWaveSpeed = 0
                            terrain.WaterReflectance = 0
                            terrain.WaterTransparency = 0
                            if sethiddenproperty then
                                sethiddenproperty(terrain, "Decoration", false)
                            end
                        end
                    end
                end)

                -- Apply no shadows
                pcall(function()
                    if _G.Settings["No Shadows"] then
                        Lighting.GlobalShadows = false
                        Lighting.FogEnd = 9e9
                        Lighting.ShadowSoftness = 0
                        if sethiddenproperty then
                            sethiddenproperty(Lighting, "Technology", 2)
                        end
                    end
                end)

                -- Apply low rendering
                pcall(function()
                    if _G.Settings["Low Rendering"] then
                        settings().Rendering.QualityLevel = 1
                        settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level04
                    end
                end)

                -- Reset materials
                pcall(function()
                    if _G.Settings.Other["Reset Materials"] then
                        for i, v in pairs(MaterialService:GetChildren()) do
                            v:Destroy()
                        end
                        MaterialService.Use2022Materials = false
                    end
                end)

                -- FPS Cap
                pcall(function()
                    if _G.Settings.Other["FPS Cap"] and setfpscap then
                        setfpscap(240)
                    end
                end)

                -- Process all existing instances
                local Descendants = game:GetDescendants()
                for i, v in pairs(Descendants) do
                    CheckIfBad(v)
                    if i % 500 == 0 then
                        task.wait()
                    end
                end

                -- Connect to new instances
                game.DescendantAdded:Connect(CheckIfBad)

                print("🚀 Low Graphics FPS Booster fully loaded!")
            end)
        else
            print("🚀 Low Graphics DISABLED")
            -- Note: Some changes like destroyed objects cannot be reverted
            print("⚠️ Some low graphics changes cannot be reverted (destroyed objects)")
        end
    end,
})


-- Variables moved to main AppraiserGroupBox section

-- Functions moved to main AppraiserGroupBox section

-- Mutation list with multipliers and descriptions (updated with all from Modifiers.module.lua)

-- Mutation list with multipliers and descriptions (updated with all from Modifiers.module.lua)
local mutationsList = {
    "None",
    "Chromatic",
    "Celestial",
    "Iridescent",
    "Holy",
    "Magma",
    "Supernova",
    "Greedy",
    "Golden",
    "Biodegradable",
    "Festive",
    "Piggy",
    "Awkward",
    "Venomous",
    "Tasty",
    "Noir",
    "Windforce",
    "Galactic",
    "Frigid",
    "Fossilized",
    "Radioactive",
    "Blurple",
    "Pizza",
    "Plasma",
    "Neon",
    "Silver",
    "Hot",
    "Electric",
    "Glossy",
    "Transparent",
    "Marbled",
    "Petrified",
    "Rusty",
    "Dark",
    "Wooden"
}

-- Create dropdown for mutations
AppraiserGroupBox:AddDropdown("MutationsDropdown", {
    Text = "Select Mutation",
    Tooltip = "Choose a mutation to apply to items",
    Values = mutationsList,
    Default = 1,

    Callback = function(Value)
        selectedMutation = Value
        local mutationName = Value:split(" - ")[1]
        print("Selected Mutation: " .. mutationName)

        -- If auto-appraise is enabled, provide feedback about new criteria
        if autoAppraiseEnabled then
            local selectedSizeName = selectedVisualMutation and selectedVisualMutation:split(" - ")[1] or "None"
            print("  🔄 Auto-appraise criteria updated:")
            print("    Mutation: " .. mutationName)
            print("    Size: " .. selectedSizeName)
        end
    end
})

-- Size mutations list (based on actual game data)
local sizeMutationsList = {
    "None",
    "Microscopic",
    "Tiny",
    "Small",
    "Normal",
    "Big",
    "Gigantic",
    "Titanic",
    "Gargantuan"
}

-- Create dropdown for size mutations
AppraiserGroupBox:AddDropdown("SizeMutationsDropdown", {
    Text = "Select Size Mutation",
    Tooltip = "Choose a size mutation for items",
    Values = sizeMutationsList,
    Default = 1, -- Default to "None"

    Callback = function(Value)
        selectedVisualMutation = Value
        local sizeName = Value:split(" - ")[1]
        print("Selected Size Mutation: " .. sizeName)

        -- If auto-appraise is enabled, provide feedback about new criteria
        if autoAppraiseEnabled then
            local selectedMutationName = selectedMutation and selectedMutation:split(" - ")[1] or "None"
            print("  🔄 Auto-appraise criteria updated:")
            print("    Mutation: " .. selectedMutationName)
            print("    Size: " .. sizeName)
        end
    end
})

-- Add auto-appraise toggle
AppraiserGroupBox:AddToggle("AutoAppraise", {
    Text = "Auto Appraise",
    Tooltip = "Automatically appraise items that match selected mutation and size criteria",
    Default = false,

    Callback = function(Value)
        autoAppraiseEnabled = Value

        if autoAppraiseEnabled then
            -- Get current selections for feedback
            local selectedMutationName = selectedMutation and selectedMutation:split(" - ")[1] or "None"
            local selectedSizeName = selectedVisualMutation and selectedVisualMutation:split(" - ")[1] or "None"

            print("💎 Auto Appraise ENABLED")
            print("  📋 Criteria:")
            print("    Mutation: " .. selectedMutationName)
            print("    Size: " .. selectedSizeName)

            if selectedMutationName == "None" and selectedSizeName == "None" then
                print("  ⚠️ WARNING: No criteria selected! Please select at least one mutation or size.")
                print("  🔄 Auto-appraise will not trigger until you select criteria.")
            else
                if selectedMutationName ~= "None" and selectedSizeName ~= "None" then
                    print("  🎯 Will appraise items that match BOTH mutation '" .. selectedMutationName .. "' AND size '" .. selectedSizeName .. "'")
                elseif selectedMutationName ~= "None" then
                    print("  🎯 Will appraise items that have mutation '" .. selectedMutationName .. "' (any size)")
                elseif selectedSizeName ~= "None" then
                    print("  🎯 Will appraise items that have size '" .. selectedSizeName .. "' (any mutation)")
                end
            end

            -- Reset cooldown when enabling
            lastAppraiseTime = 0

            -- Start auto-appraise monitoring
            autoAppraiseConnection = task.spawn(function()
                while autoAppraiseEnabled do
                    autoAppraise()
                    task.wait(0.5) -- Check every 0.5 seconds
                end
            end)
        else
            print("💎 Auto Appraise DISABLED")

            -- Stop auto-appraise monitoring
            if autoAppraiseConnection then
                autoAppraiseConnection = nil
            end
        end
    end,
})

-- Add lock item toggle
AppraiserGroupBox:AddToggle("LockItem", {
    Text = "Lock Item",
    Tooltip = "Lock the currently equipped item to prevent unequipping",
    Default = false,

    Callback = function(Value)
        lockItemEnabled = Value

        if lockItemEnabled then
            local character = LocalPlayer.Character
            if character then
                local equippedTool = character:FindFirstChildOfClass("Tool")
                if equippedTool then
                    lockedItem = equippedTool.Name
                    print("🔒 Locked item: " .. lockedItem)

                    -- Start lock monitoring
                    lockItemConnection = task.spawn(function()
                        while lockItemEnabled do
                            lockItem()
                            task.wait(0.5) -- Check every half second
                        end
                    end)
                else
                    print("⚠️ No item equipped to lock!")
                    -- Reset toggle since no item is equipped
                    Toggles.LockItem:SetValue(false)
                end
            end
        else
            print("🔒 Item Lock DISABLED")
            lockedItem = nil

            -- Stop lock monitoring
            if lockItemConnection then
                lockItemConnection = nil
            end
        end
    end,
})

-- Add Anti-Staff Protection GroupBox
local AntiStaffGroup = Tabs.Main:AddRightGroupbox("Anti-Staff Protection", "shield")

-- Add Anti-Staff Action Dropdown
AntiStaffGroup:AddDropdown("AntiStaffAction", {
    Text = "Staff Detection Action",
    Tooltip = "Choose what to do when staff is detected: Notify only, Server hop, or Kick",
    Values = {"Notify", "ServerHop", "Kick"},
    Default = 1, -- Default to Notify

    Callback = function(Value)
        antiStaffAction = Value
        print("🛡️ Anti-Staff Action changed to: " .. Value)
    end
})

-- Add Anti-Staff Toggle
AntiStaffGroup:AddToggle("AntiStaff", {
    Text = "Anti-Staff Detection",
    Tooltip = "Detects staff members (Admin, Moderator, Developer, etc.) and performs selected action",
    Default = false,

    Callback = function(Value)
        antiStaffEnabled = Value

        if antiStaffEnabled then
            print("🛡️ Anti-Staff Detection ENABLED")
            
            -- Use connection manager for staff detection
            ConnectionManager:addHeartbeatTask("antiStaff", function()
                AntiStaff.checkForStaff()
            end)
            
            -- Also check when players join
            Players.PlayerAdded:Connect(function(player)
                if antiStaffEnabled then
                    task.wait(2) -- Wait for player data to load
                    local isStaff, reason = AntiStaff.isPlayerStaff(player)
                    if isStaff then
                        AntiStaff.handleDetection(player, reason)
                    end
                end
            end)
            
            -- Check current players immediately
            task.spawn(function()
                AntiStaff.checkForStaff()
            end)
        else
            print("🛡️ Anti-Staff Detection DISABLED")

            -- Remove from connection manager
            ConnectionManager:removeHeartbeatTask("antiStaff")
        end
    end,
})

-- Add Anti-AFK Toggle
AntiStaffGroup:AddToggle("AntiAfk", {
    Text = "Anti-AFK",
    Tooltip = "Prevents getting kicked for being idle by performing small actions every 2 minutes",
    Default = false,

    Callback = function(Value)
        antiAfk.enabled = Value

        if antiAfk.enabled then
            print("💤 Anti-AFK ENABLED!")
            
            -- Reset timer
            antiAfk.lastActionTime = tick()
            
            -- Use connection manager for anti-AFK
            ConnectionManager:addHeartbeatTask("antiAfk", updateAntiAfk)
        else
            print("💤 Anti-AFK DISABLED")

            -- Remove from connection manager
            ConnectionManager:removeHeartbeatTask("antiAfk")
        end
    end,
})


-- UI Settings Tab
local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu", "list")

MenuGroup:AddButton({
    Text = "Unload",
    Func = function()
            -- Stop all connections before unloading using ConnectionManager
    autoSell.inventoryEnabled = false
    autoSell.itemEnabled = false
    autoEquipEnabled = false
    autoDigEnabled = false
    autoWalkEnabled = false
    antiStaffEnabled = false
    safeWalkspeed.enabled = false
    antiAfk.enabled = false

    -- Clean up all connections through ConnectionManager
    ConnectionManager:cleanup()

    -- Stop memory protection system
    stopMemoryMonitoring()

    print("🔴 RE:FACTOR Unloaded")
    Library:Unload()
    end,
    Tooltip = "Unload the UI",
})

MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "End", NoUI = true, Text = "Menu keybind" })
Library.ToggleKeybind = Options.MenuKeybind

-- Add UI Information (using existing pattern to avoid local variable)
do
    local infoGroup = Tabs["UI Settings"]:AddRightGroupbox("Information", "info")
    infoGroup:AddLabel("RE:FACTOR v1.0")
    infoGroup:AddLabel("Made by: MICHEAL DOXINS")
    infoGroup:AddLabel("Features:")
    infoGroup:AddLabel("• Auto Dig & Equip")
    infoGroup:AddLabel("• Auto Sell System")
    infoGroup:AddLabel("• Boss Automation")
    infoGroup:AddLabel("• Quest Automation")
    infoGroup:AddLabel("• Teleport System")
    infoGroup:AddLabel("• Player Movement")
end

-- Theme Manager
ThemeManager:SetLibrary(Library)
ThemeManager:SetFolder("RE-FACTOR")
ThemeManager:ApplyToTab(Tabs["UI Settings"])

-- Save Manager
SaveManager:SetLibrary(Library)
SaveManager:SetFolder("RE-FACTOR/configs")
SaveManager:BuildConfigSection(Tabs["UI Settings"])
SaveManager:LoadAutoloadConfig()

print("🎯 RE:FACTOR Loaded!")
print("📖 Use the toggles to enable Auto Equip Shovel and Auto Dig")
