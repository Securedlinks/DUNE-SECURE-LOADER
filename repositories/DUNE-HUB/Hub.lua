-- DUNE Hub
-- Made by DUNE Team
-- Version 3.0 - Advanced Key System with Website Integration
-- Auto-commit test: Updated on 2025-07-22T12:00:00.000Z

-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Function to create notification GUI
local function createNotification(title, message, isError)
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "DUNENotification"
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
    nights99 = 79546208627805, -- 99 Nights main
    nightsTeleport = 7326934954, -- 99 Nights teleport
    rivals = 17625359962 -- Rivals game
}

-- Function to validate key with server
local function validateKeyWithServer(inputKey)
    local success, result = pcall(function()
        local response = game:HttpGet("https://dune-secure-loader.onrender.com/validate-key?key=" .. inputKey .. "&gameId=" .. tostring(gameId))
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

    -- Get game name using MarketplaceService
    local gameName = ""
    local success, info = pcall(function()
        return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
    end)
    if success and info and info.Name then
        gameName = string.upper(info.Name)
    end

    if gameId == gameIds.dig then
        scriptUrl = "https://dune-secure-loader.onrender.com/raw/DigScript/DigLoader.lua?key=" .. serverKey
        scriptName = "Dig Script"
    elseif gameId == gameIds.growAGarden then
        scriptUrl = "https://dune-secure-loader.onrender.com/raw/GrowAGarden/GrowLoader.lua?key=" .. serverKey
        scriptName = "Grow A Garden"
    elseif gameId == gameIds.nights99 or gameId == gameIds.nightsTeleport or gameName == "SURVIVE 99 NIGHTS" then
        scriptUrl = "https://dune-secure-loader.onrender.com/raw/99Nights/99Loader.lua?key=" .. serverKey
        scriptName = "99 Nights (Game Update)"
    elseif gameId == 117398147513099 or gameId == 17625359962 or gameId == gameIds.rivals then
        scriptUrl = "https://dune-secure-loader.onrender.com/raw/Rivals/RivalLoader.lua"
        scriptName = "Rivals"
    else
        -- Universal Aimbot for unsupported games
        scriptUrl = "https://dune-secure-loader.onrender.com/raw/UniAimbot/UniLoader.lua?key=" .. serverKey
        scriptName = "Universal Aimbot"
    end
    
    print("DUNE Hub: Loading " .. scriptName .. " for game ID: " .. tostring(gameId))
    print("DUNE Hub: Script URL: " .. scriptUrl)
    
    spawn(function()
        local success, errorMsg = pcall(function()
            local scriptContent = game:HttpGet(scriptUrl)
            print("DUNE Hub: Downloaded script content (" .. #scriptContent .. " characters)")
            loadstring(scriptContent)()
        end)
        
        if success then
            print("DUNE Hub: " .. scriptName .. " loaded successfully!")
        else
            warn("DUNE Hub: Failed to load " .. scriptName .. " - " .. tostring(errorMsg))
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
        error("DUNE Hub: No key provided! Please use the format:\n" ..
              'script_key="YOUR_KEY_HERE";\n' ..
              '(loadstring or load)(game:HttpGet("https://dune-secure-loader.onrender.com/raw/dune.hub/Hub.lua?key=U2VjdXJlQXV0aEtleQ"))()')
        return
    end
    
    -- Check if key is empty or placeholder
    if userKey == "" or userKey == "PASTEKEYHERE" then
        createNotification("⚠️ Invalid Key Format", "Please replace PASTEKEYHERE with your actual key.\nGet a key from: https://dune-secure-loader.onrender.com/getkey", true)
        error("DUNE Hub: Invalid key! Please replace PASTEKEYHERE with your actual key.\n" ..
              "Get a valid key from: https://dune-secure-loader.onrender.com/getkey")
        return
    end
    
    print("DUNE Hub: Validating key...")
    
    -- Validate key with server
    if validateKeyWithServer(userKey) then
        print("DUNE Hub: Key validated successfully!")
        
        -- Check if game is supported before showing success notification
        if gameId == gameIds.dig then
            createNotification("✅ Key Valid", "Loading Dig Script...", false)
        elseif gameId == gameIds.growAGarden then
            createNotification("✅ Key Valid", "Loading Grow A Garden...", false)
        elseif gameId == gameIds.nights99 or gameId == gameIds.nightsTeleport then
            createNotification("✅ Key Valid", "Loading 99 Nights...", false)
        else
            -- Universal Aimbot for other games
            createNotification("✅ Key Valid", "Loading Universal Aimbot...", false)
        end
        
        executeScript(userKey)
    else
        print("DUNE Hub: Invalid key!")
        createNotification("❌ Invalid Key", "Please check your key and try again.\nGet a valid key from: https://dune-secure-loader.onrender.com/getkey", true)
        error("DUNE Hub: Invalid key! Please check your key and try again.\n" ..
              "Get a valid key from: https://dune-secure-loader.onrender.com/getkey")
    end
end

-- Execute main function
main()
