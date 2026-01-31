-- Pulse Hub
-- Made by Pulse Team
-- Version 4.0 - The Forge & Bronx Games
-- Updated: 2025-08-02 - Focused on The Forge and Bronx Games

-- Configuration
local KEYLESS_MODE = true -- Set to true to run without key validation

-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Function to create notification GUI
local function createNotification(title, message, isError)
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "PulseNotification"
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

-- Executor Detection
local executorName = "Unknown"
if identifyexecutor then
    local name, version = identifyexecutor()
    executorName = name or "Unknown"
end

-- Check for unsupported executors
if executorName == "Xeno" then
    createNotification("❌ Unsupported Executor", "Xeno executor is not supported by Pulse Hub.\nPlease use a different executor.", true)
    error("Pulse Hub: Xeno executor is not supported.")
end

-- Game Detection
local gameId = game.PlaceId
local gameGameId = game.GameId
local gameIds = {
    theforge = {76558904092080, 129009554587176}, -- The Forge game IDs (PlaceIds)
    bronx = {16472538603}, -- Bronx game ID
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
    local scriptType = ""
    local scriptName = ""
    local serverKey = "U2VjdXJlQXV0aEtleQ" -- Use server access key for script loading
    local baseUrl = "https://dune-secure-loader.onrender.com"

    -- Get game name for additional detection methods
    local gameName = ""
    local success, info = pcall(function()
        return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
    end)
    if success and info and info.Name then
        gameName = string.upper(info.Name)
    end

    -- The Forge detection
    local isTheForge = false
    for _, placeId in ipairs(gameIds.theforge) do
        if gameId == placeId then
            isTheForge = true
            break
        end
    end
    
    -- Bronx detection
    local isBronx = false
    for _, placeId in ipairs(gameIds.bronx) do
        if gameId == placeId then
            isBronx = true
            break
        end
    end
    
    if isTheForge or gameName:find("FORGE") or gameName:find("THE FORGE") then
        scriptType = "forge-loader"
        scriptName = "Pulse The Forge Hub"
        print("Pulse Hub: Detected The Forge game. Loading The Forge loader...")
    elseif isBronx or gameName:find("BRONX") then
        scriptType = "bronx-loader"
        scriptName = "Pulse Bronx Hub"
        print("Pulse Hub: Detected Bronx game. Loading Bronx loader...")
    else
        createNotification("❌ Unsupported Game", "This hub only supports The Forge and Bronx games.\nGame: " .. (gameName ~= "" and gameName or "Unknown"), true)
        error("Pulse Hub: This game is not supported. Only The Forge and Bronx games are supported.")
        return
    end

    spawn(function()
        local success, errorMsg = pcall(function()
            -- Request a secure one-time token from the server
            print("Pulse Hub: Requesting secure token...")
            local tokenUrl = baseUrl .. "/request-script-token?key=" .. serverKey .. "&gameId=" .. tostring(gameId) .. "&scriptType=" .. scriptType
            local token = game:HttpGet(tokenUrl)
            
            -- Check if token request was successful
            if token == "MAINTENANCE" then
                createNotification("⚠️ Maintenance Mode", "System is under maintenance. Please try again later.", true)
                error("Pulse Hub: System under maintenance")
                return
            elseif token == "INVALID_KEY" or token == "RATE_LIMIT" or token == "SCRIPT_NOT_FOUND" then
                createNotification("❌ Access Error", "Failed to access script. Please try again.", true)
                error("Pulse Hub: Failed to get script token")
                return
            end
            
            print("Pulse Hub: Token received, loading script...")
            
            -- Use the one-time token to fetch the actual script
            local scriptUrl = baseUrl .. "/secure-script/" .. token
            local scriptContent = game:HttpGet(scriptUrl)
            
            -- Execute the script
            loadstring(scriptContent)()
        end)
        if success then
            -- Script loaded successfully
        else
            warn("Pulse Hub: Failed to load script.")
            createNotification("❌ Load Error", "Failed to load script. Please try again.", true)
        end
    end)
end

-- Main execution
local function main()
    -- Check if keyless mode is enabled
    if KEYLESS_MODE then
        print("Pulse Hub: Running in keyless mode...")
        
        -- Show notification for keyless execution
        local gameName = ""
        local success, info = pcall(function()
            return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
        end)
        if success and info and info.Name then
            gameName = string.upper(info.Name)
        end

        local isTheForge = false
        for _, placeId in ipairs(gameIds.theforge) do
            if gameId == placeId then
                isTheForge = true
                break
            end
        end
        
        local isBronx = false
        for _, placeId in ipairs(gameIds.bronx) do
            if gameId == placeId then
                isBronx = true
                break
            end
        end
        
        if isTheForge or gameName:find("FORGE") or gameName:find("THE FORGE") then
            createNotification("🔓 Keyless Mode", "Loading Pulse The Forge Hub...", false)
        elseif isBronx or gameName:find("BRONX") then
            createNotification("🔓 Keyless Mode", "Loading Pulse Bronx Hub...", false)
        else
            createNotification("🔓 Keyless Mode", "Checking game support...", false)
        end

        executeScript("keyless")
        return
    end
    
    -- Get the key from global variables (script_key should be set by user before loading this script)
    local userKey = script_key or _G.script_key
    
    -- Check if script_key variable exists
    if not userKey then
        createNotification("⚠️ No Key Provided", "Please use the format:\nscript_key=\"YOUR_KEY_HERE\";\n(loadstring...)()", true)
        error("Pulse Hub: No key provided! Please use the format:\n" ..
              'script_key="YOUR_KEY_HERE";\n' ..
              '(loadstring or load)(game:HttpGet("https://ry-zen.studio/raw/PulseHub/Hub.lua?key=U2VjdXJlQXV0aEtleQ"))()')
        return
    end
    
    -- Check if key is empty or placeholder
    if userKey == "" or userKey == "PASTEKEYHERE" then
        createNotification("⚠️ Invalid Key Format", "Please replace PASTEKEYHERE with your actual key.\nGet a key from: https://ry-zen.studio/", true)
        error("Pulse Hub: Invalid key! Please replace PASTEKEYHERE with your actual key.\n" ..
              "Get a valid key from: https://ry-zen.studio/getkey")
        return
    end
    
    print("Pulse Hub: Validating key...")
    
    -- Validate key with server
    if validateKeyWithServer(userKey) then
        print("Pulse Hub: Key validated successfully!")

        -- Show correct notification for the detected game
        local gameName = ""
        local success, info = pcall(function()
            return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
        end)
        if success and info and info.Name then
            gameName = string.upper(info.Name)
        end

        local isTheForge = false
        for _, placeId in ipairs(gameIds.theforge) do
            if gameId == placeId then
                isTheForge = true
                break
            end
        end
        
        local isBronx = false
        for _, placeId in ipairs(gameIds.bronx) do
            if gameId == placeId then
                isBronx = true
                break
            end
        end
        
        if isTheForge or gameName:find("FORGE") or gameName:find("THE FORGE") then
            createNotification("✅ Key Valid", "Loading Pulse The Forge Hub...", false)
        elseif isBronx or gameName:find("BRONX") then
            createNotification("✅ Key Valid", "Loading Pulse Bronx Hub...", false)
        else
            createNotification("✅ Key Valid", "Checking game support...", false)
        end

        executeScript(userKey)
    else
        print("Pulse Hub: Invalid key!")
        createNotification("❌ Invalid Key", "Please check your key and try again.\nGet a valid key from: https://ry-zen.studio", true)
        error("Pulse Hub: Invalid key! Please check your key and try again.\n" ..
              "Get a valid key from: https://ry-zen.studio/getkey")
    end
end

-- Execute main function
main()