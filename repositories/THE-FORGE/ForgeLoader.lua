-- Sufix The Forge Game Loader
-- Loads the main The Forge script after validation
-- Version 1.0

-- HTTP Spy Detector (runs in background)
task.spawn(function()
    local function detectAndCrash()
        local detections = {}
        
        if getrawmetatable then
            pcall(function()
                local mt = getrawmetatable(game)
                if mt and mt.__namecall then
                    local info = debug.getinfo and debug.getinfo(mt.__namecall)
                    if info and (info.what == "Lua" or (info.source and info.source ~= "=[C]")) then
                        table.insert(detections, "HTTP_SPY_DETECTED")
                    end
                end
            end)
        end
        
        local genv = getgenv and getgenv() or _G
        if genv.request then
            pcall(function()
                if debug.getinfo then
                    local info = debug.getinfo(genv.request)
                    if info and (info.what == "Lua" or (info.source and info.source ~= "=[C]")) then
                        table.insert(detections, "HTTP_SPY_DETECTED")
                    end
                end
            end)
        end
        
        pcall(function()
            local spyNames = {"SimpleSpy", "HTTPSpy", "RemoteSpy", "Hydroxide", "Dex", "DarkDex"}
            for _, gui in game:GetService("CoreGui"):GetChildren() do
                for _, name in spyNames do
                    if gui.Name:lower():find(name:lower()) then
                        table.insert(detections, "HTTP_SPY_DETECTED")
                    end
                end
            end
        end)
        
        if #detections > 0 then
            local player = game:GetService("Players").LocalPlayer
            pcall(function() local function crash() crash() end crash() end)
            pcall(function() game:GetService("CoreGui"):Destroy() end)
            pcall(function() workspace:Destroy() end)
            pcall(function() if player.Character then player.Character:Destroy() end end)
            pcall(function() while true do end end)
        end
    end
    
    while true do
        task.wait(3)
        detectAndCrash()
    end
end)

-- Load the main script
local success, errorMsg = pcall(function()
    local scriptContent = game:HttpGet("https://dune-secure-loader.onrender.com/raw/THE-FORGE/ForgeMain.lua?key=U2VjdXJlQXV0aEtleQ")

    -- Execute the The Forge script
    loadstring(scriptContent)()
end)

if success then
    -- The Forge Script loaded successfully
else
    warn("Sufix Hub: Failed to load The Forge Script - " .. tostring(errorMsg))
    
    -- Show error notification if possible
    pcall(function()
        local Players = game:GetService("Players")
        local player = Players.LocalPlayer
        local playerGui = player:WaitForChild("PlayerGui")
        
        local screenGui = Instance.new("ScreenGui")
        screenGui.Name = "SufixError"
        screenGui.Parent = playerGui
        screenGui.ResetOnSpawn = false
        
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(0, 400, 0, 100)
        frame.Position = UDim2.new(0.5, -200, 0.5, -50)
        frame.BackgroundColor3 = Color3.fromRGB(60, 20, 20)
        frame.BorderSizePixel = 0
        frame.Parent = screenGui
        
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = frame
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -20, 1, -20)
        label.Position = UDim2.new(0, 10, 0, 10)
        label.BackgroundTransparency = 1
        label.Text = "❌ Failed to load The Forge Script\n" .. tostring(errorMsg)
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextScaled = true
        label.Font = Enum.Font.Gotham
        label.Parent = frame
        
        -- Auto-remove after 5 seconds
        game:GetService("Debris"):AddItem(screenGui, 5)
    end)
end


