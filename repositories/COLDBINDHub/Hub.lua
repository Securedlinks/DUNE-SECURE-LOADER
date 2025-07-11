-- RE:FACTOR Hub
-- Made by RE:FACTOR Team
-- Version 2.0 - Key System (Loadstring Format)
-- Auto-commit test: Updated on 2025-07-04T12:00:00.000Z

-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Function to create notification GUI
local function createNotification(title, message, isError)
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "REFACTORNotification"
    screenGui.Parent = playerGui
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    
    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "NotificationFrame"
    mainFrame.Parent = screenGui
    mainFrame.BackgroundColor3 = isError and Color3.fromRGB(60, 20, 20) or Color3.fromRGB(20, 60, 20)
    mainFrame.BackgroundTransparency = 0.1
    mainFrame.BorderSizePixel = 0
    mainFrame.Position = UDim2.new(0.5, -200, 0, -100)
    mainFrame.Size = UDim2.new(0, 400, 0, 80)
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = mainFrame
    
    local stroke = Instance.new("UIStroke")
    stroke.Color = isError and Color3.fromRGB(255, 100, 100) or Color3.fromRGB(100, 255, 100)
    stroke.Thickness = 2
    stroke.Transparency = 0.3
    stroke.Parent = mainFrame
    
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Name = "TitleLabel"
    titleLabel.Parent = mainFrame
    titleLabel.BackgroundTransparency = 1
    titleLabel.Position = UDim2.new(0, 15, 0, 5)
    titleLabel.Size = UDim2.new(1, -30, 0, 25)
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.Text = title
    titleLabel.TextColor3 = isError and Color3.fromRGB(255, 150, 150) or Color3.fromRGB(150, 255, 150)
    titleLabel.TextSize = 14
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    
    local messageLabel = Instance.new("TextLabel")
    messageLabel.Name = "MessageLabel"
    messageLabel.Parent = mainFrame
    messageLabel.BackgroundTransparency = 1
    messageLabel.Position = UDim2.new(0, 15, 0, 30)
    messageLabel.Size = UDim2.new(1, -30, 0, 45)
    messageLabel.Font = Enum.Font.Gotham
    messageLabel.Text = message
    messageLabel.TextColor3 = isError and Color3.fromRGB(255, 200, 200) or Color3.fromRGB(200, 255, 200)
    messageLabel.TextSize = 12
    messageLabel.TextXAlignment = Enum.TextXAlignment.Left
    messageLabel.TextWrapped = true
    
    -- Entrance animation
    local entranceTween = TweenService:Create(mainFrame, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(0.5, -200, 0, 20)
    })
    entranceTween:Play()
    
    -- Auto close after 5 seconds
    spawn(function()
        wait(5)
        local exitTween = TweenService:Create(mainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = UDim2.new(0.5, -200, 0, -100),
            BackgroundTransparency = 1
        })
        local strokeTween = TweenService:Create(stroke, TweenInfo.new(0.3), {Transparency = 1})
        local titleTween = TweenService:Create(titleLabel, TweenInfo.new(0.3), {TextTransparency = 1})
        local messageTween = TweenService:Create(messageLabel, TweenInfo.new(0.3), {TextTransparency = 1})
        
        exitTween:Play()
        strokeTween:Play()
        titleTween:Play()
        messageTween:Play()
        
        exitTween.Completed:Connect(function()
            screenGui:Destroy()
        end)
    end)
end

-- Game Detection
local gameId = game.PlaceId
local gameIds = {
    dig = 126244816328678,
    growAGarden = 126884695634066,
    nights99 = 79546208627805, -- 99 Nights main (old)
    nights99_new = 126509999114328, -- 99 Nights main (new)
    nightsTeleport = 7326934954 -- 99 Nights teleport
}

-- Debug: Print current game ID
print("RE:FACTOR Hub: Current game ID: " .. tostring(gameId))
print("RE:FACTOR Hub: Game name: " .. game.Name)

-- Check if current game ID matches any supported games
local isSupported = false
for gameName, supportedId in pairs(gameIds) do
    if gameId == supportedId then
        print("RE:FACTOR Hub: Game detected as: " .. gameName)
        isSupported = true
        break
    end
end

if not isSupported then
    print("RE:FACTOR Hub: WARNING - Game ID " .. tostring(gameId) .. " is not in the supported list!")
    print("RE:FACTOR Hub: Supported game IDs:")
    for gameName, supportedId in pairs(gameIds) do
        print("  " .. gameName .. ": " .. tostring(supportedId))
    end
end

-- Function to validate key with server
local function validateKeyWithServer(inputKey)
    local success, result = pcall(function()
        local response = game:HttpGet("https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/validate-key?key=" .. inputKey .. "&gameId=" .. tostring(gameId))
        return response
    end)
    
    if success and result == "VALID" then
        return true
    else
        return false
    end
