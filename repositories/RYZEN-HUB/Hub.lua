-- RYZEN Hub
-- Made by RYZEN Team
-- Version 4.0 - Prospecting Game Only
-- Updated: 2025-08-02 - Focused on Prospecting/Mining Games

-- Configuration
local KEYLESS_MODE = false -- Set to true to run without key validation

-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Function to create notification GUI
local function createNotification(title, message, isError)
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "RYZENNotification"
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
    prospecting = 129827112113663, -- Main prospecting game ID (PlaceId)
    bladeball = 7202951671, -- Blade Ball game universe ID (GameId)
    hypershot = 17516596118, -- HYPERSHOT main place ID
    fishit = 121864768012064, -- Fish-it game ID (PlaceId)
    -- Add more game IDs here if needed
}

-- Function to validate key with server
local function validateKeyWithServer(inputKey)
    local success, result = pcall(function()
        local response = game:HttpGet("https://RYZEN-secure-loader.onrender.com/validate-key?key=" .. inputKey .. "&gameId=" .. tostring(gameId))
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

    -- Blade Ball detection (use GameId for all places in the universe or name detection)
    if gameGameId == gameIds.bladeball or gameName:find("BLADE BALL") then
        scriptUrl = "https://RYZEN-secure-loader.onrender.com/raw/BladeBall/BladeBallLoader.lua?key=" .. serverKey
        scriptName = "RYZEN Blade Ball Hub"
        print("RYZEN Hub: Detected Blade Ball game. Loading Blade Ball loader...")
    -- HYPERSHOT detection (handle teleport like Blade Ball)
    elseif gameId == gameIds.hypershot or gameName:find("HYPERSHOT") then
        scriptUrl = "https://RYZEN-secure-loader.onrender.com/raw/HYPERSHOT/XLOADER.lua?key=" .. serverKey
        scriptName = "RYZEN HYPERSHOT Hub"
        print("RYZEN Hub: Detected HYPERSHOT game. Loading HYPERSHOT loader...")
        -- Listen for teleport and re-execute loader after teleport
        local TeleportService = game:GetService("TeleportService")
        TeleportService.TeleportInitFailed:Connect(function(_, err)
            warn("RYZEN Hub: Teleport failed - ", err)
        end)
        -- Use LocalTeleportData to detect teleports instead of deprecated TeleportStateChanged
        spawn(function()
            while true do
                wait(1)
                local teleportData = TeleportService:GetLocalPlayerTeleportData()
                if teleportData then
                    print("RYZEN Hub: Teleport detected, reloading loader...")
                    wait(2) -- Wait for game to fully load
                    local ok, err = pcall(function()
                        local scriptContent = game:HttpGet(scriptUrl)
                        loadstring(scriptContent)()
                    end)
                    if not ok then warn("RYZEN Hub: Failed to reload HYPERSHOT loader after teleport", err) end
                    break
                end
            end
        end)
    -- Fish-it detection
    elseif gameId == gameIds.fishit or gameName:find("FISH") or gameName:find("FISHING") then
        scriptUrl = "https://RYZEN-secure-loader.onrender.com/raw/fISH-it/Fish-Loader?key=" .. serverKey
        scriptName = "RYZEN Fish-it Hub"
        print("RYZEN Hub: Detected Fish-it game. Loading Fish-it loader...")
    else
        -- Check if this is a prospecting/mining game
        local isProspectingGame = false
        -- First check if it's the specific prospecting game ID
        if gameId == gameIds.prospecting then
            isProspectingGame = true
            print("RYZEN Hub: Detected specific prospecting game by ID: " .. tostring(gameId))
        end
        -- Check game name for prospecting-related keywords
        if not isProspectingGame and (gameName:find("PROSPECT") or gameName:find("MINING") or gameName:find("DIG") or 
           gameName:find("GOLD") or gameName:find("PAN") or gameName:find("MINER")) then
            isProspectingGame = true
            print("RYZEN Hub: Detected prospecting game by name: " .. gameName)
        end
        -- Check workspace for prospecting game objects
        if not isProspectingGame then
            if workspace:FindFirstChild("NPCs") and (
               workspace.NPCs:FindFirstChild("Beach") or 
               workspace.NPCs:FindFirstChild("Cavern") or 
               workspace.NPCs:FindFirstChild("Delta") or 
               workspace.NPCs:FindFirstChild("RiverTown") or 
               workspace.NPCs:FindFirstChild("StarterTown") or 
               workspace.NPCs:FindFirstChild("Volcano")) then
                isProspectingGame = true
                print("RYZEN Hub: Detected prospecting game by workspace objects")
            end
        end
        -- Check player for prospecting-related stats
        if not isProspectingGame and player:FindFirstChild("Stats") then
            local stats = player.Stats
            if stats:FindFirstChild("Capacity") or stats:FindFirstChild("DigSpeed") then
                isProspectingGame = true
                print("RYZEN Hub: Detected prospecting game by player stats")
            end
        end

        if isProspectingGame then
            scriptUrl = "https://RYZEN-secure-loader.onrender.com/raw/PROSPECTING/ProspectingLoader.lua?key=" .. serverKey
            scriptName = "RYZEN Prospecting Hub"
            print("RYZEN Hub: Loading specialized script...")
        else
            createNotification("❌ Unsupported Game", "This hub only supports prospecting/mining, Blade Ball, HYPERSHOT, or Fish-it games.\nGame: " .. (gameName ~= "" and gameName or "Unknown"), true)
            error("RYZEN Hub: This game is not supported. Only prospecting/mining, Blade Ball, HYPERSHOT, or Fish-it games are supported.")
            return
        end
    end

    spawn(function()
        local success, errorMsg = pcall(function()
            local scriptContent = game:HttpGet(scriptUrl)
            loadstring(scriptContent)()
        end)
        if success then
            print("RYZEN Hub: Script loaded!")
        else
            warn("RYZEN Hub: Failed to load script.")
        end
    end)
end

-- Main execution
local function main()
    -- Check if keyless mode is enabled
    if KEYLESS_MODE then
        print("RYZEN Hub: Running in keyless mode...")
        
        -- Show notification for keyless execution
        local gameName = ""
        local success, info = pcall(function()
            return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
        end)
        if success and info and info.Name then
            gameName = string.upper(info.Name)
        end

        if gameGameId == gameIds.bladeball or gameName:find("BLADE BALL") then
            createNotification("🔓 Keyless Mode", "Loading RYZEN Blade Ball Hub...", false)
        elseif gameId == gameIds.hypershot or gameName:find("HYPERSHOT") then
            createNotification("🔓 Keyless Mode", "Loading RYZEN HYPERSHOT Hub...", false)
        elseif gameId == gameIds.fishit or gameName:find("FISH") or gameName:find("FISHING") then
            createNotification("🔓 Keyless Mode", "Loading RYZEN Fish-it Hub...", false)
        else
            createNotification("🔓 Keyless Mode", "Loading RYZEN Prospecting Hub...", false)
        end

        executeScript("keyless")
        return
    end
    
    -- Get the key from global variables (script_key should be set by user before loading this script)
    local userKey = script_key or _G.script_key
    
    -- Check if script_key variable exists
    if not userKey then
        createNotification("⚠️ No Key Provided", "Please use the format:\nscript_key=\"YOUR_KEY_HERE\";\n(loadstring...)()", true)
        error("RYZEN Hub: No key provided! Please use the format:\n" ..
              'script_key="YOUR_KEY_HERE";\n' ..
              '(loadstring or load)(game:HttpGet("https://ry-zen.studio/raw/RYZEN-HUB/Hub.lua?key=U2VjdXJlQXV0aEtleQ"))()')
        return
    end
    
    -- Check if key is empty or placeholder
    if userKey == "" or userKey == "PASTEKEYHERE" then
        createNotification("⚠️ Invalid Key Format", "Please replace PASTEKEYHERE with your actual key.\nGet a key from: https://ry-zen.studio/", true)
        error("RYZEN Hub: Invalid key! Please replace PASTEKEYHERE with your actual key.\n" ..
              "Get a valid key from: https://ry-zen.studio/getkey")
        return
    end
    
    print("RYZEN Hub: Validating key...")
    
    -- Validate key with server
    if validateKeyWithServer(userKey) then
        print("RYZEN Hub: Key validated successfully!")

        -- Show correct notification for the detected game
        local gameName = ""
        local success, info = pcall(function()
            return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
        end)
        if success and info and info.Name then
            gameName = string.upper(info.Name)
        end

        if gameGameId == gameIds.bladeball or gameName:find("BLADE BALL") then
            createNotification("✅ Key Valid", "Loading RYZEN Blade Ball Hub...", false)
        elseif gameId == gameIds.hypershot or gameName:find("HYPERSHOT") then
            createNotification("✅ Key Valid", "Loading RYZEN HYPERSHOT Hub...", false)
        elseif gameId == gameIds.fishit or gameName:find("FISH") or gameName:find("FISHING") then
            createNotification("✅ Key Valid", "Loading RYZEN Fish-it Hub...", false)
        else
            createNotification("✅ Key Valid", "Loading RYZEN Prospecting Hub...", false)
        end

        executeScript(userKey)
    else
        print("RYZEN Hub: Invalid key!")
        createNotification("❌ Invalid Key", "Please check your key and try again.\nGet a valid key from: https://ry-zen.studio", true)
        error("RYZEN Hub: Invalid key! Please check your key and try again.\n" ..
              "Get a valid key from: https://ry-zen.studio/getkey")
    end
end

-- Execute main function
main()

