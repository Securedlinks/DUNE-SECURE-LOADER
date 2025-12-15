-- Vex Hub
-- Made by Vex Team
-- Version 4.0 - The Forge Game Only
-- Updated: 2025-08-02 - Focused on The Forge Game

-- Configuration
local KEYLESS_MODE = true -- Set to true to run without key validation

-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ANSI Color codes for console
local GREEN = "\27[32m"
local RESET = "\27[0m"
local BOLD = "\27[1m"

-- Function to create loading animation
local function createLoadingAnimation(message, duration)
    local startTime = tick()
    local steps = 20 -- Reduced steps for better performance
    local stepDuration = duration / steps
    
    print(GREEN .. BOLD .. "╔══════════════════════════════════════════════════════════╗" .. RESET)
    print(GREEN .. BOLD .. "║                    VEX HUB LOADER                       ║" .. RESET)
    print(GREEN .. BOLD .. "╠══════════════════════════════════════════════════════════╣" .. RESET)
    
    for i = 0, steps do
        local progress = math.floor((i / steps) * 100)
        local bar = string.rep("█", math.floor(progress / 5)) .. string.rep("░", 20 - math.floor(progress / 5))
        local status = message .. "..."
        
        print(GREEN .. "║ " .. status .. string.rep(" ", 30 - #status) .. "║ " .. string.format("%3d", progress) .. "% [" .. bar .. "] ║" .. RESET)
        
        if i < steps then
            wait(stepDuration)
        end
    end
    
    local endTime = tick()
    local totalTime = endTime - startTime
    local speed = string.format("%.2f", totalTime)
    
    print(GREEN .. BOLD .. "║ ✅ Authentication Complete - Time: " .. speed .. "s                    ║" .. RESET)
    print(GREEN .. BOLD .. "╚══════════════════════════════════════════════════════════╝" .. RESET)
    print()
end

-- Function to create notification GUI
local function createNotification(title, message, isError)
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "VexNotification"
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
local gameGameId = game.GameId
local gameIds = {
    theforge = {76558904092080, 129009554587176}, -- The Forge game IDs (PlaceIds)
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
    if isTheForge or gameName:find("FORGE") or gameName:find("THE FORGE") then
        scriptUrl = "https://dune-secure-loader.onrender.com/raw/THE-FORGE/ForgeLoader.lua?key=" .. serverKey
        scriptName = "Vex The Forge Hub"
        print("Vex Hub: Detected The Forge game. Loading The Forge loader...")
    else
        createNotification("❌ Unsupported Game", "This hub only supports The Forge games.\nGame: " .. (gameName ~= "" and gameName or "Unknown"), true)
        error("Vex Hub: This game is not supported. Only The Forge games are supported.")
        return
    end

    -- Show script loading animation
    createLoadingAnimation("Loading The Forge Script", 1.5)

    spawn(function()
        local success, errorMsg = pcall(function()
            local scriptContent = game:HttpGet(scriptUrl)
            loadstring(scriptContent)()
        end)
        if success then
            -- Script loaded successfully
        else
            warn("Vex Hub: Failed to load script.")
        end
    end)
end

-- Executor detection function
local function detectExecutor()
    -- Check for identifyexecutor function
    local success, name, version = pcall(function()
        if identifyexecutor then
            return identifyexecutor()
        end
        return nil, nil
    end)
    
    if success and name then
        return name, version
    end
    
    -- Fallback detection methods
    local fallbackSuccess, fallbackName = pcall(function()
        if getgenv and pcall(function() return getgenv().Xeno end) then
            return "Xeno"
        end
        
        if syn then
            return "Synapse"
        end
        
        if KRNL_LOADED then
            return "Krnl"
        end
        
        if fluxus then
            return "Fluxus"
        end
        
        -- Check for common executor globals
        local executorGlobals = {
            ["Arceus"] = "Arceus X",
            ["Oxygen"] = "Oxygen U",
            ["ScriptWare"] = "Script-Ware",
            ["Vega"] = "Vega X",
            ["Evon"] = "Evon",
            ["Codex"] = "Codex",
            ["Delta"] = "Delta"
        }
        
        for globalName, executorName in pairs(executorGlobals) do
            if _G[globalName] or (getgenv and pcall(function() return getgenv()[globalName] end)) then
                return executorName
            end
        end
        
        return "Unknown"
    end)
    
    return fallbackName or "Unknown", "Unknown"
end

-- Main execution
local function main()
    -- Check for unsupported executors
    local executorName, executorVersion = detectExecutor()
    
    if executorName == "Xeno" then
        createNotification("❌ Unsupported Executor", "Xeno executor is not supported by Vex Hub.\nPlease use a supported executor.", true)
        error("Vex Hub: Xeno executor is not supported. Please use a different executor.")
        return
    end
    
    -- Show loading animation
    createLoadingAnimation("Authenticating & Securing API", 2.5)
    
    -- Check if keyless mode is enabled
    if KEYLESS_MODE then
        -- Running in keyless mode
        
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
        if isTheForge or gameName:find("FORGE") or gameName:find("THE FORGE") then
            createNotification("🔓 Keyless Mode", "Loading Vex The Forge Hub...", false)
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
        error("Vex Hub: No key provided! Please use the format:\n" ..
              'script_key="YOUR_KEY_HERE";\n' ..
              '(loadstring or load)(game:HttpGet("https://ry-zen.studio/raw/VexHub/Hub.lua?key=U2VjdXJlQXV0aEtleQ"))()')
        return
    end
    
    -- Check if key is empty or placeholder
    if userKey == "" or userKey == "PASTEKEYHERE" then
        createNotification("⚠️ Invalid Key Format", "Please replace PASTEKEYHERE with your actual key.\nGet a key from: https://ry-zen.studio/", true)
        error("Vex Hub: Invalid key! Please replace PASTEKEYHERE with your actual key.\n" ..
              "Get a valid key from: https://ry-zen.studio/getkey")
        return
    end
    
    -- Show key validation animation
    createLoadingAnimation("Validating Key with Server", 1.0)
    
    -- Validate key with server
    if validateKeyWithServer(userKey) then
        -- Key validation successful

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
        if isTheForge or gameName:find("FORGE") or gameName:find("THE FORGE") then
            createNotification("✅ Key Valid", "Loading Vex The Forge Hub...", false)
        else
            createNotification("✅ Key Valid", "Checking game support...", false)
        end

        executeScript(userKey)
    else
        print("Vex Hub: Invalid key!")
        createNotification("❌ Invalid Key", "Please check your key and try again.\nGet a valid key from: https://ry-zen.studio", true)
        error("Vex Hub: Invalid key! Please check your key and try again.\n" ..
              "Get a valid key from: https://ry-zen.studio/getkey")
    end
end

-- Execute main function
main()