end

-- Function to execute script after successful key validation
local function executeScript(validatedKey)
    local scriptUrl = ""
    local scriptName = ""
    local serverKey = "U2VjdXJlQXV0aEtleQ" -- Use server access key for script loading
    
    if gameId == gameIds.dig then
        scriptUrl = "https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/DigScript/DigLoader.lua?key=" .. serverKey
        scriptName = "Dig Script"
    elseif gameId == gameIds.growAGarden then
        scriptUrl = "https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/GrowAGarden/GrowLoader.lua?key=" .. serverKey
        scriptName = "Grow A Garden"
    elseif gameId == gameIds.nights99 or gameId == gameIds.nights99_new or gameId == gameIds.nightsTeleport then
        scriptUrl = "https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/99Nights/NightsLoader.lua?key=" .. serverKey
        scriptName = "99 Nights"
    else
        -- Game not supported - notify user about removed aimbot
        createNotification("⚠️ Game Not Supported", "Removed Aimbot - too many issues which I'm not gonna fix.\nOnly DIG, Grow A Garden, and 99 Nights are currently supported.", true)
        error("RE:FACTOR Hub: Game not supported (ID: " .. tostring(gameId) .. ")\n" ..
              "Removed Aimbot - too many issues which I'm not gonna fix.\n" ..
              "Currently supported games: DIG, Grow A Garden, and 99 Nights")
        return
    end
    
    print("RE:FACTOR Hub: Loading " .. scriptName .. " for game ID: " .. tostring(gameId))
    print("RE:FACTOR Hub: Script URL: " .. scriptUrl)
    
    spawn(function()
        local success, errorMsg = pcall(function()
            local scriptContent = game:HttpGet(scriptUrl)
            print("RE:FACTOR Hub: Downloaded script content (" .. #scriptContent .. " characters)")
            loadstring(scriptContent)()
        end)
        
        if success then
            print("RE:FACTOR Hub: " .. scriptName .. " loaded successfully!")
        else
            warn("RE:FACTOR Hub: Failed to load " .. scriptName .. " - " .. tostring(errorMsg))
        end
    end)
end

-- Main execution
local function main()
    -- Get the key from global variables (script_key should be set by user before loading this script)
    local userKey = script_key or _G.script_key
    
    -- Check if script_key variable exists
    if not userKey then
        createNotification("⚠️ No Key Provided", "Please use the format:\nscript_key=\"YOUR_KEY_HERE\";\n(loadstring...)()", true)
        error("RE:FACTOR Hub: No key provided! Please use the format:\n" ..
              'script_key="YOUR_KEY_HERE";\n' ..
              '(loadstring or load)(game:HttpGet("https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/COLDBINDHub/HubObfucated.lua?key=U2VjdXJlQXV0aEtleQ"))()')
        return
    end
    
    -- Check if key is empty or placeholder
    if userKey == "" or userKey == "PASTEKEYHERE" then
        createNotification("⚠️ Invalid Key Format", "Please replace PASTEKEYHERE with your actual key.\nGet a key from Discord: discord.gg/SSJG3nmv6f", true)
        error("RE:FACTOR Hub: Invalid key! Please replace PASTEKEYHERE with your actual key.\n" ..
              "Get a valid key from: https://discord.gg/SSJG3nmv6f")
        return
    end
    
    print("RE:FACTOR Hub: Validating key...")
    
    -- Validate key with server
    if validateKeyWithServer(userKey) then
        print("RE:FACTOR Hub: Key validated successfully!")
        
        -- Check if game is supported before showing success notification
        if gameId == gameIds.dig then
            createNotification("✅ Key Valid", "Loading Dig Script...", false)
        elseif gameId == gameIds.growAGarden then
            createNotification("✅ Key Valid", "Loading Grow A Garden...", false)
        elseif gameId == gameIds.nights99 or gameId == gameIds.nights99_new or gameId == gameIds.nightsTeleport then
            createNotification("✅ Key Valid", "Loading 99 Nights...", false)
        else
            -- This will be handled in executeScript function
            createNotification("✅ Key Valid", "Checking game compatibility...", false)
        end
        
        executeScript(userKey)
    else
        print("RE:FACTOR Hub: Invalid key!")
        createNotification("❌ Invalid Key", "Please check your key and try again.\nGet a valid key from Discord: discord.gg/SSJG3nmv6f", true)
        error("RE:FACTOR Hub: Invalid key! Please check your key and try again.\n" ..
              "Get a valid key from: https://discord.gg/SSJG3nmv6f")
    end
end

-- Execute main function
main()
